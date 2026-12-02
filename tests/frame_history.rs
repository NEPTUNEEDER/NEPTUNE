//! R293 FPSBox graph feed: chronological, caller-owned storage only.
//! These samples are synthetic; no Present callback or title FPS is implied.
use neptune_pe::frame_timing::{FRAME_CAPACITY, FrameRing, SampleError};
use std::collections::VecDeque;

#[test]
fn r293_empty_partial_and_zero_destination_keep_sentinels() {
    let mut ring = FrameRing::new();
    let mut out = [u32::MAX; 5];
    assert_eq!(ring.copy_recent_into(&mut out), 0);
    assert_eq!(out, [u32::MAX; 5]);

    for us in [30_000, 10_000, 40_000] {
        ring.record(us).unwrap();
    }
    assert_eq!(ring.copy_recent_into(&mut []), 0);
    assert_eq!(ring.copy_recent_into(&mut out), 3);
    assert_eq!(out, [30_000, 10_000, 40_000, u32::MAX, u32::MAX]);

    let mut latest = [0u32; 2];
    assert_eq!(ring.copy_recent_into(&mut latest), 2);
    assert_eq!(latest, [10_000, 40_000]);
    assert_eq!(ring.record(0), Err(SampleError::ZeroInterval));
    assert_eq!(ring.copy_recent_into(&mut latest), 2);
    assert_eq!(latest, [10_000, 40_000]);

    ring.reset();
    assert_eq!(ring.copy_recent_into(&mut latest), 0);
    ring.record(9_999).unwrap();
    assert_eq!(ring.copy_recent_into(&mut latest), 1);
    assert_eq!(latest, [9_999, 40_000]);
}

#[test]
fn r293_full_ring_wrap_and_large_destination_are_bounded() {
    let mut ring = FrameRing::new();
    for n in 1..=FRAME_CAPACITY {
        ring.record(n as u32).unwrap();
    }
    ring.record(99_999).unwrap();
    let mut full = vec![u32::MAX; FRAME_CAPACITY + 17];
    let written = ring.copy_recent_into(&mut full);
    assert_eq!(written, FRAME_CAPACITY);
    assert_eq!(full[0], 2);
    assert_eq!(full[FRAME_CAPACITY - 2], FRAME_CAPACITY as u32);
    assert_eq!(full[FRAME_CAPACITY - 1], 99_999);
    assert!(full[FRAME_CAPACITY..].iter().all(|&x| x == u32::MAX));

    let mut last = [0u32; 3];
    assert_eq!(ring.copy_recent_into(&mut last), 3);
    assert_eq!(
        last,
        [(FRAME_CAPACITY - 1) as u32, FRAME_CAPACITY as u32, 99_999]
    );
}

#[test]
fn r293_multiwrap_history_matches_independent_queue() {
    let mut ring = FrameRing::new();
    let mut history = VecDeque::<u32>::new();
    for i in 0..(FRAME_CAPACITY * 3 + 29) {
        let us = (i as u32).wrapping_mul(79_019) % 99_999 + 1;
        ring.record(us).unwrap();
        history.push_back(us);
        if history.len() > FRAME_CAPACITY {
            history.pop_front();
        }
        if i % 257 == 0 || i == FRAME_CAPACITY * 3 + 28 {
            for &capacity in &[
                0,
                1,
                7,
                64,
                511,
                FRAME_CAPACITY - 1,
                FRAME_CAPACITY,
                FRAME_CAPACITY + 1,
            ] {
                let mut buf = vec![u32::MAX; capacity];
                let count = ring.copy_recent_into(&mut buf);
                let expected_count = capacity.min(history.len());
                let expected: Vec<u32> = history
                    .iter()
                    .rev()
                    .take(expected_count)
                    .rev()
                    .copied()
                    .collect();
                assert_eq!(count, expected_count, "step={i}, capacity={capacity}");
                assert_eq!(
                    &buf[..count],
                    expected.as_slice(),
                    "step={i}, capacity={capacity}"
                );
                assert!(buf[count..].iter().all(|&v| v == u32::MAX));
            }
        }
    }
}
