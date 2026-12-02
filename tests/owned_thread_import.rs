//! R269: fixed synthetic PE -> six-argument IAT -> owned Win32 CreateThread.
//! The thread entry and ID output are private owner tokens, never guest pointers.
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

use neptune_pe::native_entry::{r269_original_thread_fixture, run_verified_owned_thread_import_pe};

fn six_args(input: u32) -> [u64; 6] {
    // Literals are an independent test contract, not computed by production.
    [
        0,
        0x1_0000,
        0x4e45_5054_0100_0001,
        input as u64,
        4,
        0x4e45_5054_0100_0002,
    ]
}

fn expected_exit(input: u32) -> u32 {
    input.rotate_left(7) ^ 0x59a6_d20f
}

#[test]
fn r269_fixed_pe_iat_creates_and_joins_one_owned_native_thread() {
    let pe = r269_original_thread_fixture();
    let original = pe;
    let inputs = [0u32, 1, 0x1234_5678, 0xffff_ffff];
    for (i, input) in inputs.into_iter().enumerate() {
        let got = run_verified_owned_thread_import_pe(&pe, six_args(input))
            .unwrap_or_else(|e| panic!("R269_FIRST_THREAD_DIFFERENCE case={i} error={e}"));
        assert_eq!(
            got.value as u32,
            expected_exit(input),
            "R269_EXIT_DIFFERENCE {i}"
        );
        assert_ne!(got.value >> 32, 0, "R269_MISSING_THREAD_ID {i}");
        assert_eq!((got.code_before, got.code_after, got.iat_after), (4, 32, 4));
        assert!(got.iat_bound && got.unwind_registered && got.unwind_removed && got.released);
    }
    assert_eq!(pe, original, "R269_INPUT_PE_MUTATED");
    println!("R269_GUEST_IAT_OWNED_THREAD_PASS cases=4");
}

#[test]
fn r269_unreviewed_six_arg_contract_and_machine_bytes_reject_before_execution() {
    let pe = r269_original_thread_fixture();
    let good = six_args(0x12ab_34cd);
    for i in 0..6 {
        let mut args = good;
        args[i] = if i == 3 { 0x1_0000_0000 } else { args[i] ^ 1 };
        assert!(
            run_verified_owned_thread_import_pe(&pe, args).is_err(),
            "R269_UNREVIEWED_ARG_ACCEPTED index={i}"
        );
    }
    let mut overflow = good;
    overflow[3] = 0x1_0000_0000;
    assert!(run_verified_owned_thread_import_pe(&pe, overflow).is_err());
    let offsets = [0x200, 0x218, 0x400, 0x490, 0x4d2, 0x98 + 16, 0x188 + 36];
    for (i, offset) in offsets.into_iter().enumerate() {
        let mut altered = pe;
        altered[offset] ^= 1;
        assert!(
            run_verified_owned_thread_import_pe(&altered, good).is_err(),
            "R269_MUTATED_PE_ACCEPTED index={i} at={offset:#x}"
        );
    }
    assert!(run_verified_owned_thread_import_pe(&pe[..0x5ff], good).is_err());
    println!("R269_GUEST_IAT_NEGATIVES_PASS cases=15");
}

#[test]
fn r269_repeated_owned_thread_iat_lifetimes_release_all_private_state() {
    let pe = r269_original_thread_fixture();
    for input in 0..32u32 {
        let got = run_verified_owned_thread_import_pe(&pe, six_args(input))
            .unwrap_or_else(|e| panic!("R269_LIFETIME_FAILURE input={input} error={e}"));
        assert_eq!(got.value as u32, expected_exit(input));
        assert_ne!(got.value >> 32, 0);
        assert!(got.unwind_removed && got.released);
    }
    println!("R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32");
}
