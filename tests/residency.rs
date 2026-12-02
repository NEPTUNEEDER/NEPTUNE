//! R235 — synthetic bounded residency/backpressure contracts.
//! This never submits graphics commands or measures actual GPU residency.

use neptune_pe::residency::{AdmissionError, BudgetQueue, FenceError};

#[test]
fn admission_rejects_without_consuming_caller_ownership() {
    let mut q = BudgetQueue::new(10, 2).unwrap();
    assert!(q.try_enqueue("first", 6).is_ok());
    assert!(q.try_enqueue("second", 4).is_ok());
    let rejected = q.try_enqueue("third", 1).unwrap_err();
    assert_eq!(rejected.reason, AdmissionError::CapacityExceeded);
    assert_eq!(rejected.item, "third");
    assert_eq!(
        (q.reserved_bytes(), q.pending_count(), q.inflight_count()),
        (10, 2, 0)
    );

    let mut bytes = BudgetQueue::new(10, 3).unwrap();
    assert!(bytes.try_enqueue(11, 7).is_ok());
    let rejected = bytes.try_enqueue(22, 4).unwrap_err();
    assert_eq!(rejected.reason, AdmissionError::BudgetExceeded);
    assert_eq!(rejected.item, 22);
    assert_eq!(bytes.reserved_bytes(), 7);
    println!("R235_BOUNDED_ADMISSION_PASS");
}

#[test]
fn inflight_slot_rejects_without_overbooking_queue_or_gpu_budget() {
    let mut q = BudgetQueue::new(100, 1).unwrap();
    q.try_enqueue(10_u32, 8).unwrap();
    q.submit_one(1).unwrap();
    let rejected = q.try_enqueue(20, 8).unwrap_err();
    assert_eq!(rejected.reason, AdmissionError::CapacityExceeded);
    assert_eq!(rejected.item, 20);
    assert_eq!(
        (q.pending_count(), q.inflight_count(), q.reserved_bytes()),
        (0, 1, 8)
    );
    assert_eq!(q.complete_through(1).unwrap(), vec![10]);
    q.try_enqueue(20, 8).unwrap();
}

#[test]
fn submitted_bytes_remain_owned_until_observed_fence_completion() {
    let mut q = BudgetQueue::new(8, 2).unwrap();
    q.try_enqueue(11_u32, 8).unwrap();
    q.submit_one(7).unwrap();
    assert_eq!(
        (q.pending_count(), q.inflight_count(), q.reserved_bytes()),
        (0, 1, 8)
    );
    assert_eq!(
        q.try_enqueue(22, 1).unwrap_err().reason,
        AdmissionError::BudgetExceeded
    );
    assert_eq!(q.complete_through(6).unwrap(), Vec::<u32>::new());
    assert_eq!(q.reserved_bytes(), 8);
    assert_eq!(q.complete_through(7).unwrap(), vec![11]);
    assert_eq!((q.inflight_count(), q.reserved_bytes()), (0, 0));
    q.try_enqueue(22, 8).unwrap();
    println!("R235_FENCE_LIFETIME_PASS");
}

#[test]
fn fence_errors_leave_all_ownership_and_queue_order_unchanged() {
    let mut q = BudgetQueue::new(8, 3).unwrap();
    q.try_enqueue(1_u32, 3).unwrap();
    q.try_enqueue(2, 4).unwrap();
    q.submit_one(5).unwrap();
    assert_eq!(q.submit_one(5), Err(FenceError::NonIncreasing));
    assert_eq!(q.complete_through(6), Err(FenceError::BeyondSubmitted));
    assert_eq!(
        (q.pending_count(), q.inflight_count(), q.reserved_bytes()),
        (1, 1, 7)
    );
    assert_eq!(q.pending_front(), Some(&2));
    assert_eq!(q.complete_through(4).unwrap(), Vec::<u32>::new());
    assert_eq!(q.complete_through(3), Err(FenceError::Regressed));
    q.submit_one(7).unwrap();
    assert_eq!(q.complete_through(7).unwrap(), vec![1, 2]);
    assert_eq!(q.submit_one(8), Err(FenceError::NoPending));
    assert_eq!(q.reserved_bytes(), 0);
}

#[test]
fn zero_and_overflow_inputs_fail_closed_without_ownership_loss() {
    assert!(matches!(
        BudgetQueue::<u8>::new(0, 1),
        Err(AdmissionError::ZeroBudget)
    ));
    assert!(matches!(
        BudgetQueue::<u8>::new(1, 0),
        Err(AdmissionError::ZeroCapacity)
    ));
    let mut q = BudgetQueue::new(u64::MAX, 2).unwrap();
    assert_eq!(
        q.try_enqueue("zero", 0).unwrap_err().reason,
        AdmissionError::ZeroSized
    );
    assert_eq!(q.reserved_bytes(), 0);
    q.try_enqueue("max", u64::MAX).unwrap();
    let rejected = q.try_enqueue("overflow", 1).unwrap_err();
    assert_eq!(
        (rejected.reason, rejected.item),
        (AdmissionError::Overflow, "overflow")
    );
    assert_eq!(q.reserved_bytes(), u64::MAX);
    assert_eq!(q.pending_count(), 1);
}

#[test]
fn cancel_only_returns_pending_resources_not_submitted_resources() {
    let mut q = BudgetQueue::new(16, 3).unwrap();
    q.try_enqueue(1_u32, 4).unwrap();
    q.try_enqueue(2, 5).unwrap();
    q.submit_one(1).unwrap();
    assert_eq!(q.cancel_pending(), vec![2]);
    assert_eq!(
        (q.reserved_bytes(), q.pending_count(), q.inflight_count()),
        (4, 0, 1)
    );
    q.try_enqueue(3, 12).unwrap();
    assert_eq!(q.complete_through(1).unwrap(), vec![1]);
    assert_eq!(q.pending_front(), Some(&3));
    assert_eq!(q.reserved_bytes(), 12);
    assert_eq!(q.cancel_pending(), vec![3]);
    assert_eq!(q.reserved_bytes(), 0);
}

#[test]
fn fence_batch_releases_only_finished_resources_in_submission_order() {
    let mut q = BudgetQueue::new(12, 3).unwrap();
    for value in 1..=3_u32 {
        q.try_enqueue(value, 4).unwrap();
        q.submit_one(u64::from(value)).unwrap();
    }
    assert_eq!(q.complete_through(2).unwrap(), vec![1, 2]);
    assert_eq!((q.inflight_count(), q.reserved_bytes()), (1, 4));
    assert_eq!(q.complete_through(2).unwrap(), Vec::<u32>::new());
    assert_eq!(q.complete_through(3).unwrap(), vec![3]);
    assert_eq!(q.reserved_bytes(), 0);
}

#[test]
fn bounded_recycle_stress_preserves_accounting_without_growing_outstanding_set() {
    let mut q = BudgetQueue::new(64, 2).unwrap();
    for fence in 1..=20_000_u64 {
        q.try_enqueue(fence, 64).unwrap();
        q.submit_one(fence).unwrap();
        assert_eq!(q.pending_count(), 0);
        assert_eq!(q.inflight_count(), 1);
        assert_eq!(q.reserved_bytes(), 64);
        assert_eq!(q.complete_through(fence).unwrap(), vec![fence]);
        assert_eq!((q.reserved_bytes(), q.inflight_count()), (0, 0));
    }
    assert_eq!(q.complete_through(20_000).unwrap(), Vec::<u64>::new());
    println!("R235_STRESS_ACCOUNTING_PASS cycles=20000");
}
