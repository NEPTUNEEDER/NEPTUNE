//! R253 original read-only import contract evidence. No Xbox/game bytes.
use std::{
    fs::{self, OpenOptions},
    io::Write,
    process::Command,
    time::{SystemTime, UNIX_EPOCH},
};

const OPT: usize = 0x98;
const SEC: usize = 0x188;
fn put16(b: &mut [u8], at: usize, value: u16) {
    b[at..at + 2].copy_from_slice(&value.to_le_bytes());
}
fn put32(b: &mut [u8], at: usize, value: u32) {
    b[at..at + 4].copy_from_slice(&value.to_le_bytes());
}
fn put64(b: &mut [u8], at: usize, value: u64) {
    b[at..at + 8].copy_from_slice(&value.to_le_bytes());
}

// Two original descriptors. KERNEL32 by-name U32(void), USER32 ordinal #7.
// Keep all import lookup/IAT bytes identical and terminated.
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
    put32(&mut b, 0x200, 0x10c0);
    put32(&mut b, 0x20c, 0x1080);
    put32(&mut b, 0x210, 0x10a0);
    put32(&mut b, 0x214, 0x10e0);
    put32(&mut b, 0x220, 0x1090);
    put32(&mut b, 0x224, 0x10b0);
    b[0x280..0x28d].copy_from_slice(b"KERNEL32.dll\0");
    b[0x290..0x29b].copy_from_slice(b"USER32.dll\0");
    put64(&mut b, 0x2a0, 0x1100);
    put64(&mut b, 0x2c0, 0x1100);
    put64(&mut b, 0x2b0, (1u64 << 63) | 7);
    put64(&mut b, 0x2e0, (1u64 << 63) | 7);
    put16(&mut b, 0x300, 0x13);
    let name = b"GetCurrentProcessId\0";
    b[0x302..0x302 + name.len()].copy_from_slice(name);
    b
}

struct TempInput(std::path::PathBuf);
impl TempInput {
    fn new(source: &[u8]) -> Self {
        let nonce = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        let path =
            std::env::temp_dir().join(format!("neptune-r253-{}-{nonce}.pe", std::process::id()));
        let mut f = OpenOptions::new()
            .write(true)
            .create_new(true)
            .open(&path)
            .unwrap();
        f.write_all(source).unwrap();
        Self(path)
    }
}
impl Drop for TempInput {
    fn drop(&mut self) {
        let _ = fs::remove_file(&self.0);
    }
}
fn cli(input: &TempInput) -> std::process::Output {
    Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("contracts")
        .arg(&input.0)
        .output()
        .unwrap()
}

#[test]
fn r253_cli_reports_first_unresolved_thunk_and_blocks_title_entry() {
    let original = fixture();
    let file = TempInput::new(&original);
    let out = cli(&file);
    assert_eq!(
        out.status.code(),
        Some(0),
        "R253_MISSING_CONTRACT_AUDIT_CLI stdout={} stderr={}",
        String::from_utf8_lossy(&out.stdout),
        String::from_utf8_lossy(&out.stderr)
    );
    let text = String::from_utf8_lossy(&out.stdout);
    for field in [
        "contract_modules 2",
        "contract_named 1",
        "contract_ordinal 1",
        "contract_recognized_win32_u32_void 1",
        "contract_unresolved_named 0",
        "contract_unresolved_ordinal 1",
        "contract_first_gap module=1 thunk=0 reason=unsupported-ordinal",
        "contract_boot_gate BLOCKED",
        "contract_title_executed 0",
    ] {
        assert!(
            text.lines().any(|line| line == field),
            "missing {field}: {text}"
        );
    }
    assert!(!text.contains("KERNEL32") && !text.contains("GetCurrentProcessId"));
    assert_eq!(fs::read(&file.0).unwrap(), original);
    println!("R253_CONTRACT_FIRST_GAP_CLI_PASS");
}

#[test]
fn r253_cli_must_not_emit_contract_counts_from_inconsistent_iat() {
    let mut mutant = fixture();
    put64(&mut mutant, 0x2c0, 0x1120);
    let file = TempInput::new(&mutant);
    let out = cli(&file);
    assert_eq!(out.status.code(), Some(2), "R253_MALFORMED_GUEST_ADMITTED");
    let stdout = String::from_utf8_lossy(&out.stdout);
    assert!(!stdout.contains("contract_modules") && !stdout.contains("contract_boot_gate"));
    assert!(String::from_utf8_lossy(&out.stderr).contains("bound or inconsistent import thunk"));
    assert_eq!(fs::read(&file.0).unwrap(), mutant);
    println!("R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS");
}
