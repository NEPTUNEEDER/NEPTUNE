use neptune_pe::{PeError, inspect};

fn put16(bytes: &mut [u8], offset: usize, value: u16) {
    bytes[offset..offset + 2].copy_from_slice(&value.to_le_bytes());
}
fn put32(bytes: &mut [u8], offset: usize, value: u32) {
    bytes[offset..offset + 4].copy_from_slice(&value.to_le_bytes());
}
fn put64(bytes: &mut [u8], offset: usize, value: u64) {
    bytes[offset..offset + 8].copy_from_slice(&value.to_le_bytes());
}

fn synthetic() -> Vec<u8> {
    let mut b = vec![0u8; 0x400];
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
    let sec = 0x188;
    b[sec..sec + 5].copy_from_slice(b".text");
    put32(&mut b, sec + 8, 0x80);
    put32(&mut b, sec + 12, 0x1000);
    put32(&mut b, sec + 16, 0x200);
    put32(&mut b, sec + 20, 0x200);
    b
}

#[test]
fn accepts_one_bounded_amd64_pe32plus_image() {
    let info = inspect(&synthetic()).unwrap();
    assert_eq!(info.image_base, 0x140000000);
    assert_eq!(info.entry_rva, 0x1000);
    assert_eq!(info.section_count, 1);
    assert_eq!(info.image_size, 0x2000);
}

#[test]
fn rejects_truncation_at_every_boundary() {
    let b = synthetic();
    for cut in 0..0x200 {
        assert!(inspect(&b[..cut]).is_err(), "truncated header at {cut}");
    }
    for cut in 0x200..0x400 {
        assert!(
            inspect(&b[..cut]).is_err(),
            "truncated raw section at {cut}"
        );
    }
    assert!(inspect(&b).is_ok());
}

#[test]
fn rejects_bad_magic_and_machine() {
    let mut b = synthetic();
    b[0] = 0;
    assert_eq!(inspect(&b), Err(PeError::Malformed("DOS header")));
    b = synthetic();
    b[0x80] = 0;
    assert_eq!(
        inspect(&b),
        Err(PeError::Malformed("PE signature or COFF header"))
    );
    b = synthetic();
    put16(&mut b, 0x84, 0x14c);
    assert_eq!(inspect(&b), Err(PeError::UnsupportedMachine(0x14c)));
    b = synthetic();
    put16(&mut b, 0x98, 0x10b);
    assert_eq!(
        inspect(&b),
        Err(PeError::Malformed("PE32+ optional header"))
    );
}

#[test]
fn rejects_pointer_overflow_and_unbounded_sections() {
    let mut b = synthetic();
    put32(&mut b, 0x3c, u32::MAX);
    assert!(inspect(&b).is_err());
    b = synthetic();
    put16(&mut b, 0x86, u16::MAX);
    assert!(inspect(&b).is_err());
    b = synthetic();
    put16(&mut b, 0x94, 0);
    assert!(inspect(&b).is_err());
    b = synthetic();
    put32(&mut b, 0x188 + 20, u32::MAX);
    assert!(inspect(&b).is_err());
    b = synthetic();
    put32(&mut b, 0x188 + 12, u32::MAX);
    assert!(inspect(&b).is_err());
    b = synthetic();
    put32(&mut b, 0x98 + 60, 0x100);
    assert!(inspect(&b).is_err());
}

#[test]
fn rejects_bad_alignment_and_invalid_entry_point() {
    let mut b = synthetic();
    put32(&mut b, 0x98 + 32, 0);
    assert!(inspect(&b).is_err());
    b = synthetic();
    put32(&mut b, 0x98 + 16, 0x2000);
    assert!(inspect(&b).is_err());
}

#[test]
fn rawless_section_is_bounded_without_file_data() {
    let mut b = synthetic();
    put32(&mut b, 0x188 + 16, 0);
    b.truncate(0x200);
    assert!(inspect(&b).is_ok());
}
