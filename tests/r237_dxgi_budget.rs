//! R237 read-only DXGI snapshot -> R235 CPU charge-ledger differential.
//! No GPU resource creation, OS memory reservation, eviction, or title bytes.
use neptune_pe::work_budget::{BudgetQueue, Rejection, Retired};

fn expected_headroom(budget: u64, current_usage: u64) -> (u64, bool) {
    (budget.saturating_sub(current_usage), current_usage > budget)
}

#[test]
fn scalar_budget_overage_oracle_covers_zero_equality_and_uint64() {
    let cases = [
        (100, 90, 10, false),
        (100, 100, 0, false),
        (100, 110, 0, true),
        (0, 0, 0, false),
        (0, 1, 0, true),
        (u64::MAX, 1, u64::MAX - 1, false),
        (1, u64::MAX, 0, true),
    ];
    for (event, &(budget, usage, expected, over)) in cases.iter().enumerate() {
        assert_eq!(
            expected_headroom(budget, usage),
            (expected, over),
            "R237_HEADROOM_FIRST_DIFFERENCE event={event} budget={budget} usage={usage}"
        );
    }
    println!("R237_SCALAR_HEADROOM_ORACLE_PASS cases={}", cases.len());
}

#[test]
fn planned_charge_crosses_cpu_byte_gate_without_mutating_rejected_state() {
    let budget = 100u64;
    let current_usage = 90u64;
    // AvailableForReservation=8 and CurrentReservation=5 are separate
    // DXGI fields, not byte charges to add/subtract from this ledger.
    let available_for_reservation = 8u64;
    let current_reservation = 5u64;
    let (headroom, over) = expected_headroom(budget, current_usage);
    assert!(!over);
    assert_eq!(headroom, 10);
    assert_ne!(headroom, available_for_reservation);
    assert_ne!(headroom, current_reservation);
    let mut queue = BudgetQueue::new(headroom, 2).unwrap();
    let empty = queue.snapshot();
    assert_eq!(queue.try_admit(11, 1), Err(Rejection::OversizedJob));
    assert_eq!(queue.snapshot(), empty, "R237_OVERSIZED_MUTATED_QUEUE");
    assert_eq!(queue.try_admit(9, 1), Ok(()));
    let admitted = queue.snapshot();
    assert_eq!(queue.try_admit(2, 2), Err(Rejection::ByteBudget));
    assert_eq!(queue.snapshot(), admitted, "R237_FIRST_DIFFERENCE event=2");
    assert_eq!(queue.try_admit(1, 2), Ok(()));
    assert_eq!(queue.snapshot().used_bytes, 10);
    assert_eq!(queue.retire_through(2), Ok(Retired { jobs: 2, bytes: 10 }));
    assert_eq!(queue.snapshot().used_bytes, 0);
    assert_eq!(queue.try_admit(11, 3), Err(Rejection::OversizedJob));
    println!("R237_OVERCOMMIT_AND_ROLLBACK_PASS budget=100 usage=90 planned=11");
}

fn parse_u64(name: &str) -> u64 {
    std::env::var(name)
        .unwrap_or_else(|_| panic!("R237_MISSING_ENV {name}"))
        .parse::<u64>()
        .unwrap_or_else(|_| panic!("R237_BAD_U64 {name}"))
}

#[test]
#[ignore = "must receive a fresh read-only DXGI snapshot from the owner Windows probe"]
fn observed_dxgi_snapshot_matches_queue_admission_oracle() {
    let group = std::env::var("NEPTUNE_R237_GROUP").expect("R237_MISSING_GROUP");
    assert!(group == "local" || group == "non_local", "R237_BAD_GROUP");
    let budget = parse_u64("NEPTUNE_R237_BUDGET");
    let current_usage = parse_u64("NEPTUNE_R237_CURRENT_USAGE");
    let available_for_reservation = parse_u64("NEPTUNE_R237_AVAILABLE_FOR_RESERVATION");
    let current_reservation = parse_u64("NEPTUNE_R237_CURRENT_RESERVATION");
    let provider_headroom = parse_u64("NEPTUNE_R237_REPORTED_HEADROOM");
    let provider_over = parse_u64("NEPTUNE_R237_REPORTED_OVER");
    assert!(provider_over <= 1, "R237_BAD_OVER_BUDGET_FIELD");

    let (headroom, over_budget) = expected_headroom(budget, current_usage);
    assert_eq!(
        headroom, provider_headroom,
        "R237_HEADROOM_FIRST_DIFFERENCE"
    );
    assert_eq!(
        u64::from(over_budget),
        provider_over,
        "R237_OVERAGE_FIRST_DIFFERENCE"
    );
    // The two reservation fields are kept as raw observations; they are
    // deliberately excluded from the planned byte charge calculation.
    println!(
        "R237_RAW_RESERVATION_FIELDS group={group} available={} reserved={}",
        available_for_reservation, current_reservation
    );

    if headroom == 0 {
        assert_eq!(
            BudgetQueue::new(headroom, 2).unwrap_err(),
            Rejection::ZeroByteBudget,
            "R237_ZERO_HEADROOM_GATE"
        );
        println!("R237_ZERO_HEADROOM_REJECT_PASS group={group} over_budget={over_budget}");
    } else {
        let mut q = BudgetQueue::new(headroom, 2).unwrap();
        let clean = q.snapshot();
        if headroom < u64::MAX {
            assert_eq!(
                q.try_admit(headroom + 1, 1),
                Err(Rejection::OversizedJob),
                "R237_FIRST_DIFFERENCE event=1 group={group}"
            );
            assert_eq!(q.snapshot(), clean, "R237_REJECT_MUTATED_EMPTY");
        }
        assert_eq!(q.try_admit(headroom, 1), Ok(()));
        let full = q.snapshot();
        assert_eq!(
            q.try_admit(1, 2),
            Err(Rejection::ByteBudget),
            "R237_FIRST_DIFFERENCE event=2 group={group}"
        );
        assert_eq!(q.snapshot(), full, "R237_REJECT_MUTATED_FULL");
        assert_eq!(
            q.retire_through(1),
            Ok(Retired {
                jobs: 1,
                bytes: headroom
            })
        );
        assert_eq!(q.snapshot().used_bytes, 0);
    }
    println!(
        "R237_OBSERVED_SNAPSHOT_QUEUE_ORACLE_PASS group={group} budget={budget} usage={current_usage} headroom={headroom} over_budget={over_budget} gpu_allocations=0"
    );
}
