//! R273: exercise the real Windows CI identity entry point under controlled
//! GitHub event variables. No fixture bypasses the tracked-source check.
#![cfg(all(windows, target_arch = "x86_64"))]

use std::{path::PathBuf, process::Command};

// Cargo executes integration tests from the checkout. Never embed the
// compile-time absolute root: a shared Cargo target can contain an executable
// compiled for another NEPTUNE worktree.
fn root() -> PathBuf {
    let cwd = std::env::current_dir().expect("R274_RUNNER_CWD_UNAVAILABLE");
    assert!(
        cwd.join("Cargo.toml").is_file() && cwd.join("tests/ci-identity.ps1").is_file(),
        "R274_RUNNER_SOURCE_ROOT_MISSING"
    );
    cwd
}

fn git_head() -> String {
    let result = Command::new("git")
        .args(["rev-parse", "HEAD"])
        .current_dir(root())
        .output()
        .expect("git must launch");
    assert!(result.status.success(), "git rev-parse failed");
    String::from_utf8(result.stdout)
        .expect("Git SHA ASCII")
        .trim()
        .to_owned()
}

fn rust_version() -> String {
    let result = Command::new("rustc")
        .arg("--version")
        .output()
        .expect("rustc must launch");
    assert!(result.status.success(), "rustc --version failed");
    String::from_utf8(result.stdout)
        .expect("rustc version ASCII")
        .split_whitespace()
        .nth(1)
        .expect("rustc semantic version")
        .to_owned()
}

fn invoke(event: &str, full_ref: &str, ref_name: &str, hosted: bool) -> (Option<i32>, String) {
    let head = git_head();
    let rust = rust_version();
    let result = Command::new("pwsh")
        .args(["-NoProfile", "-NonInteractive", "-File"])
        .arg(root().join("tests/ci-identity.ps1"))
        .args(["-ExpectedCommit", &head, "-ExpectedRustVersion", &rust])
        .env("GITHUB_EVENT_NAME", event)
        .env("GITHUB_REF", full_ref)
        .env("GITHUB_REF_NAME", ref_name)
        .env("GITHUB_ACTIONS", if hosted { "true" } else { "false" })
        .env("GITHUB_SHA", &head)
        .current_dir(root())
        .output()
        .expect("PowerShell 7 must launch");
    let text = format!(
        "{}\n{}",
        String::from_utf8_lossy(&result.stdout),
        String::from_utf8_lossy(&result.stderr)
    );
    (result.status.code(), text)
}

#[test]
fn dispatch_root_matches_runtime_checkout() {
    assert_eq!(
        root(),
        std::env::current_dir().expect("runtime directory"),
        "R274_CROSS_WORKTREE_TEST_BINARY"
    );
    println!("R274_RUNTIME_CHECKOUT_ROOT_PASS");
}

#[test]
fn dispatch_rejects_noncheckout_runtime_cwd() {
    // Launch this same test executable from a directory without project
    // metadata. A compile-time CARGO_MANIFEST_DIR path would falsely pass.
    let scratch =
        std::env::temp_dir().join(format!("neptune-r274-offcheckout-{}", std::process::id()));
    std::fs::create_dir(&scratch).expect("create owned scratch");
    let output = Command::new(std::env::current_exe().expect("test exe"))
        .args([
            "--exact",
            "dispatch_root_matches_runtime_checkout",
            "--nocapture",
        ])
        .current_dir(&scratch)
        .output()
        .expect("run isolated negative child");
    std::fs::remove_dir(&scratch).expect("remove owned scratch");
    assert!(!output.status.success(), "R274_FOREIGN_CWD_FALSE_PASS");
    let transcript = format!(
        "{}\n{}",
        String::from_utf8_lossy(&output.stdout),
        String::from_utf8_lossy(&output.stderr)
    );
    assert!(
        transcript.contains("R274_RUNNER_SOURCE_ROOT_MISSING"),
        "R274_FOREIGN_CWD_WRONG_FAILURE {transcript}"
    );
    println!("R274_NONCHECKOUT_CWD_REJECTED");
}

#[test]
fn dispatch_exact_source_accepts_main_and_named_feature_branch() {
    for (full_ref, ref_name) in [
        ("refs/heads/main", "main"),
        (
            "refs/heads/integration/r273-dispatch-identity-20261202",
            "integration/r273-dispatch-identity-20261202",
        ),
    ] {
        let (exit, output) = invoke("workflow_dispatch", full_ref, ref_name, true);
        assert_eq!(
            exit,
            Some(0),
            "R273_DISPATCH_POSITIVE_EXIT ref={full_ref} {output}"
        );
        assert!(
            output.contains("R273_DISPATCH_CHECKOUT_IDENTITY_PASS")
                && output.contains(&format!("ref={full_ref}")),
            "R273_DISPATCH_SOURCE_OR_REF_WITNESS_MISSING ref={full_ref} {output}"
        );
    }
    println!("R273_DISPATCH_POSITIVE_PASS cases=2");
}

#[test]
fn dispatch_rejects_tag_pr_ref_mismatch_invalid_and_empty_refs() {
    for (full_ref, ref_name) in [
        ("refs/tags/main", "main"),
        ("refs/pull/124/merge", "124/merge"),
        ("refs/heads/main", "other"),
        ("refs/heads/bad..name", "bad..name"),
        ("refs/heads/", ""),
    ] {
        let (exit, output) = invoke("workflow_dispatch", full_ref, ref_name, true);
        assert_eq!(
            exit,
            Some(1),
            "R273_BAD_REF_ACCEPTED ref={full_ref} {output}"
        );
        assert!(
            output.contains("R273_DISPATCH_REF_REJECTED"),
            "R273_BAD_REF_WRONG_FAILURE ref={full_ref} {output}"
        );
    }
    println!("R273_DISPATCH_REF_NEGATIVES_PASS cases=5");
}

#[test]
fn dispatch_without_github_host_authority_is_rejected() {
    let (exit, output) = invoke("workflow_dispatch", "refs/heads/main", "main", false);
    assert_eq!(exit, Some(1), "R273_NONHOST_DISPATCH_ACCEPTED {output}");
    assert!(
        output.contains("R273_DISPATCH_NOT_HOSTED"),
        "R273_NONHOST_DISPATCH_WRONG_FAILURE {output}"
    );
    println!("R273_DISPATCH_NONHOST_NEGATIVE_PASS cases=1");
}

#[test]
fn original_push_identity_path_is_unchanged() {
    let (exit, output) = invoke("push", "refs/heads/main", "main", true);
    assert_eq!(exit, Some(0), "R273_EXISTING_PUSH_REGRESSION {output}");
    assert!(
        output.contains("R231_PUSH_CHECKOUT_IDENTITY_PASS"),
        "R273_EXISTING_PUSH_WITNESS_MISSING {output}"
    );
    println!("R273_PUSH_REGRESSION_PASS");
}
