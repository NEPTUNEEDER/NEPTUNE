// NEPTUNE R820 BLACKBOX / TRACEDUMP prototype.
// Standalone. No game hooks, no D3D12 hooks, no claims of real gameplay evidence.
// Binary format v1: 56-byte little-endian header, followed by 32-byte events.
// Slots use extra 8-byte atomic publication state not present in the event ABI.
use std::env;
use std::fs::File;
use std::io::{self, Read, Write};
use std::mem::size_of;
use std::sync::atomic::{fence, AtomicU64, Ordering};
use std::sync::Arc;

const MAGIC: [u8; 8] = *b"NEPTRC01";
const HEADER_SIZE: u64 = 56;
const EVENT_BYTES: u64 = 32;
const MAX_EVENTS: usize = 1 << 22;

#[repr(C)]
#[derive(Clone, Copy, Default, Debug, PartialEq, Eq)]
struct TraceEvent {
    timestamp: u64,
    object_id: u64,
    frame: u32,
    thread: u32,
    event: u32,
    value: u32,
}
const _: [(); 32] = [(); size_of::<TraceEvent>()];

impl TraceEvent {
    fn words(self) -> [u64; 4] {
        [self.timestamp, self.object_id, ((self.frame as u64) << 32) | self.thread as u64,
            ((self.event as u64) << 32) | self.value as u64]
    }
    fn from_words(w: [u64; 4]) -> Self {
        Self { timestamp: w[0], object_id: w[1], frame: (w[2] >> 32) as u32,
            thread: w[2] as u32, event: (w[3] >> 32) as u32, value: w[3] as u32 }
    }
    fn bytes(self) -> [u8; 32] {
        let mut out = [0u8; 32];
        for (i, word) in self.words().iter().enumerate() {
            out[i * 8..i * 8 + 8].copy_from_slice(&word.to_le_bytes());
        }
        out
    }
    fn from_bytes(b: &[u8; 32]) -> Self {
        let mut w = [0u64; 4];
        for (i, word) in w.iter_mut().enumerate() {
            *word = u64::from_le_bytes(b[i * 8..i * 8 + 8].try_into().unwrap());
        }
        Self::from_words(w)
    }
}

// state: 0 = empty; odd = writer owns slot; even 2*(ticket+1) = published.
// Each payload field is atomic. Reader checks before/after stamp for torn writes.
struct Slot {
    state: AtomicU64,
    fields: [AtomicU64; 4],
}
impl Slot {
    fn new() -> Self {
        Self { state: AtomicU64::new(0), fields: std::array::from_fn(|_| AtomicU64::new(0)) }
    }
}
struct Ring {
    slots: Box<[Slot]>,
    next: AtomicU64,
    reservation_drops: AtomicU64,
}
impl Ring {
    fn new(capacity: usize) -> io::Result<Self> {
        if capacity < 2 || !capacity.is_power_of_two() || capacity > MAX_EVENTS {
            return Err(io::Error::new(io::ErrorKind::InvalidInput, "capacity must be power-of-two 2..4194304"));
        }
        let mut v = Vec::new();
        v.try_reserve_exact(capacity).map_err(|_| io::Error::other("ring allocation failed"))?;
        for _ in 0..capacity {
            v.push(Slot::new());
        }
        Ok(Self { slots: v.into_boxed_slice(), next: AtomicU64::new(0),
            reservation_drops: AtomicU64::new(0) })
    }
    fn record(&self, e: TraceEvent) {
        let ticket = self.next.fetch_add(1, Ordering::Relaxed);
        if ticket >= (u64::MAX / 2) - 1 {
            self.reservation_drops.fetch_add(1, Ordering::Relaxed);
            return;
        }
        let slot = &self.slots[ticket as usize & (self.slots.len() - 1)];
        // Bounded spins: never stall a driver or game thread on this debug tracer.
        for _ in 0..64 {
            let old = slot.state.load(Ordering::Acquire);
            if old & 1 != 0 {
                std::hint::spin_loop();
                continue;
            }
            // Late writer must not overwrite a newer generation of the slot.
            if (old >> 1) > ticket {
                self.reservation_drops.fetch_add(1, Ordering::Relaxed);
                return;
            }
            if slot.state.compare_exchange(old, old | 1, Ordering::AcqRel, Ordering::Acquire).is_ok() {
                for (dest, value) in slot.fields.iter().zip(e.words()) {
                    dest.store(value, Ordering::Relaxed);
                }
                slot.state.store((ticket + 1) << 1, Ordering::Release);
                return;
            }
        }
        self.reservation_drops.fetch_add(1, Ordering::Relaxed);
    }
    fn snapshot(&self) -> (u64, Vec<TraceEvent>) {
        let end = self.next.load(Ordering::Acquire);
        let start = end.saturating_sub(self.slots.len() as u64);
        let mut result = Vec::new();
        for ticket in start..end {
            let slot = &self.slots[ticket as usize & (self.slots.len() - 1)];
            let required = (ticket + 1) << 1;
            if slot.state.load(Ordering::Acquire) != required { continue; }
            let fields = std::array::from_fn(|i| slot.fields[i].load(Ordering::Relaxed));
            fence(Ordering::Acquire);
            if slot.state.load(Ordering::Acquire) == required {
                result.push(TraceEvent::from_words(fields));
            }
        }
        (end, result)
    }
    fn write_to<W: Write>(&self, mut out: W, frequency: u64) -> io::Result<usize> {
        if frequency == 0 { return Err(io::Error::new(io::ErrorKind::InvalidInput, "QPC frequency zero")); }
        let (next, entries) = self.snapshot();
        out.write_all(&MAGIC)?;
        out.write_all(&1u32.to_le_bytes())?;
        out.write_all(&(EVENT_BYTES as u32).to_le_bytes())?;
        for word in [self.slots.len() as u64, next,
            self.reservation_drops.load(Ordering::Acquire), frequency, entries.len() as u64] {
            out.write_all(&word.to_le_bytes())?;
        }
        for e in &entries { out.write_all(&e.bytes())?; }
        Ok(entries.len())
    }
}

fn u64_at(b: &[u8], off: usize) -> u64 {
    u64::from_le_bytes(b[off..off + 8].try_into().unwrap())
}
fn u32_at(b: &[u8], off: usize) -> u32 {
    u32::from_le_bytes(b[off..off + 4].try_into().unwrap())
}
fn invalid(message: &'static str) -> io::Error { io::Error::new(io::ErrorKind::InvalidData, message) }

fn read_trace<R: Read>(mut file: R, length: u64, print: usize) -> io::Result<(u64, u64, u64)> {
    let mut header = [0u8; HEADER_SIZE as usize];
    file.read_exact(&mut header)?;
    if header[..8] != MAGIC { return Err(invalid("bad trace magic")); }
    if u32_at(&header, 8) != 1 || u32_at(&header, 12) != EVENT_BYTES as u32 {
        return Err(invalid("unsupported trace version or ABI size"));
    }
    let cap = u64_at(&header, 16);
    let next = u64_at(&header, 24);
    let dropped = u64_at(&header, 32);
    let freq = u64_at(&header, 40);
    let count = u64_at(&header, 48);
    if cap < 2 || !cap.is_power_of_two() || cap > MAX_EVENTS as u64 || count > cap || count > next || freq == 0 {
        return Err(invalid("invalid capacity, record count or clock frequency"));
    }
    let expect = HEADER_SIZE.checked_add(count.checked_mul(EVENT_BYTES)
        .ok_or_else(|| invalid("file length overflow"))?)
        .ok_or_else(|| invalid("file length overflow"))?;
    if expect != length { return Err(invalid("truncated or trailing trace bytes")); }
    println!("BLACKBOX version=1 event_bytes=32 cap={} next={} drops={} qpc_hz={} records={}",
        cap, next, dropped, freq, count);
    for i in 0..count {
        let mut raw = [0u8; 32];
        file.read_exact(&mut raw)?;
        if i < print as u64 {
            let e = TraceEvent::from_bytes(&raw);
            println!("record={} qpc={} object={} frame={} thread={} event={} value={}",
                i, e.timestamp, e.object_id, e.frame, e.thread, e.event, e.value);
        }
    }
    Ok((count, next, dropped))
}

#[cfg(windows)]
fn qpc_now() -> io::Result<(u64, u64)> {
    #[link(name = "kernel32")]
    extern "system" {
        fn QueryPerformanceCounter(counter: *mut i64) -> i32;
        fn QueryPerformanceFrequency(freq: *mut i64) -> i32;
    }
    let mut counter = 0i64;
    let mut frequency = 0i64;
    let ok = unsafe { QueryPerformanceFrequency(&mut frequency) != 0
        && QueryPerformanceCounter(&mut counter) != 0 };
    if !ok || counter < 0 || frequency <= 0 {
        return Err(io::Error::last_os_error());
    }
    Ok((counter as u64, frequency as u64))
}
#[cfg(not(windows))]
fn qpc_now() -> io::Result<(u64, u64)> {
    use std::sync::OnceLock;
    use std::time::Instant;
    static BASE: OnceLock<Instant> = OnceLock::new();
    Ok((BASE.get_or_init(Instant::now).elapsed().as_nanos() as u64, 1_000_000_000))
}
fn main() {
    if let Err(e) = run() {
        eprintln!("TRACEDUMP_ERROR: {e}");
        std::process::exit(1);
    }
}
fn run() -> io::Result<()> {
    let args = env::args().collect::<Vec<_>>();
    match args.as_slice() {
        [_, command, file, n] if command == "simulate" => {
            let count: usize = n.parse().map_err(|_| invalid("simulate count must be decimal"))?;
            if count == 0 || count > MAX_EVENTS { return Err(invalid("simulate count out of range")); }
            let capacity = count.next_power_of_two().max(2);
            let ring = Ring::new(capacity)?;
            let (_, frequency) = qpc_now()?;
            for i in 0..count {
                let (stamp, _) = qpc_now()?;
                ring.record(TraceEvent { timestamp: stamp, object_id: i as u64,
                    frame: (i / 100) as u32, thread: 1, event: 100, value: i as u32 });
            }
            let mut output = File::create(file)?;
            let records = ring.write_to(&mut output, frequency)?;
            output.sync_all()?;
            println!("SYNTHETIC_ONLY records={} bytes={} cap={} path={}",
                records, HEADER_SIZE + records as u64 * EVENT_BYTES, capacity, file);
            Ok(())
        }
        [_, command, file] | [_, command, file, _] if command == "inspect" => {
            let limit: usize = if args.len() == 4 {
                args[3].parse().map_err(|_| invalid("inspect limit must be decimal"))?
            } else { 5 };
            let f = File::open(file)?;
            let len = f.metadata()?.len();
            read_trace(f, len, limit)?;
            Ok(())
        }
        _ => Err(io::Error::new(io::ErrorKind::InvalidInput,
            "usage: TRACEDUMP.exe simulate FILE COUNT | inspect FILE [PRINT_LIMIT]")),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn abi_and_size() {
        assert_eq!(size_of::<TraceEvent>(), 32);
        assert_eq!(size_of::<Slot>(), 40);
        for mib in [8u64, 32, 128] {
            let capacity = mib * (1 << 20) / EVENT_BYTES;
            assert!(capacity.is_power_of_two());
            assert_eq!(capacity * EVENT_BYTES, mib * (1 << 20));
        }
    }
    #[test] fn wrap_keeps_latest_and_no_mixed_fields() {
        let ring = Ring::new(4).unwrap();
        for i in 0..10 {
            ring.record(TraceEvent { timestamp: i, object_id: i + 100,
                frame: i as u32, thread: 1, event: 2, value: i as u32 });
        }
        let (end, events) = ring.snapshot();
        assert_eq!(end, 10);
        assert_eq!(events.len(), 4);
        for (i, e) in (6u64..10).zip(events) {
            assert_eq!(e.timestamp, i);
            assert_eq!(e.object_id, i + 100);
            assert_eq!(e.value, i as u32);
        }
    }
    #[test] fn multithread_no_duplicates_or_torn_records() {
        let ring = Arc::new(Ring::new(8192).unwrap());
        let mut threads = Vec::new();
        for tid in 0..6 {
            let ring = Arc::clone(&ring);
            threads.push(std::thread::spawn(move || {
                for i in 0..500u32 {
                    let id = tid * 500 + i;
                    ring.record(TraceEvent { timestamp: id as u64, object_id: id as u64,
                        frame: id, thread: tid, event: 7, value: id ^ 0xABCDEF01 });
                }
            }));
        }
        for t in threads { t.join().unwrap(); }
        let (end, entries) = ring.snapshot();
        assert_eq!(end, 3000);
        assert_eq!(ring.reservation_drops.load(Ordering::Relaxed), 0);
        assert_eq!(entries.len(), 3000);
        let mut ids = std::collections::HashSet::new();
        for e in entries {
            assert_eq!(e.timestamp, e.object_id);
            assert_eq!(e.frame, e.object_id as u32);
            assert_eq!(e.value, e.frame ^ 0xABCDEF01);
            assert!(ids.insert(e.object_id));
        }
    }
    #[test] fn roundtrip_and_reject_corruption_and_truncation() {
        let ring = Ring::new(8).unwrap();
        for i in 0..8 {
            ring.record(TraceEvent { timestamp: i, object_id: i,
                frame: 7, thread: 2, event: 3, value: 42 });
        }
        let mut output = Vec::new();
        assert_eq!(ring.write_to(&mut output, 10_000_000).unwrap(), 8);
        assert_eq!(output.len(), HEADER_SIZE as usize + 8 * 32);
        assert_eq!(read_trace(output.as_slice(), output.len() as u64, 0).unwrap().0, 8);
        let mut wrong = output.clone();
        wrong[0] ^= 0xFF;
        assert!(read_trace(wrong.as_slice(), wrong.len() as u64, 0).is_err());
        wrong = output.clone();
        wrong[12] = 16;
        assert!(read_trace(wrong.as_slice(), wrong.len() as u64, 0).is_err());
        wrong = output.clone();
        wrong.pop();
        assert!(read_trace(wrong.as_slice(), wrong.len() as u64, 0).is_err());
        wrong = output.clone();
        wrong.push(0);
        assert!(read_trace(wrong.as_slice(), wrong.len() as u64, 0).is_err());
        assert!(Ring::new(3).is_err());
        assert!(Ring::new(0).is_err());
    }
}
