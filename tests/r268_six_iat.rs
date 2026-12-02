//! R268 independent exact PE32+ and Win64 six-argument IAT probe.
//! The only executable bytes are an original, fixed synthetic caller.
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

use neptune_pe::native_entry::{
    PAGE_EXECUTE_READ, PAGE_READWRITE, run_verified_synthetic_six_import_pe,
};

const OPT: usize = 0x98;
const SEC: usize = 0x188;
// SUB RSP,56; move original stack #5/#6 into nested caller slots;
// LEA R11,[RIP+0xFE1]; MOV RAX,[R11]; CALL RAX; ADD RSP,56; RET.
const CALL: [u8; 41] = [
    0x48, 0x83, 0xec, 0x38, 0x44, 0x8b, 0x54, 0x24, 0x60, 0x44, 0x89, 0x54, 0x24, 0x20, 0x44, 0x8b,
    0x54, 0x24, 0x68, 0x44, 0x89, 0x54, 0x24, 0x28, 0x4c, 0x8d, 0x1d, 0xe1, 0x0f, 0x00, 0x00, 0x49,
    0x8b, 0x03, 0xff, 0xd0, 0x48, 0x83, 0xc4, 0x38, 0xc3,
];

fn w16(b: &mut [u8], at: usize, v: u16) {
    b[at..at + 2].copy_from_slice(&v.to_le_bytes());
}
fn w32(b: &mut [u8], at: usize, v: u32) {
    b[at..at + 4].copy_from_slice(&v.to_le_bytes());
}
fn w64(b: &mut [u8], at: usize, v: u64) {
    b[at..at + 8].copy_from_slice(&v.to_le_bytes());
}
fn fixture() -> Vec<u8> {
    let mut b = vec![0; 0x600];
    b[..2].copy_from_slice(b"MZ");
    w32(&mut b, 0x3c, 0x80);
    b[0x80..0x84].copy_from_slice(b"PE\0\0");
    w16(&mut b, 0x84, 0x8664);
    w16(&mut b, 0x86, 2);
    w16(&mut b, 0x94, 0xf0);
    w16(&mut b, OPT, 0x20b);
    w32(&mut b, OPT + 16, 0x1000);
    w64(&mut b, OPT + 24, 0x1_4000_0000);
    w32(&mut b, OPT + 32, 0x1000);
    w32(&mut b, OPT + 36, 0x200);
    w32(&mut b, OPT + 56, 0x3000);
    w32(&mut b, OPT + 60, 0x200);
    w32(&mut b, OPT + 108, 2);
    w32(&mut b, OPT + 120, 0x2040);
    w32(&mut b, OPT + 124, 40);
    b[SEC..SEC + 5].copy_from_slice(b".text");
    w32(&mut b, SEC + 8, 0x200);
    w32(&mut b, SEC + 12, 0x1000);
    w32(&mut b, SEC + 16, 0x200);
    w32(&mut b, SEC + 20, 0x200);
    w32(&mut b, SEC + 36, 0x6000_0020);
    let data = SEC + 40;
    b[data..data + 6].copy_from_slice(b".idata");
    w32(&mut b, data + 8, 0x200);
    w32(&mut b, data + 12, 0x2000);
    w32(&mut b, data + 16, 0x200);
    w32(&mut b, data + 20, 0x400);
    w32(&mut b, data + 36, 0xc000_0040);
    b[0x200..0x200 + CALL.len()].copy_from_slice(&CALL);
    w64(&mut b, 0x400, 0x20d0);
    w32(&mut b, 0x440, 0x20b0);
    w32(&mut b, 0x44c, 0x2090);
    w32(&mut b, 0x450, 0x2000);
    b[0x490..0x4a1].copy_from_slice(b"NEPTUNE_HOST.DLL\0");
    w64(&mut b, 0x4b0, 0x20d0);
    b[0x4d2..0x4e0].copy_from_slice(b"NeptuneSixU32\0");
    b
}
fn oracle(a: [u32; 6]) -> u32 {
    let x = a[0].rotate_left(3).wrapping_sub(a[1]);
    let x = x
        .wrapping_add(a[2].rotate_left(7))
        .wrapping_sub(a[3].rotate_left(11));
    x.wrapping_add(a[4].rotate_left(17) ^ 0x1357_9bdf)
        .wrapping_sub(a[5].rotate_left(23))
}
const CASES: [[u32; 6]; 5] = [
    [1, 2, 3, 4, 5, 6],
    [0, 0, 0, 0, 0, 0],
    [u32::MAX, 0, 0x1122_3344, 0xf000_000f, 0x8000_0000, 3],
    [
        0x1234_5678,
        0x8888_8888,
        0x8765_4321,
        0,
        u32::MAX,
        0x1357_9bdf,
    ],
    [0x8000_0000, 0x7fff_ffff, 0, u32::MAX, 1, 0xace0_bdf0],
];

#[test]
fn r268_six_arguments_reach_the_exact_owned_import_in_abi_order() {
    let pe = fixture();
    let original = pe.clone();
    for a in CASES {
        let got = run_verified_synthetic_six_import_pe(&pe, a)
            .expect("R268_NATIVE_SIX_ARGUMENT_IAT_NOT_EXECUTED");
        assert_eq!(
            got.value,
            oracle(a),
            "R268_SIX_ARGUMENT_FIRST_DIFFERENCE {a:x?}"
        );
        assert_eq!(got.code_before, PAGE_READWRITE);
        assert_eq!(got.code_after, PAGE_EXECUTE_READ);
        assert_eq!(got.data_after, PAGE_READWRITE);
        assert_eq!(got.bound_slots, 1);
        assert!(got.bound_iat_nonzero && got.released);
        assert!(got.unwind_registered && got.unwind_removed);
        assert!(got.virtual_unwind_prolog && got.virtual_unwind_body && got.virtual_unwind_epilog);
    }
    assert_eq!(pe, original, "R268_ORIGINAL_SOURCE_MUTATED");
    println!("R268_SIX_ARGUMENT_IAT_NATIVE_PASS cases={}", CASES.len());
}

#[test]
fn r268_all_six_argument_positions_are_detectable_and_not_commutative() {
    let a: [u32; 6] = [1, 2, 3, 4, 5, 6];
    for index in 0..6 {
        let mut mutant = a;
        mutant[index] = mutant[index].wrapping_add(1);
        assert_ne!(
            oracle(mutant),
            oracle(a),
            "R268_MUTANT_ORACLE_BLIND index={index}"
        );
    }
    for pair in [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5)] {
        let mut mutant = a;
        mutant.swap(pair.0, pair.1);
        assert_ne!(
            oracle(mutant),
            oracle(a),
            "R268_SWAPPED_SLOT_BLIND {pair:?}"
        );
    }
    println!("R268_ARG_MUTATION_ORACLE_PASS changes=6 swaps=5");
}

#[test]
fn r268_exact_image_gate_rejects_untrusted_changes() {
    let source = fixture();
    let mut cases: Vec<(&str, Vec<u8>)> = vec![];
    let mut changed = source.clone();
    changed[0x200 + 4] ^= 1;
    cases.push(("code", changed));
    let mut changed = source.clone();
    changed[0x200 + 27] ^= 1;
    cases.push(("rip-relocation", changed));
    let mut changed = source.clone();
    changed[0x4d2] = b'X';
    cases.push(("symbol", changed));
    let mut changed = source.clone();
    changed[0x490] = b'X';
    cases.push(("module", changed));
    let mut changed = source.clone();
    w64(&mut changed, 0x400, 0);
    cases.push(("IAT", changed));
    let mut changed = source.clone();
    changed[0x454] = 1;
    cases.push(("descriptor", changed));
    let mut changed = source.clone();
    changed[0x300] = 0xcc;
    cases.push(("unreviewed-raw", changed));
    let mut changed = source.clone();
    changed.pop();
    cases.push(("truncated", changed));
    let mut changed = source.clone();
    w32(&mut changed, SEC + 36, 0xe000_0020);
    cases.push(("RWX", changed));
    for (label, changed) in &cases {
        assert!(
            run_verified_synthetic_six_import_pe(changed, [1, 2, 3, 4, 5, 6]).is_err(),
            "R268_UNVERIFIED_SOURCE_EXECUTED {label}"
        );
    }
    println!("R268_EXACT_SOURCE_NEGATIVE_PASS cases={}", cases.len());
}

#[test]
fn r268_repeated_ownership_and_unwind_teardown() {
    let pe = fixture();
    for i in 0u32..64 {
        let a = [
            i,
            i.rotate_left(3),
            i.wrapping_mul(17),
            i >> 1,
            !i,
            i ^ 0xa5a5_5a5a,
        ];
        let got = run_verified_synthetic_six_import_pe(&pe, a).unwrap();
        assert_eq!(
            got.value,
            oracle(a),
            "R268_REPEAT_FIRST_DIFFERENCE index={i}"
        );
        assert!(got.released && got.unwind_removed);
    }
    println!("R268_IAT_LIFETIME_PASS iterations=64");
}
