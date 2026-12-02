//! R266 original in-process CreateThread six-parameter host ABI probe.
//! No Xbox title, guest IAT, injected callback or external process.
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]

use neptune_pe::thread_abi::{CREATE_SUSPENDED, WAIT_TIMEOUT, run_owned_create_thread_probe};

fn oracle(input: u32) -> u32 {
    input.rotate_left(7) ^ 0x59a6_d20f
}

#[test]
fn r266_owned_suspended_thread_exercises_six_win64_parameters_and_ownership() {
    for input in [0, 1, 0x1234_5678, u32::MAX] {
        let got = run_owned_create_thread_probe(input, CREATE_SUSPENDED)
            .expect("R266_CREATETHREAD_HOST_CONTRACT_MISSING");
        assert_eq!(got.input, input);
        assert_eq!(got.exit_code, oracle(input), "R266_EXIT_DIFFERENTIAL");
        assert_ne!(got.parent_thread_id, 0);
        assert_ne!(got.published_thread_id, 0);
        assert_ne!(got.published_thread_id, got.parent_thread_id);
        assert_eq!(
            got.published_thread_id, got.callback_thread_id,
            "R266_THREAD_ID_MISMATCH"
        );
        assert_eq!(
            got.pre_resume_wait, WAIT_TIMEOUT,
            "R266_SUSPENDED_STARTED_EARLY"
        );
        assert_eq!(got.pre_resume_count, 0, "R266_CALLBACK_BEFORE_RESUME");
        assert_eq!(got.resume_prior_count, 1, "R266_SUSPEND_COUNT");
        assert_eq!(got.final_count, 1, "R266_CALLBACK_COUNT");
        assert!(got.handle_closed, "R266_HANDLE_NOT_CLOSED");
    }
    println!("R266_OWNED_THREAD_HOST_ABI_PASS cases=4");
}

#[test]
fn r266_unapproved_flags_are_rejected_before_any_thread_creation() {
    for flags in [0, 1, 0x0001_0000, CREATE_SUSPENDED | 0x10000, u32::MAX] {
        let err = run_owned_create_thread_probe(0x1357_9bdf, flags).unwrap_err();
        assert_eq!(err.kind(), std::io::ErrorKind::PermissionDenied);
        assert!(err.to_string().contains("R266_UNREVIEWED_FLAGS_NO_THREAD"));
    }
    println!("R266_UNREVIEWED_FLAGS_REJECTED cases=5");
}

#[test]
fn r266_serial_thread_lifetimes_are_independent() {
    for input in 0u32..32 {
        let got = run_owned_create_thread_probe(input, CREATE_SUSPENDED).unwrap();
        assert_eq!(got.exit_code, oracle(input));
        assert_eq!(got.final_count, 1);
        assert!(got.handle_closed);
    }
    println!("R266_SERIAL_HANDLE_LIFETIME_PASS iterations=32");
}
