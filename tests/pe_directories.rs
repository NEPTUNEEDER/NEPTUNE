use neptune_pe::pe_directories::{DirectoryError, ImportSymbol, inspect_synthetic_directories};

const PREFERRED: u64 = 0x1_4000_0000;
const REBASED: u64 = 0x1_5000_0000;
const OPT: usize = 0x98;
const SEC: usize = 0x188;

fn put16(b: &mut [u8], at: usize, v: u16) {
    b[at..at + 2].copy_from_slice(&v.to_le_bytes());
}
fn put32(b: &mut [u8], at: usize, v: u32) {
    b[at..at + 4].copy_from_slice(&v.to_le_bytes());
}
fn put64(b: &mut [u8], at: usize, v: u64) {
    b[at..at + 8].copy_from_slice(&v.to_le_bytes());
}
fn putstr(b: &mut [u8], at: usize, v: &[u8]) {
    b[at..at + v.len()].copy_from_slice(v);
}

fn synthetic() -> Vec<u8> {
    let mut b = vec![0u8; 0x600];
    putstr(&mut b, 0, b"MZ");
    put32(&mut b, 0x3c, 0x80);
    putstr(&mut b, 0x80, b"PE\0\0");
    put16(&mut b, 0x84, 0x8664);
    put16(&mut b, 0x86, 2);
    put16(&mut b, 0x94, 0xf0);
    put16(&mut b, OPT, 0x20b);
    put32(&mut b, OPT + 16, 0x1000);
    put64(&mut b, OPT + 24, PREFERRED);
    put32(&mut b, OPT + 32, 0x1000);
    put32(&mut b, OPT + 36, 0x200);
    put32(&mut b, OPT + 56, 0x3000);
    put32(&mut b, OPT + 60, 0x200);
    put32(&mut b, OPT + 108, 16);
    // Base relocation directory with one relocated data pointer at RVA 0x1040.
    put32(&mut b, OPT + 112 + 5 * 8, 0x2000);
    put32(&mut b, OPT + 112 + 5 * 8 + 4, 12);
    putstr(&mut b, SEC, b".text");
    put32(&mut b, SEC + 8, 0x300);
    put32(&mut b, SEC + 12, 0x1000);
    put32(&mut b, SEC + 16, 0x200);
    put32(&mut b, SEC + 20, 0x200);
    putstr(&mut b, SEC + 40, b".reloc");
    put32(&mut b, SEC + 40 + 8, 0x200);
    put32(&mut b, SEC + 40 + 12, 0x2000);
    put32(&mut b, SEC + 40 + 16, 0x200);
    put32(&mut b, SEC + 40 + 20, 0x400);
    put64(&mut b, 0x240, PREFERRED + 0x1234);
    put32(&mut b, 0x400, 0x1000);
    put32(&mut b, 0x404, 12);
    put16(&mut b, 0x408, 0xa040);
    b
}
fn with_imports(mut b: Vec<u8>) -> Vec<u8> {
    // Two 20-byte IMAGE_IMPORT_DESCRIPTOR entries; second is all zeros.
    put32(&mut b, OPT + 112 + 8, 0x1080);
    put32(&mut b, OPT + 112 + 12, 40);
    put32(&mut b, 0x280, 0x10c0); // OriginalFirstThunk
    put32(&mut b, 0x28c, 0x1100); // DLL name RVA
    put32(&mut b, 0x290, 0x10e0); // FirstThunk (IAT)
    for at in [0x2c0, 0x2e0] {
        put64(&mut b, at, 0x1120); // lookup by hint/name
        put64(&mut b, at + 8, 1u64 << 63 | 7); // lookup by ordinal 7
        put64(&mut b, at + 16, 0); // terminator
    }
    putstr(&mut b, 0x300, b"KERNEL32.dll\0");
    put16(&mut b, 0x320, 0x13); // hint
    putstr(&mut b, 0x322, b"ExitProcess\0");
    b
}
fn with_tls(mut b: Vec<u8>, with_relocs: bool) -> Vec<u8> {
    // IMAGE_TLS_DIRECTORY64 = four VAs and two DWORDs, 40 bytes.
    put32(&mut b, OPT + 112 + 9 * 8, 0x2050);
    put32(&mut b, OPT + 112 + 9 * 8 + 4, 40);
    put64(&mut b, 0x450, PREFERRED + 0x1150); // start template
    put64(&mut b, 0x458, PREFERRED + 0x1154); // end-exclusive
    put64(&mut b, 0x460, PREFERRED + 0x1170); // AddressOfIndex
    put64(&mut b, 0x468, PREFERRED + 0x20a0); // callbacks array
    put32(&mut b, 0x470, 16); // TLS zero fill, without allocation
    putstr(&mut b, 0x350, &[0x41, 0x42, 0x43, 0x44]);
    put64(&mut b, 0x4a0, PREFERRED + 0x1000); // callback VA; never executed
    put64(&mut b, 0x4a8, 0); // terminator
    if with_relocs {
        // DIR64 relocation entries for all 4 TLS VA fields plus callback VA.
        put32(&mut b, OPT + 112 + 5 * 8 + 4, 32);
        put32(&mut b, 0x40c, 0x2000);
        put32(&mut b, 0x410, 20);
        for (i, offset) in [0x50u16, 0x58, 0x60, 0x68, 0xa0].iter().enumerate() {
            put16(&mut b, 0x414 + i * 2, 0xa000 | offset);
        }
        put16(&mut b, 0x41e, 0);
    }
    b
}
fn invalid(b: &[u8], base: u64, cause: &'static str) {
    assert_eq!(
        inspect_synthetic_directories(b, base),
        Err(DirectoryError::Invalid(cause)),
        "{cause}"
    );
}
#[test]
fn absent_directories_are_valid_empty_metadata() {
    let s = inspect_synthetic_directories(&synthetic(), PREFERRED).unwrap();
    assert!(s.imports.is_empty());
    assert_eq!(s.tls, None);
}
#[test]
fn import_names_ordinals_and_terminator_are_observed_without_binding() {
    let b = with_imports(synthetic());
    let pristine = b.clone();
    let got = inspect_synthetic_directories(&b, PREFERRED).unwrap();
    assert_eq!(b, pristine); // never mutate file bytes
    assert_eq!(got.imports.len(), 1);
    assert_eq!(got.imports[0].dll, "KERNEL32.dll");
    assert_eq!(
        got.imports[0].symbols,
        vec![
            ImportSymbol::Name {
                hint: 0x13,
                name: "ExitProcess".into()
            },
            ImportSymbol::Ordinal(7)
        ]
    );
    assert!(got.tls.is_none());
}
#[test]
fn iat_as_lookup_fallback_uses_same_bounded_thunks() {
    let mut b = with_imports(synthetic());
    put32(&mut b, 0x280, 0);
    let result = inspect_synthetic_directories(&b, PREFERRED).unwrap();
    assert_eq!(result.imports[0].symbols.len(), 2);
}
#[test]
fn import_directory_in_bss_is_rejected() {
    let mut b = with_imports(synthetic());
    put32(&mut b, OPT + 112 + 8, 0x1200);
    invalid(&b, PREFERRED, "metadata not backed by file bytes");
}
#[test]
fn import_directory_requires_terminated_exact_table() {
    let mut b = with_imports(synthetic());
    put32(&mut b, OPT + 112 + 12, 20); // no NULL descriptor
    invalid(&b, PREFERRED, "unterminated import descriptor table");
    b = with_imports(synthetic());
    put32(&mut b, OPT + 112 + 12, 21);
    invalid(&b, PREFERRED, "import descriptor table length");
    b = with_imports(synthetic());
    put32(&mut b, 0x2a8, 1); // nonzero trailing extra descriptor, widen table
    put32(&mut b, OPT + 112 + 12, 60);
    invalid(&b, PREFERRED, "data after import directory terminator");
}
#[test]
fn partial_directory_fields_fail_closed() {
    let mut b = with_imports(synthetic());
    put32(&mut b, OPT + 112 + 8, 0);
    invalid(&b, PREFERRED, "partial directory pointer");
    b = with_tls(synthetic(), false);
    put32(&mut b, OPT + 112 + 9 * 8 + 4, 0);
    invalid(&b, PREFERRED, "partial directory pointer");
}
#[test]
fn import_dll_paths_and_bad_strings_are_rejected() {
    let mut b = with_imports(synthetic());
    putstr(&mut b, 0x300, b"../GAMES.dll\0");
    invalid(&b, PREFERRED, "invalid DLL module name");
    b = with_imports(synthetic());
    putstr(&mut b, 0x300, b"foo\x01.dll\0");
    invalid(&b, PREFERRED, "unsupported nonprintable metadata name");
    b = with_imports(synthetic());
    put32(&mut b, 0x28c, 0x1200);
    invalid(&b, PREFERRED, "metadata not backed by file bytes");
}
#[test]
fn import_symbol_hint_name_and_ordinal_bits_are_bounded() {
    let mut b = with_imports(synthetic());
    put64(&mut b, 0x2c0, (1u64 << 63) | (1 << 25) | 5);
    put64(&mut b, 0x2e0, (1u64 << 63) | (1 << 25) | 5);
    invalid(&b, PREFERRED, "invalid ordinal thunk bits");
    b = with_imports(synthetic());
    put64(&mut b, 0x2c0, 0x1_0000_1120);
    put64(&mut b, 0x2e0, 0x1_0000_1120);
    invalid(&b, PREFERRED, "import name RVA width");
    b = with_imports(synthetic());
    put64(&mut b, 0x2c0, 0x1200);
    put64(&mut b, 0x2e0, 0x1200);
    invalid(&b, PREFERRED, "metadata not backed by file bytes");
}
#[test]
fn iat_mismatch_and_unterminated_thunks_are_rejected() {
    let mut b = with_imports(synthetic());
    put64(&mut b, 0x2e0, 0x1100);
    invalid(&b, PREFERRED, "bound or inconsistent import thunk");
    b = with_imports(synthetic());
    put64(&mut b, 0x2d0, 7);
    put64(&mut b, 0x2f0, 7);
    // Third entry was the null terminator; the next IAT and ILT elements remain zero.
    // Force table near the raw section boundary to exercise lack of terminator.
    put32(&mut b, 0x280, 0x11f8);
    put32(&mut b, 0x290, 0x11f8);
    put64(&mut b, 0x3f8, 1u64 << 63 | 3);
    invalid(&b, PREFERRED, "metadata not backed by file bytes");
}
#[test]
fn tls_template_index_callback_metadata_without_thread_execution() {
    let b = with_tls(synthetic(), false);
    let original = b.clone();
    let got = inspect_synthetic_directories(&b, PREFERRED).unwrap();
    assert_eq!(b, original);
    let tls = got.tls.unwrap();
    assert_eq!(tls.template_rva, 0x1150);
    assert_eq!(tls.template_bytes, 4);
    assert_eq!(tls.zero_fill, 16);
    assert_eq!(tls.index_rva, 0x1170);
    assert_eq!(tls.callback_rvas, vec![0x1000]);
}
#[test]
fn tls_rebase_requires_relocation_of_all_va_fields_and_callback() {
    let b = with_tls(with_imports(synthetic()), true);
    let report = inspect_synthetic_directories(&b, REBASED).unwrap();
    assert_eq!(report.imports.len(), 1);
    assert_eq!(report.tls.unwrap().callback_rvas, vec![0x1000]);
    let no_reloc = with_tls(synthetic(), false);
    invalid(&no_reloc, REBASED, "VA below mapped base");
}
#[test]
fn tls_directory_in_zero_fill_and_bad_size_are_rejected() {
    let mut b = with_tls(synthetic(), false);
    put32(&mut b, OPT + 112 + 9 * 8, 0x1200);
    invalid(&b, PREFERRED, "metadata not backed by file bytes");
    b = with_tls(synthetic(), false);
    put32(&mut b, OPT + 112 + 9 * 8 + 4, 24);
    invalid(&b, PREFERRED, "unsupported TLS directory width");
}
#[test]
fn tls_template_reversed_partial_and_outside_image_rejected() {
    let mut b = with_tls(synthetic(), false);
    put64(&mut b, 0x458, PREFERRED + 0x1140);
    invalid(&b, PREFERRED, "TLS template VA reversed");
    b = with_tls(synthetic(), false);
    put64(&mut b, 0x458, 0);
    invalid(&b, PREFERRED, "partial TLS template VA");
    b = with_tls(synthetic(), false);
    put64(&mut b, 0x450, PREFERRED + 0x1200);
    put64(&mut b, 0x458, PREFERRED + 0x1204);
    invalid(&b, PREFERRED, "metadata not backed by file bytes");
}
#[test]
fn tls_index_and_callback_pointer_bounds_rejected() {
    let mut b = with_tls(synthetic(), false);
    put64(&mut b, 0x460, 0);
    invalid(&b, PREFERRED, "missing TLS index slot");
    b = with_tls(synthetic(), false);
    put64(&mut b, 0x460, PREFERRED + 0x1171);
    invalid(&b, PREFERRED, "misaligned TLS index slot");
    b = with_tls(synthetic(), false);
    put64(&mut b, 0x468, PREFERRED + 0x20a1);
    invalid(&b, PREFERRED, "misaligned TLS callback array");
    b = with_tls(synthetic(), false);
    put64(&mut b, 0x4a0, PREFERRED + 0x4000);
    invalid(&b, PREFERRED, "range out of image");
}
#[test]
fn tls_unterminated_callback_array_fails_at_raw_section_end() {
    let mut b = with_tls(synthetic(), false);
    put64(&mut b, 0x468, PREFERRED + 0x21f8);
    put64(&mut b, 0x5f8, PREFERRED + 0x1000);
    invalid(&b, PREFERRED, "metadata not backed by file bytes");
}
#[test]
fn tls_zero_fill_cap_and_reserved_characteristics_rejected() {
    let mut b = with_tls(synthetic(), false);
    put32(&mut b, 0x470, u32::MAX);
    invalid(&b, PREFERRED, "TLS template exceeds image cap");
    b = with_tls(synthetic(), false);
    put32(&mut b, 0x474, 1);
    invalid(&b, PREFERRED, "unsupported TLS characteristics");
}
#[test]
fn directory_count_without_optional_header_space_fails_closed() {
    let mut b = with_imports(synthetic());
    // Keep the PE section table valid when narrowing the optional header.
    // Otherwise the lower-level mapper rightfully rejects section layout first.
    b.copy_within(SEC..SEC + 80, OPT + 112);
    put16(&mut b, 0x94, 112);
    invalid(&b, PREFERRED, "directory count exceeds optional header");
}
#[test]
fn repeated_thunk_metadata_cannot_multiply_memory_without_global_budget() {
    // Three DLL descriptors alias one valid 4096-entry thunk table and one
    // one-character hint/name record. Input stays far below the 16 MiB cap.
    // A per-module-only cap would accept 12288 allocations from few bytes.
    let mut b = synthetic();
    b.resize(0x24000, 0);
    put16(&mut b, 0x86, 1); // one enlarged, data-only section
    put32(&mut b, OPT + 56, 0x25000);
    put32(&mut b, SEC + 8, 0x23000);
    put32(&mut b, SEC + 16, 0x23000);
    put32(&mut b, OPT + 112 + 8, 0x1200);
    put32(&mut b, OPT + 112 + 12, 80);
    putstr(&mut b, 0x300, b"stub.dll\0");
    put16(&mut b, 0x14000, 0);
    putstr(&mut b, 0x14002, b"A\0");
    for index in 0..3 {
        let off = 0x400 + index * 20;
        put32(&mut b, off, 0x1e00);
        // The descriptors reuse former .reloc bytes. Force an unbound
        // fixture so the aggregate import budget remains under test.
        put32(&mut b, off + 4, 0);
        put32(&mut b, off + 8, 0);
        put32(&mut b, off + 12, 0x1100);
        put32(&mut b, off + 16, 0xae00);
    }
    for index in 0..4096 {
        put64(&mut b, 0x1000 + index * 8, 0x14e00);
        put64(&mut b, 0xa000 + index * 8, 0x14e00);
    }
    invalid(&b, PREFERRED, "too many total imports");
}

#[test]
fn importing_and_tls_do_not_change_binary_or_trigger_callbacks() {
    let b = with_tls(with_imports(synthetic()), false);
    let copy = b.clone();
    for _ in 0..8 {
        let report = inspect_synthetic_directories(&b, PREFERRED).unwrap();
        assert_eq!(report.imports.len(), 1);
        assert_eq!(report.tls.as_ref().unwrap().callback_rvas, vec![0x1000]);
    }
    assert_eq!(b, copy);
}

#[test]
fn rejects_nonzero_bound_import_descriptor_fields() {
    let mut b = with_imports(synthetic());
    // IMAGE_IMPORT_DESCRIPTOR.TimeDateStamp. Existing ILT/IAT contents
    // still match, but the descriptor advertises bound import metadata.
    put32(&mut b, 0x284, 1);
    invalid(&b, PREFERRED, "bound import descriptor unsupported");

    b = with_imports(synthetic());
    // IMAGE_IMPORT_DESCRIPTOR.ForwarderChain is not zero.
    put32(&mut b, 0x288, 2);
    invalid(&b, PREFERRED, "bound import descriptor unsupported");
}

#[test]
fn rejects_zero_length_tls_template_pointer_outside_image() {
    let mut b = with_tls(synthetic(), false);
    // A zero-length template still has a non-null, invalid absolute VA.
    // The verifier must not let the zero length bypass address checks.
    put64(&mut b, 0x450, PREFERRED + 0x4000);
    put64(&mut b, 0x458, PREFERRED + 0x4000);
    invalid(
        &b,
        PREFERRED,
        "TLS zero-length template pointer outside image",
    );
}

#[test]
fn tls_callback_target_in_zero_filled_virtual_tail_fails_closed() {
    let mut b = with_tls(synthetic(), false);
    // .text raw section RVA [0x1000,0x1200), virtual extent
    // [0x1000,0x1300). RVA 0x1200 has no file-backed instruction.
    put64(&mut b, 0x4a0, PREFERRED + 0x1200);
    invalid(&b, PREFERRED, "metadata not backed by file bytes");
}

#[test]
fn tls_callback_target_at_last_raw_byte_is_still_bounded() {
    let mut b = with_tls(synthetic(), false);
    // A one-byte RET at the final file-backed byte is inert test data.
    b[0x3ff] = 0xc3;
    put64(&mut b, 0x4a0, PREFERRED + 0x11ff);
    let pristine = b.clone();
    let report = inspect_synthetic_directories(&b, PREFERRED).unwrap();
    assert_eq!(report.tls.unwrap().callback_rvas, vec![0x11ff]);
    assert_eq!(
        b, pristine,
        "metadata inspection must not execute or mutate"
    );
}
