//! R228: original in-memory fixtures, never private game data.
use neptune_pe::import_scan::scan_import_names;
use std::io::{Cursor, Read, Seek, SeekFrom};

const OPT: usize = 0x98;
const SEC: usize = 0x188;
fn put16(b: &mut [u8], off: usize, n: u16) {
    b[off..off + 2].copy_from_slice(&n.to_le_bytes());
}
fn put32(b: &mut [u8], off: usize, n: u32) {
    b[off..off + 4].copy_from_slice(&n.to_le_bytes());
}
fn image() -> Vec<u8> {
    let mut b = vec![0; 0x400];
    b[0..2].copy_from_slice(b"MZ");
    put32(&mut b, 0x3c, 0x80);
    b[0x80..0x84].copy_from_slice(b"PE\0\0");
    put16(&mut b, 0x84, 0x8664);
    put16(&mut b, 0x86, 1);
    put16(&mut b, 0x94, 0xf0);
    put16(&mut b, OPT, 0x20b);
    put32(&mut b, OPT + 16, 0x1000);
    put32(&mut b, OPT + 32, 0x1000);
    put32(&mut b, OPT + 36, 0x200);
    put32(&mut b, OPT + 56, 0x2000);
    put32(&mut b, OPT + 60, 0x200);
    put32(&mut b, OPT + 108, 16);
    put32(&mut b, OPT + 112 + 8, 0x1000);
    put32(&mut b, OPT + 112 + 12, 60);
    b[SEC..SEC + 6].copy_from_slice(b".idata");
    put32(&mut b, SEC + 8, 0x200);
    put32(&mut b, SEC + 12, 0x1000);
    put32(&mut b, SEC + 16, 0x200);
    put32(&mut b, SEC + 20, 0x200);
    put32(&mut b, 0x200 + 12, 0x1080);
    put32(&mut b, 0x200 + 16, 0x10a0);
    put32(&mut b, 0x214 + 12, 0x1090);
    put32(&mut b, 0x214 + 16, 0x10b0);
    b[0x280..0x28d].copy_from_slice(b"KERNEL32.dll\0");
    b[0x290..0x29b].copy_from_slice(b"USER32.dll\0");
    b
}
fn names(b: &[u8], size: u64) -> Result<Vec<String>, String> {
    scan_import_names(&mut Cursor::new(b), size).map_err(|e| e.to_string())
}
#[test]
fn imports_are_read_in_order_without_mutating_source() {
    let b = image();
    assert_eq!(
        names(&b, b.len() as u64).unwrap(),
        vec!["KERNEL32.dll".to_string(), "USER32.dll".to_string()]
    );
    assert_eq!(b, image());
}
#[test]
fn no_import_directory_is_distinct_from_missing_names() {
    let mut b = image();
    put32(&mut b, OPT + 112 + 8, 0);
    put32(&mut b, OPT + 112 + 12, 0);
    assert_eq!(names(&b, b.len() as u64).unwrap(), Vec::<String>::new());
    put32(&mut b, OPT + 112 + 12, 60);
    assert!(names(&b, b.len() as u64).is_err());
}
#[test]
fn zero_filled_tail_cannot_supply_import_module_name() {
    let mut b = image();
    put32(&mut b, 0x200 + 12, 0x1200);
    assert!(names(&b, b.len() as u64).is_err());
}
#[test]
fn raw_section_last_byte_cannot_start_unterminated_string() {
    let mut b = image();
    put32(&mut b, 0x200 + 12, 0x11ff);
    b[0x3ff] = b'X';
    assert!(names(&b, b.len() as u64).is_err());
}
#[test]
fn traversal_and_unprintable_names_are_rejected() {
    let mut b = image();
    b[0x280] = b'/';
    assert!(names(&b, b.len() as u64).is_err());
    b = image();
    b[0x280] = 0xff;
    assert!(names(&b, b.len() as u64).is_err());
}
#[test]
fn unterminated_descriptor_table_is_rejected() {
    let mut b = image();
    put32(&mut b, 0x228 + 12, 0x1080);
    assert!(names(&b, b.len() as u64).is_err());
}
#[test]
fn import_directory_must_be_raw_backed_and_bounded() {
    let mut b = image();
    put32(&mut b, OPT + 112 + 8, 0x1200);
    assert!(names(&b, b.len() as u64).is_err());
    b = image();
    put32(&mut b, OPT + 112 + 12, u32::MAX);
    assert!(names(&b, b.len() as u64).is_err());
}
struct Measured<R> {
    inner: R,
    bytes_read: u64,
}
impl<R: Read> Read for Measured<R> {
    fn read(&mut self, dst: &mut [u8]) -> std::io::Result<usize> {
        let n = self.inner.read(dst)?;
        self.bytes_read += n as u64;
        Ok(n)
    }
}
impl<R: Seek> Seek for Measured<R> {
    fn seek(&mut self, p: SeekFrom) -> std::io::Result<u64> {
        self.inner.seek(p)
    }
}
#[test]
fn inspection_reads_bounded_metadata_not_raw_image() {
    let b = image();
    let mut input = Measured {
        inner: Cursor::new(&b),
        bytes_read: 0,
    };
    assert_eq!(
        scan_import_names(&mut input, 128 * 1024 * 1024)
            .unwrap()
            .len(),
        2
    );
    assert!(input.bytes_read < 4096, "read budget: {}", input.bytes_read);
}

#[test]
fn import_directory_size_must_consist_of_complete_descriptors() {
    let mut b = image();
    // Three descriptors occupy exactly 60 bytes. A 61-byte claim must fail.
    put32(&mut b, OPT + 112 + 12, 61);
    assert_eq!(
        names(&b, b.len() as u64).unwrap_err(),
        "malformed image: import directory descriptor alignment"
    );
}

#[test]
fn nonzero_descriptor_after_terminator_cannot_be_hidden() {
    let mut b = image();
    // The second descriptor becomes NULL. The third advertises USER32.
    // Stopping at the first NULL would silently omit this dependency.
    b[0x214..0x228].fill(0);
    put32(&mut b, 0x228 + 12, 0x1090);
    put32(&mut b, 0x228 + 16, 0x10b0);
    assert_eq!(
        names(&b, b.len() as u64).unwrap_err(),
        "malformed image: data after import directory terminator"
    );
}

#[test]
fn last_two_file_backed_bytes_can_hold_terminated_name() {
    let mut b = image();
    put32(&mut b, 0x200 + 12, 0x11fe);
    b[0x3fe..0x400].copy_from_slice(b"X\0");
    assert_eq!(names(&b, b.len() as u64).unwrap(), vec!["X", "USER32.dll"]);
}
#[test]
fn overlapping_raw_rva_sections_are_not_silently_resolved() {
    let mut b = image();
    put16(&mut b, 0x86, 2);
    let second = SEC + 40;
    put32(&mut b, second + 8, 0x200);
    put32(&mut b, second + 12, 0x1000);
    put32(&mut b, second + 16, 0x200);
    put32(&mut b, second + 20, 0x200);
    assert!(names(&b, b.len() as u64).is_err());
}
#[test]
fn oversized_unterminated_module_name_is_rejected() {
    let mut b = image();
    b[0x280..0x300].fill(b'X');
    assert!(names(&b, b.len() as u64).is_err());
}

#[test]
fn declared_import_table_cannot_exceed_module_budget() {
    let mut b = image();
    // Grow a valid raw section and place DLL names beyond 258 descriptors.
    // No nonzero tail bytes may cause an unrelated rejection.
    b.resize(0x2200, 0);
    put32(&mut b, OPT + 56, 0x4000);
    put32(&mut b, SEC + 8, 0x2000);
    put32(&mut b, SEC + 16, 0x2000);
    b[0x280..0x29b].fill(0);
    put32(&mut b, 0x200 + 12, 0x2500);
    put32(&mut b, 0x214 + 12, 0x2520);
    b[0x1700..0x170d].copy_from_slice(b"KERNEL32.dll\0");
    b[0x1720..0x172b].copy_from_slice(b"USER32.dll\0");
    put32(&mut b, OPT + 112 + 12, 258 * 20);
    assert_eq!(
        names(&b, b.len() as u64).unwrap_err(),
        "malformed image: import descriptor count limit"
    );
}
