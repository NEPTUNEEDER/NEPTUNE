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
fn r294_latest_graph_window_keeps_chronology_after_wrap() {
    let mut ring = FrameRing::new();
    let mut empty = [777u32; 4];
    assert_eq!(ring.copy_latest_into(&mut empty), 0);
    assert_eq!(empty, [777; 4]);

    for us in [12_000, 21_000, 33_000] {
        ring.record(us).unwrap();
    }
    let mut early = [777u32; 5];
    assert_eq!(ring.copy_latest_into(&mut early), 3);
    assert_eq!(early, [12_000, 21_000, 33_000, 777, 777]);

    for i in 0..FRAME_CAPACITY {
        ring.record(1000 + i as u32).unwrap();
    }
    ring.record(99_999).unwrap();
    let mut latest = [0u32; 3];
    assert_eq!(ring.copy_latest_into(&mut latest), 3);
    assert_eq!(latest, [5094, 5095, 99_999]);
    assert_eq!(ring.snapshot().unwrap().max_us, 99_999);

    let mut zero = [];
    assert_eq!(ring.copy_latest_into(&mut zero), 0);
    assert_eq!(ring.record(0), Err(SampleError::ZeroInterval));
    assert_eq!(ring.copy_latest_into(&mut latest), 3);
    assert_eq!(latest, [5094, 5095, 99_999]);

    ring.reset();
    let mut stale = [555u32; 3];
    assert_eq!(ring.copy_latest_into(&mut stale), 0);
    assert_eq!(stale, [555; 3]);
    ring.record(17_000).unwrap();
    assert_eq!(ring.copy_latest_into(&mut stale), 1);
    assert_eq!(stale, [17_000, 555, 555]);
}

#[test]
fn r294_full_graph_history_matches_independent_queue_over_8192_samples() {
    use std::collections::VecDeque;
    let mut ring = FrameRing::new();
    let mut expected = VecDeque::<u32>::new();
    for sample in 1..=8192u32 {
        ring.record(sample).unwrap();
        expected.push_back(sample);
        if expected.len() > FRAME_CAPACITY {
            expected.pop_front();
        }
    }
    let mut actual = [0u32; FRAME_CAPACITY];
    assert_eq!(ring.copy_latest_into(&mut actual), FRAME_CAPACITY);
    assert_eq!(actual.as_slice(), expected.make_contiguous());

    let mut last_two = [0u32; 2];
    assert_eq!(ring.copy_latest_into(&mut last_two), 2);
    assert_eq!(last_two, [8191, 8192]);
    assert_eq!(ring.snapshot().unwrap().samples, FRAME_CAPACITY);
}
