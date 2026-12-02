//! R260 original synthetic MINIDUMP_EXCEPTION_STREAM and module identity fixtures.
//! Never store proprietary dump, image, stack, memory or PDB bytes in Git.
use neptune_pe::minidump::parse_fault;

const MODULE_BASE: u64 = 0x0000_7ff7_dabc_0000;
const EXCEPTION: u64 = MODULE_BASE + 0x27a95;
const EXCEPTION_RVA: usize = 0x200;
const CONTEXT_RVA: usize = 0x800;
const MODULE_RVA: usize = 0x100;

fn put32(bytes: &mut [u8], offset: usize, value: u32) {
    bytes[offset..offset + 4].copy_from_slice(&value.to_le_bytes());
}
fn put64(bytes: &mut [u8], offset: usize, value: u64) {
    bytes[offset..offset + 8].copy_from_slice(&value.to_le_bytes());
}
fn fixture() -> Vec<u8> {
    let mut b = vec![0_u8; 4096];
    b[..4].copy_from_slice(b"MDMP");
    put32(&mut b, 4, 0xa0f4_a793);
    put32(&mut b, 8, 3);
    put32(&mut b, 12, 32);
    for (i, (kind, rva, len)) in [(4, 0x100, 112), (6, 0x200, 168), (7, 0x320, 56)]
        .into_iter()
        .enumerate()
    {
        let off = 32 + i * 12;
        put32(&mut b, off, kind);
        put32(&mut b, off + 4, len);
        put32(&mut b, off + 8, rva);
    }
    put32(&mut b, 0x320, 9); // PROCESSOR_ARCHITECTURE_AMD64
    put32(&mut b, MODULE_RVA, 1);
    put64(&mut b, MODULE_RVA + 4, MODULE_BASE);
    put32(&mut b, MODULE_RVA + 12, 0x195000);
    put32(&mut b, MODULE_RVA + 20, 0x6b0f2c15);
    put32(&mut b, MODULE_RVA + 24, 0x400);
    put32(&mut b, MODULE_RVA + 4 + 76, 30);
    put32(&mut b, MODULE_RVA + 4 + 80, 0x600);
    let path = r"C:\sensitive\victory_loader-test.exe";
    let wide: Vec<_> = path.encode_utf16().collect();
    put32(&mut b, 0x400, (wide.len() * 2) as u32);
    for (i, value) in wide.iter().copied().enumerate() {
        b[0x404 + i * 2..0x406 + i * 2].copy_from_slice(&value.to_le_bytes());
    }
    b[0x600..0x604].copy_from_slice(b"RSDS");
    b[0x604..0x614].copy_from_slice(&[1; 16]);
    put32(&mut b, 0x614, 3);
    b[0x618..0x61e].copy_from_slice(b"x.pdb\0");
    put32(&mut b, EXCEPTION_RVA, 1234);
    put32(&mut b, EXCEPTION_RVA + 8, 0xc000_0409);
    put32(&mut b, EXCEPTION_RVA + 12, 1);
    put64(&mut b, EXCEPTION_RVA + 24, EXCEPTION);
    put32(&mut b, EXCEPTION_RVA + 32, 1);
    put64(&mut b, EXCEPTION_RVA + 40, 7);
    put32(&mut b, EXCEPTION_RVA + 160, 1232);
    put32(&mut b, EXCEPTION_RVA + 164, CONTEXT_RVA as u32);
    put32(&mut b, CONTEXT_RVA + 48, 0x0010_001f);
    put64(&mut b, CONTEXT_RVA + 152, 0x0000_0043_1f0f_e7c8);
    put64(&mut b, CONTEXT_RVA + 248, EXCEPTION);
    b
}

#[test]
fn r260_real_minidump_layout_synthetic_and_mutation_controls() {
    let good = fixture();
    let report = parse_fault(&good).expect("valid original MINIDUMP");
    assert_eq!(report.exception_code, 0xc0000409);
    assert_eq!(report.exception_parameter0, Some(7));
    assert_eq!(report.module_name, "victory_loader-test.exe");
    assert_eq!(report.module_rva, 0x27a95);
    assert_eq!(report.exception_address, report.rip);
    assert_eq!(report.pdb.expect("RSDS").age, 3);
    assert_eq!(report.module_timestamp, 0x6b0f2c15);
    assert_eq!(report.thread_id, 1234);
    let mut failures = 0;
    let mut bad = good[..24].to_vec();
    assert!(parse_fault(&bad).is_err());
    failures += 1;
    bad = good.clone();
    bad[0] = b'X';
    assert!(parse_fault(&bad).is_err());
    failures += 1;
    bad = good.clone();
    put32(&mut bad, 12, 0xffff_ffff);
    assert!(parse_fault(&bad).is_err());
    failures += 1;
    bad = good.clone();
    put32(&mut bad, 8, 4);
    let idx = 32 + 36;
    put32(&mut bad, idx, 6);
    put32(&mut bad, idx + 4, 168);
    put32(&mut bad, idx + 8, EXCEPTION_RVA as u32);
    assert!(parse_fault(&bad).is_err());
    failures += 1;
    bad = good.clone();
    put32(&mut bad, EXCEPTION_RVA + 164, 0xffff_ffff);
    assert!(parse_fault(&bad).is_err());
    failures += 1;
    bad = good.clone();
    put64(&mut bad, CONTEXT_RVA + 248, EXCEPTION - 1);
    assert!(parse_fault(&bad).is_err());
    failures += 1;
    bad = good.clone();
    put64(&mut bad, EXCEPTION_RVA + 24, MODULE_BASE + 0x1a0000);
    put64(&mut bad, CONTEXT_RVA + 248, MODULE_BASE + 0x1a0000);
    assert!(parse_fault(&bad).is_err());
    failures += 1;
    bad = good.clone();
    put32(&mut bad, MODULE_RVA + 4 + 80, 0xffff_ffff);
    assert!(parse_fault(&bad).is_err());
    failures += 1;
    assert_eq!(failures, 8);
    println!("R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8");
    println!("R260_MINIDUMP_PATH_REDACTION_PASS");
}

struct OwnedSyntheticFile(std::path::PathBuf);
impl Drop for OwnedSyntheticFile {
    fn drop(&mut self) {
        let _ = std::fs::remove_file(&self.0);
    }
}

#[test]
fn r260_cli_accepts_synthetic_and_fails_closed_on_mutations() {
    let stamp = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .expect("test clock")
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r260-original-fixture-{}-{stamp}.dmp",
        std::process::id()
    ));
    let _owned = OwnedSyntheticFile(path.clone());
    let data = fixture();
    std::fs::write(&path, &data).expect("write only original test fixture");
    let program = env!("CARGO_BIN_EXE_neptune-pe");
    let output = std::process::Command::new(program)
        .arg("dump-fault")
        .arg(&path)
        .output()
        .expect("run same built original Rust executable");
    assert_eq!(output.status.code(), Some(0));
    let stdout = String::from_utf8(output.stdout).expect("ascii result");
    assert!(stdout.contains("R260_MINIDUMP_VALIDATED=1"));
    assert!(stdout.contains("R260_MODULE_RVA=0x00027a95"));
    assert!(stdout.contains("R260_RSDS_AGE=3"));
    assert!(stdout.contains("R260_CALLSTACK=UNKNOWN"));
    assert!(stdout.contains("R260_GAME_EXECUTED=0"));
    assert!(!stdout.contains("sensitive"));
    assert!(!stdout.contains("x.pdb"));
    assert!(!stdout.contains(&path.to_string_lossy().to_string()));
    assert_eq!(std::fs::read(&path).expect("source unchanged"), data);
    println!("R260_MINIDUMP_CLI_ROUNDTRIP_PASS");

    let mut corrupt = data.clone();
    corrupt[0] = b'X';
    std::fs::write(&path, &corrupt).expect("mutate only own fixture");
    let denied = std::process::Command::new(program)
        .arg("dump-fault")
        .arg(&path)
        .output()
        .expect("run rejection");
    assert_eq!(denied.status.code(), Some(2));
    assert!(denied.stdout.is_empty());
    assert!(String::from_utf8_lossy(&denied.stderr).contains("R260_MINIDUMP_REJECTED"));
    assert_eq!(
        std::fs::read(&path).expect("invalid bytes unchanged"),
        corrupt
    );
    println!("R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS");
}

#[test]
fn r265_system_info_rejects_truncated_records_before_fault_receipt() {
    let good = fixture();
    assert!(parse_fault(&good).is_ok(), "56-byte SYSTEM_INFO control");

    let mut negatives = 0;
    for short in [0_u32, 1, 2, 55] {
        let mut bad = good.clone();
        // Third stream descriptor is SystemInfoStream (kind=7).
        put32(&mut bad, 32 + 2 * 12 + 4, short);
        let error = parse_fault(&bad).expect_err("truncated SYSTEM_INFO must fail closed");
        assert_eq!(
            error.0, "system stream short",
            "stream length {short} must reject before a fault receipt"
        );
        negatives += 1;
    }
    assert_eq!(negatives, 4);
    println!("R265_MINIDUMP_SYSTEM_INFO_BOUNDS_PASS negatives=4 positive=1");
}

#[test]
fn r265_cli_rejects_short_system_stream_without_success_witness() {
    let stamp = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .expect("test clock")
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r265-short-system-{}-{stamp}.dmp",
        std::process::id()
    ));
    let _owned = OwnedSyntheticFile(path.clone());
    let mut bad = fixture();
    put32(&mut bad, 32 + 2 * 12 + 4, 2);
    std::fs::write(&path, &bad).expect("write only original synthetic fixture");
    let output = std::process::Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("dump-fault")
        .arg(&path)
        .output()
        .expect("run built CLI");
    assert_eq!(output.status.code(), Some(2));
    assert!(output.stdout.is_empty(), "no success witness on rejection");
    assert!(String::from_utf8_lossy(&output.stderr).contains("R260_MINIDUMP_REJECTED"));
    assert_eq!(std::fs::read(&path).expect("input preserved"), bad);
    println!("R265_MINIDUMP_CLI_SHORT_SYSTEM_REJECTED_PASS");
}
