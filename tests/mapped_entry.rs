#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

// Original PE32+ fixture, same header/section geometry as tests/image_map.rs.
// No executable bytes are copied from a title, firmware image or external SDK.
use neptune_pe::native_entry::{
    PAGE_EXECUTE_READ, PAGE_READWRITE, run_verified_synthetic_pe_entry,
};

const PREFERRED: u64 = 0x1_4000_0000;
const CODE: [u8; 15] = [
    0x8b, 0xc1, 0x2b, 0xc2, 0x44, 0x31, 0xc0, 0x41, 0x03, 0xc1, 0x2b, 0x44, 0x24, 0x28, 0xc3,
];
const OPT: usize = 0x98;
const SEC: usize = 0x188;

fn put16(b: &mut [u8], at: usize, v: u16) {
    b[at..at + 2].copy_from_slice(&v.to_le_bytes());
}
fn put32(b: &mut [u8], at: usize, v: u32) {
    b[at..at + 4].copy_from_slice(&v.to_le_bytes());
}
fn put64(b: &mut [u8], at: usize, v: u64) {
    b[at..at + 8].copy_from_slice(&v.to_le_bytes());
}
fn synthetic_executable() -> Vec<u8> {
    let mut b = vec![0; 0x400];
    b[..2].copy_from_slice(b"MZ");
    put32(&mut b, 0x3c, 0x80);
    b[0x80..0x84].copy_from_slice(b"PE\0\0");
    put16(&mut b, 0x84, 0x8664);
    put16(&mut b, 0x86, 1);
    put16(&mut b, 0x94, 0xf0);
    put16(&mut b, OPT, 0x20b);
    put32(&mut b, OPT + 16, 0x1000);
    put64(&mut b, OPT + 24, PREFERRED);
    put32(&mut b, OPT + 32, 0x1000);
    put32(&mut b, OPT + 36, 0x200);
    put32(&mut b, OPT + 56, 0x2000);
    put32(&mut b, OPT + 60, 0x200);
    b[SEC..SEC + 5].copy_from_slice(b".text");
    put32(&mut b, SEC + 8, 0x200);
    put32(&mut b, SEC + 12, 0x1000);
    put32(&mut b, SEC + 16, 0x200);
    put32(&mut b, SEC + 20, 0x200);
    put32(&mut b, SEC + 36, 0x6000_0020); // CODE | EXECUTE | READ
    b[0x200..0x200 + CODE.len()].copy_from_slice(&CODE);
    b
}

fn oracle(a: [u32; 5]) -> u32 {
    (a[0].wrapping_sub(a[1]) ^ a[2])
        .wrapping_add(a[3])
        .wrapping_sub(a[4])
}

fn rejects(b: &[u8], label: &str) {
    let result = run_verified_synthetic_pe_entry(b, [0; 5]);
    assert!(result.is_err(), "R233_FIRST_DIFFERENCE accepted {label}");
}

#[test]
fn mapped_pe_entry_executes_fixed_win64_leaf_on_real_cpu() {
    let pe = synthetic_executable();
    let original = pe.clone();
    let cases = [
        [1, 2, 3, 4, 5],
        [0, 0, 0, 0, 0],
        [u32::MAX, 0x1122_3344, 0xf000_000f, 0x8000_0000, 3],
        [0x1234_5678, 0x8888_8888, 0x8765_4321, 0, u32::MAX],
    ];
    for args in cases {
        let got = run_verified_synthetic_pe_entry(&pe, args).expect("R233 real native probe");
        assert_eq!(
            got.value,
            oracle(args),
            "R233_FIRST_DIFFERENCE args={args:x?}"
        );
        assert_eq!(got.protection_before, PAGE_READWRITE);
        assert_eq!(got.protection_after, PAGE_EXECUTE_READ);
        assert!(got.released);
    }
    assert_eq!(pe, original, "R233 source PE bytes must remain untouched");
    println!("R233_MAPPED_PE_NATIVE_ABI_PASS cases={}", cases.len());
}

#[test]
fn single_opcode_mutation_cannot_execute_unreviewed_code() {
    let mut pe = synthetic_executable();
    pe[0x202] = 0x03; // sub eax,edx -> add eax,edx, still valid Win64 machine code
    rejects(&pe, "single-opcode-mutant");
    println!("R233_OPCODE_MUTANT_REJECTED");
}

#[test]
fn entry_in_unbacked_virtual_tail_is_not_called() {
    let mut pe = synthetic_executable();
    put32(&mut pe, OPT + 16, 0x1200);
    rejects(&pe, "rawless-virtual-tail");
    println!("R233_RAWLESS_ENTRY_REJECTED");
}

#[test]
fn rejects_unsupported_directories_and_nonexec_sections() {
    let mut pe = synthetic_executable();
    put32(&mut pe, OPT + 108, 1);
    rejects(&pe, "unsupported-directories");
    let mut pe = synthetic_executable();
    put32(&mut pe, SEC + 36, 0x4000_0040); // READ | INITIALIZED_DATA
    rejects(&pe, "nonexecutable-section");
    println!("R233_UNSUPPORTED_SEMANTICS_REJECTED");
}

#[test]
fn rejects_nonzero_unreviewed_tail_and_truncated_file() {
    let mut pe = synthetic_executable();
    pe[0x300] = 0xcc;
    rejects(&pe, "unreviewed-code-tail");
    let mut pe = synthetic_executable();
    pe.pop();
    rejects(&pe, "truncated-raw-file");
    println!("R233_BOUNDED_FILE_NEGATIVES_PASS");
}

#[test]
fn r247_cli_runs_only_exact_reviewed_synthetic_pe() {
    use std::{fs, path::PathBuf, process::Command, time::SystemTime};

    struct Cleanup(PathBuf);
    impl Drop for Cleanup {
        fn drop(&mut self) {
            let _ = fs::remove_file(&self.0);
        }
    }

    let suffix = SystemTime::now()
        .duration_since(SystemTime::UNIX_EPOCH)
        .expect("system clock")
        .as_nanos();
    let path = std::env::temp_dir().join(format!(
        "neptune-r247-synthetic-{}-{suffix}.pe",
        std::process::id()
    ));
    let _cleanup = Cleanup(path.clone());
    let original = synthetic_executable();
    fs::write(&path, &original).expect("test fixture created");

    let cli = env!("CARGO_BIN_EXE_neptune-pe");
    let positive = Command::new(cli)
        .arg("run-verified")
        .arg(&path)
        .output()
        .expect("R247 native child");
    assert_eq!(
        positive.status.code(),
        Some(0),
        "R247_SYNTHETIC_CHILD_FAILED stderr={}",
        String::from_utf8_lossy(&positive.stderr)
    );
    let report = String::from_utf8_lossy(&positive.stdout);
    assert!(
        report.contains("R247_REVIEWED_SYNTHETIC_NATIVE_PASS value=15"),
        "R247_SYNTHETIC_RESULT_MISSING {report}"
    );
    assert!(report.contains("before=4 after=32 released=true"));
    assert_eq!(fs::read(&path).unwrap(), original, "R247_INPUT_MUTATED");

    let host_exe = Command::new(cli)
        .arg("run-verified")
        .arg(cli)
        .output()
        .expect("R247 large non-fixture child");
    assert_eq!(host_exe.status.code(), Some(2));
    assert!(
        String::from_utf8_lossy(&host_exe.stderr).contains("R247_UNSUPPORTED_TITLE_NO_EXECUTION"),
        "R247_LARGE_PE_EXECUTION_NOT_BLOCKED"
    );

    let mut mutant = original;
    mutant[0x202] = 0x03;
    fs::write(&path, &mutant).expect("rewrite test-only fixture");
    let rejected = Command::new(cli)
        .arg("run-verified")
        .arg(&path)
        .output()
        .expect("R247 mutated child");
    assert_eq!(rejected.status.code(), Some(2));
    assert!(
        String::from_utf8_lossy(&rejected.stderr).contains("R247_UNREVIEWED_ENTRY_NO_EXECUTION"),
        "R247_MUTATED_CODE_ACCEPTED"
    );
    println!("R247_CLI_NATIVE_SYNTHETIC_RED_GREEN_PASS negative=2 positive=1");
}
