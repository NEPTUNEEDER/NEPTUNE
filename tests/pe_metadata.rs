use neptune_pe::pe_metadata::{ImportSymbol, inspect_synthetic_metadata};

const BASE: u64 = 0x1_4000_0000;
fn w16(b: &mut [u8], p: usize, n: u16) {
    b[p..p + 2].copy_from_slice(&n.to_le_bytes());
}
fn w32(b: &mut [u8], p: usize, n: u32) {
    b[p..p + 4].copy_from_slice(&n.to_le_bytes());
}
fn w64(b: &mut [u8], p: usize, n: u64) {
    b[p..p + 8].copy_from_slice(&n.to_le_bytes());
}
fn ascii(b: &mut [u8], p: usize, s: &[u8]) {
    b[p..p + s.len()].copy_from_slice(s);
}

// Original non-executable test bytes. Two sections, all directory payloads in raw .text.
fn fixture() -> Vec<u8> {
    let mut b = vec![0u8; 0x600];
    ascii(&mut b, 0, b"MZ");
    w32(&mut b, 0x3c, 0x80);
    ascii(&mut b, 0x80, b"PE\0\0");
    w16(&mut b, 0x84, 0x8664);
    w16(&mut b, 0x86, 2);
    w16(&mut b, 0x94, 0xf0);
    let opt = 0x98;
    w16(&mut b, opt, 0x20b);
    w32(&mut b, opt + 16, 0x1000);
    w64(&mut b, opt + 24, BASE);
    w32(&mut b, opt + 32, 0x1000);
    w32(&mut b, opt + 36, 0x200);
    w32(&mut b, opt + 56, 0x3000);
    w32(&mut b, opt + 60, 0x200);
    w32(&mut b, opt + 108, 16);
    let sec = 0x188;
    ascii(&mut b, sec, b".text");
    w32(&mut b, sec + 8, 0x300);
    w32(&mut b, sec + 12, 0x1000);
    w32(&mut b, sec + 16, 0x200);
    w32(&mut b, sec + 20, 0x200);
    let rel = sec + 40;
    ascii(&mut b, rel, b".reloc");
    w32(&mut b, rel + 8, 0x200);
    w32(&mut b, rel + 12, 0x2000);
    w32(&mut b, rel + 16, 0x200);
    w32(&mut b, rel + 20, 0x400);
    w64(&mut b, 0x240, BASE + 0x1234);
    w32(&mut b, 0x400, 0x1000);
    w32(&mut b, 0x404, 12);
    w16(&mut b, 0x408, 0xa040);
    b
}
fn set_directory(b: &mut [u8], id: usize, rva: u32, size: u32) {
    w32(b, 0x98 + 112 + id * 8, rva);
    w32(b, 0x98 + 112 + id * 8 + 4, size);
}
fn import_fixture() -> Vec<u8> {
    let mut b = fixture();
    set_directory(&mut b, 1, 0x1000, 40);
    w32(&mut b, 0x200, 0x1060); // OriginalFirstThunk
    w32(&mut b, 0x20c, 0x1030); // Name RVA
    w32(&mut b, 0x210, 0x1080); // FirstThunk
    ascii(&mut b, 0x230, b"TEST.dll\0");
    w64(&mut b, 0x260, 0x10a0); // hint-name
    w64(&mut b, 0x268, 0x8000_0000_0000_0003); // ordinal
    w64(&mut b, 0x280, 0x10a0);
    w64(&mut b, 0x288, 0x8000_0000_0000_0003);
    w16(&mut b, 0x2a0, 7); // hint
    ascii(&mut b, 0x2a2, b"Alpha\0");
    b
}
fn tls_fixture() -> Vec<u8> {
    let mut b = fixture();
    set_directory(&mut b, 9, 0x1100, 40);
    w64(&mut b, 0x300, BASE + 0x1140); // template start VA
    w64(&mut b, 0x308, BASE + 0x1144); // template end VA
    w64(&mut b, 0x310, BASE + 0x1150); // index VA
    w64(&mut b, 0x318, BASE + 0x1160); // callback array VA
    w32(&mut b, 0x320, 8); // zero-fill after initialized bytes
    ascii(&mut b, 0x340, b"ABCD");
    w64(&mut b, 0x360, BASE + 0x1180); // callback address only, never call
    b
}

#[test]
fn absent_directories_are_empty() {
    let a = inspect_synthetic_metadata(&fixture(), BASE).unwrap();
    assert!(a.imports.is_empty());
    assert!(a.tls.is_none());
}
#[test]
fn parses_named_and_ordinal_imports_without_binding() {
    let a = inspect_synthetic_metadata(&import_fixture(), BASE).unwrap();
    assert_eq!(a.imports.len(), 1);
    assert_eq!(a.imports[0].dll, "TEST.dll");
    assert_eq!(a.imports[0].iat_rva, 0x1080);
    assert_eq!(
        a.imports[0].symbols,
        vec![
            ImportSymbol::Name {
                hint: 7,
                name: "Alpha".into()
            },
            ImportSymbol::Ordinal(3)
        ]
    );
}
#[test]
fn accepts_ilt_fallback_to_iat_in_unbound_fixture() {
    let mut b = import_fixture();
    w32(&mut b, 0x200, 0);
    assert_eq!(
        inspect_synthetic_metadata(&b, BASE).unwrap().imports[0]
            .symbols
            .len(),
        2
    );
}
#[test]
fn rejects_import_directory_without_sentinel() {
    let mut b = import_fixture();
    set_directory(&mut b, 1, 0x1000, 20);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_import_directory_partially_zero() {
    let mut b = import_fixture();
    set_directory(&mut b, 1, 0x1000, 0);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_dll_name_without_null_in_bounded_raw_data() {
    let mut b = import_fixture();
    b[0x230..0x2b0].fill(b'X');
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_hint_name_in_zero_filled_virtual_tail() {
    let mut b = import_fixture();
    w64(&mut b, 0x260, 0x1220);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_ordinal_with_nonzero_reserved_bits() {
    let mut b = import_fixture();
    w64(&mut b, 0x268, 0x8000_0000_0001_0003);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_unaligned_iat() {
    let mut b = import_fixture();
    w32(&mut b, 0x210, 0x1081);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_missing_dll_name_rva() {
    let mut b = import_fixture();
    w32(&mut b, 0x20c, 0);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_bss_only_iat() {
    let mut b = import_fixture();
    w32(&mut b, 0x210, 0x1240);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_nonterminated_ilt_and_bounds_reads() {
    let mut b = import_fixture();
    b[0x260..0x400].fill(0xff);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn reports_tls_template_index_and_callbacks_as_data_only() {
    let a = inspect_synthetic_metadata(&tls_fixture(), BASE).unwrap();
    let tls = a.tls.unwrap();
    assert_eq!(tls.template, b"ABCD");
    assert_eq!(tls.zero_fill, 8);
    assert_eq!(tls.index_rva, 0x1150);
    assert_eq!(tls.callbacks, vec![0x1180]);
}
#[test]
fn rejects_tls_end_before_start() {
    let mut b = tls_fixture();
    w64(&mut b, 0x308, BASE + 0x113f);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_tls_template_in_bss() {
    let mut b = tls_fixture();
    w64(&mut b, 0x300, BASE + 0x1220);
    w64(&mut b, 0x308, BASE + 0x1224);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_tls_unmapped_index() {
    let mut b = tls_fixture();
    w64(&mut b, 0x310, BASE + 0x3000);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_tls_callback_out_of_image() {
    let mut b = tls_fixture();
    w64(&mut b, 0x360, BASE + 0x4000);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_tls_callback_array_without_terminator() {
    let mut b = tls_fixture();
    for p in (0x360..0x400).step_by(8) {
        w64(&mut b, p, BASE + 0x1180);
    }
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_stale_tls_absolute_pointers_after_rebase() {
    assert!(inspect_synthetic_metadata(&tls_fixture(), BASE + 0x1000_0000).is_err());
}
#[test]
fn rejects_overbudget_tls_zero_fill() {
    let mut b = tls_fixture();
    w32(&mut b, 0x320, 0x10000);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn rejects_partial_tls_directory() {
    let mut b = tls_fixture();
    set_directory(&mut b, 9, 0x1100, 16);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
#[test]
fn limits_inspection_to_synthetic_memory_without_host_execution() {
    let mut b = import_fixture();
    b[0x380..0x382].copy_from_slice(&[0xcc, 0xc3]); // int3, ret as inert bytes
    assert!(inspect_synthetic_metadata(&b, BASE).is_ok());
}

#[test]
fn handles_imports_and_tls_together_without_exec() {
    let mut b = import_fixture();
    let t = tls_fixture();
    b[0x300..0x400].copy_from_slice(&t[0x300..0x400]);
    set_directory(&mut b, 9, 0x1100, 40);
    let before = b.clone();
    let a = inspect_synthetic_metadata(&b, BASE).unwrap();
    assert_eq!(a.imports[0].dll, "TEST.dll");
    assert_eq!(a.tls.unwrap().callbacks, vec![0x1180]);
    assert_eq!(b, before, "metadata read must not mutate input");
}

#[test]
fn relocated_tls_vas_match_independent_base_delta_oracle() {
    let mut b = tls_fixture();
    set_directory(&mut b, 5, 0x2000, 20);
    w32(&mut b, 0x404, 20);
    // Six independently enumerated DIR64 targets: data pointer, TLS VAs, callback VA.
    for (i, offset) in [0x40, 0x100, 0x108, 0x110, 0x118, 0x160].iter().enumerate() {
        w16(&mut b, 0x408 + i * 2, 0xa000 | offset);
    }
    let new_base = BASE + 0x1000_0000;
    let a = inspect_synthetic_metadata(&b, new_base).unwrap();
    let tls = a.tls.unwrap();
    assert_eq!(tls.template, b"ABCD");
    assert_eq!(tls.index_rva, 0x1150);
    assert_eq!(tls.callbacks, vec![0x1180]);
    let mapped = neptune_pe::image_map::map_synthetic(&b, new_base).unwrap();
    for (rva, original) in [
        (0x1100, 0x1140),
        (0x1108, 0x1144),
        (0x1110, 0x1150),
        (0x1118, 0x1160),
        (0x1160, 0x1180),
    ] {
        let actual = u64::from_le_bytes(mapped.bytes[rva..rva + 8].try_into().unwrap());
        assert_eq!(
            actual,
            new_base + original,
            "first VA divergence at {rva:#x}"
        );
    }
}

#[test]
fn rejects_truncated_synthetic_import_payloads_without_panicking() {
    let b = import_fixture();
    for cutoff in [0usize, 1, 2, 63, 64, 128, 0x1ff, 0x200, 0x280, 0x400, 0x5ff] {
        assert!(
            inspect_synthetic_metadata(&b[..cutoff], BASE).is_err(),
            "accepted cutoff {cutoff}"
        );
    }
}

#[test]
fn rejects_bound_import_timestamp_without_acting_as_host_loader() {
    let mut b = import_fixture();
    w32(&mut b, 0x204, 1);
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}

#[test]
fn rejects_non_ascii_import_names() {
    let mut b = import_fixture();
    b[0x230] = 0xff;
    assert!(inspect_synthetic_metadata(&b, BASE).is_err());
}
