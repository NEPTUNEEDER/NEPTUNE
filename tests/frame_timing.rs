//! R292 deterministic frame timing oracle. No GUI, GPU calls or title data.
use neptune_pe::frame_timing::{FRAME_CAPACITY, FrameRing, SampleError};

fn percentile_oracle(values: &[u32], percent: usize) -> u32 {
    let mut sorted = values.to_vec();
    sorted.sort_unstable();
    let rank = (sorted.len() * percent).div_ceil(100);
    sorted[rank - 1]
}

fn slow_fps_oracle(values: &[u32], worst_per_mille: usize) -> u64 {
    let mut sorted = values.to_vec();
    sorted.sort_unstable();
    let worst = (sorted.len() * worst_per_mille).div_ceil(1000);
    let duration: u64 = sorted
        .iter()
        .rev()
        .take(worst)
        .map(|&us| u64::from(us))
        .sum();
    (1_000_000_000u64 * worst as u64) / duration
}

#[test]
fn r292_empty_zero_and_reset_fail_closed() {
    let mut ring = FrameRing::new();
    assert_eq!(ring.snapshot(), None);
    assert_eq!(ring.record(0), Err(SampleError::ZeroInterval));
    assert_eq!(ring.snapshot(), None);
    ring.record(16_667).unwrap();
    assert_eq!(ring.snapshot().unwrap().samples, 1);
    ring.reset();
    assert_eq!(ring.snapshot(), None);
    ring.record(10_000).unwrap();
    let s = ring.snapshot().unwrap();
    assert_eq!(s.samples, 1);
    assert_eq!(s.p99_us, 10_000);
}

#[test]
fn r292_nearest_rank_and_slowest_average_are_not_interchanged() {
    let mut ring = FrameRing::new();
    for us in [10_000, 20_000, 40_000, 50_000] {
        ring.record(us).unwrap();
    }
    let s = ring.snapshot().unwrap();
    assert_eq!(s.samples, 4);
    assert_eq!(s.min_us, 10_000);
    assert_eq!(s.p50_us, 20_000);
    assert_eq!(s.p95_us, 50_000);
    assert_eq!(s.p99_us, 50_000);
    assert_eq!(s.max_us, 50_000);
    assert_eq!(s.average_us, 30_000);
    assert_eq!(s.fps_milli, 33_333);
    assert_eq!(s.fps_1pct_low_milli, 20_000);
    assert_eq!(s.fps_0_1pct_low_milli, 20_000);
}

#[test]
fn r292_rollover_retains_only_latest_4096_intervals() {
    let mut ring = FrameRing::new();
    for _ in 0..FRAME_CAPACITY {
        ring.record(10_000).unwrap();
    }
    ring.record(100_000).unwrap();
    let s = ring.snapshot().unwrap();
    assert_eq!(s.samples, FRAME_CAPACITY);
    assert_eq!(s.min_us, 10_000);
    assert_eq!(s.max_us, 100_000);
    assert_eq!(s.p99_us, 10_000);
    assert_eq!(s.average_us, 10_021);
    assert_eq!(s.fps_1pct_low_milli, 82_000);
    assert_eq!(s.fps_0_1pct_low_milli, 35_714);
}

#[test]
fn r292_scalar_oracle_with_8192_deterministic_intervals() {
    use std::collections::VecDeque;
    let mut ring = FrameRing::new();
    let mut oracle = VecDeque::<u32>::new();
    for i in 0..8192u32 {
        let duration = 4_000 + (i.wrapping_mul(79_019) % 96_000);
        ring.record(duration).unwrap();
        oracle.push_back(duration);
        if oracle.len() > FRAME_CAPACITY {
            oracle.pop_front();
        }
    }
    let values: Vec<u32> = oracle.into_iter().collect();
    let s = ring.snapshot().unwrap();
    let sum: u64 = values.iter().map(|&us| u64::from(us)).sum();
    assert_eq!(s.samples, FRAME_CAPACITY);
    assert_eq!(s.average_us, sum / values.len() as u64);
    assert_eq!(s.fps_milli, (1_000_000_000u64 * values.len() as u64) / sum);
    assert_eq!(s.p50_us, percentile_oracle(&values, 50));
    assert_eq!(s.p95_us, percentile_oracle(&values, 95));
    assert_eq!(s.p99_us, percentile_oracle(&values, 99));
    assert_eq!(s.fps_1pct_low_milli, slow_fps_oracle(&values, 10));
    assert_eq!(s.fps_0_1pct_low_milli, slow_fps_oracle(&values, 1));
}

#[test]
fn r292_extreme_duration_does_not_overflow_or_allocate() {
    let mut ring = FrameRing::new();
    for _ in 0..FRAME_CAPACITY {
        ring.record(u32::MAX).unwrap();
    }
    let s = ring.snapshot().unwrap();
    assert_eq!(s.average_us, u64::from(u32::MAX));
    assert_eq!(s.fps_milli, 0);
    assert_eq!(s.fps_1pct_low_milli, 0);
    assert_eq!(s.fps_0_1pct_low_milli, 0);
    // The production sample path stores only a fixed array plus indices.
    assert!(std::mem::size_of::<FrameRing>() <= 17_000);
}

#[test]
fn r293_chronological_readout_empty_partial_and_reset() {
    let mut ring = FrameRing::new();
    let mut output = [u32::MAX; 8];
    assert_eq!(ring.copy_recent_into(&mut output), 0);
    assert_eq!(output, [u32::MAX; 8]);
    assert_eq!(ring.copy_recent_into(&mut []), 0);

    for us in [11, 22, 33, 44, 55] {
        ring.record(us).unwrap();
    }
    assert_eq!(ring.copy_recent_into(&mut output[..3]), 3);
    assert_eq!(&output[..3], &[33, 44, 55]);
    assert_eq!(&output[3..], &[u32::MAX; 5]);
    assert_eq!(ring.copy_recent_into(&mut output), 5);
    assert_eq!(&output[..5], &[11, 22, 33, 44, 55]);
    assert_eq!(&output[5..], &[u32::MAX; 3]);

    let before = ring.snapshot().unwrap();
    assert_eq!(ring.copy_recent_into(&mut []), 0);
    assert_eq!(ring.record(0), Err(SampleError::ZeroInterval));
    assert_eq!(ring.snapshot(), Some(before));

    ring.reset();
    assert_eq!(ring.copy_recent_into(&mut output), 0);
    ring.record(77).unwrap();
    assert_eq!(ring.copy_recent_into(&mut output), 1);
    assert_eq!(output[0], 77);
    println!("R293_FPSBOX_ORDERED_WINDOW_PASS empty=1 partial=1 reset=1");
}

#[test]
fn r293_chronological_readout_wraparound_scalar_differential() {
    let mut ring = FrameRing::new();
    let mut history = std::collections::VecDeque::<u32>::new();
    let total = FRAME_CAPACITY * 2 + 257;
    for i in 0..total {
        let sample = (i as u32).wrapping_mul(37).wrapping_add(1);
        ring.record(sample).unwrap();
        history.push_back(sample);
        if history.len() > FRAME_CAPACITY {
            history.pop_front();
        }
    }
    let expected: Vec<u32> = history.iter().copied().collect();
    let mut all = [0u32; FRAME_CAPACITY];
    assert_eq!(ring.copy_recent_into(&mut all), FRAME_CAPACITY);
    assert_eq!(all.as_slice(), expected.as_slice());
    for window in [1, 2, 7, 64, 1024, FRAME_CAPACITY - 1, FRAME_CAPACITY] {
        let mut output = vec![u32::MAX; window + 1];
        let copied = ring.copy_recent_into(&mut output[..window]);
        assert_eq!(copied, window);
        assert_eq!(
            &output[..window],
            &expected[FRAME_CAPACITY - window..],
            "R293_FIRST_DIFFERENCE_WINDOW={window}"
        );
        assert_eq!(output[window], u32::MAX, "R293_DESTINATION_OVERWRITE");
    }
    assert_eq!(ring.snapshot().unwrap().samples, FRAME_CAPACITY);
    println!("R293_FPSBOX_WRAP_SCALAR_PASS events={total} windows=7");
}

#[test]
fn r295_exact_first_rollover_and_second_cycle_boundary() {
    let mut ring = FrameRing::new();
    let mut full = [0u32; FRAME_CAPACITY + 1];

    // At the exact first full ring the oldest sample is still sample 1.
    for i in 1..=FRAME_CAPACITY as u32 {
        ring.record(i).unwrap();
    }
    full[FRAME_CAPACITY] = 0xdead_beef;
    assert_eq!(ring.copy_recent_into(&mut full), FRAME_CAPACITY);
    for (i, &value) in full[..FRAME_CAPACITY].iter().enumerate() {
        assert_eq!(value, i as u32 + 1, "R295_FIRST_FULL_DIFFERENCE={i}");
    }
    assert_eq!(full[FRAME_CAPACITY], 0xdead_beef);

    // The 4097th sample must evict exactly sample 1, not sample 2.
    ring.record(FRAME_CAPACITY as u32 + 1).unwrap();
    assert_eq!(ring.copy_recent_into(&mut full), FRAME_CAPACITY);
    assert_eq!(full[0], 2);
    assert_eq!(full[FRAME_CAPACITY - 1], 4097);
    let mut newest = [0u32; 3];
    assert_eq!(ring.copy_recent_into(&mut newest), 3);
    assert_eq!(newest, [4095, 4096, 4097]);

    // Crossing precisely the second cycle must not resurrect sample 1.
    for i in 4098..=8192u32 {
        ring.record(i).unwrap();
    }
    assert_eq!(ring.copy_recent_into(&mut full), FRAME_CAPACITY);
    for (i, &value) in full[..FRAME_CAPACITY].iter().enumerate() {
        assert_eq!(value, i as u32 + 4097, "R295_SECOND_FULL_DIFFERENCE={i}");
    }
    assert_eq!(full[FRAME_CAPACITY], 0xdead_beef);
    ring.record(8193).unwrap();
    assert_eq!(ring.copy_recent_into(&mut newest), 3);
    assert_eq!(newest, [8191, 8192, 8193]);
    assert_eq!(ring.snapshot().unwrap().samples, FRAME_CAPACITY);
    println!("R295_EXACT_RING_BOUNDARIES_PASS at=4096,4097,8192,8193");
}

#[test]
fn r294_timestamp_gate_first_sample_then_exact_intervals() {
    use neptune_pe::frame_timing::PresentStampGate;
    let mut gate = PresentStampGate::new();
    let mut ring = FrameRing::new();
    assert_eq!(gate.ingest(500_000, &mut ring), Ok(false));
    assert_eq!(ring.snapshot(), None);
    assert_eq!(gate.ingest(516_667, &mut ring), Ok(true));
    assert_eq!(gate.ingest(533_334, &mut ring), Ok(true));
    let mut out = [u32::MAX; 3];
    assert_eq!(ring.copy_recent_into(&mut out), 2);
    assert_eq!(out, [16_667, 16_667, u32::MAX]);
    assert_eq!(ring.snapshot().unwrap().fps_milli, 59_998);
}

#[test]
fn r294_timestamp_gate_rejects_equal_reverse_and_overlarge_without_mutation() {
    use neptune_pe::frame_timing::{PresentStampError, PresentStampGate};
    let mut gate = PresentStampGate::new();
    let mut ring = FrameRing::new();
    assert_eq!(gate.ingest(100_000, &mut ring), Ok(false));
    assert_eq!(gate.ingest(120_000, &mut ring), Ok(true));
    let old = ring.snapshot();
    assert_eq!(
        gate.ingest(120_000, &mut ring),
        Err(PresentStampError::NonMonotonic)
    );
    assert_eq!(
        gate.ingest(119_999, &mut ring),
        Err(PresentStampError::NonMonotonic)
    );
    assert_eq!(
        gate.ingest(120_000 + u64::from(u32::MAX) + 1, &mut ring),
        Err(PresentStampError::IntervalTooLarge)
    );
    assert_eq!(
        ring.snapshot(),
        old,
        "R294_REJECTED_TIMESTAMP_CHANGED_HISTORY"
    );
    // The last accepted timestamp remains 120000, NOT any rejected sample.
    assert_eq!(gate.ingest(135_000, &mut ring), Ok(true));
    let mut out = [0u32; 2];
    assert_eq!(ring.copy_recent_into(&mut out), 2);
    assert_eq!(out, [20_000, 15_000]);
}

#[test]
fn r294_timestamp_gate_u32_max_and_clock_reset() {
    use neptune_pe::frame_timing::PresentStampGate;
    let mut gate = PresentStampGate::new();
    let mut ring = FrameRing::new();
    let start = u64::MAX - u64::from(u32::MAX);
    assert_eq!(gate.ingest(start, &mut ring), Ok(false));
    assert_eq!(gate.ingest(u64::MAX, &mut ring), Ok(true));
    assert_eq!(ring.snapshot().unwrap().max_us, u32::MAX);
    gate.reset(&mut ring);
    assert_eq!(ring.snapshot(), None);
    assert_eq!(ring.copy_recent_into(&mut [0u32; 4]), 0);
    assert_eq!(gate.ingest(4, &mut ring), Ok(false));
    assert_eq!(gate.ingest(5, &mut ring), Ok(true));
    assert_eq!(ring.snapshot().unwrap().min_us, 1);
    println!("R294_TIMESTAMP_BOUNDARIES_PASS zero=1 backwards=1 overflow=1 reset=1");
}
