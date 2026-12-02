//! R234 original fixed Win64 indirect service call. No title or SDK bytes.
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

use neptune_pe::native_entry::{
    PAGE_EXECUTE_READ, PAGE_READWRITE, run_verified_synthetic_import_pe,
};

const OPT: usize = 0x98;
const SEC: usize = 0x188;
const CALL: &[u8] = &[
    0x4c, 0x8d, 0x1d, 0xf9, 0x0f, 0x00, 0x00, // lea r11,[rip+0xff9] -> second page
    0x49, 0x8b, 0x03, // mov rax,[r11] -> bound IAT slot
    0x48, 0x83, 0xec, 0x28, // sub rsp,40 -> Win64 shadow and alignment
    0xff, 0xd0, // call rax
    0x48, 0x83, 0xc4, 0x28, // add rsp,40
    0xc3, // ret
];

fn word(b: &mut [u8], at: usize, v: u16) {
    b[at..at + 2].copy_from_slice(&v.to_le_bytes());
}
fn dword(b: &mut [u8], at: usize, v: u32) {
    b[at..at + 4].copy_from_slice(&v.to_le_bytes());
}
fn qword(b: &mut [u8], at: usize, v: u64) {
    b[at..at + 8].copy_from_slice(&v.to_le_bytes());
}
fn original_pe() -> Vec<u8> {
    let mut b = vec![0u8; 0x600];
    b[0..2].copy_from_slice(b"MZ");
    dword(&mut b, 0x3c, 0x80);
    b[0x80..0x84].copy_from_slice(b"PE\0\0");
    word(&mut b, 0x84, 0x8664);
    word(&mut b, 0x86, 2);
    word(&mut b, 0x94, 0xf0);
    word(&mut b, OPT, 0x20b);
    dword(&mut b, OPT + 16, 0x1000);
    qword(&mut b, OPT + 24, 0x1_4000_0000);
    dword(&mut b, OPT + 32, 0x1000);
    dword(&mut b, OPT + 36, 0x200);
    dword(&mut b, OPT + 56, 0x3000);
    dword(&mut b, OPT + 60, 0x200);
    dword(&mut b, OPT + 108, 2); // includes import directory, no other directories
    dword(&mut b, OPT + 120, 0x2040); // import descriptors at .idata+0x40
    dword(&mut b, OPT + 124, 40); // one descriptor plus zero terminator
    b[SEC..SEC + 5].copy_from_slice(b".text");
    dword(&mut b, SEC + 8, 0x200);
    dword(&mut b, SEC + 12, 0x1000);
    dword(&mut b, SEC + 16, 0x200);
    dword(&mut b, SEC + 20, 0x200);
    dword(&mut b, SEC + 36, 0x6000_0020);
    let id = SEC + 40;
    b[id..id + 6].copy_from_slice(b".idata");
    dword(&mut b, id + 8, 0x200);
    dword(&mut b, id + 12, 0x2000);
    dword(&mut b, id + 16, 0x200);
    dword(&mut b, id + 20, 0x400);
    dword(&mut b, id + 36, 0xc000_0040);
    b[0x200..0x200 + CALL.len()].copy_from_slice(CALL);
    // PE32+ image thunks are 8 bytes. Initially both point to the same
    // hint/name record; the host replaces ONLY the private IAT copy.
    qword(&mut b, 0x400, 0x20d0); // IAT[0]
    dword(&mut b, 0x440, 0x20b0); // OriginalFirstThunk / lookup table
    dword(&mut b, 0x44c, 0x2090); // DLL name
    dword(&mut b, 0x450, 0x2000); // FirstThunk / IAT
    b[0x490..0x4a1].copy_from_slice(b"NEPTUNE_HOST.DLL\0");
    qword(&mut b, 0x4b0, 0x20d0); // ILT[0]
    b[0x4d2..0x4e0].copy_from_slice(b"NeptuneSubU32\0");
    b
}
fn reject(mutant: &[u8], label: &str) {
    assert!(
        run_verified_synthetic_import_pe(mutant, 1, 2).is_err(),
        "R234_FIRST_DIFFERENCE accepted {label}"
    );
}

#[test]
fn win64_indirect_import_calls_owned_rust_host_service() {
    let pe = original_pe();
    let pristine = pe.clone();
    let cases = [
        (0, 0),
        (1, 2),
        (u32::MAX, 0),
        (0, u32::MAX),
        (0x1234_5678, 0x1020_3040),
        (0x8000_0000, 0x7fff_ffff),
    ];
    for (a, b) in cases {
        let got = run_verified_synthetic_import_pe(&pe, a, b)
            .expect("R234 known original PE only on physical Windows");
        assert_eq!(
            got.value,
            a.wrapping_sub(b),
            "R234_HOST_ABI_FIRST_DIFFERENCE"
        );
        assert_eq!(got.code_before, PAGE_READWRITE);
        assert_eq!(got.code_after, PAGE_EXECUTE_READ);
        assert_eq!(got.data_after, PAGE_READWRITE);
        assert!(got.bound_iat_nonzero);
        assert!(got.released);
        assert!(
            got.unwind_registered && got.unwind_removed,
            "R249_FUNCTION_TABLE_LIFETIME"
        );
    }
    assert_eq!(pe, pristine, "R234_SRC_MUTATED");
    println!("R234_NATIVE_IMPORT_ABI_PASS cases={}", cases.len());
}

#[test]
fn import_name_and_thunk_mutations_fail_closed() {
    let mut pe = original_pe();
    pe[0x490] = b'X';
    reject(&pe, "unregistered-dll");
    let mut pe = original_pe();
    pe[0x4d2] = b'X';
    reject(&pe, "unregistered-function");
    let mut pe = original_pe();
    qword(&mut pe, 0x4b0, 0x20d2);
    reject(&pe, "thunk-name-mismatch");
    let mut pe = original_pe();
    qword(&mut pe, 0x400, 0);
    reject(&pe, "unbound-iat-source");
    println!("R234_IMPORT_NAME_AND_THUNK_MUTANTS_REJECTED");
}

#[test]
fn invalid_code_and_layout_never_reach_host_callback() {
    let mut pe = original_pe();
    pe[0x200 + 14] ^= 1; // machine-code stack adjustment mutant
    reject(&pe, "unreviewed-caller-opcode");
    let mut pe = original_pe();
    dword(&mut pe, OPT + 16, 0x2010);
    reject(&pe, "non-code-entry");
    let mut pe = original_pe();
    dword(&mut pe, SEC + 36, 0xe000_0020); // section unexpectedly writable
    reject(&pe, "writable-executable-section");
    let mut pe = original_pe();
    pe[0x454] = 1; // descriptor after first entry must be zero
    reject(&pe, "invalid-descriptor-terminator");
    let mut pe = original_pe();
    pe[0x300] = 0xcc; // unreviewed raw code tail
    reject(&pe, "raw-code-tail");
    println!("R234_MACHINE_AND_LAYOUT_MUTANTS_REJECTED");
}

#[test]
fn invalid_input_size_and_import_directory_fail_closed() {
    let mut pe = original_pe();
    pe.pop();
    reject(&pe, "truncated-source");
    let mut pe = original_pe();
    pe.push(0);
    reject(&pe, "unexpected-overlay");
    let mut pe = original_pe();
    dword(&mut pe, OPT + 124, 20);
    reject(&pe, "missing-descriptor-terminator");
    let mut pe = original_pe();
    dword(&mut pe, OPT + 108, 1);
    reject(&pe, "missing-import-directory-count");
    println!("R234_IMPORT_DIRECTORY_BOUNDS_REJECTED");
}

#[test]
fn repeated_bound_pages_are_released() {
    let pe = original_pe();
    const COUNT: u32 = 256;
    for i in 0..COUNT {
        let a = i.wrapping_mul(3);
        let b = i.rotate_left(7);
        let got = run_verified_synthetic_import_pe(&pe, a, b)
            .expect("R234 owned pages release each iteration");
        assert_eq!(
            got.value,
            a.wrapping_sub(b),
            "R234_REPEAT_FIRST_DIFFERENCE={i}"
        );
        assert!(got.released);
        assert!(
            got.unwind_registered && got.unwind_removed,
            "R249_FUNCTION_TABLE_LIFETIME"
        );
        assert_eq!(got.code_after, PAGE_EXECUTE_READ);
        assert_eq!(got.data_after, PAGE_READWRITE);
    }
    println!("R234_PRIVATE_IAT_LIFETIME_PASS iterations={COUNT}");
}

#[test]
fn simultaneous_independent_import_slots_do_not_alias() {
    let pe = original_pe();
    std::thread::scope(|scope| {
        for worker in 0..4u32 {
            let source = &pe;
            scope.spawn(move || {
                for i in 0..32u32 {
                    let a = worker.wrapping_mul(10000).wrapping_add(i);
                    let b = i.rotate_left(worker + 1);
                    let got = run_verified_synthetic_import_pe(source, a, b).unwrap();
                    assert_eq!(got.value, a.wrapping_sub(b));
                    assert!(got.released);
                    assert!(
                        got.unwind_registered && got.unwind_removed,
                        "R249_FUNCTION_TABLE_LIFETIME"
                    );
                }
            });
        }
    });
    println!("R234_INDEPENDENT_IMPORT_PAGES_PASS workers=4 calls=128");
}

#[test]
fn r248_cli_import_boundary_runs_only_reviewed_win64_service() {
    use std::{
        fs::{self, OpenOptions},
        process::Command,
        time::SystemTime,
    };
    struct Cleanup(std::path::PathBuf);
    impl Drop for Cleanup {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }

    let nonce = SystemTime::now()
        .duration_since(SystemTime::UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r248-import-{}-{nonce}.pe",
        std::process::id()
    ));
    let _cleanup = Cleanup(path.clone());
    let original = original_pe();
    let mut file = OpenOptions::new()
        .create_new(true)
        .write(true)
        .open(&path)
        .unwrap();
    use std::io::Write;
    file.write_all(&original).unwrap();
    drop(file);

    let cli = env!("CARGO_BIN_EXE_neptune-pe");
    let cases: [(u32, u32); 6] = [
        (0, 0),
        (1, 2),
        (u32::MAX, 0),
        (0, u32::MAX),
        (0x1234_5678, 0x1020_3040),
        (0x8000_0000, 0x7fff_ffff),
    ];
    for (a, b) in cases {
        let output = Command::new(cli)
            .arg("run-import-verified")
            .arg(&path)
            .arg(a.to_string())
            .arg(b.to_string())
            .output()
            .unwrap();
        assert_eq!(
            output.status.code(),
            Some(0),
            "R248_IMPORTED_WIN64_SERVICE_CHILD_FAIL stderr={}",
            String::from_utf8_lossy(&output.stderr)
        );
        let stdout = String::from_utf8_lossy(&output.stdout);
        assert!(
            stdout.contains(&format!(
                "R248_REVIEWED_IMPORT_NATIVE_PASS value={}",
                a.wrapping_sub(b)
            )),
            "R248_HOST_ORACLE_FIRST_DIFFERENCE {stdout}"
        );
        assert!(
            stdout
                .contains("code_before=4 code_after=32 data_after=4 bound_iat=true released=true"),
            "R248_OWNERSHIP_FIRST_DIFFERENCE {stdout}"
        );
    }
    assert_eq!(fs::read(&path).unwrap(), original, "R248_SOURCE_MUTATED");

    let unknown = Command::new(cli)
        .arg("run-import-verified")
        .arg(cli)
        .arg("1")
        .arg("2")
        .output()
        .unwrap();
    assert_eq!(unknown.status.code(), Some(2));
    assert!(
        String::from_utf8_lossy(&unknown.stderr)
            .contains("R248_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION")
    );

    let bad_args = Command::new(cli)
        .arg("run-import-verified")
        .arg(&path)
        .arg("4294967296")
        .arg("2")
        .output()
        .unwrap();
    assert_eq!(bad_args.status.code(), Some(2));
    assert!(String::from_utf8_lossy(&bad_args.stderr).contains("R248_INVALID_U32_ARGUMENT"));

    let mut mutant = original.clone();
    mutant[0x490] = b'X';
    fs::write(&path, &mutant).unwrap();
    let rejected = Command::new(cli)
        .arg("run-import-verified")
        .arg(&path)
        .arg("1")
        .arg("2")
        .output()
        .unwrap();
    assert_eq!(rejected.status.code(), Some(2));
    assert!(
        String::from_utf8_lossy(&rejected.stderr).contains("R248_UNREVIEWED_IMPORT_NO_EXECUTION")
    );

    let mut opcode = original.clone();
    opcode[0x200 + 14] ^= 1;
    fs::write(&path, &opcode).unwrap();
    let rejected = Command::new(cli)
        .arg("run-import-verified")
        .arg(&path)
        .arg("1")
        .arg("2")
        .output()
        .unwrap();
    assert_eq!(rejected.status.code(), Some(2));
    assert!(
        String::from_utf8_lossy(&rejected.stderr).contains("R248_UNREVIEWED_IMPORT_NO_EXECUTION")
    );

    assert_eq!(
        fs::read(&path).unwrap(),
        opcode,
        "R248_MUTANT_SOURCE_MUTATED"
    );
    println!("R248_CLI_WIN64_IMPORT_ABI_PASS cases=6 negatives=4");
}

#[test]
fn r249_cli_has_live_unwind_metadata_and_removes_it_before_release() {
    use std::{fs, path::PathBuf, process::Command, time::SystemTime};
    struct Scratch(PathBuf);
    impl Drop for Scratch {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let nonce = SystemTime::now()
        .duration_since(SystemTime::UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r249-unwind-{}-{nonce}.pe",
        std::process::id()
    ));
    let _scratch = Scratch(path.clone());
    let original = original_pe();
    fs::write(&path, &original).unwrap();
    let run = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("run-import-verified")
        .arg(&path)
        .arg("1")
        .arg("2")
        .output()
        .expect("R249 child process");
    assert_eq!(run.status.code(), Some(0), "R249_CHILD_FAIL");
    let output = String::from_utf8_lossy(&run.stdout);
    assert!(
        output.contains("unwind_registered=true unwind_removed=true"),
        "R249_UNWIND_LOOKUP_NOT_VERIFIED: {output}"
    );
    assert_eq!(fs::read(&path).unwrap(), original, "R249_SOURCE_MUTATED");
    println!("R249_NATIVE_UNWIND_REGISTRATION_PASS");
}

#[test]
fn r250_cli_reconstructs_native_prolog_body_and_epilog() {
    use std::{fs, process::Command, time::SystemTime};
    let nonce = SystemTime::now()
        .duration_since(SystemTime::UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r250-context-{}-{nonce}.pe",
        std::process::id()
    ));
    struct Scratch(std::path::PathBuf);
    impl Drop for Scratch {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let _scratch = Scratch(path.clone());
    let original = original_pe();
    fs::write(&path, &original).unwrap();
    let run = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("run-import-verified")
        .arg(&path)
        .arg("19")
        .arg("7")
        .output()
        .expect("R250 original Win64 child");
    assert_eq!(
        run.status.code(),
        Some(0),
        "R250_NATIVE_CHILD_FAIL stderr={}",
        String::from_utf8_lossy(&run.stderr)
    );
    let output = String::from_utf8_lossy(&run.stdout);
    assert!(
        output.contains(
            "virtual_unwind_prolog=true virtual_unwind_body=true virtual_unwind_epilog=true"
        ),
        "R250_VIRTUAL_UNWIND_NOT_VERIFIED: {output}"
    );
    assert!(
        output.contains("value=12"),
        "R250_CALLBACK_VALUE_DRIFT: {output}"
    );
    assert_eq!(fs::read(&path).unwrap(), original, "R250_SOURCE_MUTATED");
    println!("R250_NATIVE_VIRTUAL_UNWIND_PASS cases=3");
}
