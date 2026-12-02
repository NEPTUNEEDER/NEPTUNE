//! R246 original synthetic PE32+ thunk evidence. Never executes input.
use neptune_pe::import_scan::{ImportSymbolCounts, scan_import_symbols};
use std::io::Cursor;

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
fn fixture() -> Vec<u8> {
    let mut b = vec![0u8; 0x600];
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
    put32(&mut b, OPT + 120, 0x1000);
    put32(&mut b, OPT + 124, 60);
    b[SEC..SEC + 6].copy_from_slice(b".idata");
    put32(&mut b, SEC + 8, 0x400);
    put32(&mut b, SEC + 12, 0x1000);
    put32(&mut b, SEC + 16, 0x400);
    put32(&mut b, SEC + 20, 0x200);
    // Two import descriptors and one zero terminator.
    put32(&mut b, 0x200, 0x10c0);
    put32(&mut b, 0x20c, 0x1080);
    put32(&mut b, 0x210, 0x10a0);
    put32(&mut b, 0x214, 0x10e0);
    put32(&mut b, 0x220, 0x1090);
    put32(&mut b, 0x224, 0x10b0);
    b[0x280..0x28d].copy_from_slice(b"KERNEL32.dll\0");
    b[0x290..0x29b].copy_from_slice(b"USER32.dll\0");
    // Unbound and identical original lookup/IAT. One name, one ordinal.
    put64(&mut b, 0x2a0, 0x1100);
    put64(&mut b, 0x2c0, 0x1100);
    put64(&mut b, 0x2b0, (1u64 << 63) | 7);
    put64(&mut b, 0x2e0, (1u64 << 63) | 7);
    put16(&mut b, 0x300, 0x13);
    b[0x302..0x30e].copy_from_slice(b"ExitProcess\0");
    b
}
fn scan(b: &[u8]) -> Result<ImportSymbolCounts, String> {
    scan_import_symbols(&mut Cursor::new(b), b.len() as u64).map_err(|e| e.to_string())
}
#[test]
fn synthetic_named_and_ordinal_counts_are_bounded_and_read_only() {
    let b = fixture();
    assert_eq!(
        scan(&b).unwrap(),
        ImportSymbolCounts {
            modules: 2,
            named: 1,
            ordinal: 1
        }
    );
    assert_eq!(b, fixture());
}
#[test]
fn accepts_first_thunk_fallback_when_lookup_is_zero() {
    let mut b = fixture();
    put32(&mut b, 0x200, 0);
    assert_eq!(scan(&b).unwrap().named, 1);
}
#[test]
fn rejects_aliased_iat_ranges_between_import_descriptors() {
    // Two different DLL descriptors must not claim the same writable IAT.
    // The lookup values are made identical so ordinary thunk consistency
    // checks cannot catch the alias.
    let mut identical = fixture();
    put32(&mut identical, 0x214, 0x10c0);
    put32(&mut identical, 0x224, 0x10a0);
    assert!(
        scan(&identical)
            .unwrap_err()
            .contains("overlapping import address tables")
    );

    // Even reusing only the first module's zero terminator is an overlap.
    let mut terminator_alias = fixture();
    put32(&mut terminator_alias, 0x214, 0x10c8);
    put32(&mut terminator_alias, 0x224, 0x10a8);
    assert!(
        scan(&terminator_alias)
            .unwrap_err()
            .contains("overlapping import address tables")
    );

    // Adjacent, disjoint IAT ranges are valid; no blanket proximity rejection.
    let baseline = scan(&fixture()).unwrap();
    assert_eq!((baseline.named, baseline.ordinal), (1, 1));
}

#[test]
fn rejects_bound_or_inconsistent_iat_before_a_success_witness() {
    let mut b = fixture();
    put64(&mut b, 0x2a0, 0x1120);
    assert!(
        scan(&b)
            .unwrap_err()
            .contains("bound or inconsistent import thunk")
    );
    let mut b = fixture();
    put32(&mut b, 0x210, 0);
    assert!(scan(&b).unwrap_err().contains("missing or misaligned"));
    let mut b = fixture();
    put32(&mut b, 0x204, 1);
    assert!(scan(&b).unwrap_err().contains("bound import descriptor"));
}
#[test]
fn rejects_invalid_ordinal_reserved_bits() {
    let mut b = fixture();
    put64(&mut b, 0x2b0, (1u64 << 63) | (1u64 << 32) | 7);
    put64(&mut b, 0x2e0, (1u64 << 63) | (1u64 << 32) | 7);
    assert!(scan(&b).unwrap_err().contains("invalid ordinal"));
}
#[test]
fn rejects_out_of_range_and_unterminated_symbol_strings() {
    let mut b = fixture();
    put64(&mut b, 0x2a0, 0x1400);
    put64(&mut b, 0x2c0, 0x1400);
    assert!(scan(&b).is_err());
    let mut b = fixture();
    b[0x302] = 0;
    assert!(scan(&b).unwrap_err().contains("empty import symbol name"));
    let mut b = fixture();
    b[0x302] = 0xff;
    assert!(scan(&b).unwrap_err().contains("invalid import symbol name"));
}
#[test]
fn rejects_nonterminating_thunk_at_raw_edge() {
    let mut b = fixture();
    // Lookup and IAT deliberately point at the last eight raw-backed bytes.
    put32(&mut b, 0x200, 0x13f8);
    put32(&mut b, 0x210, 0x13f8);
    put64(&mut b, 0x5f8, (1u64 << 63) | 7);
    assert!(scan(&b).is_err());
}
#[test]
fn absent_import_directory_reports_zero_without_executing() {
    let mut b = fixture();
    put32(&mut b, OPT + 120, 0);
    put32(&mut b, OPT + 124, 0);
    assert_eq!(
        scan(&b).unwrap(),
        ImportSymbolCounts {
            modules: 0,
            named: 0,
            ordinal: 0
        }
    );
}

#[test]
fn native_cli_reports_aggregate_only_and_rejects_corrupt_iat() {
    use std::{
        fs,
        process::Command,
        time::{SystemTime, UNIX_EPOCH},
    };
    let n = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!("neptune-r246-{}-{n}.exe", std::process::id()));
    struct Cleanup(std::path::PathBuf);
    impl Drop for Cleanup {
        fn drop(&mut self) {
            let _ = std::fs::remove_file(&self.0);
        }
    }
    let _cleanup = Cleanup(path.clone());
    let original = fixture();
    fs::write(&path, &original).unwrap();
    let cli = env!("CARGO_BIN_EXE_neptune-pe");
    let result = Command::new(cli)
        .arg("symbols")
        .arg(&path)
        .output()
        .unwrap();
    assert_eq!(
        result.status.code(),
        Some(0),
        "stderr={}",
        String::from_utf8_lossy(&result.stderr)
    );
    let stdout = String::from_utf8_lossy(&result.stdout);
    for witness in [
        "symbols_modules 2",
        "symbols_named 1",
        "symbols_ordinal 1",
        "symbols_total 2",
        "symbols_executed 0",
    ] {
        assert!(
            stdout.lines().any(|line| line == witness),
            "missing {witness}: {stdout}"
        );
    }
    assert!(!stdout.contains("KERNEL32") && !stdout.contains("ExitProcess"));
    assert_eq!(fs::read(&path).unwrap(), original);
    let mut bad = original;
    put64(&mut bad, 0x2a0, 0x1120);
    fs::write(&path, &bad).unwrap();
    let refused = Command::new(cli)
        .arg("symbols")
        .arg(&path)
        .output()
        .unwrap();
    assert_eq!(refused.status.code(), Some(2));
    assert!(!String::from_utf8_lossy(&refused.stdout).contains("symbols_total"));
    assert!(
        String::from_utf8_lossy(&refused.stderr).contains("bound or inconsistent import thunk")
    );

    // A second DLL claiming the first IAT must fail at the CLI boundary too.
    // No partially validated symbol count may reach stdout.
    let mut alias = fixture();
    put32(&mut alias, 0x214, 0x10c0);
    put32(&mut alias, 0x224, 0x10a0);
    fs::write(&path, &alias).unwrap();
    let refused = Command::new(cli)
        .arg("symbols")
        .arg(&path)
        .output()
        .unwrap();
    assert_eq!(refused.status.code(), Some(2));
    assert!(String::from_utf8_lossy(&refused.stderr).contains("overlapping import address tables"));
    assert!(!String::from_utf8_lossy(&refused.stdout).contains("symbols_total"));
    assert_eq!(fs::read(&path).unwrap(), alias, "R286_SOURCE_MUTATED");
}

#[test]
fn r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution() {
    use std::{
        fs,
        process::Command,
        time::{SystemTime, UNIX_EPOCH},
    };
    let nonce = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r253-first-hop-{}-{nonce}.exe",
        std::process::id()
    ));
    struct Cleanup(std::path::PathBuf);
    impl Drop for Cleanup {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let _cleanup = Cleanup(path.clone());
    let mut original = fixture();
    original[0x302..0x332].fill(0);
    original[0x302..0x316].copy_from_slice(b"GetCurrentProcessId\0");
    fs::write(&path, &original).unwrap();

    let cli = env!("CARGO_BIN_EXE_neptune-pe");
    let run = |path: &std::path::Path| {
        Command::new(cli)
            .arg("first-hop")
            .arg(path)
            .output()
            .unwrap()
    };
    let result = run(&path);
    assert_eq!(
        result.status.code(),
        Some(0),
        "R253_FIRST_HOP_CLI_MISSING stderr={}",
        String::from_utf8_lossy(&result.stderr)
    );
    let report = String::from_utf8_lossy(&result.stdout);
    for witness in [
        "R253_IMPORT_MODULES=2",
        "R253_IMPORT_NAMED=1",
        "R253_IMPORT_ORDINAL=1",
        "R253_HOST_CANDIDATES=1",
        "R253_TITLE_IMPORTS_VERIFIED=0",
        "R253_TITLE_EXECUTED=0",
        "R253_BOOT_GATE=BLOCKED",
    ] {
        assert!(
            report.lines().any(|line| line == witness),
            "missing {witness}: {report}"
        );
    }
    for forbidden in ["KERNEL32", "USER32", "GetCurrentProcessId", "ExitProcess"] {
        assert!(
            !report.contains(forbidden),
            "R253_PRIVATE_NAME_EXPOSED {forbidden}"
        );
    }
    assert_eq!(fs::read(&path).unwrap(), original, "R253_SOURCE_MUTATED");

    // Same function name in a different DLL is not an allowlisted candidate.
    let mut wrong_module = original.clone();
    put32(&mut wrong_module, 0x20c, 0x1090);
    fs::write(&path, &wrong_module).unwrap();
    let denied = run(&path);
    assert_eq!(denied.status.code(), Some(0));
    let denied_report = String::from_utf8_lossy(&denied.stdout);
    assert!(denied_report.lines().any(|l| l == "R253_HOST_CANDIDATES=0"));
    assert!(denied_report.lines().any(|l| l == "R253_BOOT_GATE=BLOCKED"));

    // A corrupt IAT must not emit a partial or apparently verified report.
    put64(&mut wrong_module, 0x2a0, 0x1120);
    fs::write(&path, &wrong_module).unwrap();
    let corrupt = run(&path);
    assert_eq!(corrupt.status.code(), Some(2));
    assert!(!String::from_utf8_lossy(&corrupt.stdout).contains("R253_"));
    println!("R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2");
}

#[test]
fn r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code() {
    use std::{
        fs,
        process::Command,
        time::{SystemTime, UNIX_EPOCH},
    };
    let nonce = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r255-original-{}-{nonce}.exe",
        std::process::id()
    ));
    struct Cleanup(std::path::PathBuf);
    impl Drop for Cleanup {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let _cleanup = Cleanup(path.clone());
    let cli = env!("CARGO_BIN_EXE_neptune-pe");
    let run = |src: &[u8]| {
        fs::write(&path, src).unwrap();
        let out = Command::new(cli)
            .arg("first-uncovered")
            .arg(&path)
            .output()
            .unwrap();
        assert_eq!(fs::read(&path).unwrap(), src, "R255_INPUT_MUTATED");
        out
    };
    let assert_lines = |out: &std::process::Output, expected: &[&str]| {
        assert_eq!(
            out.status.code(),
            Some(0),
            "R255_CLI_NOT_IMPLEMENTED stderr={}",
            String::from_utf8_lossy(&out.stderr)
        );
        let report = String::from_utf8_lossy(&out.stdout);
        for witness in expected {
            assert!(
                report.lines().any(|line| line == *witness),
                "missing {witness}: {report}"
            );
        }
        for private in ["KERNEL32", "USER32", "ExitProcess", "GetCurrentProcessId"] {
            assert!(!report.contains(private), "R255_PRIVATE_IMPORT_DISCLOSED");
        }
        for fail_closed in [
            "R255_VERIFIED_GUEST_BINDINGS=0",
            "R255_TITLE_EXECUTED=0",
            "R255_BOOT_GATE=BLOCKED",
        ] {
            assert!(report.lines().any(|line| line == fail_closed), "{report}");
        }
    };
    let mut pinned = fixture();
    pinned[0x302..0x332].fill(0);
    pinned[0x302..0x316].copy_from_slice(b"GetCurrentProcessId\0");
    assert_lines(
        &run(&pinned),
        &[
            "R255_IMPORT_TOTAL=2",
            "R255_HOST_CANDIDATES=1",
            "R255_NON_CANDIDATES=1",
            "R255_FIRST_MODULE_INDEX=1",
            "R255_FIRST_THUNK_INDEX=0",
            "R255_FIRST_KIND=ordinal",
        ],
    );
    assert_lines(
        &run(&fixture()),
        &[
            "R255_NON_CANDIDATES=2",
            "R255_FIRST_MODULE_INDEX=0",
            "R255_FIRST_THUNK_INDEX=0",
            "R255_FIRST_KIND=named",
        ],
    );
    let mut wrong_module = pinned.clone();
    put32(&mut wrong_module, 0x20c, 0x1090);
    assert_lines(
        &run(&wrong_module),
        &[
            "R255_HOST_CANDIDATES=0",
            "R255_NON_CANDIDATES=2",
            "R255_FIRST_MODULE_INDEX=0",
            "R255_FIRST_KIND=named",
        ],
    );
    let mut empty = pinned.clone();
    put32(&mut empty, OPT + 120, 0);
    put32(&mut empty, OPT + 124, 0);
    assert_lines(
        &run(&empty),
        &[
            "R255_IMPORT_TOTAL=0",
            "R255_NON_CANDIDATES=0",
            "R255_FIRST_MODULE_INDEX=NONE",
            "R255_FIRST_THUNK_INDEX=NONE",
            "R255_FIRST_KIND=NONE",
        ],
    );
    let mut malformed = pinned;
    put64(&mut malformed, 0x2a0, 0x1120);
    let bad = run(&malformed);
    assert_eq!(bad.status.code(), Some(2), "R255_MALFORMED_IAT_ACCEPTED");
    assert!(!String::from_utf8_lossy(&bad.stdout).contains("R255_"));
    println!("R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5");
}

#[test]
fn r255_all_pinned_candidates_are_still_not_verified_guest_bindings() {
    use std::{
        fs,
        process::Command,
        time::{SystemTime, UNIX_EPOCH},
    };
    let nonce = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r255-all-candidates-{}-{nonce}.exe",
        std::process::id()
    ));
    struct Cleanup(std::path::PathBuf);
    impl Drop for Cleanup {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let _cleanup = Cleanup(path.clone());
    let mut input = fixture();
    input[0x302..0x332].fill(0);
    input[0x302..0x316].copy_from_slice(b"GetCurrentProcessId\0");
    // Both original synthetic descriptor slots reference the same named
    // pinned KERNEL32 export; neither is actually bound to a guest service.
    put32(&mut input, 0x220, 0x1080);
    put64(&mut input, 0x2b0, 0x1100);
    put64(&mut input, 0x2e0, 0x1100);
    fs::write(&path, &input).unwrap();
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("first-uncovered")
        .arg(&path)
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(0), "R255_ALL_CANDIDATES_REJECTED");
    let text = String::from_utf8_lossy(&out.stdout);
    for witness in [
        "R255_IMPORT_TOTAL=2",
        "R255_HOST_CANDIDATES=2",
        "R255_NON_CANDIDATES=0",
        "R255_FIRST_MODULE_INDEX=NONE",
        "R255_FIRST_THUNK_INDEX=NONE",
        "R255_FIRST_KIND=NONE",
        "R255_VERIFIED_GUEST_BINDINGS=0",
        "R255_TITLE_EXECUTED=0",
        "R255_BOOT_GATE=BLOCKED",
    ] {
        assert!(
            text.lines().any(|l| l == witness),
            "missing {witness}: {text}"
        );
    }
    assert_eq!(fs::read(&path).unwrap(), input);
    println!("R255_ALL_CANDIDATES_STILL_BLOCKED_PASS candidates=2");
}
