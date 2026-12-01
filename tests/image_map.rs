use neptune_pe::image_map::{MAX_SYNTHETIC_IMAGE, MapError, SyntheticImage, map_synthetic};

const PREFERRED: u64 = 0x1_4000_0000;
const ACTUAL: u64 = 0x1_5000_0000;

fn put16(b: &mut [u8], at: usize, value: u16) {
    b[at..at + 2].copy_from_slice(&value.to_le_bytes());
}
fn put32(b: &mut [u8], at: usize, value: u32) {
    b[at..at + 4].copy_from_slice(&value.to_le_bytes());
}
fn put64(b: &mut [u8], at: usize, value: u64) {
    b[at..at + 8].copy_from_slice(&value.to_le_bytes());
}
fn get64(b: &[u8], at: usize) -> u64 {
    u64::from_le_bytes(b[at..at + 8].try_into().unwrap())
}

// Original in-repo PE32+ fixture layout, independently extended with
// .text + .reloc. Contains inert data, not CPU-executable title code.
fn synthetic() -> Vec<u8> {
    let mut b = vec![0u8; 0x600];
    b[..2].copy_from_slice(b"MZ");
    put32(&mut b, 0x3c, 0x80);
    b[0x80..0x84].copy_from_slice(b"PE\0\0");
    put16(&mut b, 0x84, 0x8664);
    put16(&mut b, 0x86, 2);
    put16(&mut b, 0x94, 0xf0);
    let opt = 0x98;
    put16(&mut b, opt, 0x20b);
    put32(&mut b, opt + 16, 0x1000);
    put64(&mut b, opt + 24, PREFERRED);
    put32(&mut b, opt + 32, 0x1000);
    put32(&mut b, opt + 36, 0x200);
    put32(&mut b, opt + 56, 0x3000);
    put32(&mut b, opt + 60, 0x200);
    put32(&mut b, opt + 108, 16); // NumberOfRvaAndSizes
    put32(&mut b, opt + 112 + 5 * 8, 0x2000);
    put32(&mut b, opt + 112 + 5 * 8 + 4, 12);
    let sec = 0x188;
    b[sec..sec + 5].copy_from_slice(b".text");
    put32(&mut b, sec + 8, 0x300);
    put32(&mut b, sec + 12, 0x1000);
    put32(&mut b, sec + 16, 0x200);
    put32(&mut b, sec + 20, 0x200);
    let reloc = sec + 40;
    b[reloc..reloc + 6].copy_from_slice(b".reloc");
    put32(&mut b, reloc + 8, 0x200);
    put32(&mut b, reloc + 12, 0x2000);
    put32(&mut b, reloc + 16, 0x200);
    put32(&mut b, reloc + 20, 0x400);
    put64(&mut b, 0x240, PREFERRED + 0x1234);
    put32(&mut b, 0x400, 0x1000); // Block Page RVA
    put32(&mut b, 0x404, 12); // IMAGE_BASE_RELOCATION + 2 entries
    put16(&mut b, 0x408, (10 << 12) | 0x40); // DIR64 RVA 0x1040
    put16(&mut b, 0x40a, 0); // ABSOLUTE padding
    b
}

fn mapped(b: &[u8], base: u64) -> SyntheticImage {
    map_synthetic(b, base).unwrap()
}

#[test]
fn exact_preferred_base_copies_raw_and_zero_fills_virtual_tail() {
    let source = synthetic();
    let copy = source.clone();
    let image = mapped(&source, PREFERRED);
    assert_eq!(source, copy);
    assert_eq!(image.bytes.len(), 0x3000);
    assert_eq!(image.entry_rva, 0x1000);
    assert_eq!(image.preferred_base, PREFERRED);
    assert_eq!(image.mapped_base, PREFERRED);
    assert_eq!(image.dir64_fixups, 0);
    assert_eq!(&image.bytes[0x1000..0x1200], &source[0x200..0x400]);
    assert!(image.bytes[0x1200..0x1300].iter().all(|&v| v == 0));
    assert_eq!(&image.bytes[0x2000..0x2200], &source[0x400..0x600]);
    assert_eq!(get64(&image.bytes, 0x1040), PREFERRED + 0x1234);
}

#[test]
fn dir64_rebase_matches_independent_u64_oracle() {
    let image = mapped(&synthetic(), ACTUAL);
    assert_eq!(image.dir64_fixups, 1);
    assert_eq!(get64(&image.bytes, 0x1040), ACTUAL + 0x1234);
    assert_eq!(
        get64(&image.bytes, 0x1040) - (PREFERRED + 0x1234),
        ACTUAL - PREFERRED
    );
    assert_eq!(&image.bytes[0x2000..0x200c], &synthetic()[0x400..0x40c]);
}

#[test]
fn reverse_rebase_preserves_twos_complement_modulo_64() {
    let image = mapped(&synthetic(), PREFERRED - 0x20000);
    assert_eq!(get64(&image.bytes, 0x1040), PREFERRED + 0x1234 - 0x20000);
}

#[test]
fn aligned_raw_and_virtual_sections_do_not_alias() {
    let image = mapped(&synthetic(), ACTUAL);
    assert_eq!(&image.bytes[..0x200], &synthetic()[..0x200]);
    assert!(image.bytes[0x300..0x1000].iter().all(|&v| v == 0));
    assert!(image.bytes[0x1300..0x2000].iter().all(|&v| v == 0));
    assert!(image.bytes[0x2200..].iter().all(|&v| v == 0));
}

#[test]
fn rejects_missing_relocations_if_base_changes() {
    let mut b = synthetic();
    put32(&mut b, 0x98 + 108, 5);
    assert!(matches!(
        map_synthetic(&b, ACTUAL),
        Err(MapError::Invalid("missing relocation directory"))
    ));
    assert!(map_synthetic(&b, PREFERRED).is_ok());
}

#[test]
fn rejects_rebase_when_coff_says_relocations_stripped() {
    let mut b = synthetic();
    put16(&mut b, 0x80 + 4 + 18, 0x0001);
    assert_eq!(
        map_synthetic(&b, ACTUAL),
        Err(MapError::Invalid("relocations stripped"))
    );
    assert!(map_synthetic(&b, PREFERRED).is_ok());
}

#[test]
fn rejects_unsupported_fixup_type_without_substitution() {
    let mut b = synthetic();
    put16(&mut b, 0x408, (3 << 12) | 0x40);
    assert!(matches!(
        map_synthetic(&b, ACTUAL),
        Err(MapError::Invalid("unsupported relocation type"))
    ));
}

#[test]
fn rejects_invalid_relocation_block_lengths() {
    for n in [0, 7, 9, 13, u32::MAX] {
        let mut b = synthetic();
        put32(&mut b, 0x404, n);
        assert!(map_synthetic(&b, ACTUAL).is_err(), "block size {n}");
    }
}

#[test]
fn rejects_misaligned_relocation_page() {
    let mut b = synthetic();
    put32(&mut b, 0x400, 0x1001);
    assert_eq!(
        map_synthetic(&b, ACTUAL),
        Err(MapError::Invalid("invalid relocation block"))
    );
}

#[test]
fn rejects_duplicate_dir64_entries() {
    let mut b = synthetic();
    put16(&mut b, 0x40a, (10 << 12) | 0x40);
    assert_eq!(
        map_synthetic(&b, ACTUAL),
        Err(MapError::Invalid("duplicate DIR64 relocation"))
    );
}

// A DIR64 entry writes 8 bytes. Different entry RVAs may still alias.
// Test both ordering directions; validating only duplicate starts is insufficient.
#[test]
fn rejects_partially_overlapping_dir64_targets_in_both_orders() {
    for (first, second) in [(0x40u16, 0x44u16), (0x44, 0x40), (0x40, 0x47), (0x47, 0x40)] {
        let mut b = synthetic();
        put16(&mut b, 0x408, (10 << 12) | first);
        put16(&mut b, 0x40a, (10 << 12) | second);
        let rejected = matches!(
            map_synthetic(&b, ACTUAL),
            Err(MapError::Invalid("overlapping DIR64 relocation"))
        );
        assert!(
            rejected,
            "two overlapping eight-byte fixups accepted: offsets 0x{first:03x}, 0x{second:03x}"
        );
    }
}

#[test]
fn accepts_adjacent_nonoverlapping_dir64_targets() {
    let mut b = synthetic();
    put64(&mut b, 0x248, PREFERRED + 0x5678);
    put16(&mut b, 0x40a, (10 << 12) | 0x48);
    let image = mapped(&b, ACTUAL);
    assert_eq!(image.dir64_fixups, 2);
    assert_eq!(get64(&image.bytes, 0x1040), ACTUAL + 0x1234);
    assert_eq!(get64(&image.bytes, 0x1048), ACTUAL + 0x5678);
}

#[test]
fn rejects_target_spanning_section_boundary() {
    let mut b = synthetic();
    put16(&mut b, 0x408, (10 << 12) | 0xfff);
    assert_eq!(
        map_synthetic(&b, ACTUAL),
        Err(MapError::Invalid("relocation target not in mapped section"))
    );
}

#[test]
fn rejects_overlapping_virtual_sections_before_copy() {
    let mut b = synthetic();
    put32(&mut b, 0x188 + 40 + 12, 0x1000);
    assert_eq!(
        map_synthetic(&b, PREFERRED),
        Err(MapError::Invalid("overlapping virtual sections"))
    );
}

#[test]
fn rejects_overlapping_raw_sections_before_copy() {
    let mut b = synthetic();
    put32(&mut b, 0x188 + 40 + 20, 0x200);
    assert_eq!(
        map_synthetic(&b, PREFERRED),
        Err(MapError::Invalid("overlapping raw sections"))
    );
}

#[test]
fn rejects_section_extent_exceeding_image_size() {
    let mut b = synthetic();
    put32(&mut b, 0x188 + 16, 0x2000);
    assert!(map_synthetic(&b, PREFERRED).is_err());
}

#[test]
fn rejects_unaligned_section_and_raw_start() {
    let mut b = synthetic();
    put32(&mut b, 0x188 + 12, 0x1001);
    assert_eq!(
        map_synthetic(&b, PREFERRED),
        Err(MapError::Invalid("invalid section layout"))
    );
    b = synthetic();
    put32(&mut b, 0x188 + 20, 0x201);
    assert_eq!(
        map_synthetic(&b, PREFERRED),
        Err(MapError::Invalid("unaligned raw section"))
    );
}

#[test]
fn rejects_directory_not_backed_by_file_bytes() {
    let mut b = synthetic();
    put32(&mut b, 0x98 + 112 + 5 * 8 + 4, 0x201);
    assert_eq!(
        map_synthetic(&b, ACTUAL),
        Err(MapError::Invalid("relocations not backed by raw section"))
    );
}

#[test]
fn rejects_relocation_target_inside_directory_itself() {
    let mut b = synthetic();
    put32(&mut b, 0x400, 0x2000);
    put16(&mut b, 0x408, 10 << 12);
    assert_eq!(
        map_synthetic(&b, ACTUAL),
        Err(MapError::Invalid("relocation target not in mapped section"))
    );
}

#[test]
fn rejects_oversized_image_without_allocating_it() {
    let mut b = synthetic();
    put32(&mut b, 0x98 + 56, MAX_SYNTHETIC_IMAGE as u32 + 1);
    assert_eq!(map_synthetic(&b, PREFERRED), Err(MapError::TooLarge));
}

#[test]
fn rejects_oversized_file_before_pe_parsing() {
    let huge = vec![0; MAX_SYNTHETIC_IMAGE + 1];
    assert_eq!(map_synthetic(&huge, PREFERRED), Err(MapError::TooLarge));
}

#[test]
fn rejects_missing_unsupported_alignment() {
    let mut b = synthetic();
    put32(&mut b, 0x98 + 36, 3);
    assert_eq!(
        map_synthetic(&b, PREFERRED),
        Err(MapError::Invalid("unsupported section/file alignment"))
    );
}

#[test]
fn no_cpu_code_executed_only_copied_from_synthetic_bytes() {
    let mut b = synthetic();
    // int3 and ret bytes are data. Nothing maps memory as executable or calls entry.
    b[0x200] = 0xcc;
    b[0x201] = 0xc3;
    let out = mapped(&b, PREFERRED);
    assert_eq!(&out.bytes[0x1000..0x1002], &[0xcc, 0xc3]);
}
