//! R239 deterministic quota changes for the existing CPU work-charge ledger.
//! No hardware memory allocation, no GPU residency, no Xbox title execution.
use neptune_pe::work_budget::{BudgetQueue, Rejection, Retired};

#[test]
fn quota_shrink_below_outstanding_never_underruns_or_evicts() {
    let mut q = BudgetQueue::new(100, 4).unwrap();
    q.try_admit(60, 1).unwrap();
    q.try_admit(30, 2).unwrap();
    let pending = q.snapshot();
    assert_eq!(pending.used_bytes, 90);
    q.set_admission_limit(20);
    assert_eq!(q.snapshot(), pending, "R239_SHRINK_MUTATED_PENDING");
    assert_eq!(q.try_admit(1, 3), Err(Rejection::ByteBudget));
    assert_eq!(q.snapshot(), pending, "R239_REJECT_MUTATED_STATE");
    assert_eq!(q.retire_through(1), Ok(Retired { jobs: 1, bytes: 60 }));
    assert_eq!(q.try_admit(1, 3), Err(Rejection::ByteBudget));
    assert_eq!(q.retire_through(2), Ok(Retired { jobs: 1, bytes: 30 }));
    assert_eq!(q.try_admit(20, 3), Ok(()));
    let full = q.snapshot();
    assert_eq!(q.try_admit(1, 4), Err(Rejection::ByteBudget));
    assert_eq!(q.snapshot(), full);
    assert_eq!(q.retire_through(3), Ok(Retired { jobs: 1, bytes: 20 }));
    assert_eq!(q.snapshot().high_water_bytes, 90);
    println!("R239_SHRINK_PENDING_NO_EVICTION_PASS");
}

#[test]
fn zero_quota_freezes_only_new_work_and_growth_preserves_fences() {
    let mut q = BudgetQueue::new(8, 2).unwrap();
    q.set_admission_limit(0);
    assert_eq!(q.try_admit(1, 1), Err(Rejection::OversizedJob));
    assert_eq!(q.snapshot().queued_jobs, 0);
    q.set_admission_limit(8);
    q.try_admit(8, 1).unwrap();
    let before = q.snapshot();
    q.set_admission_limit(1);
    assert_eq!(q.try_admit(1, 2), Err(Rejection::ByteBudget));
    assert_eq!(q.snapshot(), before);
    q.set_admission_limit(u64::MAX);
    q.try_admit(u64::MAX - 8, 2).unwrap();
    assert_eq!(q.snapshot().used_bytes, u64::MAX);
    assert_eq!(
        q.retire_through(2),
        Ok(Retired {
            jobs: 2,
            bytes: u64::MAX
        })
    );
    q.set_admission_limit(8);
    q.try_admit(8, 3).unwrap();
    assert_eq!(q.snapshot().last_submitted, 3);
    assert_eq!(q.snapshot().high_water_bytes, u64::MAX);
    println!("R239_ZERO_AND_UINT64_QUOTA_PASS");
}

#[test]
fn dynamic_quota_trace_matches_independent_fifo_oracle() {
    let mut q = BudgetQueue::new(96, 4).unwrap();
    let mut outstanding: Vec<(u64, u64)> = Vec::new();
    let mut limit = 96u64;
    let mut high_water = 0u64;
    let mut rejects = 0usize;

    for event in 1..=2048u64 {
        if event % 13 == 0 {
            limit = (event * 7) % 129;
            let before = q.snapshot();
            q.set_admission_limit(limit);
            assert_eq!(
                q.snapshot(),
                before,
                "R239_QUOTA_RECONFIG_STATE event={event}"
            );
        }
        let planned = (event * 11) % 23 + 1;
        let used: u64 = outstanding.iter().map(|(_, bytes)| *bytes).sum();
        let before = q.snapshot();
        let expected = if planned > limit {
            Err(Rejection::OversizedJob)
        } else if outstanding.len() >= 4 {
            Err(Rejection::JobSlots)
        } else if planned > limit.saturating_sub(used) {
            Err(Rejection::ByteBudget)
        } else {
            Ok(())
        };
        let actual = q.try_admit(planned, event);
        assert_eq!(
            actual, expected,
            "R239_FIRST_DIFFERENCE admit event={event} limit={limit} used={used}"
        );
        if actual.is_ok() {
            outstanding.push((event, planned));
            high_water = high_water.max(used + planned);
        } else {
            rejects += 1;
            assert_eq!(q.snapshot(), before, "R239_REJECTION_STATE event={event}");
        }
        if event % 5 == 0 {
            let completed = event - 2;
            let count = outstanding.len();
            let bytes: u64 = outstanding
                .iter()
                .filter(|(fence, _)| *fence <= completed)
                .map(|(_, bytes)| *bytes)
                .sum();
            outstanding.retain(|(fence, _)| *fence > completed);
            assert_eq!(
                q.retire_through(completed),
                Ok(Retired {
                    jobs: count - outstanding.len(),
                    bytes
                }),
                "R239_FIRST_DIFFERENCE retire event={event}"
            );
        }
        let state = q.snapshot();
        assert_eq!(
            state.used_bytes,
            outstanding.iter().map(|(_, bytes)| *bytes).sum::<u64>(),
            "R239_LEDGER_SUM event={event}"
        );
        assert_eq!(
            state.queued_jobs,
            outstanding.len(),
            "R239_QUEUE_LENGTH event={event}"
        );
        assert_eq!(
            state.high_water_bytes, high_water,
            "R239_HIGH_WATER event={event}"
        );
    }
    assert!(rejects > 0, "R239_REJECTIONS_NOT_EXERCISED");
    println!("R239_QUOTA_SCALAR_DIFFERENTIAL_PASS events=2048 rejected={rejects}");
}
