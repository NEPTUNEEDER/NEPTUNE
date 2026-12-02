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

// R263 is an address-presence probe, NOT an imported function-call contract.
// Keep the original R253 PE bytes and change one PUBLIC Win32 export spelling.
#[cfg(windows)]
fn r263_fixture_public_unreviewed_export() -> Vec<u8> {
    let mut image = fixture();
    image[0x302..0x340].fill(0);
    image[0x302..0x302 + b"GetCurrentThread\0".len()].copy_from_slice(b"GetCurrentThread\0");
    image
}

#[cfg(windows)]
fn r263_probe(source: &[u8]) -> (std::process::Output, TempInput) {
    let input = TempInput::new(source);
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("probe-first-gap-host")
        .arg(&input.0)
        .output()
        .unwrap();
    (out, input)
}

// R264: a symbol can change between complete scans without changing counts.
// The host-name observation must come from the same validated scan as its gap.
#[cfg(windows)]
#[test]
fn r264_first_gap_name_is_read_once() {
    use std::io::{Cursor, Read, Seek, SeekFrom};

    struct OneSymbolRead {
        inner: Cursor<Vec<u8>>,
        symbol_reads: usize,
    }
    impl Read for OneSymbolRead {
        fn read(&mut self, out: &mut [u8]) -> std::io::Result<usize> {
            if self.inner.position() == 0x302 {
                self.symbol_reads += 1;
                if self.symbol_reads > 1 {
                    return Err(std::io::Error::other("R264_SECOND_SYMBOL_SCAN"));
                }
            }
            self.inner.read(out)
        }
    }
    impl Seek for OneSymbolRead {
        fn seek(&mut self, position: SeekFrom) -> std::io::Result<u64> {
            self.inner.seek(position)
        }
    }

    let image = r263_fixture_public_unreviewed_export();
    let mut reader = OneSymbolRead {
        inner: Cursor::new(image.clone()),
        symbol_reads: 0,
    };
    let observed =
        neptune_pe::import_contract::probe_first_gap_host_presence(&mut reader, image.len() as u64)
            .unwrap();
    assert_eq!(reader.symbol_reads, 1);
    assert_eq!(observed.first_gap.unwrap().module_index, 0);
    assert!(observed.reviewed_source_module);
    assert!(observed.kernel32_name_present);
    assert_eq!(reader.inner.into_inner(), image);
    println!("R264_SINGLE_SCAN_FIRST_GAP_PASS");
}

#[cfg(windows)]
#[test]
fn r263_public_kernel32_export_name_exists_but_guest_entry_is_blocked() {
    let original = r263_fixture_public_unreviewed_export();
    let (out, input) = r263_probe(&original);
    assert_eq!(
        out.status.code(),
        Some(0),
        "R263_HOST_PROBE_CLI_MISSING stderr={}",
        String::from_utf8_lossy(&out.stderr)
    );
    let stdout = String::from_utf8_lossy(&out.stdout);
    for witness in [
        "R263_FIRST_MODULE_INDEX=0",
        "R263_FIRST_THUNK_INDEX=0",
        "R263_REVIEWED_SOURCE_MODULE=1",
        "R263_KERNEL32_NAME_PRESENT=1",
        "R263_GUEST_BOUND=0",
        "R263_GUEST_EXECUTED=0",
        "R263_BOOT_GATE=BLOCKED",
    ] {
        assert!(
            stdout.lines().any(|line| line == witness),
            "missing {witness}: {stdout}"
        );
    }
    assert!(!stdout.contains("GetCurrentThread") && !stdout.contains("KERNEL32.dll"));
    assert_eq!(fs::read(&input.0).unwrap(), original);
    println!("R263_PUBLIC_HOST_NAME_ONLY_PASS");
}

#[cfg(windows)]
#[test]
fn r263_wrong_case_wrong_module_and_ordinal_are_never_false_host_presence() {
    let source = r263_fixture_public_unreviewed_export();
    let mut wrong_case = source.clone();
    wrong_case[0x302] = b'g';
    let mut wrong_module = source.clone();
    wrong_module[0x280] = b'X';
    for (mutant, eligible) in [
        (wrong_case, true),
        (wrong_module, false),
        (fixture(), false),
    ] {
        let (out, input) = r263_probe(&mutant);
        assert_eq!(out.status.code(), Some(0));
        let stdout = String::from_utf8_lossy(&out.stdout);
        assert!(stdout.contains("R263_KERNEL32_NAME_PRESENT=0"), "{stdout}");
        assert!(
            stdout.contains(if eligible {
                "R263_REVIEWED_SOURCE_MODULE=1"
            } else {
                "R263_REVIEWED_SOURCE_MODULE=0"
            }),
            "{stdout}"
        );
        assert!(stdout.contains("R263_GUEST_EXECUTED=0"));
        assert!(stdout.contains("R263_BOOT_GATE=BLOCKED"));
        assert_eq!(fs::read(&input.0).unwrap(), mutant);
    }
    println!("R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3");
}

#[cfg(windows)]
#[test]
fn r263_late_corrupt_iat_never_emits_partial_host_presence() {
    let mut image = r263_fixture_public_unreviewed_export();
    put64(&mut image, 0x2e0, (1u64 << 63) | 9);
    let (out, input) = r263_probe(&image);
    assert_eq!(out.status.code(), Some(2));
    assert!(!String::from_utf8_lossy(&out.stdout).contains("R263_"));
    assert_eq!(fs::read(&input.0).unwrap(), image);
    println!("R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS");
}

// R264 public Win32 API-set contract. This is independent synthetic
// PE metadata, NOT a GAME image or an inferred Xbox ABI signature.
#[cfg(windows)]
fn r264_fixture_public_process_threads_apiset() -> Vec<u8> {
    let mut image = r263_fixture_public_unreviewed_export();
    const MODULE: &[u8] = b"api-ms-win-core-processthreads-l1-1-2.dll\0";
    put32(&mut image, 0x20c, 0x1140);
    image[0x340..0x340 + MODULE.len()].copy_from_slice(MODULE);
    image
}

#[cfg(windows)]
fn r264_fixture_public_process_threads_apiset_v110() -> Vec<u8> {
    let mut image = r264_fixture_public_process_threads_apiset();
    // Public API-set contract version digit in the independent fixture.
    image[0x340 + 36] = b'0';
    image
}

#[cfg(windows)]
fn r264_probe(source: &[u8]) -> (std::process::Output, TempInput) {
    let input = TempInput::new(source);
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("probe-first-gap-apiset")
        .arg(&input.0)
        .output()
        .unwrap();
    (out, input)
}

#[cfg(windows)]
#[test]
fn r264_public_apiset_loader_maps_host_and_only_observes_export_name() {
    let bytes = r264_fixture_public_process_threads_apiset();
    let (out, input) = r264_probe(&bytes);
    assert_eq!(
        out.status.code(),
        Some(0),
        "R264_NATIVE_APISET_CLI_MISSING stderr={}",
        String::from_utf8_lossy(&out.stderr)
    );
    let stdout = String::from_utf8_lossy(&out.stdout);
    for witness in [
        "R264_FIRST_MODULE_INDEX=0",
        "R264_FIRST_THUNK_INDEX=0",
        "R264_REVIEWED_APISET=1",
        "R264_HOST_PROVIDER_MAPPED=1",
        "R264_HOST_EXPORT_PRESENT=1",
        "R264_GUEST_ABI_VERIFIED=0",
        "R264_GUEST_BOUND=0",
        "R264_GUEST_EXECUTED=0",
        "R264_BOOT_GATE=BLOCKED",
    ] {
        assert!(
            stdout.lines().any(|line| line == witness),
            "missing {witness}: {stdout}"
        );
    }
    assert!(!stdout.contains("GetCurrentThread"));
    assert!(!stdout.contains("api-ms-win-core-processthreads"));
    assert_eq!(fs::read(&input.0).unwrap(), bytes);
    println!("R264_APISET_LOADER_NAME_ONLY_PASS");
}

#[cfg(windows)]
#[test]
fn r264_public_v110_apiset_maps_actual_owner_contract_without_guest_execution() {
    let bytes = r264_fixture_public_process_threads_apiset_v110();
    let (out, input) = r264_probe(&bytes);
    assert_eq!(
        out.status.code(),
        Some(0),
        "R264_V110_APISET_PROBE_FAILED stderr={}",
        String::from_utf8_lossy(&out.stderr)
    );
    let stdout = String::from_utf8_lossy(&out.stdout);
    for witness in [
        "R264_REVIEWED_APISET=1",
        "R264_HOST_PROVIDER_MAPPED=1",
        "R264_HOST_EXPORT_PRESENT=1",
        "R264_GUEST_ABI_VERIFIED=0",
        "R264_GUEST_BOUND=0",
        "R264_GUEST_EXECUTED=0",
        "R264_BOOT_GATE=BLOCKED",
    ] {
        assert!(
            stdout.lines().any(|line| line == witness),
            "missing {witness}: {stdout}"
        );
    }
    assert_eq!(fs::read(&input.0).unwrap(), bytes);
    println!("R264_V110_PUBLIC_APISET_LOADER_PASS");
}

#[cfg(windows)]
#[test]
fn r264_invalid_export_module_and_ordinal_cannot_be_reported_as_binding() {
    let original = r264_fixture_public_process_threads_apiset();
    let mut wrong_case = original.clone();
    wrong_case[0x302] = b'g';
    let mut wrong_module = original.clone();
    wrong_module[0x340] = b'x';
    let mut unreviewed_version = original.clone();
    unreviewed_version[0x340 + 36] = b'9';
    let mut ordinal = original.clone();
    put64(&mut ordinal, 0x2a0, (1u64 << 63) | 7);
    put64(&mut ordinal, 0x2c0, (1u64 << 63) | 7);
    for (mutant, reviewed, host_name) in [
        (wrong_case, 1, 0),
        (wrong_module, 0, 0),
        (unreviewed_version, 0, 0),
        (ordinal, 0, 0),
    ] {
        let (out, input) = r264_probe(&mutant);
        assert_eq!(
            out.status.code(),
            Some(0),
            "stderr={}",
            String::from_utf8_lossy(&out.stderr)
        );
        let text = String::from_utf8_lossy(&out.stdout);
        assert!(
            text.contains(&format!("R264_REVIEWED_APISET={reviewed}")),
            "{text}"
        );
        assert!(
            text.contains(&format!("R264_HOST_EXPORT_PRESENT={host_name}")),
            "{text}"
        );
        assert!(text.contains("R264_GUEST_ABI_VERIFIED=0"), "{text}");
        assert!(text.contains("R264_GUEST_BOUND=0"), "{text}");
        assert!(text.contains("R264_GUEST_EXECUTED=0"), "{text}");
        assert!(text.contains("R264_BOOT_GATE=BLOCKED"), "{text}");
        assert_eq!(fs::read(&input.0).unwrap(), mutant);
    }
    println!("R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4");
}

#[cfg(windows)]
#[test]
fn r264_late_corrupt_import_never_emits_partial_schema_observation() {
    let mut malformed = r264_fixture_public_process_threads_apiset();
    put64(&mut malformed, 0x2e0, (1u64 << 63) | 9);
    let (out, input) = r264_probe(&malformed);
    assert_eq!(out.status.code(), Some(2));
    assert!(!String::from_utf8_lossy(&out.stdout).contains("R264_"));
    assert_eq!(fs::read(&input.0).unwrap(), malformed);
    println!("R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS");
}

// R280: one PUBLIC Win32 six-parameter thread prototype. This fixture
// is independent of GAME bytes and never binds a guest import or calls it.
#[cfg(windows)]
#[test]
fn r280_createthread_public_prototype_metadata_only_never_admits_guest() {
    let mut source = r264_fixture_public_process_threads_apiset_v110();
    source[0x302..0x340].fill(0);
    source[0x302..0x302 + b"CreateThread\0".len()].copy_from_slice(b"CreateThread\0");
    let original = source.clone();
    let file = TempInput::new(&source);
    let out = cli(&file);
    assert_eq!(
        out.status.code(),
        Some(0),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    let text = String::from_utf8_lossy(&out.stdout);
    for required in [
        "contract_modules 2",
        "contract_named 1",
        "contract_ordinal 1",
        "contract_recognized_win32_create_thread 1",
        "contract_unresolved_named 0",
        "contract_unresolved_ordinal 1",
        "contract_first_gap module=1 thunk=0 reason=unsupported-ordinal",
        "contract_boot_gate BLOCKED",
        "contract_title_executed 0",
    ] {
        assert!(
            text.lines().any(|line| line == required),
            "missing {required}: {text}"
        );
    }
    assert!(!text.contains("CreateThread"));
    assert_eq!(fs::read(&file.0).unwrap(), original);
    println!("R280_PUBLIC_THREAD_PROTOTYPE_ONLY_PASS");
}

#[cfg(windows)]
#[test]
fn r280_createthread_case_version_module_and_ordinal_fail_closed() {
    let mut source = r264_fixture_public_process_threads_apiset_v110();
    source[0x302..0x340].fill(0);
    source[0x302..0x302 + b"CreateThread\0".len()].copy_from_slice(b"CreateThread\0");

    let mut wrong_case = source.clone();
    wrong_case[0x302] = b'c';
    let mut wrong_version = source.clone();
    wrong_version[0x340 + 36] = b'2';
    let mut wrong_module = source.clone();
    wrong_module[0x340] = b'x';
    let mut ordinal = source.clone();
    put64(&mut ordinal, 0x2a0, (1u64 << 63) | 7);
    put64(&mut ordinal, 0x2c0, (1u64 << 63) | 7);

    for (mutant, first_reason) in [
        (wrong_case, "unsupported-name"),
        (wrong_version, "unsupported-name"),
        (wrong_module, "unsupported-module"),
        (ordinal, "unsupported-ordinal"),
    ] {
        let file = TempInput::new(&mutant);
        let out = cli(&file);
        assert_eq!(
            out.status.code(),
            Some(0),
            "{}",
            String::from_utf8_lossy(&out.stderr)
        );
        let text = String::from_utf8_lossy(&out.stdout);
        assert!(
            text.contains("contract_recognized_win32_create_thread 0"),
            "{text}"
        );
        assert!(
            text.contains(&format!(
                "contract_first_gap module=0 thunk=0 reason={first_reason}"
            )),
            "{text}"
        );
        assert!(text.contains("contract_boot_gate BLOCKED"), "{text}");
        assert!(text.contains("contract_title_executed 0"), "{text}");
        assert_eq!(fs::read(&file.0).unwrap(), mutant);
    }
    println!("R280_PUBLIC_THREAD_PROTOTYPE_NEGATIVES_PASS cases=4");
}

// R289: HANDLE WINAPI(void) is pointer-width and has pseudo-handle semantics.
// Recognition must not silently treat it as a DWORD or permit title entry.
#[cfg(windows)]
#[test]
fn r289_get_current_process_handle_contract_is_distinct_and_unbound() {
    let mut source = r264_fixture_public_process_threads_apiset_v110();
    source[0x302..0x340].fill(0);
    source[0x302..0x302 + b"GetCurrentProcess\0".len()].copy_from_slice(b"GetCurrentProcess\0");
    let file = TempInput::new(&source);
    let out = cli(&file);
    assert_eq!(out.status.code(), Some(0));
    let text = String::from_utf8_lossy(&out.stdout);
    for required in [
        "contract_recognized_win32_handle_void 1",
        "contract_recognized_win32_u32_void 0",
        "contract_unresolved_named 0",
        "contract_first_gap module=1 thunk=0 reason=unsupported-ordinal",
        "contract_boot_gate BLOCKED",
        "contract_title_executed 0",
    ] {
        assert!(
            text.lines().any(|line| line == required),
            "missing {required}: {text}"
        );
    }
    assert!(!text.contains("GetCurrentProcess"));
    assert_eq!(fs::read(&file.0).unwrap(), source);
    println!("R289_HANDLE_VOID_CONTRACT_ONLY_PASS");
}

#[cfg(windows)]
#[test]
fn r289_get_current_process_wrong_case_version_and_ordinal_stay_unresolved() {
    let mut source = r264_fixture_public_process_threads_apiset_v110();
    source[0x302..0x340].fill(0);
    source[0x302..0x302 + b"GetCurrentProcess\0".len()].copy_from_slice(b"GetCurrentProcess\0");
    let mut wrong_case = source.clone();
    wrong_case[0x302] = b'g';
    let mut wrong_version = source.clone();
    wrong_version[0x340 + 36] = b'2';
    let mut ordinal = source.clone();
    put64(&mut ordinal, 0x2a0, (1u64 << 63) | 7);
    put64(&mut ordinal, 0x2c0, (1u64 << 63) | 7);
    for mutant in [wrong_case, wrong_version, ordinal] {
        let file = TempInput::new(&mutant);
        let out = cli(&file);
        assert_eq!(out.status.code(), Some(0));
        let text = String::from_utf8_lossy(&out.stdout);
        assert!(
            text.contains("contract_recognized_win32_handle_void 0"),
            "{text}"
        );
        assert!(text.contains("contract_boot_gate BLOCKED"), "{text}");
        assert!(text.contains("contract_title_executed 0"), "{text}");
        assert_eq!(fs::read(&file.0).unwrap(), mutant);
    }
    println!("R289_HANDLE_VOID_NEGATIVES_PASS cases=3");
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

fn audit(source: &[u8]) -> Result<neptune_pe::import_contract::ImportContractAudit, String> {
    use std::io::Cursor;
    neptune_pe::import_contract::audit_import_contracts(
        &mut Cursor::new(source),
        source.len() as u64,
    )
    .map_err(|err| err.to_string())
}

#[test]
fn r253_known_win32_prototype_never_equates_to_boot_eligibility() {
    // Remove the USER32 ordinal descriptor to leave only an exact reviewed
    // DWORD WINAPI(void) Win32 prototype.
    let mut b = fixture();
    put32(&mut b, OPT + 124, 40);
    b[0x214..0x228].fill(0);
    let before = b.clone();
    let observed = audit(&b).unwrap();
    assert_eq!(observed.symbols.modules, 1);
    assert_eq!(observed.symbols.named, 1);
    assert_eq!(observed.symbols.ordinal, 0);
    assert_eq!(observed.recognized_win32_u32_void, 1);
    assert_eq!(observed.unresolved_named, 0);
    assert_eq!(observed.unresolved_ordinal, 0);
    assert_eq!(observed.first_gap, None);
    let path = TempInput::new(&b);
    let out = cli(&path);
    assert_eq!(out.status.code(), Some(0));
    let stdout = String::from_utf8_lossy(&out.stdout);
    assert!(stdout.contains("contract_first_gap none"));
    assert!(stdout.contains("contract_boot_gate BLOCKED"));
    assert!(!stdout.contains("contract_boot_gate PASS"));
    assert_eq!(fs::read(&path.0).unwrap(), before);
    println!("R253_KNOWN_WIN32_PROTOTYPE_BOOT_STILL_BLOCKED_PASS");
}

#[test]
fn r253_case_sensitive_symbol_and_case_insensitive_dll_are_distinct() {
    use neptune_pe::import_contract::GapReason;
    let original = fixture();
    let mut dll_case = original.clone();
    dll_case[0x280] = b'k';
    assert_eq!(audit(&dll_case).unwrap().recognized_win32_u32_void, 1);

    let mut symbol_case = original.clone();
    symbol_case[0x302] = b'g';
    let summary = audit(&symbol_case).unwrap();
    assert_eq!(summary.recognized_win32_u32_void, 0);
    assert_eq!(summary.unresolved_named, 1);
    let first = summary.first_gap.unwrap();
    assert_eq!((first.module_index, first.thunk_index), (0, 0));
    assert_eq!(first.reason, GapReason::UnsupportedName);

    let mut dll_unknown = original.clone();
    dll_unknown[0x280] = b'X';
    let summary = audit(&dll_unknown).unwrap();
    assert_eq!(summary.recognized_win32_u32_void, 0);
    assert_eq!(
        summary.first_gap.unwrap().reason,
        GapReason::UnsupportedModule
    );
    assert_eq!(original, fixture());
    println!("R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS");
}

#[test]
fn r253_second_export_prototype_is_recognized_without_binding() {
    let mut b = fixture();
    b[0x302..0x340].fill(0);
    let name = b"GetCurrentThreadId\0";
    b[0x302..0x302 + name.len()].copy_from_slice(name);
    let summary = audit(&b).unwrap();
    assert_eq!(summary.recognized_win32_u32_void, 1);
    assert_eq!(summary.unresolved_ordinal, 1);
    let first = summary.first_gap.unwrap();
    assert_eq!((first.module_index, first.thunk_index), (1, 0));
    println!("R253_SECOND_KNOWN_WIN32_PROTOTYPE_PASS");
}

#[test]
fn r253_late_invalid_ordinal_discards_prior_recognized_name() {
    let mut b = fixture();
    // The first valid name would be recognized; the later ordinal is corrupt.
    put64(&mut b, 0x2b0, (1u64 << 63) | (1u64 << 32) | 7);
    put64(&mut b, 0x2e0, (1u64 << 63) | (1u64 << 32) | 7);
    let original = b.clone();
    assert!(audit(&b).unwrap_err().contains("invalid ordinal"));
    let path = TempInput::new(&b);
    let out = cli(&path);
    assert_eq!(out.status.code(), Some(2));
    let stdout = String::from_utf8_lossy(&out.stdout);
    assert!(!stdout.contains("contract_recognized"));
    assert!(!stdout.contains("contract_boot_gate"));
    assert_eq!(fs::read(&path.0).unwrap(), original);
    println!("R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS");
}

#[test]
fn r253_absent_import_directory_also_blocks_entry() {
    let mut b = fixture();
    put32(&mut b, OPT + 120, 0);
    put32(&mut b, OPT + 124, 0);
    let summary = audit(&b).unwrap();
    assert_eq!(summary.symbols.modules, 0);
    assert_eq!(summary.symbols.named + summary.symbols.ordinal, 0);
    assert_eq!(summary.first_gap, None);
    let path = TempInput::new(&b);
    let out = cli(&path);
    assert_eq!(out.status.code(), Some(0));
    let text = String::from_utf8_lossy(&out.stdout);
    assert!(text.contains("contract_modules 0"));
    assert!(text.contains("contract_first_gap none"));
    assert!(text.contains("contract_boot_gate BLOCKED"));
    println!("R253_EMPTY_IMPORT_TABLE_NO_BOOT_WITNESS_PASS");
}

#[test]
fn r253_shared_parser_first_hop_and_contracts_agree_and_fail_closed() {
    let source = fixture();
    let file = TempInput::new(&source);
    let run = |command: &str| {
        Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
            .arg(command)
            .arg(&file.0)
            .output()
            .unwrap()
    };
    let hop = run("first-hop");
    let contracts = run("contracts");
    assert_eq!(hop.status.code(), Some(0));
    assert_eq!(contracts.status.code(), Some(0));
    let a = String::from_utf8_lossy(&hop.stdout);
    let b = String::from_utf8_lossy(&contracts.stdout);
    for mark in [
        "R253_IMPORT_MODULES=2",
        "R253_IMPORT_NAMED=1",
        "R253_IMPORT_ORDINAL=1",
        "R253_HOST_CANDIDATES=1",
        "R253_TITLE_IMPORTS_VERIFIED=0",
        "R253_BOOT_GATE=BLOCKED",
    ] {
        assert!(a.lines().any(|line| line == mark), "missing {mark}: {a}");
    }
    for mark in [
        "contract_modules 2",
        "contract_named 1",
        "contract_ordinal 1",
        "contract_recognized_win32_u32_void 1",
        "contract_first_gap module=1 thunk=0 reason=unsupported-ordinal",
        "contract_boot_gate BLOCKED",
    ] {
        assert!(b.lines().any(|line| line == mark), "missing {mark}: {b}");
    }
    assert_eq!(fs::read(&file.0).unwrap(), source);

    let mut bad = source;
    put64(&mut bad, 0x2b0, (1u64 << 63) | (1u64 << 32) | 7);
    put64(&mut bad, 0x2e0, (1u64 << 63) | (1u64 << 32) | 7);
    fs::write(&file.0, &bad).unwrap();
    let hop = run("first-hop");
    let contract = run("contracts");
    assert_eq!(hop.status.code(), Some(2));
    assert_eq!(contract.status.code(), Some(2));
    assert!(!String::from_utf8_lossy(&hop.stdout).contains("R253_IMPORT_MODULES="));
    assert!(!String::from_utf8_lossy(&contract.stdout).contains("contract_modules"));
    assert_eq!(fs::read(&file.0).unwrap(), bad);
    println!("R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2");
}

// R256 original synthetic API-set import fixture. Never derived from GAME.
fn r256_apiset_boost_fixture() -> Vec<u8> {
    let mut b = fixture();
    let module = b"api-ms-win-core-processthreads-l1-1-2.dll\0";
    // Existing .idata raw section has spare bytes at file 0x340.
    put32(&mut b, 0x20c, 0x1140);
    b[0x340..0x340 + module.len()].copy_from_slice(module);
    let symbol = b"SetProcessPriorityBoost\0";
    b[0x302..0x340].fill(0);
    b[0x302..0x302 + symbol.len()].copy_from_slice(symbol);
    b
}

#[test]
fn r256_first_apiset_bool_handle_bool_prototype_is_known_but_not_bound() {
    let source = r256_apiset_boost_fixture();
    let file = TempInput::new(&source);
    let out = cli(&file);
    assert_eq!(
        out.status.code(),
        Some(0),
        "R256_SYNTHETIC_PE_PARSER_REJECTED"
    );
    let text = String::from_utf8_lossy(&out.stdout);
    for mark in [
        "contract_modules 2",
        "contract_named 1",
        "contract_ordinal 1",
        "contract_recognized_win32_u32_void 0",
        "contract_recognized_win32_bool_handle_bool 1",
        "contract_unresolved_named 0",
        "contract_unresolved_ordinal 1",
        "contract_first_gap module=1 thunk=0 reason=unsupported-ordinal",
        "contract_boot_gate BLOCKED",
        "contract_title_executed 0",
    ] {
        assert!(
            text.lines().any(|line| line == mark),
            "R256_MISSING_{mark} output={text}"
        );
    }
    assert!(!text.contains("SetProcessPriorityBoost"));
    assert!(!text.contains("api-ms-win-core"));
    assert_eq!(fs::read(&file.0).unwrap(), source);
    println!("R256_APISET_BOOST_FIRST_IMPORT_PASS");
}

#[test]
fn r256_apiset_module_case_symbol_case_and_version_are_not_interchangeable() {
    use neptune_pe::import_contract::GapReason;
    let source = r256_apiset_boost_fixture();

    let mut upper_module = source.clone();
    upper_module[0x340] = b'A';
    assert_eq!(
        audit(&upper_module)
            .unwrap()
            .recognized_win32_bool_handle_bool,
        1
    );

    let mut wrong_symbol_case = source.clone();
    wrong_symbol_case[0x302] = b's';
    let observed = audit(&wrong_symbol_case).unwrap();
    assert_eq!(observed.recognized_win32_bool_handle_bool, 0);
    assert_eq!(observed.unresolved_named, 1);
    assert_eq!(
        observed.first_gap.unwrap().reason,
        GapReason::UnsupportedName
    );

    let mut wrong_module_version = source.clone();
    let module = b"api-ms-win-core-processthreads-l1-1-2.dll\0";
    let version = module.windows(6).position(|w| w == b"l1-1-2").unwrap();
    wrong_module_version[0x340 + version + 5] = b'3';
    let observed = audit(&wrong_module_version).unwrap();
    assert_eq!(observed.recognized_win32_bool_handle_bool, 0);
    assert_eq!(observed.unresolved_named, 1);
    assert_eq!(
        observed.first_gap.unwrap().reason,
        GapReason::UnsupportedModule
    );

    assert_eq!(source, r256_apiset_boost_fixture());
    println!("R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS");
}

#[test]
fn r256_apiset_known_only_still_cannot_boot() {
    let mut b = r256_apiset_boost_fixture();
    // Leave one complete descriptor and the all-zero sentinel.
    put32(&mut b, OPT + 124, 40);
    b[0x214..0x228].fill(0);
    let observed = audit(&b).unwrap();
    assert_eq!(observed.symbols.modules, 1);
    assert_eq!(observed.recognized_win32_bool_handle_bool, 1);
    assert_eq!(observed.unresolved_named + observed.unresolved_ordinal, 0);
    assert_eq!(observed.first_gap, None);
    let path = TempInput::new(&b);
    let out = cli(&path);
    assert_eq!(out.status.code(), Some(0));
    let text = String::from_utf8_lossy(&out.stdout);
    assert!(text.contains("contract_first_gap none"));
    assert!(text.contains("contract_boot_gate BLOCKED"));
    assert!(text.contains("contract_title_executed 0"));
    assert_eq!(fs::read(&path.0).unwrap(), b);
    println!("R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS");
}

#[test]
fn r256_apiset_ordinal_is_not_equivalent_to_a_name() {
    let mut b = r256_apiset_boost_fixture();
    put64(&mut b, 0x2a0, (1u64 << 63) | 7);
    put64(&mut b, 0x2c0, (1u64 << 63) | 7);
    let observed = audit(&b).unwrap();
    assert_eq!(observed.recognized_win32_bool_handle_bool, 0);
    assert_eq!(observed.symbols.named, 0);
    assert_eq!(observed.unresolved_ordinal, 2);
    let gap = observed.first_gap.unwrap();
    assert_eq!((gap.module_index, gap.thunk_index), (0, 0));
    assert_eq!(
        gap.reason,
        neptune_pe::import_contract::GapReason::UnsupportedOrdinal
    );
    println!("R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS");
}

#[test]
fn r256_apiset_late_malformed_ordinal_rejects_all_partial_counts() {
    let mut b = r256_apiset_boost_fixture();
    put64(&mut b, 0x2b0, (1u64 << 63) | (1u64 << 32) | 7);
    put64(&mut b, 0x2e0, (1u64 << 63) | (1u64 << 32) | 7);
    assert!(audit(&b).unwrap_err().contains("invalid ordinal"));
    let file = TempInput::new(&b);
    let out = cli(&file);
    assert_eq!(out.status.code(), Some(2));
    assert!(!String::from_utf8_lossy(&out.stdout).contains("contract_"));
    assert_eq!(fs::read(&file.0).unwrap(), b);
    println!("R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS");
}

// R257 original API-set Process/Thread ID fixtures.
// Public Win32 contracts; NO title-derived bytes or runtime binding.
fn r257_processthreads_fixture(symbol: &[u8]) -> Vec<u8> {
    let mut b = r256_apiset_boost_fixture();
    let module = b"api-ms-win-core-processthreads-l1-1-0.dll\0";
    b[0x340..0x380].fill(0);
    b[0x340..0x340 + module.len()].copy_from_slice(module);
    b[0x302..0x340].fill(0);
    b[0x302..0x302 + symbol.len()].copy_from_slice(symbol);
    b
}

#[test]
fn r257_api_set_pid_tid_are_shared_first_hop_candidates_not_boot() {
    for symbol in [
        b"GetCurrentProcessId\0".as_slice(),
        b"GetCurrentThreadId\0".as_slice(),
    ] {
        let b = r257_processthreads_fixture(symbol);
        let result = audit(&b).unwrap();
        assert_eq!(result.symbols.modules, 2);
        assert_eq!(result.symbols.named, 1);
        assert_eq!(result.recognized_win32_u32_void, 1);
        assert_eq!(result.recognized_win32_bool_handle_bool, 0);
        assert_eq!(result.unresolved_named, 0);
        assert_eq!(result.unresolved_ordinal, 1);
        assert_eq!(result.first_gap.unwrap().module_index, 1);

        let input = TempInput::new(&b);
        let contracts = cli(&input);
        let hop = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
            .arg("first-hop")
            .arg(&input.0)
            .output()
            .unwrap();
        assert_eq!(contracts.status.code(), Some(0));
        assert_eq!(hop.status.code(), Some(0));
        let c = String::from_utf8_lossy(&contracts.stdout);
        let h = String::from_utf8_lossy(&hop.stdout);
        assert!(c.contains("contract_recognized_win32_u32_void 1"), "{c}");
        assert!(c.contains("contract_boot_gate BLOCKED"), "{c}");
        assert!(c.contains("contract_title_executed 0"), "{c}");
        assert!(h.contains("R253_HOST_CANDIDATES=1"), "{h}");
        assert!(h.contains("R253_BOOT_GATE=BLOCKED"), "{h}");
        assert!(!c.contains("GetCurrent") && !h.contains("GetCurrent"));
        assert_eq!(fs::read(&input.0).unwrap(), b);
    }
    println!("R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS");
}

#[test]
fn r257_api_set_id_prototypes_fail_closed_on_module_and_symbol_mutants() {
    use neptune_pe::import_contract::GapReason;
    let source = r257_processthreads_fixture(b"GetCurrentProcessId\0");
    let mut upper = source.clone();
    upper[0x340] = b'A';
    assert_eq!(audit(&upper).unwrap().recognized_win32_u32_void, 1);

    let mut wrong_module = source.clone();
    wrong_module[0x340] = b'x';
    let result = audit(&wrong_module).unwrap();
    assert_eq!(result.recognized_win32_u32_void, 0);
    assert_eq!(
        result.first_gap.unwrap().reason,
        GapReason::UnsupportedModule
    );

    let mut wrong_version = source.clone();
    let contract = b"api-ms-win-core-processthreads-l1-1-0.dll\0";
    let pos = contract.windows(6).position(|w| w == b"l1-1-0").unwrap();
    wrong_version[0x340 + pos + 5] = b'9';
    let result = audit(&wrong_version).unwrap();
    assert_eq!(result.recognized_win32_u32_void, 0);
    assert_eq!(
        result.first_gap.unwrap().reason,
        GapReason::UnsupportedModule
    );

    let mut wrong_symbol = source.clone();
    wrong_symbol[0x302] = b'g';
    let result = audit(&wrong_symbol).unwrap();
    assert_eq!(result.recognized_win32_u32_void, 0);
    assert_eq!(result.first_gap.unwrap().reason, GapReason::UnsupportedName);

    let mut ordinal = source.clone();
    put64(&mut ordinal, 0x2a0, (1u64 << 63) | 7);
    put64(&mut ordinal, 0x2c0, (1u64 << 63) | 7);
    let result = audit(&ordinal).unwrap();
    assert_eq!(result.recognized_win32_u32_void, 0);
    assert_eq!(result.unresolved_ordinal, 2);
    assert_eq!(
        result.first_gap.unwrap().reason,
        GapReason::UnsupportedOrdinal
    );
    assert_eq!(
        source,
        r257_processthreads_fixture(b"GetCurrentProcessId\0")
    );
    println!("R257_APISET_PID_TID_NEGATIVES_PASS");
}

// R264: callback-only observation must use one fully validated symbol scan.
// A second pass can observe a same-sized import name change with identical
// name/ordinal counts and is not a stable read-only source identity.
#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
struct R264ReadCounter {
    src: std::io::Cursor<Vec<u8>>,
    reads_at_zero: usize,
}
#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
impl R264ReadCounter {
    fn new(data: Vec<u8>) -> Self {
        Self {
            src: std::io::Cursor::new(data),
            reads_at_zero: 0,
        }
    }
}
#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
impl std::io::Read for R264ReadCounter {
    fn read(&mut self, out: &mut [u8]) -> std::io::Result<usize> {
        if self.src.position() == 0 && !out.is_empty() {
            self.reads_at_zero += 1;
        }
        std::io::Read::read(&mut self.src, out)
    }
}
#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
impl std::io::Seek for R264ReadCounter {
    fn seek(&mut self, to: std::io::SeekFrom) -> std::io::Result<u64> {
        std::io::Seek::seek(&mut self.src, to)
    }
}

#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
#[test]
fn r264_one_complete_import_scan_for_first_gap_export_advisory() {
    use neptune_pe::import_contract::{audit_import_contracts, probe_first_gap_host_presence};
    let source = r263_fixture_public_unreviewed_export();
    let mut audit_reader = R264ReadCounter::new(source.clone());
    let expected = audit_import_contracts(&mut audit_reader, source.len() as u64)
        .expect("original synthetic contract");
    assert_eq!(expected.symbols.modules, 2);
    assert!(audit_reader.reads_at_zero > 0);
    let audit_header_reads = audit_reader.reads_at_zero;

    let mut probe_reader = R264ReadCounter::new(source.clone());
    let got = probe_first_gap_host_presence(&mut probe_reader, source.len() as u64)
        .expect("original synthetic export existence");
    assert_eq!(got.symbols, expected.symbols);
    assert_eq!(got.first_gap, expected.first_gap);
    assert!(got.reviewed_source_module && got.kernel32_name_present);
    assert_eq!(
        probe_reader.reads_at_zero, audit_header_reads,
        "R264_DOUBLE_IMPORT_SCAN_DETECTED: one-pass host advisory must not replay the import table"
    );
    assert_eq!(*probe_reader.src.get_ref(), source);
    println!("R264_SINGLE_VALIDATED_IMPORT_PASS reads_at_zero={audit_header_reads}");
}

#[cfg(all(target_os = "windows", target_arch = "x86_64"))]
#[test]
fn r264_late_invalid_thunk_still_rejects_before_host_advisory() {
    use neptune_pe::import_contract::probe_first_gap_host_presence;
    let mut source = r263_fixture_public_unreviewed_export();
    put64(&mut source, 0x2e0, (1_u64 << 63) | (1_u64 << 32) | 7);
    let mut reader = R264ReadCounter::new(source.clone());
    assert!(probe_first_gap_host_presence(&mut reader, source.len() as u64).is_err());
    assert_eq!(*reader.src.get_ref(), source);
    println!("R264_LATE_INVALID_IAT_NO_ADVISORY_PASS");
}

#[test]
fn r283_redacted_module_coverage_counts_match_original_fixture() {
    let input = TempInput::new(&fixture());
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("coverage")
        .arg(&input.0)
        .output()
        .unwrap();
    assert_eq!(
        out.status.code(),
        Some(0),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    let text = String::from_utf8_lossy(&out.stdout);
    for expected in [
        "R283_MODULE_COVERAGE_COUNT=2",
        "R283_MODULE index=0 named=1 ordinal=0 reviewed=1 unresolved=0",
        "R283_MODULE index=1 named=0 ordinal=1 reviewed=0 unresolved=1",
        "R283_TOTAL_IMPORTS=2",
        "R283_TOTAL_REVIEWED=1",
        "R283_TOTAL_UNRESOLVED=1",
        "R283_HOTSPOT index=1 unresolved=1",
        "R283_GUEST_EXECUTED=0",
        "R283_BOOT_GATE=BLOCKED",
    ] {
        assert!(text.contains(expected), "missing {expected}: {text}");
    }
    for private_name in ["KERNEL32.dll", "USER32.dll", "GetCurrentProcessId"] {
        assert!(
            !text.contains(private_name),
            "symbol leaked into coverage output"
        );
    }
    println!("R283_BOUNDED_MODULE_COVERAGE_PASS");
}

#[test]
fn r283_coverage_includes_empty_module_and_no_false_hotspot() {
    let mut image = fixture();
    put64(&mut image, 0x2b0, 0);
    put64(&mut image, 0x2e0, 0);
    let input = TempInput::new(&image);
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("coverage")
        .arg(&input.0)
        .output()
        .unwrap();
    assert_eq!(
        out.status.code(),
        Some(0),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    let text = String::from_utf8_lossy(&out.stdout);
    assert!(text.contains("R283_MODULE_COVERAGE_COUNT=2"), "{text}");
    assert!(
        text.contains("R283_MODULE index=1 named=0 ordinal=0 reviewed=0 unresolved=0"),
        "{text}"
    );
    assert!(text.contains("R283_TOTAL_UNRESOLVED=0"), "{text}");
    assert!(text.contains("R283_HOTSPOT=NONE"), "{text}");
    assert!(text.contains("R283_BOOT_GATE=BLOCKED"), "{text}");
    println!("R283_EMPTY_MODULE_NO_BOOT_PASS");
}

#[test]
fn r283_coverage_rejects_late_invalid_ordinal_before_any_partial_output() {
    let mut image = fixture();
    put64(&mut image, 0x2e0, (1u64 << 63) | (1u64 << 32) | 7);
    let input = TempInput::new(&image);
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("coverage")
        .arg(&input.0)
        .output()
        .unwrap();
    assert!(!out.status.success(), "malformed IAT accepted");
    assert!(
        out.stdout.is_empty(),
        "partial coverage exposed on invalid input"
    );
    println!("R283_LATE_INVALID_NO_PARTIAL_COVERAGE_PASS");
}

#[test]
fn r284_triage_counts_host_candidate_and_other_without_leaking_names() {
    let input = TempInput::new(&fixture());
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("triage")
        .arg(&input.0)
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(0), "{out:?}");
    let text = String::from_utf8_lossy(&out.stdout);
    for line in [
        "R284_MODULES=2",
        "R284_WINDOWS_CANDIDATE_MODULES=1",
        "R284_WINDOWS_CANDIDATE_IMPORTS=1",
        "R284_CONSOLE_HLE_CANDIDATE_MODULES=0",
        "R284_CONSOLE_HLE_CANDIDATE_IMPORTS=0",
        "R284_OTHER_MODULES=1",
        "R284_OTHER_IMPORTS=1",
        "R284_UNRESOLVED=1",
        "R284_VERIFIED_GUEST_BINDINGS=0",
        "R284_TITLE_EXECUTED=0",
        "R284_BOOT_GATE=BLOCKED",
    ] {
        assert!(
            text.lines().any(|actual| actual == line),
            "missing {line}: {text}"
        );
    }
    for private in ["KERNEL32.dll", "USER32.dll", "GetCurrentProcessId"] {
        assert!(
            !text.contains(private),
            "module or symbol leaked: {private}"
        );
    }
    println!("R284_HOST_CANDIDATE_REDACTION_PASS");
}

#[test]
fn r284_triage_recognizes_only_exact_console_module_case_insensitively() {
    let mut image = fixture();
    image[0x290..0x29b].copy_from_slice(b"XmEm.dll\0\0\0");
    let input = TempInput::new(&image);
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("triage")
        .arg(&input.0)
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(0), "{out:?}");
    let text = String::from_utf8_lossy(&out.stdout);
    for line in [
        "R284_WINDOWS_CANDIDATE_MODULES=1",
        "R284_WINDOWS_CANDIDATE_IMPORTS=1",
        "R284_CONSOLE_HLE_CANDIDATE_MODULES=1",
        "R284_CONSOLE_HLE_CANDIDATE_IMPORTS=1",
        "R284_OTHER_MODULES=0",
        "R284_OTHER_IMPORTS=0",
        "R284_UNRESOLVED=1",
        "R284_VERIFIED_GUEST_BINDINGS=0",
        "R284_BOOT_GATE=BLOCKED",
    ] {
        assert!(
            text.lines().any(|actual| actual == line),
            "missing {line}: {text}"
        );
    }
    assert!(!text.contains("XmEm.dll"), "untrusted module name leaked");
    println!("R284_CONSOLE_CANDIDATE_NO_BIND_PASS");
}

#[test]
fn r284_triage_empties_are_not_misclassified_or_admitted() {
    let mut image = fixture();
    put64(&mut image, 0x2b0, 0);
    put64(&mut image, 0x2e0, 0);
    let input = TempInput::new(&image);
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("triage")
        .arg(&input.0)
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(0), "{out:?}");
    let text = String::from_utf8_lossy(&out.stdout);
    for line in [
        "R284_MODULES=2",
        "R284_WINDOWS_CANDIDATE_MODULES=1",
        "R284_WINDOWS_CANDIDATE_IMPORTS=1",
        "R284_UNCLASSIFIED_EMPTY_MODULES=1",
        "R284_UNRESOLVED=0",
        "R284_VERIFIED_GUEST_BINDINGS=0",
        "R284_BOOT_GATE=BLOCKED",
    ] {
        assert!(
            text.lines().any(|actual| actual == line),
            "missing {line}: {text}"
        );
    }
    println!("R284_EMPTY_MODULE_NO_ADMISSION_PASS");
}

#[test]
fn r284_triage_rejects_late_bad_import_without_partial_stdout() {
    let mut image = fixture();
    put64(&mut image, 0x2e0, (1u64 << 63) | (1u64 << 32) | 7);
    let input = TempInput::new(&image);
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("triage")
        .arg(&input.0)
        .output()
        .unwrap();
    assert!(!out.status.success(), "late invalid thunk was accepted");
    assert!(
        out.stdout.is_empty(),
        "partial triage leaked on invalid input"
    );
    println!("R284_LATE_INVALID_NO_PARTIAL_TRIAGE_PASS");
}

#[test]
fn r284_near_match_console_name_is_not_a_candidate() {
    let mut image = fixture();
    // Original synthetic fixture only; a suffix must not be accepted.
    image[0x290..0x29b].copy_from_slice(b"XmEm.dllx\0\0");
    let input = TempInput::new(&image);
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("triage")
        .arg(&input.0)
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(0), "{out:?}");
    let text = String::from_utf8_lossy(&out.stdout);
    assert!(
        text.lines()
            .any(|s| s == "R284_CONSOLE_HLE_CANDIDATE_MODULES=0"),
        "{text}"
    );
    assert!(text.lines().any(|s| s == "R284_OTHER_MODULES=1"), "{text}");
    assert!(
        text.lines().any(|s| s == "R284_VERIFIED_GUEST_BINDINGS=0"),
        "{text}"
    );
    assert!(
        text.lines().any(|s| s == "R284_BOOT_GATE=BLOCKED"),
        "{text}"
    );
    println!("R284_CONSOLE_NEAR_MATCH_REJECTED_PASS");
}


#[test]
fn r296_get_process_id_metadata_is_distinct_and_never_binds_guest() {
    // R290's original native synthetic callback already proves the public
    // DWORD WINAPI GetProcessId(HANDLE) ABI for one pinned kernel32 provider.
    // Classification alone MUST NOT grant a title IAT binding.
    let mut source = fixture();
    source[0x302..0x340].fill(0);
    let name = b"GetProcessId\0";
    source[0x302..0x302 + name.len()].copy_from_slice(name);
    let observed = audit(&source).unwrap();
    assert_eq!(observed.symbols.named, 1);
    assert_eq!(observed.symbols.ordinal, 1);
    assert_eq!(observed.recognized_win32_u32_handle, 1);
    assert_eq!(observed.recognized_win32_u32_void, 0);
    assert_eq!(observed.recognized_win32_handle_void, 0);
    assert_eq!(observed.unresolved_named, 0);
    assert_eq!(observed.unresolved_ordinal, 1);
    assert_eq!(observed.module_coverage[0].reviewed, 1);
    assert_eq!(observed.module_coverage[1].unresolved_ordinal, 1);
    let gap = observed.first_gap.unwrap();
    assert_eq!((gap.module_index, gap.thunk_index), (1, 0));
    assert_eq!(gap.reason.label(), "unsupported-ordinal");

    let input = TempInput::new(&source);
    let output = cli(&input);
    assert_eq!(output.status.code(), Some(0));
    let stdout = String::from_utf8_lossy(&output.stdout);
    for required in [
        "contract_recognized_win32_u32_handle 1",
        "contract_recognized_win32_u32_void 0",
        "contract_unresolved_named 0",
        "contract_unresolved_ordinal 1",
        "contract_first_gap module=1 thunk=0 reason=unsupported-ordinal",
        "contract_boot_gate BLOCKED",
        "contract_title_executed 0",
    ] {
        assert!(
            stdout.lines().any(|line| line == required),
            "R296_MISSING_CONTRACT_WITNESS {required}: {stdout}"
        );
    }
    assert!(!stdout.contains("GetProcessId") && !stdout.contains("KERNEL32.dll"));
    assert_eq!(fs::read(&input.0).unwrap(), source);
    println!("R296_HANDLE_TO_PID_CONTRACT_PASS bound=0 title_executed=0");
}

#[test]
fn r296_get_process_id_wrong_name_module_apiset_and_ordinal_fail_closed() {
    let mut original = fixture();
    original[0x302..0x340].fill(0);
    original[0x302..0x302 + b"GetProcessId\0".len()]
        .copy_from_slice(b"GetProcessId\0");

    let mut wrong_case = original.clone();
    wrong_case[0x302] = b'g';

    let mut wrong_module = original.clone();
    wrong_module[0x280] = b'X';

    let mut unreviewed_apiset = original.clone();
    let api_set = b"api-ms-win-core-processthreads-l1-1-0.dll\0";
    put32(&mut unreviewed_apiset, 0x20c, 0x1140);
    unreviewed_apiset[0x340..0x340 + api_set.len()].copy_from_slice(api_set);

    for (label, source, expected_reason) in [
        ("wrong-case", wrong_case, "unsupported-name"),
        ("wrong-module", wrong_module, "unsupported-module"),
        ("unreviewed-api-set", unreviewed_apiset, "unsupported-name"),
    ] {
        let observed = audit(&source).unwrap();
        assert_eq!(
            observed.recognized_win32_u32_handle, 0,
            "R296_FALSE_RECOGNITION {label}"
        );
        assert_eq!(observed.unresolved_named, 1, "R296_GAP_COUNT {label}");
        let gap = observed.first_gap.unwrap();
        assert_eq!((gap.module_index, gap.thunk_index), (0, 0));
        assert_eq!(gap.reason.label(), expected_reason, "{label}");
        let file = TempInput::new(&source);
        let out = cli(&file);
        assert_eq!(out.status.code(), Some(0), "{label}");
        let text = String::from_utf8_lossy(&out.stdout);
        assert!(text.contains("contract_recognized_win32_u32_handle 0"));
        assert!(text.contains("contract_boot_gate BLOCKED"));
        assert!(text.contains("contract_title_executed 0"));
        assert_eq!(fs::read(&file.0).unwrap(), source);
    }

    let mut ordinal = original;
    put64(&mut ordinal, 0x2a0, (1u64 << 63) | 7);
    put64(&mut ordinal, 0x2c0, (1u64 << 63) | 7);
    let observed = audit(&ordinal).unwrap();
    assert_eq!(observed.recognized_win32_u32_handle, 0);
    assert_eq!(observed.symbols.named, 0);
    assert_eq!(observed.symbols.ordinal, 2);
    assert_eq!(observed.unresolved_ordinal, 2);
    let gap = observed.first_gap.unwrap();
    assert_eq!((gap.module_index, gap.thunk_index), (0, 0));
    assert_eq!(gap.reason.label(), "unsupported-ordinal");
    println!("R296_HANDLE_TO_PID_NEGATIVES_PASS cases=4");
}

#[test]
fn r296_late_inconsistent_iat_does_not_publish_a_handle_contract() {
    let mut source = fixture();
    source[0x302..0x340].fill(0);
    source[0x302..0x302 + b"GetProcessId\0".len()]
        .copy_from_slice(b"GetProcessId\0");
    // Break the second descriptor after the first recognized prototype.
    put64(&mut source, 0x2e0, (1u64 << 63) | 9);
    assert!(audit(&source).is_err());
    let file = TempInput::new(&source);
    let out = cli(&file);
    assert_eq!(out.status.code(), Some(2));
    let stdout = String::from_utf8_lossy(&out.stdout);
    assert!(!stdout.contains("contract_recognized_win32_u32_handle"));
    assert!(!stdout.contains("contract_boot_gate"));
    assert_eq!(fs::read(&file.0).unwrap(), source);
    println!("R296_LATE_INVALID_IAT_NO_RECEIPT_PASS");
}
