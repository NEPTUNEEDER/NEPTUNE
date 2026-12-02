#![cfg(windows)]

use std::{
    path::Path,
    process::{Command, Output},
};

fn run_preflight(input: &Path, expected_hash: Option<&str>) -> Output {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let mut command = Command::new("pwsh");
    command
        .arg("-NoProfile")
        .arg("-NonInteractive")
        .arg("-File")
        .arg(root.join("tools/title-preflight.ps1"))
        .arg("-RepoRoot")
        .arg(root)
        .arg("-CliPath")
        .arg(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("-TargetFile")
        .arg(input);
    if let Some(hash) = expected_hash {
        command.arg("-ExpectedSha256").arg(hash);
    }
    command
        .output()
        .expect("PowerShell 7 must launch on the Windows test host")
}

#[test]
fn native_pe_read_only_preflight_has_a_bound_success_witness() {
    let out = run_preflight(Path::new(env!("CARGO_BIN_EXE_neptune-pe")), None);
    assert_eq!(
        out.status.code(),
        Some(0),
        "stderr={}",
        String::from_utf8_lossy(&out.stderr)
    );
    let text = String::from_utf8_lossy(&out.stdout);
    assert!(text.contains("R243_INSPECT_EXIT=0"), "{text}");
    assert!(text.contains("R243_IMPORTS_EXIT=0"), "{text}");
    assert!(text.contains("R243_INPUT_UNCHANGED=1"), "{text}");
    assert!(text.contains("R243_PREFLIGHT_PASS"), "{text}");
    assert!(
        !text.contains("import_module "),
        "do not disclose imported names"
    );
}

#[test]
fn preflight_rejects_a_mismatched_input_identity() {
    let out = run_preflight(
        Path::new(env!("CARGO_BIN_EXE_neptune-pe")),
        Some("0000000000000000000000000000000000000000000000000000000000000000"),
    );
    assert_ne!(out.status.code(), Some(0));
    assert!(
        String::from_utf8_lossy(&out.stderr).contains("R243_EXPECTED_SHA256_MISMATCH"),
        "stderr={}",
        String::from_utf8_lossy(&out.stderr)
    );
}

#[test]
fn preflight_rejects_non_pe_source_without_a_success_witness() {
    let out = run_preflight(
        &Path::new(env!("CARGO_MANIFEST_DIR")).join("README.md"),
        None,
    );
    assert_ne!(out.status.code(), Some(0));
    assert!(
        String::from_utf8_lossy(&out.stderr).contains("R243_INSPECT_FAILED"),
        "stderr={}",
        String::from_utf8_lossy(&out.stderr)
    );
    assert!(!String::from_utf8_lossy(&out.stdout).contains("R243_PREFLIGHT_PASS"));
}

#[test]
fn preflight_rejects_missing_input_without_a_success_witness() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let file = root.join("r243-nonexistent-input.pe");
    assert!(!file.exists());
    let out = run_preflight(&file, None);
    assert_ne!(out.status.code(), Some(0));
    assert!(
        String::from_utf8_lossy(&out.stderr).contains("R243_INPUT_MISSING"),
        "stderr={}",
        String::from_utf8_lossy(&out.stderr)
    );
    assert!(!String::from_utf8_lossy(&out.stdout).contains("R243_PREFLIGHT_PASS"));
}
