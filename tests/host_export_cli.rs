//! R249 host export binding via a known Win64 process service.
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

use std::process::{Command, Stdio};

#[test]
fn r249_typed_host_export_process_id_and_fail_closed_names() {
    let exe = env!("CARGO_BIN_EXE_neptune-pe");
    let child = Command::new(exe)
        .args([
            "probe-host-export",
            "kernel32.dll",
            "GetCurrentProcessId",
            "u32-void",
        ])
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .expect("R249 host CLI child started");
    let expected_pid = child.id();
    let result = child.wait_with_output().expect("R249 child completed");
    assert_eq!(
        result.status.code(),
        Some(0),
        "R249_HOST_BIND_EXIT stderr={}",
        String::from_utf8_lossy(&result.stderr)
    );
    let output = String::from_utf8_lossy(&result.stdout);
    assert_eq!(
        output.trim(),
        format!(
            "R249_WIN32_HOST_EXPORT_PASS pid={expected_pid} module_pinned=true module_released=true"
        ),
        "R249_PROCESS_ID_FIRST_DIFFERENCE"
    );

    let mutants = [
        ["user32.dll", "GetCurrentProcessId", "u32-void"],
        ["kernel32.dll", "GetCurrentProcessID", "u32-void"],
        ["kernel32.dll", "GetCurrentProcessId", "u64-void"],
        ["kernel32.dll", "GetCurrentProcessId", "u32-u32"],
        ["KERNEL32.DLL", "GetCurrentProcessId", "u32-void"],
        ["kernel32.dll", "GetCurrentProcessId ", "u32-void"],
    ];
    for values in mutants {
        let negative = Command::new(exe)
            .arg("probe-host-export")
            .args(values)
            .output()
            .expect("R249 negative child");
        assert_eq!(
            negative.status.code(),
            Some(2),
            "R249_UNREVIEWED_HOST_EXPORT_ACCEPTED {values:?}"
        );
        assert!(
            String::from_utf8_lossy(&negative.stderr)
                .contains("R249_UNSUPPORTED_HOST_EXPORT_NO_BIND"),
            "R249_NEGATIVE_FIRST_DIFFERENCE {values:?}"
        );
    }
    let extra = Command::new(exe)
        .args([
            "probe-host-export",
            "kernel32.dll",
            "GetCurrentProcessId",
            "u32-void",
            "EXTRA",
        ])
        .output()
        .unwrap();
    assert_eq!(extra.status.code(), Some(2));

    println!("R249_REAL_WIN64_HOST_EXPORT_PASS positives=1 negatives=7");
}
