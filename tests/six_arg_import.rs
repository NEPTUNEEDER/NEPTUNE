//! R268: independently authored synthetic PE32+ -> private IAT -> six u64 Win64 host callback.
//! No external binaries, Xbox services, title execution or arbitrary function pointers.
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

use neptune_pe::native_entry::{r268_original_fixture, run_verified_six_arg_import_pe};

fn scalar_oracle(x: [u64; 6]) -> u64 {
    let mut sum = 0u64;
    for (v, multiplier) in x.into_iter().zip([3, 5, 7, 11, 13, 17]) {
        sum = sum.wrapping_add(v.wrapping_mul(multiplier));
    }
    sum
}

#[test]
fn r268_six_win64_arguments_survive_indirect_iat_call() {
    let pe = r268_original_fixture();
    let original = pe;
    let mut cases = vec![
        [0; 6],
        [1, 2, 3, 4, 5, 6],
        [
            u64::MAX,
            u64::MAX - 1,
            u64::MAX - 2,
            u64::MAX - 3,
            u64::MAX - 4,
            u64::MAX - 5,
        ],
        [
            0x1234_5678_9abc_def0,
            0x8000_0000_0000_0001,
            0x7777_8888_9999_aaaa,
            0x10,
            0x1234_5678_9abc_def0,
            0xfedc_ba98_7654_3210,
        ],
    ];
    for i in 0..6 {
        let mut args = [0; 6];
        args[i] = 0x9988_7766_5544_3322;
        cases.push(args);
    }
    for (i, args) in cases.iter().enumerate() {
        let got = run_verified_six_arg_import_pe(&pe, *args)
            .unwrap_or_else(|e| panic!("R268_NATIVE_INDIRECT_FAILED case={i} error={e}"));
        assert_eq!(
            got.value,
            scalar_oracle(*args),
            "R268_FIRST_DIFFERENCE case={i} args={args:x?}"
        );
        assert_eq!(got.code_before, 4);
        assert_eq!(got.code_after, 32);
        assert_eq!(got.iat_after, 4);
        assert!(got.iat_bound && got.unwind_registered && got.unwind_removed && got.released);
    }
    assert_eq!(pe, original, "R268_SOURCE_MUTATED");
    println!("R268_SIX_ARG_IAT_NATIVE_PASS cases={}", cases.len());
}

#[test]
fn r268_nonallowlisted_machine_and_import_mutations_are_rejected() {
    let base = r268_original_fixture();
    let offsets = [
        0x200,
        0x208,
        0x218,
        0x220,
        0x400,
        0x440,
        0x490,
        0x4d2,
        0x454,
        0x98 + 16,
        0x188 + 36,
    ];
    for (i, offset) in offsets.into_iter().enumerate() {
        let mut altered = base;
        altered[offset] ^= 1;
        assert!(
            run_verified_six_arg_import_pe(&altered, [1; 6]).is_err(),
            "R268_MUTANT_ACCEPTED index={i} at={offset:#x}"
        );
    }
    assert!(run_verified_six_arg_import_pe(&base[..0x5ff], [1; 6]).is_err());
    println!("R268_SIX_ARG_MUTANTS_REJECTED cases=12");
}

#[test]
fn r268_repeat_native_wx_iat_and_unwind_lifetimes() {
    let pe = r268_original_fixture();
    for i in 0..32u64 {
        let args = [i, i << 32, !i, i.rotate_left(17), i + 1, i.wrapping_mul(7)];
        let got = run_verified_six_arg_import_pe(&pe, args).unwrap();
        assert_eq!(
            got.value,
            scalar_oracle(args),
            "R268_LIFETIME_ORACLE index={i}"
        );
        assert!(got.unwind_removed && got.released);
    }
    println!("R268_SIX_ARG_LIFETIME_PASS iterations=32");
}
