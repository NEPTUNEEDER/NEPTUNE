//! R256: replay R240/R254 original synthetic GPU event observations through
//! the existing R235 BudgetQueue without treating a log as a hardware attestation.
use neptune_pe::gpu_trace::verify_r240_gpu_trace;

fn sample() -> String {
    let mut lines = Vec::new();
    for n in 1..=4 {
        lines.push(format!(
            "R254_DXGI_PREALLOCATION_ADMITTED iteration={n} aligned_buffer=65536 \
             batch_charge=196608 margin_per_group=8388608 \
             local_budget=7537164288 local_usage=12001280 \
             nonlocal_budget=16287750144 nonlocal_usage=26587136"
        ));
        for group in ["local", "non_local"] {
            lines.push(format!(
                "R240_DXGI_SAME_PROCESS phase=live iteration={n} \
                 group={group} budget=7537164288 usage=12066816 \
                 available=3902799872 reservation=0"
            ));
        }
        lines.push(format!(
            "R240_GPU_FENCE_COMPLETED iteration={n} submitted={n} completed={n}"
        ));
        lines.push(format!("R240_GPU_READBACK_EXACT iteration={n} bytes=4096"));
        lines.push(format!("R240_GPU_RESOURCE_OWNERS_RELEASED iteration={n}"));
    }
    lines.push(
        "R240_PHYSICAL_D3D12_PASS adapter=10de:2882 loops=4 \
         bytes_per_buffer=4096 gpu_copy_bytes=16384"
            .to_owned(),
    );
    lines.join("\n")
}

fn must_fail(input: &str, reason: &'static str) {
    let err = verify_r240_gpu_trace(input).expect_err("mutant must not pass");
    assert_eq!(err.reason, reason, "first difference: {err:?}");
}

#[test]
fn four_synthetic_gpu_events_retire_only_after_fences() {
    let report = verify_r240_gpu_trace(&sample()).expect("valid synthetic contract");
    assert_eq!(report.jobs, 4);
    assert_eq!(report.gpu_copy_bytes, 16_384);
    assert_eq!(report.high_water_bytes, 196_608);
    assert_eq!(report.remaining_bytes, 0);
}

#[test]
fn cannot_retire_before_admission() {
    let s = format!(
        "R240_GPU_FENCE_COMPLETED iteration=1 submitted=1 completed=1\n{}",
        sample()
    );
    must_fail(&s, "unexpected fence completion");
}

#[test]
fn rejects_second_inflight_submission_before_retirement() {
    let s = sample();
    let first = s.lines().next().expect("first admission");
    must_fail(
        &s.replacen(first, &format!("{first}\n{first}"), 1),
        "unexpected admission",
    );
}

#[test]
fn refuses_resource_owner_release_before_readback() {
    let s = sample();
    let a = "R240_GPU_READBACK_EXACT iteration=1 bytes=4096";
    let b = "R240_GPU_RESOURCE_OWNERS_RELEASED iteration=1";
    must_fail(
        &s.replace(&format!("{a}\n{b}"), &format!("{b}\n{a}")),
        "owner release before verified readback",
    );
}

#[test]
fn refuses_early_fence_and_removed_device_sentinel() {
    let s = sample();
    must_fail(
        &s.replace("completed=1", "completed=0"),
        "incomplete GPU fence",
    );
    must_fail(
        &s.replace("completed=1", "completed=18446744073709551615"),
        "incomplete GPU fence",
    );
}

#[test]
fn refuses_wrong_rounded_gpu_allocation_charge() {
    must_fail(
        &sample().replace("batch_charge=196608", "batch_charge=196609"),
        "aligned buffer charge mismatch",
    );
}

#[test]
fn refuses_insufficient_actual_dxgi_headroom() {
    must_fail(
        &sample().replace("local_budget=7537164288", "local_budget=1"),
        "DXGI budget headroom denied",
    );
}

#[test]
fn refuses_unrecognized_gpu_and_missing_physical_end_marker() {
    let s = sample();
    must_fail(
        &s.replace("adapter=10de:2882", "adapter=ffff:ffff"),
        "untrusted physical probe identity",
    );
    must_fail(
        &s.replace("R240_PHYSICAL_D3D12_PASS", "R240_SIMULATED_D3D12_PASS"),
        "physical probe completion missing",
    );
}

#[test]
fn refuses_wrong_iteration_readback_and_duplicated_end_marker() {
    let s = sample();
    must_fail(
        &s.replace(
            "R240_GPU_READBACK_EXACT iteration=1 bytes=4096",
            "R240_GPU_READBACK_EXACT iteration=2 bytes=4096",
        ),
        "readback iteration or size mismatch",
    );
    let last = s.lines().last().expect("last marker");
    must_fail(
        &format!("{s}\n{last}"),
        "duplicate or premature physical probe completion",
    );
}

#[test]
fn r261_rejects_missing_non_numeric_overflow_and_duplicate_live_dxgi_fields() {
    let source = sample();
    let needle = "group=local budget=7537164288 usage=12066816 available=3902799872 reservation=0";
    assert!(
        source.contains(needle),
        "actual native log contract changed"
    );
    for mutant in [
        "group=local usage=12066816 available=3902799872 reservation=0",
        "group=local budget=7537164288 usage=not-a-number available=3902799872 reservation=0",
        "group=local budget=7537164288 usage=12066816 available=18446744073709551616 reservation=0",
        "group=local budget=7537164288 usage=12066816 available=3902799872 reservation=0 reservation=0",
    ] {
        must_fail(
            &source.replacen(needle, mutant, 1),
            "malformed live DXGI snapshot",
        );
    }
    println!("R261_LIVE_DXGI_FIELDS_REJECTED cases=4");
}

#[test]
fn r261_accepts_transient_live_dxgi_over_budget_without_fabricating_headroom() {
    let source = sample();
    let needle = "phase=live iteration=1 group=local budget=7537164288 usage=12066816";
    assert!(source.contains(needle));
    let over_budget = source.replacen(
        needle,
        "phase=live iteration=1 group=local budget=100 usage=12066816",
        1,
    );
    let report = verify_r240_gpu_trace(&over_budget).expect("WDDM may temporarily exceed budget");
    assert_eq!(report.jobs, 4);
    assert_eq!(report.remaining_bytes, 0);
    println!("R261_LIVE_OVERBUDGET_ALLOWED cases=1");
}

#[test]
fn r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt() {
    let original = sample();
    for failure in [
        "R240_HRESULT_FAIL stage=copy hr=0x887a0005",
        "R240_GPU_COPY_FIRST_DIFFERENCE iteration=1 byte=0",
        "R240_UNCERTAIN_INFLIGHT_WORK_TERMINATE",
        "R240_CREATE_EVENT_FAIL",
        "R240_READBACK_MUTANT_ACCEPTED",
    ] {
        must_fail(
            &format!("{failure}\n{original}"),
            "native GPU failure marker",
        );
        must_fail(
            &format!("{original}\n{failure}"),
            "native GPU failure marker",
        );
    }
    println!("R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10");
}

#[test]
fn r306_fatal_device_events_cannot_hide_behind_complete_success() {
    let completed = sample();
    // Each marker is emitted by the native R240 executable on a failure exit.
    for failure in [
        "R240_D3D12_DEVICE_LUID_MISMATCH",
        "R240_ADAPTER_10DE_2882_NOT_FOUND",
        "R240_UNSUPPORTED_MODE",
    ] {
        must_fail(
            &format!("{failure}\n{completed}"),
            "native GPU failure marker",
        );
        must_fail(
            &format!("{completed}\n{failure}"),
            "native GPU failure marker",
        );
    }
    // A benign self-test marker from that same executable remains allowed.
    assert!(
        verify_r240_gpu_trace(&format!("R240_NATIVE_CPP_SELFTEST_PASS\n{completed}")).is_ok()
    );
}

#[test]
fn input_is_bounded_and_no_gpu_data_bytes_are_logged() {
    must_fail(&"junk\n".repeat(35_000), "oversized GPU event log");
}

#[test]
#[ignore = "owner-only; supply NEPTUNE_R256_GPU_LOG from R240 -ProbeHardware"]
fn owner_real_gpu_receipt_replays_r235_ledger() {
    let path = std::env::var_os("NEPTUNE_R256_GPU_LOG")
        .expect("set NEPTUNE_R256_GPU_LOG to an owner-local R240 stdout path");
    let size = std::fs::metadata(&path).expect("GPU log metadata").len();
    assert!(size > 0 && size <= 65_536, "strict log byte bound");
    let data = std::fs::read_to_string(path).expect("owner GPU log");
    let report = verify_r240_gpu_trace(&data).expect("physical GPU record vs R235");
    assert_eq!(report.jobs, 4);
    assert_eq!(report.remaining_bytes, 0);
    println!(
        "R256_R235_OWNER_GPU_EVENT_LEDGER_PASS jobs={} high_water={} bytes={}",
        report.jobs, report.high_water_bytes, report.gpu_copy_bytes
    );
}
