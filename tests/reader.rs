use neptune_pe::{
    inspect,
    reader::{InspectError, MAX_HEADER_BYTES, inspect_reader},
};
use std::{
    fs::{self, OpenOptions},
    io::{self, Cursor, Read, Seek, SeekFrom, Write},
    path::PathBuf,
};

const LARGE_LENGTH: u64 = 128 * 1024 * 1024;

fn put16(buf: &mut [u8], at: usize, value: u16) {
    buf[at..at + 2].copy_from_slice(&value.to_le_bytes());
}
fn put32(buf: &mut [u8], at: usize, value: u32) {
    buf[at..at + 4].copy_from_slice(&value.to_le_bytes());
}
fn put64(buf: &mut [u8], at: usize, value: u64) {
    buf[at..at + 8].copy_from_slice(&value.to_le_bytes());
}
fn fixture() -> Vec<u8> {
    let mut b = vec![0; 0x400];
    b[..2].copy_from_slice(b"MZ");
    put32(&mut b, 0x3c, 0x80);
    b[0x80..0x84].copy_from_slice(b"PE\0\0");
    put16(&mut b, 0x84, 0x8664);
    put16(&mut b, 0x86, 1);
    put16(&mut b, 0x94, 0xf0);
    let opt = 0x98;
    put16(&mut b, opt, 0x20b);
    put32(&mut b, opt + 16, 0x1000);
    put64(&mut b, opt + 24, 0x140000000);
    put32(&mut b, opt + 32, 0x1000);
    put32(&mut b, opt + 36, 0x200);
    put32(&mut b, opt + 56, 0x2000);
    put32(&mut b, opt + 60, 0x200);
    b[0x188..0x18d].copy_from_slice(b".text");
    put32(&mut b, 0x188 + 8, 0x80);
    put32(&mut b, 0x188 + 12, 0x1000);
    put32(&mut b, 0x188 + 16, 0x200);
    put32(&mut b, 0x188 + 20, 0x200);
    b
}

/// A virtual large file. Reading beyond header is a test failure.
struct HeaderOnly {
    header: Vec<u8>,
    position: u64,
    high_read: u64,
}

impl Read for HeaderOnly {
    fn read(&mut self, target: &mut [u8]) -> io::Result<usize> {
        let at = usize::try_from(self.position).map_err(io::Error::other)?;
        if at >= self.header.len() {
            return Err(io::Error::other("unexpected raw-data read"));
        }
        let n = target.len().min(self.header.len() - at);
        target[..n].copy_from_slice(&self.header[at..at + n]);
        self.position += n as u64;
        self.high_read = self.high_read.max(self.position);
        Ok(n)
    }
}

impl Seek for HeaderOnly {
    fn seek(&mut self, from: SeekFrom) -> io::Result<u64> {
        match from {
            SeekFrom::Start(p) => {
                self.position = p;
                Ok(p)
            }
            _ => Err(io::Error::other("unexpected seek mode")),
        }
    }
}

#[test]
fn cursor_matches_existing_full_slice_inspection() {
    let raw = fixture();
    let expected = inspect(&raw).unwrap();
    let got = inspect_reader(&mut Cursor::new(&raw), raw.len() as u64).unwrap();
    assert_eq!(got, expected);
}

#[test]
fn virtual_128m_file_never_reads_raw_section_bytes() {
    let mut raw = fixture();
    put32(&mut raw, 0x188 + 16, (LARGE_LENGTH - 0x200) as u32);
    let mut virtual_file = HeaderOnly {
        header: raw[..0x200].to_vec(),
        position: 0,
        high_read: 0,
    };
    let info = inspect_reader(&mut virtual_file, LARGE_LENGTH).unwrap();
    assert_eq!(info.headers_size, 0x200);
    assert_eq!(virtual_file.high_read, 0x200);
    assert!(virtual_file.high_read <= MAX_HEADER_BYTES as u64);
}

#[test]
fn header_limit_rejected_without_large_allocation() {
    let mut raw = fixture();
    put32(&mut raw, 0x98 + 60, MAX_HEADER_BYTES as u32 + 1);
    let mut virtual_file = HeaderOnly {
        header: raw[..0x200].to_vec(),
        position: 0,
        high_read: 0,
    };
    let err = inspect_reader(&mut virtual_file, LARGE_LENGTH).unwrap_err();
    assert!(matches!(err, InspectError::Format(_)));
    assert!(format!("{err}").contains("header limit"));
    assert!(virtual_file.high_read <= 0xd8);
}

#[test]
fn malformed_section_range_rejected_against_file_length() {
    let mut raw = fixture();
    put32(&mut raw, 0x188 + 16, 0x1000);
    let err = inspect_reader(&mut Cursor::new(raw), 0x400).unwrap_err();
    assert!(matches!(err, InspectError::Format(_)));
}

#[test]
fn bad_header_and_truncation_are_rejected() {
    let raw = fixture();
    for len in 0..0x200usize {
        let result = inspect_reader(&mut Cursor::new(&raw[..len]), len as u64);
        assert!(result.is_err(), "unexpected success at len={len}");
    }
    for len in 0x200..0x400usize {
        // File raw data is required by the section's physical range.
        let result = inspect_reader(&mut Cursor::new(&raw[..len]), len as u64);
        assert!(result.is_err(), "unexpected success at len={len}");
    }
}

#[test]
fn header_mutation_consistency_with_in_memory_parser() {
    let original = fixture();
    for at in 0..0x200 {
        let mut raw = original.clone();
        raw[at] ^= 0x80;
        let a = inspect(&raw).is_ok();
        let b = inspect_reader(&mut Cursor::new(&raw), raw.len() as u64).is_ok();
        assert_eq!(a, b, "different classification at header byte={at}");
    }
}

struct FaultReader;
impl Read for FaultReader {
    fn read(&mut self, _out: &mut [u8]) -> io::Result<usize> {
        Err(io::Error::other("injected source failure"))
    }
}
impl Seek for FaultReader {
    fn seek(&mut self, _: SeekFrom) -> io::Result<u64> {
        Ok(0)
    }
}

#[test]
fn injected_read_failure_remains_io_error() {
    let err = inspect_reader(&mut FaultReader, 0x400).unwrap_err();
    assert!(matches!(err, InspectError::Io(_)));
    assert!(format!("{err}").contains("injected source failure"));
}

struct FaultSeek;
impl Read for FaultSeek {
    fn read(&mut self, _: &mut [u8]) -> io::Result<usize> {
        panic!("read must not occur after failed seek")
    }
}
impl Seek for FaultSeek {
    fn seek(&mut self, _: SeekFrom) -> io::Result<u64> {
        Err(io::Error::other("injected seek failure"))
    }
}

#[test]
fn injected_seek_failure_remains_io_error() {
    let err = inspect_reader(&mut FaultSeek, 0x400).unwrap_err();
    assert!(matches!(err, InspectError::Io(_)));
}

struct RemoveOnDrop(PathBuf);
impl Drop for RemoveOnDrop {
    fn drop(&mut self) {
        let _ = fs::remove_file(&self.0);
    }
}

#[test]
fn actual_windows_file_over_64m_uses_header_only() {
    let raw = fixture();
    let unique = format!(
        "neptune-r218-{}-{}.tmp",
        std::process::id(),
        std::thread::current().name().unwrap_or("test")
    );
    let path = std::env::temp_dir().join(unique);
    let _clean = RemoveOnDrop(path.clone());
    let mut file = OpenOptions::new()
        .read(true)
        .write(true)
        .create_new(true)
        .open(&path)
        .unwrap();
    file.set_len(LARGE_LENGTH).unwrap();
    file.seek(SeekFrom::Start(0)).unwrap();
    file.write_all(&raw[..0x200]).unwrap();
    let file_length = file.metadata().unwrap().len();
    let info = inspect_reader(&mut file, file_length).unwrap();
    assert_eq!(info.section_count, 1);
    assert_eq!(info.headers_size, 512);
}
