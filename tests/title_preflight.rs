#![cfg(windows)]

use std::{
    path::{Path, PathBuf},
    process::{Command, Output},
};

fn source_root() -> PathBuf {
    let cwd = std::env::current_dir().expect("R275_TITLE_PREFLIGHT_CWD_UNAVAILABLE");
    assert!(
        cwd.join("Cargo.toml").is_file() && cwd.join("tools/title-preflight.ps1").is_file(),
        "R275_TITLE_PREFLIGHT_SOURCE_ROOT_MISSING"
    );
    cwd
}

fn run_preflight(input: &Path, expected_hash: Option<&str>) -> Output {
    let root = source_root();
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
    let out = run_preflight(&source_root().join("README.md"), None);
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
    let root = source_root();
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

#[test]
fn preflight_rejects_foreign_worktree_execution() {
    // This is the same executable, with only cwd changed. The old
    // compile-time source root made this child falsely report PASS.
    let nonce = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .expect("clock")
        .as_nanos();
    let scratch = std::env::temp_dir().join(format!(
        "neptune-r275-foreign-checkout-{}-{nonce}",
        std::process::id()
    ));
    std::fs::create_dir(&scratch).expect("make owned scratch");
    let child = Command::new(std::env::current_exe().expect("test exe"))
        .args([
            "--exact",
            "native_pe_read_only_preflight_has_a_bound_success_witness",
            "--nocapture",
        ])
        .current_dir(&scratch)
        .output()
        .expect("launch controlled child");
    std::fs::remove_dir(&scratch).expect("remove owned empty scratch");

    let transcript = format!(
        "{}\n{}",
        String::from_utf8_lossy(&child.stdout),
        String::from_utf8_lossy(&child.stderr)
    );
    assert!(
        !child.status.success() && transcript.contains("R275_TITLE_PREFLIGHT_SOURCE_ROOT_MISSING"),
        "R275_FOREIGN_CHECKOUT_FALSE_PASS exit={:?} output={transcript}",
        child.status.code()
    );
    println!("R275_TITLE_PREFLIGHT_FOREIGN_CWD_REJECTED");
}

#[test]
fn preflight_rejects_mismatched_native_cli_sha256() {
    // The executable identity must be checked before any title inspection.
    let root = source_root();
    let cli = env!("CARGO_BIN_EXE_neptune-pe");
    let output = Command::new("pwsh")
        .arg("-NoProfile")
        .arg("-NonInteractive")
        .arg("-File")
        .arg(root.join("tools/title-preflight.ps1"))
        .arg("-RepoRoot")
        .arg(&root)
        .arg("-TargetFile")
        .arg(cli)
        .arg("-CliPath")
        .arg(cli)
        .arg("-ExpectedCliSha256")
        .arg("0000000000000000000000000000000000000000000000000000000000000000")
        .output()
        .expect("PowerShell 7 must launch on the Windows test host");
    assert!(
        !output.status.success(),
        "mismatched CLI digest must fail closed"
    );
    let stderr = String::from_utf8_lossy(&output.stderr);
    assert!(
        stderr.contains("R289_EXPECTED_CLI_SHA256_MISMATCH"),
        "expected specific digest gate, observed: {stderr}"
    );
    assert!(
        !String::from_utf8_lossy(&output.stdout).contains("R243_PREFLIGHT_PASS"),
        "a rejected executable must not receive a success witness"
    );
}

#[test]
fn preflight_accepts_exact_native_cli_sha256() {
    // Positive oracle uses the owner's built binary rather than a fixed build hash.
    let root = source_root();
    let cli = env!("CARGO_BIN_EXE_neptune-pe");
    let quoted_cli = cli.replace(char::from(39), "''");
    let hash = Command::new("pwsh")
        .args(["-NoProfile", "-NonInteractive", "-Command"])
        .arg(format!(
            "(Get-FileHash -LiteralPath '{quoted_cli}' -Algorithm SHA256).Hash"
        ))
        .output()
        .expect("PowerShell must compute the native CLI hash");
    assert_eq!(hash.status.code(), Some(0));
    let expected = String::from_utf8(hash.stdout).expect("ASCII SHA-256");
    let expected = expected.trim();
    assert_eq!(expected.len(), 64);
    let result = Command::new("pwsh")
        .arg("-NoProfile")
        .arg("-NonInteractive")
        .arg("-File")
        .arg(root.join("tools/title-preflight.ps1"))
        .arg("-RepoRoot")
        .arg(&root)
        .arg("-TargetFile")
        .arg(cli)
        .arg("-CliPath")
        .arg(cli)
        .arg("-ExpectedCliSha256")
        .arg(expected)
        .output()
        .expect("PowerShell 7 must launch");
    assert_eq!(
        result.status.code(),
        Some(0),
        "stderr={}",
        String::from_utf8_lossy(&result.stderr)
    );
    let stdout = String::from_utf8_lossy(&result.stdout);
    assert!(stdout.lines().any(|x| x == "R243_PREFLIGHT_PASS"));
    assert!(
        stdout
            .lines()
            .any(|x| x == format!("R243_CLI_SHA256={expected}"))
    );
}
