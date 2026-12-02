#![cfg(windows)]

use std::{
    fs,
    path::{Path, PathBuf},
    process::{Command, Output},
    time::{SystemTime, UNIX_EPOCH},
};

fn source_root() -> PathBuf {
    let cwd = std::env::current_dir().expect("R275_TITLE_IMPORT_CWD_UNAVAILABLE");
    assert!(
        cwd.join("Cargo.toml").is_file() && cwd.join("tools/title-import-admission.ps1").is_file(),
        "R275_TITLE_IMPORT_SOURCE_ROOT_MISSING"
    );
    cwd
}

fn run(input: &Path, cli: &Path, expected_hash: Option<&str>) -> Output {
    let root = source_root();
    let mut cmd = Command::new("pwsh");
    cmd.arg("-NoProfile")
        .arg("-NonInteractive")
        .arg("-File")
        .arg(root.join("tools/title-import-admission.ps1"))
        .arg("-RepoRoot")
        .arg(root)
        .arg("-CliPath")
        .arg(cli)
        .arg("-TargetFile")
        .arg(input);
    if let Some(hash) = expected_hash {
        cmd.arg("-ExpectedSha256").arg(hash);
    }
    cmd.output().expect("PowerShell 7 must launch")
}

#[test]
fn first_hop_read_only_classification_never_claims_boot() {
    let root = source_root();
    let cli = Path::new(env!("CARGO_BIN_EXE_neptune-pe"));
    let out = run(cli, cli, None);
    assert_eq!(
        out.status.code(),
        Some(0),
        "stderr={}",
        String::from_utf8_lossy(&out.stderr)
    );
    let text = String::from_utf8_lossy(&out.stdout);
    assert!(text.contains("R245_TITLE_EXECUTED=0"), "{text}");
    assert!(text.contains("R245_INPUT_UNCHANGED=1"), "{text}");
    assert!(text.contains("R245_IMPORT_DESCRIPTORS="), "{text}");
    assert!(text.contains("R245_APISET_UNRESOLVED="), "{text}");
    assert!(
        text.contains("R251_SYMBOL_MODULES="),
        "R251_NO_SYMBOL_ADMISSION {text}"
    );
    assert!(
        text.contains("R251_SYMBOL_NAMED="),
        "R251_NO_NAMED_COUNT {text}"
    );
    assert!(
        text.contains("R251_SYMBOL_ORDINAL="),
        "R251_NO_ORDINAL_COUNT {text}"
    );
    assert!(
        text.contains("R251_SYMBOL_TOTAL="),
        "R251_NO_TOTAL_COUNT {text}"
    );
    assert!(
        text.contains("R251_VERIFIED_GUEST_BINDINGS=0"),
        "R251_NO_EXPLICIT_UNBOUND_GATE {text}"
    );
    assert!(text.contains("R245_BOOT_GATE="), "{text}");
    assert!(!text.contains("BOOT_GATE=PASS"), "{text}");
    assert!(!text.contains("import_module "), "{text}");
    assert!(root.join("tools/title-preflight.ps1").exists());
}

#[test]
fn expected_hash_mismatch_rejects_before_admission() {
    let cli = Path::new(env!("CARGO_BIN_EXE_neptune-pe"));
    let out = run(cli, cli, Some(&"0".repeat(64)));
    assert_ne!(out.status.code(), Some(0));
    assert!(String::from_utf8_lossy(&out.stderr).contains("R243_EXPECTED_SHA256_MISMATCH"));
    assert!(!String::from_utf8_lossy(&out.stdout).contains("R245_BOOT_GATE="));
}

#[test]
fn missing_input_never_has_an_admission_witness() {
    let root = source_root();
    let cli = Path::new(env!("CARGO_BIN_EXE_neptune-pe"));
    let input = root.join("r245-no-such-input.exe");
    assert!(!input.exists());
    let out = run(&input, cli, None);
    assert_ne!(out.status.code(), Some(0));
    assert!(String::from_utf8_lossy(&out.stderr).contains("R243_INPUT_MISSING"));
    assert!(!String::from_utf8_lossy(&out.stdout).contains("R245_BOOT_GATE="));
}

#[test]
fn synthetic_imports_classify_four_distinct_first_hop_cases() {
    // The mock only tests the output classifier. It is NOT a PE/loader test.
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("neptune-r245-{}-{nanos}", std::process::id()));
    fs::create_dir(&dir).unwrap();
    struct Cleanup(std::path::PathBuf);
    impl Drop for Cleanup {
        fn drop(&mut self) {
            let _ = fs::remove_dir_all(&self.0);
        }
    }
    let _cleanup = Cleanup(dir.clone());
    let input = dir.join("fixture.exe");
    fs::write(&input, vec![0u8; 512]).unwrap();
    fs::write(dir.join("r245-local-test.dll"), b"not an executable").unwrap();
    let mock = dir.join("mock.cmd");
    fs::write(
        &mock,
        concat!(
            "@echo off\r\n",
            "if \"%~1\"==\"--version\" (\r\n",
            " echo neptune-pe 0.1.0\r\n",
            " exit /b 0\r\n",
            ")\r\n",
            "if \"%~1\"==\"inspect\" (\r\n",
            " echo kind exe-machine-amd64-pe32plus\r\n",
            " echo image_base 0x0000000140000000\r\n",
            " echo entry_rva 0x00001000\r\n",
            " echo sections 1\r\n",
            " exit /b 0\r\n",
            ")\r\n",
            "if \"%~1\"==\"imports\" (\r\n",
            " echo import_module r245-local-test.dll\r\n",
            " echo import_module KERNEL32.dll\r\n",
            " echo import_module api-ms-win-r245-test-l1-1-0.dll\r\n",
            " echo import_module r245-definitely-absent-713f9c.dll\r\n",
            " echo imports_count 4\r\n",
            " exit /b 0\r\n",
            ")\r\n",
            "if \"%~1\"==\"symbols\" (\r\n",
            " echo symbols_modules 4\r\n",
            " echo symbols_named 2\r\n",
            " echo symbols_ordinal 1\r\n",
            " echo symbols_total 3\r\n",
            " echo symbols_executed 0\r\n",
            " exit /b 0\r\n",
            ")\r\n",
            "exit /b 2\r\n"
        ),
    )
    .unwrap();
    let out = run(&input, &mock, None);
    assert_eq!(
        out.status.code(),
        Some(0),
        "stderr={}",
        String::from_utf8_lossy(&out.stderr)
    );
    let text = String::from_utf8_lossy(&out.stdout);
    for witness in [
        "R245_IMPORT_DESCRIPTORS=4",
        "R245_PACKAGE_PHYSICAL=1",
        "R245_SYSTEM32_PHYSICAL=1",
        "R245_APISET_UNRESOLVED=1",
        "R245_MISSING_PHYSICAL=1",
        "R245_INPUT_UNCHANGED=1",
        "R245_TITLE_EXECUTED=0",
        "R245_BOOT_GATE=BLOCKED",
        "R251_SYMBOL_MODULES=4",
        "R251_SYMBOL_NAMED=2",
        "R251_SYMBOL_ORDINAL=1",
        "R251_SYMBOL_TOTAL=3",
        "R251_VERIFIED_GUEST_BINDINGS=0",
        "R251_TITLE_EXECUTED=0",
        "R251_BOOT_GATE=BLOCKED",
    ] {
        assert!(text.contains(witness), "missing {witness}, output={text}");
    }

    // A directory containing every first-hop DLL file still has no verified
    // Xbox ABI/export mapping. Physical presence must never admit title boot.
    let all_present = fs::read_to_string(&mock)
        .unwrap()
        .replace(
            " echo import_module api-ms-win-r245-test-l1-1-0.dll\r\n",
            "",
        )
        .replace(
            " echo import_module r245-definitely-absent-713f9c.dll\r\n",
            "",
        )
        .replace(" echo imports_count 4\r\n", " echo imports_count 2\r\n")
        .replace(" echo symbols_modules 4\r\n", " echo symbols_modules 2\r\n");
    fs::write(&mock, &all_present).unwrap();
    let no_missing = run(&input, &mock, None);
    assert_eq!(
        no_missing.status.code(),
        Some(0),
        "stderr={}",
        String::from_utf8_lossy(&no_missing.stderr)
    );
    let witnessed = String::from_utf8_lossy(&no_missing.stdout);
    for witness in [
        "R245_IMPORT_DESCRIPTORS=2",
        "R245_APISET_UNRESOLVED=0",
        "R245_MISSING_PHYSICAL=0",
        "R245_TITLE_EXECUTED=0",
        "R245_BOOT_GATE=BLOCKED",
        "R251_SYMBOL_MODULES=2",
        "R251_SYMBOL_TOTAL=3",
        "R251_VERIFIED_GUEST_BINDINGS=0",
        "R251_BOOT_GATE=BLOCKED",
    ] {
        assert!(
            witnessed.contains(witness),
            "R247_BOOT_WITHOUT_ABI_GATE_FAIL witness={witness}, output={witnessed}"
        );
    }

    // Negative controls: a mock CLI may print plausible metadata while
    // lying about module count, total, whether execution occurred, or shape.
    // All must be rejected BEFORE any aggregate admission receipt is emitted.
    for (name, original, mutated) in [
        (
            "module-count",
            " echo symbols_modules 2\r\n",
            " echo symbols_modules 3\r\n",
        ),
        (
            "total-mismatch",
            " echo symbols_total 3\r\n",
            " echo symbols_total 4\r\n",
        ),
        (
            "executed",
            " echo symbols_executed 0\r\n",
            " echo symbols_executed 1\r\n",
        ),
        (
            "aggregate-budget",
            " echo symbols_named 2\r\n echo symbols_ordinal 1\r\n echo symbols_total 3\r\n",
            " echo symbols_named 8192\r\n echo symbols_ordinal 1\r\n echo symbols_total 8193\r\n",
        ),
        (
            "extra-line",
            " echo symbols_total 3\r\n",
            " echo symbols_total 3\r\n echo symbols_unexpected 99\r\n",
        ),
    ] {
        let mutant = all_present.replace(original, mutated);
        assert_ne!(mutant, all_present, "R251_MUTANT_NOT_APPLIED {name}");
        fs::write(&mock, mutant).unwrap();
        let refused = run(&input, &mock, None);
        assert_ne!(
            refused.status.code(),
            Some(0),
            "R251_FAIL_OPEN_SYMBOL_MUTANT {name}: {}",
            String::from_utf8_lossy(&refused.stdout)
        );
        assert!(
            String::from_utf8_lossy(&refused.stderr).contains("R251_"),
            "R251_WRONG_REJECTION_BOUNDARY {name}: {}",
            String::from_utf8_lossy(&refused.stderr)
        );
        assert!(
            !String::from_utf8_lossy(&refused.stdout).contains("R251_BOOT_GATE="),
            "R251_FALSE_ADMISSION_WITNESS {name}"
        );
    }
}

#[test]
fn title_import_rejects_foreign_checkout_execution() {
    let scratch = std::env::temp_dir().join(format!("neptune-r275-import-{}", std::process::id()));
    fs::create_dir(&scratch).expect("create owned scratch");
    let child = Command::new(std::env::current_exe().expect("test executable"))
        .args([
            "--exact",
            "first_hop_read_only_classification_never_claims_boot",
            "--nocapture",
        ])
        .current_dir(&scratch)
        .output()
        .expect("launch controlled child");
    fs::remove_dir(&scratch).expect("remove owned scratch");
    let transcript = format!(
        "{}\n{}",
        String::from_utf8_lossy(&child.stdout),
        String::from_utf8_lossy(&child.stderr)
    );
    assert!(
        !child.status.success() && transcript.contains("R275_TITLE_IMPORT_SOURCE_ROOT_MISSING"),
        "R275_TITLE_IMPORT_FALSE_CHECKOUT_PASS exit={:?} output={transcript}",
        child.status.code()
    );
    println!("R275_TITLE_IMPORT_FOREIGN_CWD_REJECTED");
}
