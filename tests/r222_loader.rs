//! R222: native MSVC DLL as independent, actual Windows loader reference.
//! Explicitly ignored unless the R222 script built the fixture and set its path.
#![cfg(target_os = "windows")]

use neptune_pe::pe_directories::{ImportSymbol, inspect_synthetic_directories};
use std::fs;

fn le32(bytes: &[u8], at: usize) -> u32 {
    u32::from_le_bytes(bytes[at..at + 4].try_into().expect("bounded PE fixture"))
}
fn le64(bytes: &[u8], at: usize) -> u64 {
    u64::from_le_bytes(bytes[at..at + 8].try_into().expect("bounded PE fixture"))
}

#[test]
#[ignore = "requires MSVC synthetic DLL + actual LoadLibraryExW oracle"]
fn native_msvc_dll_metadata_matches_win32_loader() {
    let path = std::env::var_os("R222_NATIVE_DLL_PATH")
        .expect("R222_NATIVE_DLL_PATH is mandatory; no silent skip");
    let path = std::path::PathBuf::from(path);
    assert_eq!(path.extension().and_then(|s| s.to_str()), Some("dll"));
    let bytes = fs::read(&path).expect("independently compiled DLL bytes");
    assert!(bytes.starts_with(b"MZ"));
    let pe = le32(&bytes, 0x3c) as usize;
    assert_eq!(&bytes[pe..pe + 4], b"PE\0\0");
    let opt = pe + 24;
    assert_eq!(
        u16::from_le_bytes(bytes[opt..opt + 2].try_into().unwrap()),
        0x20b
    );
    let preferred_base = le64(&bytes, opt + 24);
    // The R221 path must parse the exact file the real Windows loader ran.
    let report = inspect_synthetic_directories(&bytes, preferred_base)
        .expect("R222_FIRST_DIFFERENCE: R221 rejected actual MSVC PE32+ import/TLS");
    assert!(!report.imports.is_empty(), "no native DLL imports");
    assert!(
        report
            .imports
            .iter()
            .flat_map(|dll| &dll.symbols)
            .any(|symbol| {
                matches!(symbol, ImportSymbol::Name { name, .. } if name == "GetCurrentProcessId")
            }),
        "R222_FIRST_DIFFERENCE: missing native import GetCurrentProcessId"
    );
    let tls = report
        .tls
        .expect("R222_FIRST_DIFFERENCE: MSVC static TLS metadata missing");
    assert!(tls.template_bytes >= 4, "static TLS int missing");
    assert!(!tls.callback_rvas.is_empty(), "TLS callback array missing");
    println!(
        "R222_RUST_RAW_DLL_META_PASS imports={} callbacks={} template_bytes={} index_rva=0x{:x}",
        report
            .imports
            .iter()
            .map(|module| module.symbols.len())
            .sum::<usize>(),
        tls.callback_rvas.len(),
        tls.template_bytes,
        tls.index_rva
    );
}

#[test]
#[ignore = "requires independently compiled native MSVC DLL fixture"]
fn native_msvc_dll_malformed_directories_fail_closed() {
    use neptune_pe::pe_directories::DirectoryError;

    let path = std::env::var_os("R222_NATIVE_DLL_PATH").expect("R222 fixture path required");
    let original = fs::read(path).expect("bounded MSVC fixture bytes");
    let nt = le32(&original, 0x3c) as usize;
    let opt = nt + 24;
    let base = le64(&original, opt + 24);
    let mut invalid_import = original.clone();
    let import_dir = opt + 112 + 8;
    assert_ne!(le32(&original, import_dir), 0);
    assert_ne!(le32(&original, import_dir + 4), 0);
    invalid_import[import_dir..import_dir + 4].fill(0);
    assert_eq!(
        inspect_synthetic_directories(&invalid_import, base),
        Err(DirectoryError::Invalid("partial directory pointer")),
        "R222 actual MSVC DLL mutant must fail at import directory boundary"
    );

    let mut invalid_tls = original.clone();
    let tls_size = opt + 112 + 9 * 8 + 4;
    assert_eq!(le32(&original, tls_size), 40);
    invalid_tls[tls_size..tls_size + 4].copy_from_slice(&39u32.to_le_bytes());
    assert_eq!(
        inspect_synthetic_directories(&invalid_tls, base),
        Err(DirectoryError::Invalid("unsupported TLS directory width")),
        "R222 actual MSVC DLL mutant must fail at TLS directory width boundary"
    );
    assert_eq!(
        original,
        fs::read(std::env::var_os("R222_NATIVE_DLL_PATH").unwrap()).unwrap()
    );
    println!("R222_MUTATED_REAL_DLL_METADATA_REJECTED");
}
