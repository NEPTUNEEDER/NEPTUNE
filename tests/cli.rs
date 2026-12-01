use std::{path::PathBuf, process::Command};

fn exec(args: &[&str]) -> std::process::Output {
    Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .args(args)
        .output()
        .expect("native process should launch")
}

#[test]
fn cli_version_and_help() {
    let out = exec(&["--version"]);
    assert!(out.status.success());
    assert_eq!(
        String::from_utf8_lossy(&out.stdout).trim(),
        "neptune-pe 0.1.0"
    );
    let out = exec(&["--help"]);
    assert!(out.status.success());
    assert!(String::from_utf8_lossy(&out.stdout).contains("usage: neptune-pe inspect"));
}

#[test]
fn cli_inspects_the_windows_host_executable_without_executing_it() {
    let path = env!("CARGO_BIN_EXE_neptune-pe");
    let out = exec(&["inspect", path]);
    assert_eq!(
        out.status.code(),
        Some(0),
        "stderr={}",
        String::from_utf8_lossy(&out.stderr)
    );
    assert!(String::from_utf8_lossy(&out.stdout).contains("kind exe-machine-amd64-pe32plus"));
    assert!(String::from_utf8_lossy(&out.stdout).contains("sections "));
}

#[test]
fn cli_rejects_a_non_pe_file_with_exit_two() {
    let path = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("Cargo.toml");
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("inspect")
        .arg(path)
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(2));
    assert!(String::from_utf8_lossy(&out.stderr).contains("malformed image: DOS header"));
}

#[test]
fn cli_distinguishes_missing_file_from_malformed_file() {
    let path = std::env::temp_dir().join(format!(
        "neptune-r214-nonexistent-{}-{}.pe",
        std::process::id(),
        env!("CARGO_PKG_VERSION")
    ));
    assert!(!path.exists(), "unexpected fixture already exists");
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("inspect")
        .arg(path)
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(1));
    assert!(String::from_utf8_lossy(&out.stderr).contains("read failed:"));
}

#[test]
fn cli_rejects_wrong_argument_count() {
    let out = exec(&["inspect"]);
    assert_eq!(out.status.code(), Some(2));
}
