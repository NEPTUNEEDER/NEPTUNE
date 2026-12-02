#![cfg(windows)]

use std::{
    fs,
    path::Path,
    process::{Command, Output},
    time::{SystemTime, UNIX_EPOCH},
};

fn run(input: &Path, cli: &Path, expected_hash: Option<&str>) -> Output {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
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
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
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
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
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
        .replace(" echo imports_count 4\r\n", " echo imports_count 2\r\n");
    fs::write(&mock, all_present).unwrap();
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
    ] {
        assert!(
            witnessed.contains(witness),
            "R247_BOOT_WITHOUT_ABI_GATE_FAIL witness={witness}, output={witnessed}"
        );
    }
}
