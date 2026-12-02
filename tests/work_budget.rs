//! Original deterministic host-work admission model; no GPU or game bytes.
use neptune_pe::work_budget::{BudgetQueue, Rejection, Retired};

#[test]
fn byte_pressure_and_job_slots_reject_without_mutation() {
    let mut q = BudgetQueue::new(10, 2).unwrap();
    assert_eq!(q.try_admit(6, 1), Ok(()));
    let first = q.snapshot();
    assert_eq!(q.try_admit(5, 2), Err(Rejection::ByteBudget));
    assert_eq!(q.snapshot(), first, "R235_FIRST_DIFFERENCE byte pressure");
    assert_eq!(q.try_admit(4, 2), Ok(()));
    let full = q.snapshot();
    assert_eq!(full.used_bytes, 10);
    assert_eq!(full.queued_jobs, 2);
    assert_eq!(full.high_water_bytes, 10);
    assert_eq!(q.try_admit(1, 3), Err(Rejection::JobSlots));
    assert_eq!(q.snapshot(), full, "R235_FIRST_DIFFERENCE slots");
    assert_eq!(q.retire_through(1), Ok(Retired { jobs: 1, bytes: 6 }));
    assert_eq!(q.try_admit(6, 3), Ok(()));
    assert_eq!(q.snapshot().used_bytes, 10);
    assert_eq!(q.retire_through(3), Ok(Retired { jobs: 2, bytes: 10 }));
    assert_eq!(q.snapshot().used_bytes, 0);
    assert_eq!(q.snapshot().queued_jobs, 0);
    assert_eq!(q.snapshot().high_water_bytes, 10);
    println!("R235_BACKPRESSURE_NEGATIVES_PASS bytes=10 slots=2");
}

#[test]
fn completion_fence_is_monotonic_and_retirement_is_idempotent() {
    let mut q = BudgetQueue::new(32, 4).unwrap();
    q.try_admit(5, 4).unwrap();
    q.try_admit(7, 8).unwrap();
    assert_eq!(q.retire_through(3), Ok(Retired { jobs: 0, bytes: 0 }));
    assert_eq!(q.retire_through(4), Ok(Retired { jobs: 1, bytes: 5 }));
    assert_eq!(q.retire_through(4), Ok(Retired { jobs: 0, bytes: 0 }));
    let snapshot = q.snapshot();
    assert_eq!(q.retire_through(2), Err(Rejection::FenceRegression));
    assert_eq!(q.try_admit(1, 8), Err(Rejection::StaleFence));
    assert_eq!(q.try_admit(1, 3), Err(Rejection::StaleFence));
    assert_eq!(q.snapshot(), snapshot);
    assert_eq!(q.retire_through(100), Ok(Retired { jobs: 1, bytes: 7 }));
    assert_eq!(q.try_admit(1, 99), Err(Rejection::StaleFence));
    assert_eq!(q.try_admit(1, 101), Ok(()));
    println!("R235_FENCE_FIRST_DIFFERENCE_REJECTED");
}

#[test]
fn zero_invalid_and_u64_extremes_are_bounded() {
    assert_eq!(
        BudgetQueue::new(0, 1).unwrap_err(),
        Rejection::ZeroByteBudget
    );
    assert_eq!(BudgetQueue::new(1, 0).unwrap_err(), Rejection::ZeroJobSlots);
    assert_eq!(
        BudgetQueue::new(1, 4097).unwrap_err(),
        Rejection::TooManySlots
    );
    let mut q = BudgetQueue::new(u64::MAX, 2).unwrap();
    assert_eq!(q.try_admit(0, 1), Err(Rejection::ZeroBytes));
    assert_eq!(q.try_admit(1, 0), Err(Rejection::ZeroFence));
    assert_eq!(q.try_admit(u64::MAX - 1, 1), Ok(()));
    assert_eq!(q.try_admit(2, 2), Err(Rejection::ByteBudget));
    assert_eq!(q.try_admit(1, 2), Ok(()));
    assert_eq!(q.snapshot().used_bytes, u64::MAX);
    assert_eq!(
        q.retire_through(2),
        Ok(Retired {
            jobs: 2,
            bytes: u64::MAX
        })
    );
    assert_eq!(q.try_admit(1, u64::MAX), Ok(()));
    assert_eq!(
        q.retire_through(u64::MAX),
        Ok(Retired { jobs: 1, bytes: 1 })
    );
    assert_eq!(q.try_admit(1, u64::MAX), Err(Rejection::StaleFence));
    assert_eq!(
        BudgetQueue::new(4, 1).unwrap().try_admit(5, 1),
        Err(Rejection::OversizedJob)
    );
    println!("R235_UINT64_AND_CONFIGURATION_NEGATIVES_PASS");
}

#[test]
fn deterministic_4096_event_trace_matches_scalar_outstanding_oracle() {
    let mut q = BudgetQueue::new(64, 8).unwrap();
    let mut oracle: Vec<(u64, u64)> = Vec::new();
    let mut rejected = 0u32;
    for i in 1..=4096u64 {
        let bytes = (i.wrapping_mul(13) % 23) + 1;
        let before = q.snapshot();
        let observed = q.try_admit(bytes, i);
        let outstanding: u64 = oracle.iter().map(|(_, n)| *n).sum();
        let expected = if oracle.len() == 8 {
            Err(Rejection::JobSlots)
        } else if bytes > 64 - outstanding {
            Err(Rejection::ByteBudget)
        } else {
            Ok(())
        };
        assert_eq!(observed, expected, "R235_ADMIT_FIRST_DIFFERENCE event={i}");
        if observed.is_ok() {
            oracle.push((i, bytes));
        } else {
            rejected += 1;
            assert_eq!(q.snapshot(), before, "R235_REJECT_MUTATED_STATE event={i}");
        }
        if i % 7 == 0 {
            let completed = i - 3;
            let before_count = oracle.len();
            let before_bytes: u64 = oracle.iter().map(|(_, n)| *n).sum();
            oracle.retain(|(f, _)| *f > completed);
            let after_bytes: u64 = oracle.iter().map(|(_, n)| *n).sum();
            assert_eq!(
                q.retire_through(completed),
                Ok(Retired {
                    jobs: before_count - oracle.len(),
                    bytes: before_bytes - after_bytes
                }),
                "R235_RETIRE_FIRST_DIFFERENCE event={i}"
            );
        }
        let stats = q.snapshot();
        assert_eq!(
            stats.queued_jobs,
            oracle.len(),
            "R235_QUEUE_FIRST_DIFFERENCE event={i}"
        );
        assert_eq!(
            stats.used_bytes,
            oracle.iter().map(|(_, n)| *n).sum::<u64>(),
            "R235_SUM_FIRST_DIFFERENCE event={i}"
        );
        assert!(stats.used_bytes <= 64 && stats.queued_jobs <= 8);
        assert!(stats.high_water_bytes <= 64 && stats.high_water_bytes >= stats.used_bytes);
    }
    assert!(rejected > 0);
    let snapshot = q.snapshot();
    assert_eq!(
        q.retire_through(4096),
        Ok(Retired {
            jobs: snapshot.queued_jobs,
            bytes: snapshot.used_bytes
        })
    );
    assert_eq!(q.snapshot().used_bytes, 0);
    println!("R235_SCALAR_QUEUE_ORACLE_PASS events=4096");
}

#[test]
fn serial_multi_producer_admission_stays_inside_explicit_owner_lock() {
    use std::sync::{Arc, Mutex};
    let shared = Arc::new(Mutex::new(BudgetQueue::new(48, 6).unwrap()));
    std::thread::scope(|scope| {
        for worker in 0..4 {
            let state = Arc::clone(&shared);
            scope.spawn(move || {
                for i in 0..128 {
                    let mut q = state.lock().unwrap();
                    let next = q.snapshot().last_submitted.checked_add(1).unwrap();
                    if matches!(
                        q.try_admit(8, next),
                        Err(Rejection::JobSlots | Rejection::ByteBudget)
                    ) {
                        q.retire_through(next - 1).unwrap();
                        q.try_admit(8, next).unwrap();
                    }
                    let stats = q.snapshot();
                    assert!(stats.used_bytes <= 48 && stats.queued_jobs <= 6);
                    assert_eq!(stats.used_bytes, stats.queued_jobs as u64 * 8);
                    let _ = worker + i;
                }
            });
        }
    });
    let mut q = shared.lock().unwrap();
    let snap = q.snapshot();
    assert_eq!(
        q.retire_through(snap.last_submitted),
        Ok(Retired {
            jobs: snap.queued_jobs,
            bytes: snap.used_bytes
        })
    );
    println!("R235_SERIAL_OWNERSHIP_PASS workers=4 calls=512");
}
