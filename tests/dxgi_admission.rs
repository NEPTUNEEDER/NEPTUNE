//! R237 original synthetic differential for CPU-side DXGI budget admission.
//! All samples are caller-provided; no D3D12 allocations or game code.
use neptune_pe::dxgi_admission::{
    AdapterKey, AdmissionError, BudgetGate, MemorySegment, Observation,
};
use neptune_pe::work_budget::{Rejection, Retired, Snapshot};

const ADAPTER: AdapterKey = AdapterKey {
    vendor_id: 0x10de,
    device_id: 0x2882,
    luid_high: 0,
    luid_low: 0xa96d,
    node_index: 0,
};

fn reading(group: MemorySegment, budget: u64, usage: u64) -> Observation {
    Observation {
        adapter: ADAPTER,
        group,
        budget,
        current_usage: usage,
        available_for_reservation: 77,
        current_reservation: 12,
    }
}

#[test]
fn shrinking_budget_preserves_pending_charges_and_rejects_new_work() {
    let mut g = BudgetGate::new(ADAPTER, MemorySegment::Local, 100, 4, 10).unwrap();
    assert_eq!(
        g.admit(reading(MemorySegment::Local, 100, 20), 50, 1),
        Ok(())
    );
    let before = g.snapshot();
    assert_eq!(before.used_bytes, 50);
    let smaller = reading(MemorySegment::Local, 40, 25);
    assert_eq!(g.admit(smaller, 1, 2), Err(AdmissionError::BudgetPressure));
    assert_eq!(
        g.snapshot(),
        before,
        "R237_FIRST_DIFFERENCE shrink mutation"
    );
    assert_eq!(g.retire_through(1), Ok(Retired { jobs: 1, bytes: 50 }));
    assert_eq!(g.admit(smaller, 6, 2), Err(AdmissionError::BudgetPressure));
    assert_eq!(g.admit(smaller, 5, 2), Ok(()));
    assert_eq!(g.snapshot().used_bytes, 5);
    println!("R237_BUDGET_SHRINK_NO_MUTATION_PASS");
}

#[test]
fn wrong_adapter_node_or_segment_must_not_admit() {
    let mut g = BudgetGate::new(ADAPTER, MemorySegment::Local, 100, 2, 0).unwrap();
    let mut sample = reading(MemorySegment::NonLocal, 100, 0);
    assert_eq!(g.admit(sample, 1, 1), Err(AdmissionError::WrongTarget));
    sample.group = MemorySegment::Local;
    sample.adapter.luid_low ^= 1;
    assert_eq!(g.admit(sample, 1, 1), Err(AdmissionError::WrongTarget));
    sample.adapter = ADAPTER;
    sample.adapter.node_index = 1;
    assert_eq!(g.admit(sample, 1, 1), Err(AdmissionError::WrongTarget));
    assert_eq!(g.snapshot().used_bytes, 0);
    assert_eq!(g.snapshot().last_submitted, 0);
    assert_eq!(g.admit(reading(MemorySegment::Local, 100, 0), 1, 1), Ok(()));
    println!("R237_ADAPTER_SEGMENT_MUTANTS_REJECTED");
}

#[test]
fn zero_overage_margin_and_unsigned_extremes_fail_closed() {
    let mut g = BudgetGate::new(ADAPTER, MemorySegment::Local, u64::MAX, 2, 8).unwrap();
    for (budget, usage) in [(0, 0), (7, 0), (7, 8), (12, 13), (8, 0)] {
        let before = g.snapshot();
        assert_eq!(
            g.admit(reading(MemorySegment::Local, budget, usage), 1, 1),
            Err(AdmissionError::BudgetPressure),
        );
        assert_eq!(g.snapshot(), before);
    }
    assert_eq!(
        g.admit(reading(MemorySegment::Local, u64::MAX, 0), u64::MAX - 8, 1),
        Ok(())
    );
    let full = g.snapshot();
    assert_eq!(
        g.admit(reading(MemorySegment::Local, u64::MAX, 0), 1, 2),
        Err(AdmissionError::BudgetPressure)
    );
    assert_eq!(g.snapshot(), full);
    assert_eq!(
        g.retire_through(1),
        Ok(Retired {
            jobs: 1,
            bytes: u64::MAX - 8
        })
    );
    println!("R237_SATURATING_HEADROOM_BOUNDARIES_PASS");
}

#[test]
fn reservation_hints_do_not_change_budget_math_or_queue() {
    let mut g = BudgetGate::new(ADAPTER, MemorySegment::Local, 100, 2, 5).unwrap();
    let mut sample = reading(MemorySegment::Local, 100, 20);
    sample.available_for_reservation = 0;
    sample.current_reservation = u64::MAX;
    assert_eq!(g.admit(sample, 75, 1), Ok(()));
    let full = g.snapshot();
    sample.available_for_reservation = u64::MAX;
    sample.current_reservation = 0;
    assert_eq!(g.admit(sample, 1, 2), Err(AdmissionError::BudgetPressure));
    assert_eq!(g.snapshot(), full);
    println!("R237_RESERVATION_HINTS_UNMODIFIED_PASS");
}

#[test]
fn host_work_fence_and_config_guards_remain_authoritative() {
    let mut g = BudgetGate::new(ADAPTER, MemorySegment::Local, 10, 1, 0).unwrap();
    let ok = reading(MemorySegment::Local, 100, 0);
    assert_eq!(
        g.admit(ok, 0, 1),
        Err(AdmissionError::HostWork(Rejection::ZeroBytes))
    );
    assert_eq!(
        g.admit(ok, 1, 0),
        Err(AdmissionError::HostWork(Rejection::ZeroFence))
    );
    assert_eq!(g.admit(ok, 9, 1), Ok(()));
    let state = g.snapshot();
    assert_eq!(
        g.admit(ok, 1, 2),
        Err(AdmissionError::HostWork(Rejection::JobSlots))
    );
    assert_eq!(
        g.admit(ok, 1, 1),
        Err(AdmissionError::HostWork(Rejection::StaleFence))
    );
    assert_eq!(g.snapshot(), state);
    assert_eq!(g.retire_through(1), Ok(Retired { jobs: 1, bytes: 9 }));
    assert_eq!(g.retire_through(0), Err(Rejection::FenceRegression));
    println!("R237_HOST_FENCE_LIFETIME_PRESERVED");
}

#[test]
fn changing_budget_4096_event_trace_matches_independent_scalar_oracle() {
    // One owner, no workers. Every attempted event uses a synthetic new
    // observation; the independent oracle does not call BudgetGate logic.
    let mut g = BudgetGate::new(ADAPTER, MemorySegment::Local, 96, 12, 5).unwrap();
    let mut records: Vec<(u64, u64)> = Vec::new();
    let mut refused = 0usize;
    let mut overage = 0usize;
    for event in 1..=4096u64 {
        let budget = (event.wrapping_mul(17) % 113) + 12;
        let usage = event.wrapping_mul(19) % 47;
        let bytes = (event.wrapping_mul(7) % 23) + 1;
        let sample = reading(MemorySegment::Local, budget, usage);
        let pending: u64 = records.iter().map(|(_, b)| *b).sum();
        let remaining = budget
            .saturating_sub(usage)
            .saturating_sub(5)
            .saturating_sub(pending);
        let expected = if bytes > remaining {
            Err(AdmissionError::BudgetPressure)
        } else if records.len() >= 12 {
            Err(AdmissionError::HostWork(Rejection::JobSlots))
        } else if bytes > 96 {
            Err(AdmissionError::HostWork(Rejection::OversizedJob))
        } else if bytes > 96 - pending {
            Err(AdmissionError::HostWork(Rejection::ByteBudget))
        } else {
            Ok(())
        };
        let previous = g.snapshot();
        let actual = g.admit(sample, bytes, event);
        assert_eq!(
            actual, expected,
            "R237_ADMIT_FIRST_DIFFERENCE event={event} budget={budget} usage={usage} pending={pending}"
        );
        if actual.is_ok() {
            records.push((event, bytes));
        } else {
            refused += 1;
            if usage > budget {
                overage += 1;
            }
            assert_eq!(g.snapshot(), previous, "R237_REJECT_MUTATION event={event}");
        }
        if event % 7 == 0 {
            let completed = event - 3;
            let before_count = records.len();
            let before_bytes: u64 = records.iter().map(|(_, b)| *b).sum();
            records.retain(|(f, _)| *f > completed);
            let after_bytes: u64 = records.iter().map(|(_, b)| *b).sum();
            assert_eq!(
                g.retire_through(completed),
                Ok(Retired {
                    jobs: before_count - records.len(),
                    bytes: before_bytes - after_bytes
                }),
                "R237_RETIRE_FIRST_DIFFERENCE event={event}"
            );
        }
        let Snapshot {
            used_bytes,
            queued_jobs,
            high_water_bytes,
            ..
        } = g.snapshot();
        assert_eq!(
            used_bytes,
            records.iter().map(|(_, b)| *b).sum(),
            "R237_LEDGER_FIRST_DIFFERENCE event={event}"
        );
        assert_eq!(
            queued_jobs,
            records.len(),
            "R237_SLOT_FIRST_DIFFERENCE event={event}"
        );
        assert!(high_water_bytes >= used_bytes && used_bytes <= 96 && queued_jobs <= 12);
    }
    assert!(refused > 0 && overage > 0);
    println!("R237_DYNAMIC_BUDGET_SCALAR_ORACLE_PASS events=4096");
}

#[test]
fn prior_r236_physical_numbers_are_a_recorded_fixture_not_a_live_gpu_test() {
    let local = reading(MemorySegment::Local, 7_537_164_288, 0);
    let nonlocal = reading(MemorySegment::NonLocal, 16_287_750_144, 0);
    let mut local_gate = BudgetGate::new(
        ADAPTER,
        MemorySegment::Local,
        32 * 1024 * 1024,
        2,
        8 * 1024 * 1024,
    )
    .unwrap();
    assert_eq!(local_gate.admit(local, 4 * 1024 * 1024, 1), Ok(()));
    assert_eq!(
        local_gate.admit(nonlocal, 1, 2),
        Err(AdmissionError::WrongTarget)
    );
    assert_eq!(local_gate.snapshot().used_bytes, 4 * 1024 * 1024);
    println!("R237_R236_RECORDED_BUDGET_FIXTURE_PASS");
}
