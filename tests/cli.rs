use std::{path::PathBuf, process::Command};

fn source_root() -> PathBuf {
    let cwd = std::env::current_dir().expect("R275_CLI_CWD_UNAVAILABLE");
    assert!(
        cwd.join("Cargo.toml").is_file() && cwd.join("tests/cli.rs").is_file(),
        "R275_CLI_SOURCE_ROOT_MISSING"
    );
    cwd
}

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
    let path = source_root().join("Cargo.toml");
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

#[test]
fn cli_inspects_a_128_mib_file_and_rejects_mutated_magic() {
    use std::{
        fs::{self, File, OpenOptions},
        io::{Read, Seek, SeekFrom, Write},
    };
    struct Cleanup(std::path::PathBuf);
    impl Drop for Cleanup {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }

    let exe = env!("CARGO_BIN_EXE_neptune-pe");
    let path = std::env::temp_dir().join(format!(
        "neptune-r218-cli-large-{}-{}.tmp",
        std::process::id(),
        env!("CARGO_PKG_VERSION")
    ));
    let _cleanup = Cleanup(path.clone());
    let mut input = File::open(exe).unwrap();
    let mut prefix = Vec::new();
    std::io::Read::by_ref(&mut input)
        .take(1024 * 1024)
        .read_to_end(&mut prefix)
        .unwrap();
    assert!(prefix.len() >= 512);

    let mut output = OpenOptions::new()
        .read(true)
        .write(true)
        .create_new(true)
        .open(&path)
        .unwrap();
    output.set_len(128 * 1024 * 1024).unwrap();
    output.write_all(&prefix).unwrap();
    output.flush().unwrap();

    let good = Command::new(exe)
        .arg("inspect")
        .arg(&path)
        .output()
        .unwrap();
    assert_eq!(
        good.status.code(),
        Some(0),
        "stderr={}",
        String::from_utf8_lossy(&good.stderr)
    );
    assert!(String::from_utf8_lossy(&good.stdout).contains("kind exe-machine-amd64-pe32plus"));

    output.seek(SeekFrom::Start(0)).unwrap();
    output.write_all(b"XX").unwrap();
    output.flush().unwrap();
    let bad = Command::new(exe)
        .arg("inspect")
        .arg(&path)
        .output()
        .unwrap();
    assert_eq!(bad.status.code(), Some(2));
    assert!(String::from_utf8_lossy(&bad.stderr).contains("malformed image: DOS header"));
}

#[test]
fn cli_imports_uses_native_file_bytes_without_executing_target() {
    let path = env!("CARGO_BIN_EXE_neptune-pe");
    let out = exec(&["imports", path]);
    assert_eq!(
        out.status.code(),
        Some(0),
        "native import scan stderr={}",
        String::from_utf8_lossy(&out.stderr)
    );
    let stdout = String::from_utf8_lossy(&out.stdout);
    assert!(stdout.contains("imports_count "), "missing import count");
    assert!(
        !stdout.contains(path),
        "must not print private absolute path"
    );
}
#[test]
fn cli_imports_refuses_non_pe_without_running_it() {
    let source = source_root().join("README.md");
    let out = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("imports")
        .arg(source)
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(2));
    assert!(String::from_utf8_lossy(&out.stderr).contains("malformed image: DOS header"));
}

#[test]
fn cli_rejects_foreign_checkout_execution() {
    let scratch = std::env::temp_dir().join(format!("neptune-r275-cli-{}", std::process::id()));
    std::fs::create_dir(&scratch).expect("create owned scratch");
    let child = Command::new(std::env::current_exe().expect("test executable"))
        .args([
            "--exact",
            "cli_rejects_a_non_pe_file_with_exit_two",
            "--nocapture",
        ])
        .current_dir(&scratch)
        .output()
        .expect("launch controlled child");
    std::fs::remove_dir(&scratch).expect("remove owned scratch");
    let transcript = format!(
        "{}\n{}",
        String::from_utf8_lossy(&child.stdout),
        String::from_utf8_lossy(&child.stderr)
    );
    assert!(
        !child.status.success() && transcript.contains("R275_CLI_SOURCE_ROOT_MISSING"),
        "R275_CLI_FALSE_CHECKOUT_PASS exit={:?} output={transcript}",
        child.status.code()
    );
    println!("R275_CLI_FOREIGN_CWD_REJECTED");
}
