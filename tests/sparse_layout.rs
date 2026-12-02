//! R262 original sparse PE32+ layout fixture. No executable memory or title bytes.
use std::{
    fs,
    path::Path,
    process::{Command, Output},
    time::{SystemTime, UNIX_EPOCH},
};

fn u16le(b: &mut [u8], at: usize, n: u16) {
    b[at..at + 2].copy_from_slice(&n.to_le_bytes());
}
fn u32le(b: &mut [u8], at: usize, n: u32) {
    b[at..at + 4].copy_from_slice(&n.to_le_bytes());
}
fn u64le(b: &mut [u8], at: usize, n: u64) {
    b[at..at + 8].copy_from_slice(&n.to_le_bytes());
}

// 192 MiB virtual image, 1 KiB file, 512 actual section bytes.
// The BSS extent is synthetic and non-executable.
fn fixture() -> Vec<u8> {
    let mut b = vec![0u8; 0x400];
    b[0..2].copy_from_slice(b"MZ");
    u32le(&mut b, 0x3c, 0x80);
    b[0x80..0x84].copy_from_slice(b"PE\0\0");
    u16le(&mut b, 0x84, 0x8664);
    u16le(&mut b, 0x86, 2);
    u16le(&mut b, 0x94, 0xf0);
    let opt = 0x98;
    u16le(&mut b, opt, 0x20b);
    u32le(&mut b, opt + 16, 0x1000);
    u64le(&mut b, opt + 24, 0x1_4000_0000);
    u32le(&mut b, opt + 32, 0x1000);
    u32le(&mut b, opt + 36, 0x200);
    u32le(&mut b, opt + 56, 0x0c00_0000);
    u32le(&mut b, opt + 60, 0x200);
    b[0x188..0x18d].copy_from_slice(b".text");
    u32le(&mut b, 0x188 + 8, 0x200);
    u32le(&mut b, 0x188 + 12, 0x1000);
    u32le(&mut b, 0x188 + 16, 0x200);
    u32le(&mut b, 0x188 + 20, 0x200);
    b[0x1b0..0x1b4].copy_from_slice(b".bss");
    u32le(&mut b, 0x1b0 + 8, 0x0b00_0000);
    u32le(&mut b, 0x1b0 + 12, 0x0010_0000);
    b
}

fn with_file<F>(b: &[u8], check: F)
where
    F: FnOnce(&Path),
{
    let n = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let p = std::env::temp_dir().join(format!("neptune-r262-{}-{n}.pe", std::process::id()));
    struct Delete(std::path::PathBuf);
    impl Drop for Delete {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let _delete = Delete(p.clone());
    fs::write(&p, b).unwrap();
    check(&p);
    assert_eq!(fs::read(&p).unwrap(), b, "R262_INPUT_MUTATED");
}
fn launch(path: &Path) -> Output {
    Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("layout")
        .arg(path)
        .output()
        .unwrap()
}

#[test]
fn r262_sparse_large_image_layout_no_execution() {
    let b = fixture();
    with_file(&b, |p| {
        let run = launch(p);
        assert_eq!(
            run.status.code(),
            Some(0),
            "R262_MISSING_LAYOUT_CLI stderr={}",
            String::from_utf8_lossy(&run.stderr)
        );
        let stdout = String::from_utf8_lossy(&run.stdout);
        for expected in [
            "R262_SPARSE_LAYOUT_PASS",
            "R262_IMAGE_BYTES=201326592",
            "R262_RAW_SECTION_BYTES=512",
            "R262_ZERO_OR_GAP_BYTES=201325568",
            "R262_SECTION_COUNT=2",
            "R262_IMAGE_MAPPED=0",
            "R262_GUEST_EXECUTED=0",
            "R262_BOOT_GATE=BLOCKED",
        ] {
            assert!(
                stdout.contains(expected),
                "R262_WITNESS_MISSING {expected}: {stdout}"
            );
        }
        assert!(!stdout.contains("BOOT_GATE=PASS"));
    });
    println!("R262_LARGE_LAYOUT_CLI_PASS");
}

#[test]
fn r262_sparse_layout_negatives_are_fail_closed() {
    let src = fixture();
    let cases: [(usize, u32, &str); 7] = [
        (0x1b0 + 12, 0x1000, "overlapping virtual sections"),
        (0x1b0 + 8, 0x0c00_0000, "section table or raw ranges"),
        (0x1b0 + 16, 0x200, "overlapping raw sections"),
        (0x1b0 + 20, 0x200, "overlapping raw sections"),
        (0x98 + 36, 3, "unsupported section/file alignment"),
        (0x188 + 12, 0x1001, "invalid section layout"),
        (0x98 + 60, 0x0020_0000, "header limit"),
    ];
    for (n, (offset, value, reason)) in cases.into_iter().enumerate() {
        let mut b = src.clone();
        if n == 2 {
            u32le(&mut b, 0x1b0 + 20, 0x200);
        }
        if n == 3 {
            u32le(&mut b, 0x1b0 + 16, 0x200);
        }
        u32le(&mut b, offset, value);
        assert_ne!(b, src, "R262_INERT_MUTANT {n}");
        with_file(&b, |p| {
            let out = launch(p);
            assert_eq!(
                out.status.code(),
                Some(2),
                "R262_ACCEPTED_MUTANT_{n} stdout={}",
                String::from_utf8_lossy(&out.stdout)
            );
            assert!(
                String::from_utf8_lossy(&out.stderr).contains(reason),
                "R262_WRONG_REJECTION_{n} stderr={}",
                String::from_utf8_lossy(&out.stderr)
            );
            assert!(!String::from_utf8_lossy(&out.stdout).contains("R262_SPARSE_LAYOUT_PASS"));
        });
    }
    println!("R262_SPARSE_NEGATIVES_PASS cases=7");
}

// The virtual file exposes only the 512-byte header. Any attempt to copy
// a section from the promised 1 GiB file fails before reaching the oracle.
struct HeaderOnly {
    header: Vec<u8>,
    offset: u64,
    bytes_read: usize,
    high_read: u64,
}
impl std::io::Read for HeaderOnly {
    fn read(&mut self, b: &mut [u8]) -> std::io::Result<usize> {
        let at = usize::try_from(self.offset).map_err(std::io::Error::other)?;
        if at >= self.header.len() {
            return Err(std::io::Error::other("R262_RAW_DATA_READ_FORBIDDEN"));
        }
        let n = b.len().min(self.header.len() - at);
        b[..n].copy_from_slice(&self.header[at..at + n]);
        self.offset += n as u64;
        self.high_read = self.high_read.max(self.offset);
        self.bytes_read += n;
        Ok(n)
    }
}
impl std::io::Seek for HeaderOnly {
    fn seek(&mut self, from: std::io::SeekFrom) -> std::io::Result<u64> {
        match from {
            std::io::SeekFrom::Start(at) => {
                self.offset = at;
                Ok(at)
            }
            _ => Err(std::io::Error::other("R262_UNEXPECTED_SEEK")),
        }
    }
}

#[test]
fn r262_sparse_plan_virtual_1g_reads_headers_only() {
    use neptune_pe::image_map::{MAX_SPARSE_SECTIONS, plan_read_only_image_layout};
    let bytes = fixture();
    let mut reader = HeaderOnly {
        header: bytes[..0x200].to_vec(),
        offset: 0,
        bytes_read: 0,
        high_read: 0,
    };
    let plan = plan_read_only_image_layout(&mut reader, 1024 * 1024 * 1024)
        .expect("R262_LAYOUT_MUST_NOT_READ_RAW_SECTION");
    assert_eq!(plan.image_bytes, 0x0c00_0000);
    assert_eq!(plan.entry_rva, 0x1000);
    assert_eq!(plan.header_bytes, 0x200);
    assert_eq!(plan.sections.len(), 2);
    assert_eq!(plan.raw_section_bytes, 0x200);
    assert_eq!(plan.zero_or_gap_bytes, 201325568);
    assert!(reader.high_read <= 0x200, "R262_GUEST_RAW_READ");
    assert!(reader.bytes_read <= 2048, "R262_UNBOUNDED_HEADER_COPIES");
    assert_eq!(MAX_SPARSE_SECTIONS, 256);
    println!("R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048");
}

#[test]
fn r262_sparse_layout_accepts_reordered_disjoint_sections() {
    use neptune_pe::image_map::plan_read_only_image_layout;
    let source = fixture();
    let orig = plan_read_only_image_layout(&mut std::io::Cursor::new(&source), source.len() as u64)
        .unwrap();
    let mut reordered = source.clone();
    let left = source[0x188..0x1b0].to_vec();
    let right = source[0x1b0..0x1d8].to_vec();
    reordered[0x188..0x1b0].copy_from_slice(&right);
    reordered[0x1b0..0x1d8].copy_from_slice(&left);
    let out = plan_read_only_image_layout(
        &mut std::io::Cursor::new(&reordered),
        reordered.len() as u64,
    )
    .unwrap();
    assert_eq!(out.image_bytes, orig.image_bytes);
    assert_eq!(out.raw_section_bytes, orig.raw_section_bytes);
    assert_eq!(out.zero_or_gap_bytes, orig.zero_or_gap_bytes);
    assert_eq!(out.sections[0], orig.sections[1]);
    assert_eq!(out.sections[1], orig.sections[0]);
    println!("R262_REORDERED_NONOVERLAP_PASS");
}
