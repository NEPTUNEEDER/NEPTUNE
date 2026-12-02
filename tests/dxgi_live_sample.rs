//! Owner-local DXGI process-budget transport into the original R237 gate.
//! Explicit --ignored only. A separate probe process is NOT game process usage.
#![cfg(all(target_os = "windows", target_arch = "x86_64"))]
use neptune_pe::dxgi_admission::{
    AdapterKey, AdmissionError, BudgetGate, MemorySegment, Observation,
};

fn decimal_env(name: &'static str) -> u64 {
    std::env::var(name)
        .unwrap_or_else(|_| panic!("R237_REQUIRED_OWNER_ENV_MISSING {name}"))
        .parse::<u64>()
        .unwrap_or_else(|_| panic!("R237_BAD_DECIMAL_ENV {name}"))
}

#[test]
#[ignore = "R237 requires a fresh owner-local read-only R236 DXGI sample"]
fn owner_physical_probe_process_sample_reaches_cpu_budget_gate() {
    let key = AdapterKey {
        vendor_id: 0x10de,
        device_id: 0x2882,
        luid_high: 0,
        luid_low: decimal_env("R237_OWNER_LUID_LOW")
            .try_into()
            .expect("R237_LUID_OVERFLOW"),
        node_index: 0,
    };
    let local = Observation {
        adapter: key,
        group: MemorySegment::Local,
        budget: decimal_env("R237_OWNER_LOCAL_BUDGET"),
        current_usage: decimal_env("R237_OWNER_LOCAL_USAGE"),
        available_for_reservation: decimal_env("R237_OWNER_LOCAL_AVAILABLE"),
        current_reservation: decimal_env("R237_OWNER_LOCAL_RESERVATION"),
    };
    let nonlocal = Observation {
        adapter: key,
        group: MemorySegment::NonLocal,
        budget: decimal_env("R237_OWNER_NONLOCAL_BUDGET"),
        current_usage: decimal_env("R237_OWNER_NONLOCAL_USAGE"),
        available_for_reservation: decimal_env("R237_OWNER_NONLOCAL_AVAILABLE"),
        current_reservation: decimal_env("R237_OWNER_NONLOCAL_RESERVATION"),
    };
    // A test-owned 1 MiB synthetic planned job, not a GPU allocation.
    let margin = 8 * 1024 * 1024u64;
    let bytes = 1024 * 1024u64;
    let mut gate = BudgetGate::new(key, MemorySegment::Local, bytes * 2, 2, margin).unwrap();
    let available = local
        .budget
        .saturating_sub(local.current_usage)
        .saturating_sub(margin);
    let expected = if available >= bytes {
        Ok(())
    } else {
        Err(AdmissionError::BudgetPressure)
    };
    assert_eq!(gate.admit(local, bytes, 1), expected);
    let state = gate.snapshot();
    assert_eq!(state.used_bytes, if expected.is_ok() { bytes } else { 0 });
    assert_eq!(
        gate.admit(nonlocal, bytes, 2),
        Err(AdmissionError::WrongTarget)
    );
    assert_eq!(gate.snapshot(), state);
    println!(
        "R237_OWNER_DXGI_TO_RUST_GATE_PASS budget={} usage={} outstanding={} source=separate_probe_process",
        local.budget, local.current_usage, state.used_bytes,
    );
}
