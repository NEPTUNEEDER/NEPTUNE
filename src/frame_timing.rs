//! R292 fixed-size frame interval telemetry for a future FPSBox.
//!
//! No timer, window, GPU hook, shader inspection or guest execution is here.
//! The caller must measure REAL consecutive presented-frame intervals.
//! Recording is O(1), heap-free and independent from any render thread.
//! Snapshot copies and sorts 4096 u32 values on demand; call sparingly.
//! Never call synthetic samples gameplay FPS.
pub const FRAME_CAPACITY: usize = 4096;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SampleError {
    ZeroInterval,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct FrameStats {
    pub samples: usize,
    pub min_us: u32,
    pub p50_us: u32,
    pub p95_us: u32,
    pub p99_us: u32,
    pub max_us: u32,
    pub average_us: u64,
    /// 1000 * FPS, derived from total observed duration / sample count.
    pub fps_milli: u64,
    /// 1000 * FPS of the slowest ceil(1% * samples) frames, by mean duration.
    pub fps_1pct_low_milli: u64,
    /// 1000 * FPS of the slowest ceil(0.1% * samples) frames.
    pub fps_0_1pct_low_milli: u64,
}

/// An exact 16 KiB frame-duration array plus two machine-word indices.
/// Not synchronized: one owner must serialize producers and snapshot reads.
pub struct FrameRing {
    intervals_us: [u32; FRAME_CAPACITY],
    count: usize,
    next: usize,
}

impl FrameRing {
    pub const fn new() -> Self {
        Self {
            intervals_us: [0; FRAME_CAPACITY],
            count: 0,
            next: 0,
        }
    }

    /// Record a positive interval measured between two actual presentations.
    /// The caller owns the clock, units, synchronization and sample provenance.
    pub fn record(&mut self, interval_us: u32) -> Result<(), SampleError> {
        if interval_us == 0 {
            return Err(SampleError::ZeroInterval);
        }
        self.intervals_us[self.next] = interval_us;
        self.next += 1;
        if self.next == FRAME_CAPACITY {
            self.next = 0;
        }
        if self.count < FRAME_CAPACITY {
            self.count += 1;
        }
        Ok(())
    }

    /// Forget old observations without scanning or clearing the data array.
    pub fn reset(&mut self) {
        self.count = 0;
        self.next = 0;
    }

    /// Copy the newest samples to a caller-owned buffer in oldest-to-newest
    /// order. No heap allocation, sorting, clock reads, locks or GPU access.
    /// If the buffer is shorter than the history, discard older entries.
    /// The untouched buffer suffix stays as supplied by the caller.
    ///
    /// The producer and reader must be serialized externally.
    /// This is history transport, NOT a real Present/guest FPS measurement.
    pub fn copy_recent_into(&self, output: &mut [u32]) -> usize {
        let copied = self.count.min(output.len());
        if copied == 0 {
            return 0;
        }
        // next is the index of the next write. It is never out of range.
        // For a partial ring next == count; for a full ring next marks oldest.
        let start = if self.next >= copied {
            self.next - copied
        } else {
            FRAME_CAPACITY - (copied - self.next)
        };
        let first = copied.min(FRAME_CAPACITY - start);
        output[..first].copy_from_slice(&self.intervals_us[start..start + first]);
        let remaining = copied - first;
        output[first..copied].copy_from_slice(&self.intervals_us[..remaining]);
        copied
    }

    /// Take a bounded, allocation-free snapshot. Sorting is NOT the record path.
    ///
    /// p50/p95/p99 use nearest-rank order statistics. Low FPS uses the
    /// reciprocal of the average duration of the slowest 1%/0.1% frames,
    /// not the percentile itself and not a frame-generation number.
    pub fn snapshot(&self) -> Option<FrameStats> {
        if self.count == 0 {
            return None;
        }
        let mut scratch = [0u32; FRAME_CAPACITY];
        scratch[..self.count].copy_from_slice(&self.intervals_us[..self.count]);
        let samples = &mut scratch[..self.count];
        samples.sort_unstable();
        let n = samples.len();
        let sum_us: u64 = samples.iter().map(|&x| u64::from(x)).sum();
        Some(FrameStats {
            samples: n,
            min_us: samples[0],
            p50_us: percentile(samples, 50),
            p95_us: percentile(samples, 95),
            p99_us: percentile(samples, 99),
            max_us: samples[n - 1],
            average_us: sum_us / n as u64,
            fps_milli: 1_000_000_000u64 * n as u64 / sum_us,
            fps_1pct_low_milli: slow_fps_milli(samples, 100),
            fps_0_1pct_low_milli: slow_fps_milli(samples, 1000),
        })
    }
}

impl Default for FrameRing {
    fn default() -> Self {
        Self::new()
    }
}

fn percentile(sorted: &[u32], percent: usize) -> u32 {
    // n is at most 4096, percent is one of 50, 95, 99.
    sorted[(sorted.len() * percent).div_ceil(100) - 1]
}

fn slow_fps_milli(sorted: &[u32], denominator: usize) -> u64 {
    // A 4096-sample ring needs at most 41 worst intervals for 1%.
    let n = sorted.len().div_ceil(denominator);
    let sum_us: u64 = sorted.iter().rev().take(n).map(|&x| u64::from(x)).sum();
    1_000_000_000u64 * n as u64 / sum_us
}


/// Admission-only clock delta state for externally measured Present timestamps.
///
/// Callers must supply consecutive timestamps from the same monotonic clock,
/// in integer microseconds. This does not hook DXGI or establish sample origin.
/// The gate does not own a ring: callers serialize this gate and ring together.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub struct PresentStampGate {
    last_accepted_us: Option<u64>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PresentStampError {
    NonMonotonic,
    IntervalTooLarge,
}

impl PresentStampGate {
    pub const fn new() -> Self {
        Self {
            last_accepted_us: None,
        }
    }

    /// The first timestamp establishes an epoch, not a frame duration.
    /// Rejected observations never advance the epoch or mutate history.
    /// true means a positive duration was recorded, false means only primed.
    pub fn ingest(
        &mut self,
        timestamp_us: u64,
        history: &mut FrameRing,
    ) -> Result<bool, PresentStampError> {
        let Some(previous_us) = self.last_accepted_us else {
            self.last_accepted_us = Some(timestamp_us);
            return Ok(false);
        };
        let delta = timestamp_us
            .checked_sub(previous_us)
            .filter(|&value| value != 0)
            .ok_or(PresentStampError::NonMonotonic)?;
        let duration = u32::try_from(delta).map_err(|_| PresentStampError::IntervalTooLarge)?;
        history
            .record(duration)
            .map_err(|_| PresentStampError::NonMonotonic)?;
        self.last_accepted_us = Some(timestamp_us);
        Ok(true)
    }

    /// Explicit new clock epoch; also clear history so different epochs
    /// cannot silently share FPS statistics.
    pub fn reset(&mut self, history: &mut FrameRing) {
        self.last_accepted_us = None;
        history.reset();
    }
}
