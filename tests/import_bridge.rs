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

const R249_ORDINAL_77: u64 = 0x8000_0000_0000_004d;

fn r249_original_ordinal_pe() -> Vec<u8> {
    let mut pe = original_pe();
    // PE32+ import-by-ordinal uses bit 63 and the low 16 bits for #77.
    // These are authored synthetic ILT and IAT values, not title data.
    qword(&mut pe, 0x400, R249_ORDINAL_77);
    qword(&mut pe, 0x4b0, R249_ORDINAL_77);
    pe
}

#[test]
fn r249_ordinal77_calls_owned_win64_host_callback() {
    use neptune_pe::native_entry::run_verified_synthetic_ordinal_import_pe;
    let source = r249_original_ordinal_pe();
    let pristine = source.clone();
    let cases = [
        (0, 0),
        (1, 2),
        (u32::MAX, 0),
        (0, u32::MAX),
        (0x1234_5678, 0xfedc_ba98),
        (0x8000_0000, 0x7fff_ffff),
    ];
    for (a, b) in cases {
        let observed = run_verified_synthetic_ordinal_import_pe(&source, a, b)
            .expect("R249 known original ordinal-77 image must execute on Windows");
        let expected = (a ^ b).wrapping_add(0x1357_9bdf);
        assert_eq!(
            observed.value, expected,
            "R249_ORDINAL_ABI_FIRST_DIFFERENCE a={a:x} b={b:x}"
        );
        assert_eq!(observed.code_before, PAGE_READWRITE);
        assert_eq!(observed.code_after, PAGE_EXECUTE_READ);
        assert_eq!(observed.data_after, PAGE_READWRITE);
        assert!(observed.bound_iat_nonzero);
        assert!(
            observed.unwind_registered,
            "R249_ORDINAL_UNWIND_NOT_REGISTERED"
        );
        assert!(observed.unwind_removed, "R249_ORDINAL_UNWIND_STILL_LIVE");
        assert!(observed.released);
    }
    assert_eq!(source, pristine, "R249_ORDINAL_INPUT_MUTATED");
    println!("R249_NATIVE_ORDINAL_77_ABI_PASS cases={}", cases.len());
}

#[test]
fn r249_unregistered_ordinals_and_wrong_imports_fail_closed() {
    use neptune_pe::native_entry::run_verified_synthetic_ordinal_import_pe;
    let original = r249_original_ordinal_pe();
    let mut invalid = Vec::new();
    let mut pe = original.clone();
    qword(&mut pe, 0x400, 0x8000_0000_0000_004e);
    invalid.push(("iat-ordinal-78", pe));
    let mut pe = original.clone();
    qword(&mut pe, 0x4b0, 0x8000_0000_0000_004e);
    invalid.push(("ilt-ordinal-78", pe));
    let mut pe = original.clone();
    qword(&mut pe, 0x400, 0x8000_0001_0000_004d);
    invalid.push(("reserved-ordinal-bits", pe));
    let mut pe = original.clone();
    pe[0x490] ^= 1;
    invalid.push(("unregistered-provider", pe));
    let mut pe = original.clone();
    pe[0x200 + 14] ^= 1;
    invalid.push(("modified-machine-code", pe));
    let mut pe = original.clone();
    pe.push(0);
    invalid.push(("unexpected-overlay", pe));
    invalid.push(("name-import-is-not-ordinal", original_pe()));
    for (label, source) in &invalid {
        assert!(
            run_verified_synthetic_ordinal_import_pe(source, 19, 5).is_err(),
            "R249_UNREGISTERED_ORDINAL_ACCEPTED {label}"
        );
    }
    assert_eq!(original, r249_original_ordinal_pe());
    println!("R249_ORDINAL_MUTANTS_REJECTED cases={}", invalid.len());
}

#[test]
fn r249_cli_runs_only_verified_ordinal_service() {
    use std::{
        fs::{self, OpenOptions},
        io::Write,
        process::Command,
        time::{SystemTime, UNIX_EPOCH},
    };
    struct Remove(std::path::PathBuf);
    impl Drop for Remove {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }

    let nonce = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r249-ordinal-{}-{nonce}.pe",
        std::process::id()
    ));
    let _remove = Remove(path.clone());
    let original = r249_original_ordinal_pe();
    let mut f = OpenOptions::new()
        .create_new(true)
        .write(true)
        .open(&path)
        .unwrap();
    f.write_all(&original).unwrap();
    drop(f);
    let cli = env!("CARGO_BIN_EXE_neptune-pe");
    let cases = [
        (0u32, 0u32),
        (1, 2),
        (u32::MAX, 0),
        (0, u32::MAX),
        (0x1234_5678, 0xfedc_ba98),
        (0x8000_0000, 0x7fff_ffff),
    ];
    for (a, b) in cases {
        let result = Command::new(cli)
            .arg("run-ordinal-verified")
            .arg(&path)
            .arg(a.to_string())
            .arg(b.to_string())
            .output()
            .unwrap();
        assert_eq!(
            result.status.code(),
            Some(0),
            "R249_NATIVE_CLI_FAILED stderr={}",
            String::from_utf8_lossy(&result.stderr)
        );
        let stdout = String::from_utf8_lossy(&result.stdout);
        assert!(
            stdout.contains(&format!(
                "R249_REVIEWED_ORDINAL_NATIVE_PASS value={}",
                (a ^ b).wrapping_add(0x1357_9bdf)
            )),
            "R249_CLI_FIRST_DIFFERENCE {stdout}"
        );
        assert!(
            stdout
                .contains("code_before=4 code_after=32 data_after=4 bound_iat=true released=true unwind_registered=true unwind_removed=true"),
            "R249_CLI_OWNERSHIP_OR_UNWIND_DRIFT {stdout}"
        );
    }
    assert_eq!(fs::read(&path).unwrap(), original, "R249_CLI_INPUT_MUTATED");

    let rejects = [
        (
            "run-import-verified",
            original.clone(),
            "R248_UNREVIEWED_IMPORT_NO_EXECUTION",
        ),
        (
            "run-ordinal-verified",
            original_pe(),
            "R249_UNREVIEWED_ORDINAL_NO_EXECUTION",
        ),
    ];
    for (command, bytes, marker) in rejects {
        fs::write(&path, bytes).unwrap();
        let out = Command::new(cli)
            .arg(command)
            .arg(&path)
            .arg("19")
            .arg("5")
            .output()
            .unwrap();
        assert_eq!(
            out.status.code(),
            Some(2),
            "R249_CLI_CROSS_VARIANT_ACCEPTED"
        );
        assert!(
            String::from_utf8_lossy(&out.stderr).contains(marker),
            "R249_CLI_CROSS_VARIANT_WRONG_ERROR"
        );
    }
    let mut bad = original.clone();
    qword(&mut bad, 0x400, 0x8000_0000_0000_004e);
    fs::write(&path, bad).unwrap();
    let out = Command::new(cli)
        .arg("run-ordinal-verified")
        .arg(&path)
        .arg("19")
        .arg("5")
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(2));
    assert!(String::from_utf8_lossy(&out.stderr).contains("R249_UNREVIEWED_ORDINAL_NO_EXECUTION"));
    fs::write(&path, &original).unwrap();
    let invalid = Command::new(cli)
        .arg("run-ordinal-verified")
        .arg(&path)
        .arg("4294967296")
        .arg("1")
        .output()
        .unwrap();
    assert_eq!(invalid.status.code(), Some(2));
    assert!(String::from_utf8_lossy(&invalid.stderr).contains("R249_INVALID_U32_ARGUMENT"));
    let unrelated = Command::new(cli)
        .arg("run-ordinal-verified")
        .arg(cli)
        .arg("1")
        .arg("2")
        .output()
        .unwrap();
    assert_eq!(unrelated.status.code(), Some(2));
    assert!(
        String::from_utf8_lossy(&unrelated.stderr)
            .contains("R249_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION")
    );
    assert_eq!(fs::read(&path).unwrap(), original);
    println!("R249_CLI_ORDINAL_SERVICE_PASS positives=6 negatives=5");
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

// R250 original two-slot PE. IAT[0]/ILT[0] remain named, while slot 1
// uses synthetic ordinal #77. This data never contains game code.
const R250_DUAL_CALL: [u8; 55] = [
    0x48, 0x83, 0xec, 0x38, // sub rsp,56
    0x48, 0x89, 0x4c, 0x24, 0x20, // save rcx
    0x48, 0x89, 0x54, 0x24, 0x28, // save rdx
    0x48, 0x8b, 0x05, 0xeb, 0x0f, 0x00, 0x00, // [RIP+0xfeb] = IAT[0]
    0xff, 0xd0, // call named
    0x89, 0x44, 0x24, 0x30, // save eax
    0x48, 0x8b, 0x4c, 0x24, 0x20, // restore rcx
    0x48, 0x8b, 0x54, 0x24, 0x28, // restore rdx
    0x48, 0x8b, 0x05, 0xdc, 0x0f, 0x00, 0x00, // [RIP+0xfdc] = IAT[1]
    0xff, 0xd0, // call ordinal
    0x03, 0x44, 0x24, 0x30, // add eax, saved
    0x48, 0x83, 0xc4, 0x38, // restore rsp
    0xc3,
];

fn r250_original_dual_pe() -> Vec<u8> {
    let mut pe = original_pe();
    pe[0x200..0x200 + R250_DUAL_CALL.len()].copy_from_slice(&R250_DUAL_CALL);
    qword(&mut pe, 0x408, R249_ORDINAL_77); // on-disk IAT[1]
    qword(&mut pe, 0x4b8, R249_ORDINAL_77); // on-disk ILT[1]
    pe
}

#[test]
fn r250_dual_name_and_ordinal_bind_and_call_on_win64() {
    use neptune_pe::native_entry::run_verified_synthetic_dual_import_pe;
    let original = r250_original_dual_pe();
    let before = original.clone();
    let mut cursor = std::io::Cursor::new(original.as_slice());
    let symbols = neptune_pe::import_scan::scan_import_symbols(&mut cursor, original.len() as u64)
        .expect("R250 source must have two valid imported symbols");
    assert_eq!((symbols.modules, symbols.named, symbols.ordinal), (1, 1, 1));

    let cases = [
        (0, 0),
        (1, 2),
        (u32::MAX, 0),
        (0, u32::MAX),
        (0x1234_5678, 0xfedc_ba98),
        (0x8000_0000, 0x7fff_ffff),
    ];
    for (a, b) in cases {
        let result = run_verified_synthetic_dual_import_pe(&original, a, b)
            .expect("R250 original two-service PE must run on Windows");
        let named = a.wrapping_sub(b);
        let ordinal = (a ^ b).wrapping_add(0x1357_9bdf_u32);
        assert_eq!(
            result.value,
            named.wrapping_add(ordinal),
            "R250_TWO_CALLBACK_FIRST_DIFFERENCE a={a:x} b={b:x}"
        );
        assert_eq!(result.code_before, PAGE_READWRITE);
        assert_eq!(result.code_after, PAGE_EXECUTE_READ);
        assert_eq!(result.data_after, PAGE_READWRITE);
        assert!(result.bound_iat_nonzero);
        assert!(result.released);
        assert!(result.unwind_registered && result.unwind_removed);
        assert!(
            result.virtual_unwind_prolog
                && result.virtual_unwind_body
                && result.virtual_unwind_epilog,
            "R250_DUAL_VIRTUAL_UNWIND_CONTEXT_UNVERIFIED"
        );
    }
    assert_eq!(original, before, "R250_SOURCE_MUTATED");
    println!("R250_TWO_IMPORT_WIN64_ABI_PASS cases={}", cases.len());
}

#[test]
fn r250_two_import_admission_is_all_or_none() {
    use neptune_pe::native_entry::{
        run_verified_synthetic_dual_import_pe, run_verified_synthetic_import_pe,
        run_verified_synthetic_ordinal_import_pe,
    };
    let original = r250_original_dual_pe();
    let mut rejects = Vec::new();
    let mut b = original.clone();
    qword(&mut b, 0x408, 0);
    rejects.push(("missing-second-iat", b));
    let mut b = original.clone();
    qword(&mut b, 0x4b8, 0);
    rejects.push(("missing-second-ilt", b));
    let mut b = original.clone();
    qword(&mut b, 0x408, 0x8000_0000_0000_004e);
    rejects.push(("iat-ordinal-78", b));
    let mut b = original.clone();
    qword(&mut b, 0x4b8, 0x8000_0000_0000_004e);
    rejects.push(("ilt-ordinal-78", b));
    let mut b = original.clone();
    qword(&mut b, 0x400, 0);
    rejects.push(("missing-named-iat", b));
    let mut b = original.clone();
    qword(&mut b, 0x4b0, R249_ORDINAL_77);
    rejects.push(("wrong-named-ilt", b));
    let mut b = original.clone();
    b[0x490] = b'X';
    rejects.push(("unknown-provider", b));
    let mut b = original.clone();
    b[0x4d2] = b'X';
    rejects.push(("unknown-named-symbol", b));
    let mut b = original.clone();
    b[0x200 + 44] ^= 1;
    rejects.push(("modified-second-call", b));
    let mut b = original.clone();
    qword(&mut b, 0x4c0, R249_ORDINAL_77);
    rejects.push(("unexpected-third-lookup", b));
    let mut b = original.clone();
    b.push(0);
    rejects.push(("unreviewed-overlay", b));
    rejects.push(("old-name-only-image", original_pe()));
    rejects.push(("old-ordinal-only-image", r249_original_ordinal_pe()));
    for (label, source) in &rejects {
        assert!(
            run_verified_synthetic_dual_import_pe(source, 19, 5).is_err(),
            "R250_PARTIAL_OR_UNKNOWN_IMPORT_ADMITTED {label}"
        );
    }
    assert!(run_verified_synthetic_import_pe(&original, 19, 5).is_err());
    assert!(run_verified_synthetic_ordinal_import_pe(&original, 19, 5).is_err());
    assert_eq!(original, r250_original_dual_pe());
    println!(
        "R250_TWO_IMPORT_MUTANTS_REJECTED cases={}",
        rejects.len() + 2
    );
}

#[test]
fn r250_cli_executes_only_complete_reviewed_dual_imports() {
    use std::{
        fs,
        io::Write,
        process::Command,
        time::{SystemTime, UNIX_EPOCH},
    };
    struct Remove(std::path::PathBuf);
    impl Drop for Remove {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let nonce = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r250-two-import-{}-{nonce}.pe",
        std::process::id()
    ));
    let _remove = Remove(path.clone());
    let original = r250_original_dual_pe();
    fs::OpenOptions::new()
        .create_new(true)
        .write(true)
        .open(&path)
        .unwrap()
        .write_all(&original)
        .unwrap();
    let cli = env!("CARGO_BIN_EXE_neptune-pe");
    let cases = [
        (0u32, 0u32),
        (1, 2),
        (u32::MAX, 0),
        (0, u32::MAX),
        (0x1234_5678, 0xfedc_ba98),
        (0x8000_0000, 0x7fff_ffff),
    ];
    for (a, b) in cases {
        let out = Command::new(cli)
            .arg("run-dual-verified")
            .arg(&path)
            .arg(a.to_string())
            .arg(b.to_string())
            .output()
            .unwrap();
        assert_eq!(
            out.status.code(),
            Some(0),
            "R250_CLI_CHILD_FAILED stderr={}",
            String::from_utf8_lossy(&out.stderr)
        );
        let output = String::from_utf8_lossy(&out.stdout);
        let value = a
            .wrapping_sub(b)
            .wrapping_add((a ^ b).wrapping_add(0x1357_9bdf));
        assert!(
            output.contains(&format!("R250_REVIEWED_DUAL_NATIVE_PASS value={value}")),
            "R250_CLI_VALUE_DRIFT {output}"
        );
        assert!(output.contains("code_before=4 code_after=32 data_after=4 bound_iat=true released=true unwind_registered=true unwind_removed=true"),
            "R250_CLI_WX_UNWIND_OR_RELEASE_DRIFT {output}");
    }
    assert_eq!(fs::read(&path).unwrap(), original);
    let mut negative_cases = 0usize;
    for command in ["run-import-verified", "run-ordinal-verified"] {
        let out = Command::new(cli)
            .arg(command)
            .arg(&path)
            .arg("19")
            .arg("5")
            .output()
            .unwrap();
        assert_eq!(
            out.status.code(),
            Some(2),
            "R250_CROSS_VARIANT_ACCEPTED {command}"
        );
        negative_cases += 1;
    }
    let mut bad = original.clone();
    qword(&mut bad, 0x408, 0);
    fs::write(&path, &bad).unwrap();
    let out = Command::new(cli)
        .arg("run-dual-verified")
        .arg(&path)
        .arg("19")
        .arg("5")
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(2));
    assert!(String::from_utf8_lossy(&out.stderr).contains("R250_UNREVIEWED_DUAL_NO_EXECUTION"));
    assert_eq!(fs::read(&path).unwrap(), bad);
    negative_cases += 1;
    fs::write(&path, &original).unwrap();
    let out = Command::new(cli)
        .arg("run-dual-verified")
        .arg(&path)
        .arg("4294967296")
        .arg("1")
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(2));
    assert!(String::from_utf8_lossy(&out.stderr).contains("R250_INVALID_U32_ARGUMENT"));
    negative_cases += 1;
    let out = Command::new(cli)
        .arg("run-dual-verified")
        .arg(cli)
        .arg("19")
        .arg("5")
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(2));
    assert!(
        String::from_utf8_lossy(&out.stderr)
            .contains("R250_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION")
    );
    negative_cases += 1;
    assert_eq!(fs::read(&path).unwrap(), original);
    println!(
        "R250_CLI_TWO_IMPORT_PASS positives={} negatives={negative_cases}",
        cases.len()
    );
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

// R250 independent Windows-host IAT fixture. Original bytes, never from a title.
fn r250_win32_pe() -> Vec<u8> {
    let mut b = original_pe();
    b[0x490..0x4a1].fill(0);
    b[0x490..0x49d].copy_from_slice(b"KERNEL32.DLL\0");
    b[0x4d2..0x4e6].copy_from_slice(b"GetCurrentProcessId\0");
    b
}

#[test]
fn r250_native_win32_export_through_exact_synthetic_iat() {
    let source = r250_win32_pe();
    let preserved = source.clone();
    let got = neptune_pe::host_export::run_verified_win32_import_pe(&source)
        .expect("R250 fixed guest Win64 caller and OS export");
    assert_eq!(
        got.value,
        std::process::id(),
        "R250_WIN32_PID_FIRST_DIFFERENCE"
    );
    assert_eq!(got.code_before, PAGE_READWRITE);
    assert_eq!(got.code_after, PAGE_EXECUTE_READ);
    assert_eq!(got.data_after, PAGE_READWRITE);
    assert!(got.bound_iat_nonzero && got.released);
    assert!(got.unwind_registered && got.unwind_removed);
    assert_eq!(source, preserved, "R250_SOURCE_MUTATED");
    println!("R250_WIN32_HOST_IAT_NATIVE_PASS");
}

#[test]
fn r250_unreviewed_module_symbol_thunk_and_code_never_execute() {
    let original = r250_win32_pe();
    for (location, value, name) in [
        (0x490, b'X', "unreviewed-module"),
        (0x4d2, b'X', "unreviewed-symbol"),
        (0x400, 0u8, "wrong-iat"),
        (0x4b0, 0u8, "wrong-lookup"),
        (0x200 + 14, 0u8, "unreviewed-opcode"),
        (0x5ff, 0xcc, "unreviewed-overlay-tail"),
    ] {
        let mut bad = original.clone();
        bad[location] = value;
        assert_ne!(bad, original, "R250_BAD_NEGATIVE_CASE {name}");
        assert!(
            neptune_pe::host_export::run_verified_win32_import_pe(&bad).is_err(),
            "R250_UNREVIEWED_HOST_IMPORT_ACCEPTED {name}"
        );
    }
    let mut larger = original.clone();
    larger.push(0);
    assert!(neptune_pe::host_export::run_verified_win32_import_pe(&larger).is_err());
    assert!(neptune_pe::host_export::run_verified_win32_import_pe(&original_pe()).is_err());
    println!("R250_HOST_IMPORT_MUTANTS_REJECTED cases=8");
}

#[test]
fn r250_cli_calls_known_win32_export_and_rejects_other_binaries() {
    use std::{
        fs,
        process::{Command, Stdio},
        time::SystemTime,
    };
    let nonce = SystemTime::now()
        .duration_since(SystemTime::UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r250-host-{}-{nonce}.pe",
        std::process::id()
    ));
    struct Scratch(std::path::PathBuf);
    impl Drop for Scratch {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let _scratch = Scratch(path.clone());
    let original = r250_win32_pe();
    {
        use std::io::Write;
        let mut file = fs::OpenOptions::new()
            .create_new(true)
            .write(true)
            .open(&path)
            .unwrap();
        file.write_all(&original).unwrap();
    }
    let cli = env!("CARGO_BIN_EXE_neptune-pe");
    let child = Command::new(cli)
        .arg("run-win32-import-verified")
        .arg(&path)
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .unwrap();
    let expected_pid = child.id();
    let output = child.wait_with_output().unwrap();
    assert_eq!(
        output.status.code(),
        Some(0),
        "R250_WIN32_CHILD_FAIL: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    let printed = String::from_utf8_lossy(&output.stdout);
    assert!(
        printed.contains(&format!("R250_WIN32_IAT_IMPORT_PASS pid={expected_pid} ")) &&
        printed.contains("code_before=4 code_after=32 data_after=4 bound_iat=true released=true unwind_registered=true unwind_removed=true"),
        "R250_NATIVE_IAT_FIRST_DIFFERENCE: {printed}"
    );
    assert_eq!(
        fs::read(&path).unwrap(),
        original,
        "R250_NATIVE_INPUT_MUTATED"
    );

    let unrelated = Command::new(cli)
        .arg("run-win32-import-verified")
        .arg(cli)
        .output()
        .unwrap();
    assert_eq!(unrelated.status.code(), Some(2));
    assert!(
        String::from_utf8_lossy(&unrelated.stderr)
            .contains("R250_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION")
    );

    let mut bad = original.clone();
    bad[0x4d2] = b'X';
    fs::write(&path, &bad).unwrap();
    let rejected = Command::new(cli)
        .arg("run-win32-import-verified")
        .arg(&path)
        .output()
        .unwrap();
    assert_eq!(rejected.status.code(), Some(2));
    assert!(
        String::from_utf8_lossy(&rejected.stderr).contains("R250_UNREVIEWED_IMPORT_NO_EXECUTION")
    );
    println!("R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2");
}

#[test]
fn r250_original_named_pid_service_calls_host_and_rejects_mutants() {
    use neptune_pe::native_entry::run_verified_synthetic_pid_import_pe;

    // Original independent 1536-byte R234 PE, one new fixed 14-byte symbol.
    // No title, Xbox service, SDK import or arbitrary executable code.
    let mut source = original_pe();
    source[0x4d2..0x4e0].copy_from_slice(b"NeptunePidU32\0");
    let pristine = source.clone();
    let cases = [
        (0, 0),
        (1, 2),
        (u32::MAX, 0),
        (0, u32::MAX),
        (0x1234_5678, 0xfedc_ba98),
        (0x8000_0000, 0x7fff_ffff),
    ];
    for (a, b) in cases {
        let observed = run_verified_synthetic_pid_import_pe(&source, a, b)
            .expect("R250 exact original guest import must resolve Win32 PID");
        assert_eq!(
            observed.value,
            std::process::id(),
            "R250_FIRST_DIFFERENCE guest service result != current Win32 process"
        );
        assert_eq!(observed.code_before, PAGE_READWRITE);
        assert_eq!(observed.code_after, PAGE_EXECUTE_READ);
        assert_eq!(observed.data_after, PAGE_READWRITE);
        assert!(observed.bound_iat_nonzero);
        assert!(observed.unwind_registered && observed.unwind_removed);
        assert!(observed.released);
    }
    assert_eq!(source, pristine, "R250_INPUT_MUTATED");

    let mut mutants: Vec<(&str, Vec<u8>)> = Vec::new();
    let mut input = source.clone();
    input[0x4d2] = b'X';
    mutants.push(("unknown-symbol", input));
    let mut input = source.clone();
    input[0x490] = b'X';
    mutants.push(("unknown-provider", input));
    let mut input = source.clone();
    qword(&mut input, 0x4b0, 0x20d2);
    mutants.push(("incorrect-lookup-thunk", input));
    let mut input = source.clone();
    qword(&mut input, 0x400, 0);
    mutants.push(("incorrect-iat", input));
    let mut input = source.clone();
    input[0x200 + 14] ^= 1;
    mutants.push(("unreviewed-machine-code", input));
    let mut input = source.clone();
    input.push(0);
    mutants.push(("unexpected-overlay", input));
    mutants.push(("original-sub-service-not-pid", original_pe()));
    mutants.push(("ordinal-77-not-pid", r249_original_ordinal_pe()));
    for (name, input) in &mutants {
        assert!(
            run_verified_synthetic_pid_import_pe(input, 19, 5).is_err(),
            "R250_FAIL_OPEN_MUTANT_ACCEPTED {name}"
        );
    }
    println!("R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8");
}

#[test]
fn r250_cli_process_id_crosses_original_synthetic_guest_iat() {
    use std::{
        fs::{self, OpenOptions},
        io::Write,
        process::{Command, Stdio},
        time::{SystemTime, UNIX_EPOCH},
    };
    struct Remove(std::path::PathBuf);
    impl Drop for Remove {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let nonce = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r250-pid-{}-{nonce}.pe",
        std::process::id()
    ));
    let _remove = Remove(path.clone());
    let mut original = original_pe();
    original[0x4d2..0x4e0].copy_from_slice(b"NeptunePidU32\0");
    let mut file = OpenOptions::new()
        .create_new(true)
        .write(true)
        .open(&path)
        .unwrap();
    file.write_all(&original).unwrap();
    drop(file);

    let exe = env!("CARGO_BIN_EXE_neptune-pe");
    let cases = [(0, 0), (1, 2), (u32::MAX, 0), (0, u32::MAX)];
    for (a, b) in cases {
        let child = Command::new(exe)
            .arg("run-pid-verified")
            .arg(&path)
            .arg(a.to_string())
            .arg(b.to_string())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .spawn()
            .expect("R250 native child");
        let child_pid = child.id();
        let output = child.wait_with_output().expect("R250 native child result");
        assert_eq!(
            output.status.code(),
            Some(0),
            "R250_GUEST_PID_CLI_FAILED stderr={}",
            String::from_utf8_lossy(&output.stderr)
        );
        let stdout = String::from_utf8_lossy(&output.stdout);
        assert!(
            stdout.contains(&format!("R250_REVIEWED_PID_NATIVE_PASS value={child_pid} ")),
            "R250_FIRST_DIFFERENCE CLI PID was not the native child PID: {stdout}"
        );
        assert!(
            stdout.contains(
                "bound_iat=true released=true unwind_registered=true unwind_removed=true"
            ),
            "R250_OWNER_LIFETIME_FIRST_DIFFERENCE {stdout}"
        );
    }
    assert_eq!(
        fs::read(&path).unwrap(),
        original,
        "R250_CLI_SOURCE_MUTATED"
    );

    let bad: [(&str, Vec<String>, &str); 4] = [
        (
            "cross-variant",
            vec![
                "run-import-verified".into(),
                path.to_string_lossy().into_owned(),
                "1".into(),
                "2".into(),
            ],
            "R248_UNREVIEWED_IMPORT_NO_EXECUTION",
        ),
        (
            "bad-u32",
            vec![
                "run-pid-verified".into(),
                path.to_string_lossy().into_owned(),
                "4294967296".into(),
                "1".into(),
            ],
            "R250_INVALID_U32_ARGUMENT",
        ),
        (
            "non-pe",
            vec![
                "run-pid-verified".into(),
                exe.to_string(),
                "1".into(),
                "2".into(),
            ],
            "R250_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION",
        ),
        (
            "surplus-argument",
            vec![
                "run-pid-verified".into(),
                path.to_string_lossy().into_owned(),
                "1".into(),
                "2".into(),
                "EXTRA".into(),
            ],
            "",
        ),
    ];
    for (name, args, stderr_label) in bad {
        let output = Command::new(exe).args(args).output().unwrap();
        assert_eq!(
            output.status.code(),
            Some(2),
            "R250_FAIL_OPEN_CHILD_ACCEPTED {name}"
        );
        if !stderr_label.is_empty() {
            assert!(
                String::from_utf8_lossy(&output.stderr).contains(stderr_label),
                "R250_MISSING_NEGATIVE_WITNESS {name}"
            );
        }
    }
    assert_eq!(
        fs::read(&path).unwrap(),
        original,
        "R250_POSTNEGATIVE_MUTATED"
    );
    println!("R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4");
}

// R251: original two-import synthetic PE and independently specified x64 call bytes.
// This fixture contains no game data, shader binaries, or imported executable code.
const R251_DUAL_CALL: [u8; 41] = [
    0x4c, 0x8d, 0x1d, 0xf9, 0x0f, 0, 0, // lea r11,[rip+0xff9] = IAT[0]
    0x49, 0x8b, 0x03, // mov rax,[r11]
    0x48, 0x83, 0xec, 0x28, // sub rsp,40
    0xff, 0xd0, // call GetCurrentProcessId
    0x89, 0x44, 0x24, 0x20, // mov [rsp+32],eax
    0x4c, 0x8d, 0x1d, 0xed, 0x0f, 0, 0, // lea r11,[rip+0xfed] = IAT[1]
    0x49, 0x8b, 0x03, // mov rax,[r11]
    0xff, 0xd0, // call GetCurrentThreadId
    0x03, 0x44, 0x24, 0x20, // add eax,[rsp+32]
    0x48, 0x83, 0xc4, 0x28, 0xc3, // add rsp,40; ret
];

fn r251_two_win32_pe() -> Vec<u8> {
    let mut b = r250_win32_pe();
    b[0x200..0x200 + R251_DUAL_CALL.len()].copy_from_slice(&R251_DUAL_CALL);
    qword(&mut b, 0x408, 0x20f0);
    qword(&mut b, 0x4b8, 0x20f0);
    b[0x4f2..0x505].copy_from_slice(b"GetCurrentThreadId\0");
    b
}

#[test]
fn r251_cli_two_real_win32_imports_execute_on_exact_synthetic_pe() {
    use std::{fs, process::Command, time::SystemTime};
    let nonce = SystemTime::now()
        .duration_since(SystemTime::UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r251-two-{}-{nonce}.pe",
        std::process::id()
    ));
    struct Cleanup(std::path::PathBuf);
    impl Drop for Cleanup {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let _clean = Cleanup(path.clone());
    let source = r251_two_win32_pe();
    let mut writer = fs::OpenOptions::new()
        .write(true)
        .create_new(true)
        .open(&path)
        .unwrap();
    use std::io::Write;
    writer.write_all(&source).unwrap();
    drop(writer);
    use std::process::Stdio;
    let child = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("run-win32-two-verified")
        .arg(&path)
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .unwrap();
    let pid = child.id();
    let output = child.wait_with_output().unwrap();
    assert_eq!(
        output.status.code(),
        Some(0),
        "R251_EXPECTED_NATIVE_TWO_IMPORT_EXECUTION actual_exit={:?} stderr={} stdout={}",
        output.status.code(),
        String::from_utf8_lossy(&output.stderr),
        String::from_utf8_lossy(&output.stdout)
    );
    let line = String::from_utf8_lossy(&output.stdout);
    assert!(line.contains("R251_WIN32_TWO_IMPORT_PASS"), "{line}");
    let field = |key: &str| -> u32 {
        line.split_whitespace()
            .filter_map(|f| f.strip_prefix(key))
            .next()
            .unwrap()
            .parse()
            .unwrap()
    };
    assert_eq!(field("pid="), pid, "R251_CHILD_PROCESS_ID_DIVERGENCE");
    let tid = field("tid=");
    assert_ne!(tid, 0, "R251_THREAD_ID_IS_ZERO");
    assert_eq!(
        field("sum="),
        pid.wrapping_add(tid),
        "R251_SECOND_CALL_NOT_EXECUTED"
    );
    assert_eq!(field("bound_slots="), 2, "R251_PARTIAL_BINDING_NOT_ATOMIC");
    assert_eq!(fs::read(&path).unwrap(), source, "R251_GUEST_FILE_MUTATED");
    println!("R251_TWO_NATIVE_WIN32_IAT_PASS");
}

#[test]
fn r251_missing_second_import_and_mutated_code_are_rejected() {
    use std::{fs, process::Command, time::SystemTime};
    let exact = r251_two_win32_pe();
    let pristine = exact.clone();
    // Every mutation targets a different part of the two-import contract.
    let mutants = [
        (0x408, 0, "second-IAT"),
        (0x4b8, 0, "second-ILT"),
        (0x4f2, b'X', "second-symbol"),
        (0x4d2, b'X', "first-symbol"),
        (0x44c, 0, "module-name-RVA"),
        (0x451, 0, "first-thunk-RVA"),
        (0x216, 0xcc, "second-LEA-code"),
        (0x5ff, 1, "unregistered-overlay"),
    ];
    for (offset, value, name) in mutants {
        let mut bad = exact.clone();
        bad[offset] = value;
        assert!(bad != exact, "R251_BAD_MUTATION {name}");
        let error = neptune_pe::host_export::run_verified_two_win32_import_pe(&bad)
            .expect_err("R251_MUTANT_REACHED_NATIVE_EXECUTION");
        assert_eq!(error.kind(), std::io::ErrorKind::PermissionDenied, "{name}");
    }
    let nonce = SystemTime::now()
        .duration_since(SystemTime::UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r251-negative-{}-{nonce}.pe",
        std::process::id()
    ));
    struct Cleanup(std::path::PathBuf);
    impl Drop for Cleanup {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let _clean = Cleanup(path.clone());
    let mut wrong = exact.clone();
    wrong[0x4f2] = b'X';
    fs::write(&path, &wrong).unwrap();
    let output = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("run-win32-two-verified")
        .arg(&path)
        .output()
        .unwrap();
    assert_eq!(
        output.status.code(),
        Some(2),
        "R251_MUTANT_CLI_DID_NOT_REJECT"
    );
    assert!(
        String::from_utf8_lossy(&output.stderr).contains("R251_UNREVIEWED_IMPORT_NO_EXECUTION")
    );
    assert_eq!(fs::read(&path).unwrap(), wrong);
    let blocked = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("run-win32-two-verified")
        .arg(env!("CARGO_BIN_EXE_neptune-pe"))
        .output()
        .unwrap();
    assert_eq!(
        blocked.status.code(),
        Some(2),
        "R251_LARGE_BINARY_WAS_NOT_REJECTED"
    );
    assert!(
        String::from_utf8_lossy(&blocked.stderr)
            .contains("R251_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION")
    );
    assert_eq!(exact, pristine);
    println!("R251_FAIL_CLOSED_NEGATIVE_PASS mutants=8 cli_negatives=2");
}

#[test]
fn r251_both_native_imports_retain_unwind_and_page_ownership() {
    let source = r251_two_win32_pe();
    let original = source.clone();
    let result = neptune_pe::host_export::run_verified_two_win32_import_pe(&source)
        .expect("R251 expected two real native exports");
    assert_eq!(result.process_id, std::process::id());
    assert_ne!(result.thread_id, 0);
    assert_eq!(
        result.call.value,
        result.process_id.wrapping_add(result.thread_id)
    );
    assert_eq!(result.call.bound_slots, 2);
    assert!(result.call.bound_iat_nonzero);
    assert_eq!(result.call.code_before, PAGE_READWRITE);
    assert_eq!(result.call.code_after, PAGE_EXECUTE_READ);
    assert_eq!(result.call.data_after, PAGE_READWRITE);
    assert!(result.call.unwind_registered && result.call.unwind_removed);
    assert!(result.call.released);
    assert_eq!(source, original);
    println!("R251_TWO_IMPORT_UNWIND_WX_OWNER_PASS");
}

#[test]
fn r251_synthetic_native_repeated_and_parallel_lifetimes() {
    let source = r251_two_win32_pe();
    for _ in 0..256 {
        let obs = neptune_pe::host_export::run_verified_two_win32_import_pe(&source).unwrap();
        assert_eq!(obs.call.value, obs.process_id.wrapping_add(obs.thread_id));
        assert!(obs.call.released && obs.call.unwind_removed && obs.call.bound_slots == 2);
    }
    std::thread::scope(|scope| {
        let threads: Vec<_> = (0..4)
            .map(|_| {
                scope.spawn(|| {
                    for _ in 0..64 {
                        let obs =
                            neptune_pe::host_export::run_verified_two_win32_import_pe(&source)
                                .unwrap();
                        assert_eq!(obs.call.value, obs.process_id.wrapping_add(obs.thread_id));
                        assert!(
                            obs.call.released
                                && obs.call.unwind_removed
                                && obs.call.bound_slots == 2
                        );
                    }
                })
            })
            .collect();
        for thread in threads {
            thread.join().expect("R251_PARALLEL_NATIVE_CALL_PANIC");
        }
    });
    println!("R251_SYNTHETIC_LIFETIMES_PASS serial=256 parallel=256");
}

// R259: original public Win32 API-set metadata. The executable body and
// typed host functions are the pre-existing R251 original synthetic callers.
// No title bytes, Xbox GDK, or external runtime code are admitted.
fn r259_api_set_two_win32_pe() -> Vec<u8> {
    let mut pe = r251_two_win32_pe();
    const MODULE: &[u8] = b"api-ms-win-core-processthreads-l1-1-0.dll\0";
    pe[0x490..0x4a1].fill(0);
    dword(&mut pe, 0x44c, 0x2120); // DLL Name RVA in descriptor
    pe[0x520..0x520 + MODULE.len()].copy_from_slice(MODULE);
    pe
}

#[test]
fn r259_api_set_two_win32_imports_execute_and_preserve_source() {
    use std::{
        fs,
        io::Write,
        process::{Command, Stdio},
        time::SystemTime,
    };
    let source = r259_api_set_two_win32_pe();
    let t = SystemTime::now()
        .duration_since(SystemTime::UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!("neptune-r259-{}-{t}.pe", std::process::id()));
    struct Cleanup(std::path::PathBuf);
    impl Drop for Cleanup {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let _cleanup = Cleanup(path.clone());
    let mut f = fs::OpenOptions::new()
        .create_new(true)
        .write(true)
        .open(&path)
        .unwrap();
    f.write_all(&source).unwrap();
    drop(f);

    let child = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("run-win32-apiset-two-verified")
        .arg(&path)
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .unwrap();
    let pid = child.id();
    let output = child.wait_with_output().unwrap();
    assert_eq!(
        output.status.code(),
        Some(0),
        "R259_APISET_NATIVE_RED exit={:?} stderr={} stdout={}",
        output.status.code(),
        String::from_utf8_lossy(&output.stderr),
        String::from_utf8_lossy(&output.stdout)
    );
    let line = String::from_utf8_lossy(&output.stdout);
    assert!(line.contains("R259_APISET_WIN32_TWO_IMPORT_PASS"), "{line}");
    let field = |key: &str| -> u32 {
        line.split_whitespace()
            .find_map(|x| x.strip_prefix(key))
            .unwrap()
            .parse()
            .unwrap()
    };
    let tid = field("tid=");
    assert_eq!(field("pid="), pid, "R259_PID_FIRST_DIFFERENCE");
    assert_ne!(tid, 0, "R259_TID_ZERO");
    assert_eq!(
        field("sum="),
        pid.wrapping_add(tid),
        "R259_ABI_SECOND_CALL_MISSING"
    );
    assert_eq!(field("bound_slots="), 2, "R259_NOT_ATOMIC_IAT");
    assert_eq!(
        fs::read(&path).unwrap(),
        source,
        "R259_ORIGINAL_SOURCE_MUTATED"
    );
    println!("R259_APISET_NATIVE_TWO_IMPORT_PASS");
}

#[test]
fn r259_api_set_import_byte_and_oversized_mutants_fail_closed() {
    use std::{fs, process::Command, time::SystemTime};
    let source = r259_api_set_two_win32_pe();
    let cases = [
        (0x520, b'X', "api-set-module"),
        (0x44c, 0, "module-rva"),
        (0x4d2, b'X', "pid-name"),
        (0x4f2, b'X', "tid-name"),
        (0x408, 0, "second-iat"),
        (0x216, 0xcc, "caller-code"),
        (0x5ff, 1, "unregistered-overlay"),
    ];
    let t = SystemTime::now()
        .duration_since(SystemTime::UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!("neptune-r259-red-{}-{t}.pe", std::process::id()));
    struct Cleanup(std::path::PathBuf);
    impl Drop for Cleanup {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }
    let _cleanup = Cleanup(path.clone());
    for (offset, value, name) in cases {
        let mut modified = source.clone();
        modified[offset] = value;
        assert_ne!(modified, source, "R259_INERT_MUTANT {name}");
        fs::write(&path, &modified).unwrap();
        let result = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
            .arg("run-win32-apiset-two-verified")
            .arg(&path)
            .output()
            .unwrap();
        assert_eq!(result.status.code(), Some(2), "R259_MUTANT_ACCEPTED {name}");
        assert!(
            String::from_utf8_lossy(&result.stderr)
                .contains("R259_UNREVIEWED_APISET_IMPORT_NO_EXECUTION"),
            "R259_WRONG_REJECTION {name}: {}",
            String::from_utf8_lossy(&result.stderr)
        );
        assert_eq!(
            fs::read(&path).unwrap(),
            modified,
            "R259_NEGATIVE_SOURCE_MUTATED"
        );
    }
    let oversized = Command::new(env!("CARGO_BIN_EXE_neptune-pe"))
        .arg("run-win32-apiset-two-verified")
        .arg(env!("CARGO_BIN_EXE_neptune-pe"))
        .output()
        .unwrap();
    assert_eq!(oversized.status.code(), Some(2));
    assert!(
        String::from_utf8_lossy(&oversized.stderr)
            .contains("R259_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION")
    );
    println!("R259_APISET_NEGATIVE_PASS mutants=7 oversized=1");
}

#[test]
fn r259_api_set_native_serial_parallel_page_and_unwind_lifetimes() {
    let source = r259_api_set_two_win32_pe();
    for _ in 0..256 {
        let got = neptune_pe::host_export::run_verified_two_apiset_win32_import_pe(&source)
            .expect("R259 native serial ABI");
        assert_eq!(got.call.value, got.process_id.wrapping_add(got.thread_id));
        assert_eq!(got.call.bound_slots, 2);
        assert_eq!(got.call.code_before, PAGE_READWRITE);
        assert_eq!(got.call.code_after, PAGE_EXECUTE_READ);
        assert_eq!(got.call.data_after, PAGE_READWRITE);
        assert!(got.call.bound_iat_nonzero && got.call.released);
        assert!(got.call.unwind_registered && got.call.unwind_removed);
    }
    std::thread::scope(|scope| {
        for _ in 0..4 {
            let source = &source;
            scope.spawn(move || {
                for _ in 0..64 {
                    let got =
                        neptune_pe::host_export::run_verified_two_apiset_win32_import_pe(source)
                            .expect("R259 native parallel ABI");
                    assert_eq!(got.call.value, got.process_id.wrapping_add(got.thread_id));
                    assert_eq!(got.call.bound_slots, 2);
                    assert!(got.call.bound_iat_nonzero && got.call.released);
                    assert!(got.call.unwind_registered && got.call.unwind_removed);
                }
            });
        }
    });
    println!("R259_APISET_LIFETIMES_PASS serial=256 parallel=256");
}

// Independent byte specification for the R290 HANDLE(void) -> DWORD(HANDLE)
// Win64 caller. Source is original synthetic PE32+, not a title extract.
const R290_PROCESS_HANDLE_CALL: [u8; 36] = [
    0x4c, 0x8d, 0x1d, 0xf9, 0x0f, 0, 0, 0x49, 0x8b, 0x03, 0x48, 0x83, 0xec, 0x28, 0xff, 0xd0, 0x48,
    0x89, 0xc1, 0x4c, 0x8d, 0x1d, 0xee, 0x0f, 0, 0, 0x49, 0x8b, 0x03, 0xff, 0xd0, 0x48, 0x83, 0xc4,
    0x28, 0xc3,
];

fn r290_process_handle_pe() -> Vec<u8> {
    let mut pe = r259_api_set_two_win32_pe();
    pe[0x200..0x200 + R290_PROCESS_HANDLE_CALL.len()].copy_from_slice(&R290_PROCESS_HANDLE_CALL);
    pe[0x4d2..0x4e6].fill(0);
    pe[0x4d2..0x4e4].copy_from_slice(b"GetCurrentProcess\0");
    pe[0x4f2..0x505].fill(0);
    pe[0x4f2..0x4ff].copy_from_slice(b"GetProcessId\0");
    pe
}

#[test]
fn r290_native_process_handle_roundtrip_preserves_wx_unwind_and_source() {
    let source = r290_process_handle_pe();
    let original = source.clone();
    let call = neptune_pe::host_export::run_verified_process_handle_roundtrip_pe(&source)
        .expect("R290 native HANDLE -> DWORD roundtrip");
    assert_eq!(call.value, std::process::id());
    assert_eq!(call.bound_slots, 2);
    assert!(call.bound_iat_nonzero);
    assert_eq!(call.code_before, PAGE_READWRITE);
    assert_eq!(call.code_after, PAGE_EXECUTE_READ);
    assert_eq!(call.data_after, PAGE_READWRITE);
    assert!(call.unwind_registered && call.unwind_removed);
    assert!(call.virtual_unwind_prolog && call.virtual_unwind_body && call.virtual_unwind_epilog);
    assert!(call.released);
    assert_eq!(source, original);
    println!(
        "R290_NATIVE_PROCESS_HANDLE_ROUNDTRIP_PASS pid={}",
        call.value
    );
}

#[test]
fn r290_process_handle_mutants_fail_closed() {
    let exact = r290_process_handle_pe();
    for (name, offset) in [
        ("call", 0x210),
        ("first_name", 0x4d2),
        ("second_name", 0x4f2),
        ("module", 0x520),
    ] {
        let mut mutant = exact.clone();
        mutant[offset] ^= 1;
        let error = neptune_pe::host_export::run_verified_process_handle_roundtrip_pe(&mutant)
            .expect_err("R290 unregistered image reached native execution");
        assert_eq!(error.kind(), std::io::ErrorKind::PermissionDenied, "{name}");
    }
    let mut oversized = exact;
    oversized.push(0);
    let error = neptune_pe::host_export::run_verified_process_handle_roundtrip_pe(&oversized)
        .expect_err("R290 oversized image reached native execution");
    assert_eq!(error.kind(), std::io::ErrorKind::PermissionDenied);
    println!("R290_PROCESS_HANDLE_NEGATIVES_PASS mutants=5");
}

#[test]
fn r290_process_handle_serial_and_parallel_lifetimes() {
    let source = r290_process_handle_pe();
    for _ in 0..128 {
        let call =
            neptune_pe::host_export::run_verified_process_handle_roundtrip_pe(&source).unwrap();
        assert_eq!(call.value, std::process::id());
        assert!(call.released && call.unwind_removed);
    }
    std::thread::scope(|scope| {
        for _ in 0..4 {
            let source = &source;
            scope.spawn(move || {
                for _ in 0..32 {
                    let call =
                        neptune_pe::host_export::run_verified_process_handle_roundtrip_pe(source)
                            .unwrap();
                    assert_eq!(call.value, std::process::id());
                    assert!(call.released && call.unwind_removed);
                }
            });
        }
    });
    println!("R290_PROCESS_HANDLE_LIFETIMES_PASS serial=128 parallel=128");
}


// R293 regression: the earlier 21-byte caller checks its epilog at +16,
// but the R251/R259/R290 two-call variants also reported epilog=true while
// checking +16 (body) instead of their actual epilog at +36/+31.
// Verify that the real Windows unwinder was exercised at each exact epilog.
#[test]
fn r293_unwind_pc_matches_actual_machine_epilog() {
    use neptune_pe::native_entry::run_verified_synthetic_import_pe;
    let named = original_pe();
    let dual_win32 = r251_two_win32_pe();
    let api_set = r259_api_set_two_win32_pe();
    let process_handle = r290_process_handle_pe();

    let named_observed = run_verified_synthetic_import_pe(&named, 7, 3)
        .expect("R293 original one-import Win64 unwind");
    let dual_observed = neptune_pe::host_export::run_verified_two_win32_import_pe(&dual_win32)
        .expect("R293 two Win32 imports unwind");
    let api_observed = neptune_pe::host_export::run_verified_two_apiset_win32_import_pe(&api_set)
        .expect("R293 public API-set imports unwind");
    let handle_observed =
        neptune_pe::host_export::run_verified_process_handle_roundtrip_pe(&process_handle)
            .expect("R293 Win64 HANDLE forwarding unwind");

    const EPILOG: &[u8] = &[0x48, 0x83, 0xc4, 0x28, 0xc3]; // add rsp,40; ret
    for (name, image, expected_offset, observation) in [
        ("R234", &named, 16u8, named_observed),
        ("R251", &dual_win32, 36u8, dual_observed.call),
        ("R259", &api_set, 36u8, api_observed.call),
        ("R290", &process_handle, 31u8, handle_observed),
    ] {
        let start = 0x200 + usize::from(expected_offset);
        assert_eq!(
            &image[start..start + EPILOG.len()],
            EPILOG,
            "{name}: test oracle must point to actual executable epilog bytes"
        );
        assert!(observation.virtual_unwind_prolog, "{name}: prolog");
        assert!(observation.virtual_unwind_body, "{name}: body");
        assert!(observation.virtual_unwind_epilog, "{name}: epilog");
        assert_eq!(
            observation.virtual_unwind_epilog_pc, expected_offset,
            "{name}: original RtlVirtualUnwind did not visit the real epilog"
        );
    }
    println!("R293_WIN64_EPILOG_PC_PASS positions=16,36,36,31");
}

#[test]
fn r293_epilog_byte_mutants_never_reach_execution() {
    use std::io::ErrorKind;
    let mut named = original_pe();
    let mut dual = r251_two_win32_pe();
    let mut api = r259_api_set_two_win32_pe();
    let mut handle = r290_process_handle_pe();

    named[0x200 + 16] ^= 1;
    dual[0x200 + 36] ^= 1;
    api[0x200 + 36] ^= 1;
    handle[0x200 + 31] ^= 1;

    assert!(neptune_pe::native_entry::run_verified_synthetic_import_pe(&named, 1, 2).is_err());
    let dual_error = neptune_pe::host_export::run_verified_two_win32_import_pe(&dual)
        .expect_err("R293 two-call Win32 mutated epilog admitted");
    assert_eq!(dual_error.kind(), ErrorKind::PermissionDenied);
    let api_error = neptune_pe::host_export::run_verified_two_apiset_win32_import_pe(&api)
        .expect_err("R293 API-set mutated epilog admitted");
    assert_eq!(api_error.kind(), ErrorKind::PermissionDenied);
    let handle_error = neptune_pe::host_export::run_verified_process_handle_roundtrip_pe(&handle)
        .expect_err("R293 process-handle mutated epilog admitted");
    assert_eq!(handle_error.kind(), ErrorKind::PermissionDenied);
    println!("R293_WIN64_EPILOG_MUTANTS_PASS cases=4");
}
