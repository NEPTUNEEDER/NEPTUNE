//! R230: physically execute fixed original x86-64 bytes on Windows only.
//! This is not a guest image loader, title execution, or general JIT API.
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

use neptune_pe::native_entry::{
    PAGE_EXECUTE_READ, PAGE_READWRITE, run_five_arg_probe, run_stack_alignment_probe,
};

fn oracle(a: [u32; 5]) -> u32 {
    (a[0].wrapping_sub(a[1]) ^ a[2])
        .wrapping_add(a[3])
        .wrapping_sub(a[4])
}

#[test]
fn physical_windows_x64_register_and_fifth_stack_arg_match_scalar_oracle() {
    let cases = [
        [1, 2, 3, 4, 5],
        [0, 0, 0, 0, 0],
        [u32::MAX, 0x1122_3344, 0xf000_000f, 0x8000_0000, 3],
        [0x1234_5678, 0x8888_8888, 0x8765_4321, 0, u32::MAX],
    ];
    for args in cases {
        let got = run_five_arg_probe(args).expect("real Windows synthetic entry must execute");
        assert_eq!(
            got.value,
            oracle(args),
            "R230_FIRST_DIFFERENCE: register/stack argument result {args:x?}"
        );
        assert_eq!(got.protection_before, PAGE_READWRITE);
        assert_eq!(got.protection_after, PAGE_EXECUTE_READ);
        assert!(
            got.released,
            "R230 native allocation lifetime must end before return"
        );
    }
    println!("R230_FIVE_ARGUMENT_NATIVE_ABI_PASS cases={}", cases.len());
}

#[test]
fn physical_windows_x64_stack_alignment_matches_abi_entry_rule() {
    let got = run_stack_alignment_probe().expect("real Windows stack alignment entry");
    assert_eq!(
        got.value, 8,
        "R230_FIRST_DIFFERENCE: Windows x64 callee stack entry alignment"
    );
    assert_eq!(got.protection_before, PAGE_READWRITE);
    assert_eq!(got.protection_after, PAGE_EXECUTE_READ);
    assert!(got.released);
    println!("R230_X64_STACK_ALIGNMENT_PASS");
}

#[test]
fn repeated_private_executable_page_lifetime_ends_successfully() {
    const ITERATIONS: u32 = 4096;
    for i in 0..ITERATIONS {
        let args = [
            i,
            i.rotate_left(5),
            i ^ 0xa5a5_5a5a,
            i.wrapping_mul(17),
            i >> 1,
        ];
        let got = run_five_arg_probe(args).expect("R230 repeated private allocation must succeed");
        assert_eq!(
            got.value,
            oracle(args),
            "R230_REPEAT_FIRST_DIFFERENCE iteration={i}"
        );
        assert_eq!(got.protection_before, PAGE_READWRITE);
        assert_eq!(got.protection_after, PAGE_EXECUTE_READ);
        assert!(got.released, "R230_MEM_RELEASE_FAILED iteration={i}");
    }
    println!("R230_PRIVATE_PAGE_LIFETIME_PASS iterations={ITERATIONS}");
}

#[test]
fn argument_order_control_is_noncommutative() {
    let a = [0x1234_5678, 0x1020_3040, 0xace0_bdf0, 17, 34];
    let swapped = [a[1], a[0], a[2], a[3], a[4]];
    assert_ne!(
        oracle(a),
        oracle(swapped),
        "R230_ORACLE_COULD_NOT_DETECT_ABI_SWAP"
    );
    println!("R230_ARGUMENT_SWAP_MUTANT_REJECTED");
}
