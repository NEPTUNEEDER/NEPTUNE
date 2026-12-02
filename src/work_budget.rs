//! R235 original bounded host-work accounting; no D3D12/GPU allocation.
//!
//! One owner submits monotonically increasing fence values. Each accepted
//! reservation consumes one slot and a caller-provided *planned* byte charge.
//! Only observed completion may release charges. No eviction, threads, disk
//! I/O, GPU handles, or async workers are hidden inside this module.
use std::collections::VecDeque;

const MAX_JOBS: usize = 4096;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Rejection {
    ZeroByteBudget,
    ZeroJobSlots,
    TooManySlots,
    ZeroBytes,
    ZeroFence,
    OversizedJob,
    StaleFence,
    JobSlots,
    ByteBudget,
    FenceRegression,
    Allocation,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Snapshot {
    pub used_bytes: u64,
    pub high_water_bytes: u64,
    pub queued_jobs: usize,
    pub last_submitted: u64,
    pub last_completed: u64,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Retired {
    pub jobs: usize,
    pub bytes: u64,
}

#[derive(Debug, Clone, Copy)]
struct Reservation {
    fence: u64,
    bytes: u64,
}

/// FIFO charge ledger for a *single*, externally synchronized monotonic
/// completion stream. Capacity is not allocated up front and is bounded by
/// the explicit slot budget. This is not a physical VRAM residency manager.
#[derive(Debug)]
pub struct BudgetQueue {
    limit_bytes: u64,
    limit_jobs: usize,
    used_bytes: u64,
    high_water_bytes: u64,
    last_submitted: u64,
    last_completed: u64,
    outstanding: VecDeque<Reservation>,
}

impl BudgetQueue {
    pub fn new(limit_bytes: u64, limit_jobs: usize) -> Result<Self, Rejection> {
        if limit_bytes == 0 {
            return Err(Rejection::ZeroByteBudget);
        }
        if limit_jobs == 0 {
            return Err(Rejection::ZeroJobSlots);
        }
        if limit_jobs > MAX_JOBS {
            return Err(Rejection::TooManySlots);
        }
        Ok(Self {
            limit_bytes,
            limit_jobs,
            used_bytes: 0,
            high_water_bytes: 0,
            last_submitted: 0,
            last_completed: 0,
            outstanding: VecDeque::new(),
        })
    }

    /// Change the admission ceiling for planned *host* work, not physical VRAM.
    ///
    /// A reduced ceiling never frees outstanding charges, rewrites fences,
    /// or lowers the historical high-water mark. Zero freezes new admissions.
    /// An owner must avoid double-counting work already reflected in a
    /// separate DXGI process-usage snapshot. No DXGI call occurs here.
    pub fn set_admission_limit(&mut self, limit_bytes: u64) {
        self.limit_bytes = limit_bytes;
    }

    pub fn snapshot(&self) -> Snapshot {
        Snapshot {
            used_bytes: self.used_bytes,
            high_water_bytes: self.high_water_bytes,
            queued_jobs: self.outstanding.len(),
            last_submitted: self.last_submitted,
            last_completed: self.last_completed,
        }
    }

    /// Reject before committing any observable reservation. The caller
    /// decides whether to wait, retry, lower quality, or drop optional work.
    pub fn try_admit(&mut self, bytes: u64, fence: u64) -> Result<(), Rejection> {
        if bytes == 0 {
            return Err(Rejection::ZeroBytes);
        }
        if fence == 0 {
            return Err(Rejection::ZeroFence);
        }
        if bytes > self.limit_bytes {
            return Err(Rejection::OversizedJob);
        }
        if fence <= self.last_submitted || fence <= self.last_completed {
            return Err(Rejection::StaleFence);
        }
        if self.outstanding.len() >= self.limit_jobs {
            return Err(Rejection::JobSlots);
        }
        // A refreshed admission ceiling may be less than outstanding charges.
        // Saturating subtraction rejects further work without underflow.
        if bytes > self.limit_bytes.saturating_sub(self.used_bytes) {
            return Err(Rejection::ByteBudget);
        }
        self.outstanding
            .try_reserve(1)
            .map_err(|_| Rejection::Allocation)?;
        self.outstanding.push_back(Reservation { fence, bytes });
        self.used_bytes += bytes; // provably <= limit_bytes
        self.high_water_bytes = self.high_water_bytes.max(self.used_bytes);
        self.last_submitted = fence;
        Ok(())
    }

    /// Only a monotonically observed completion value retires resources.
    /// A higher value is allowed even with no outstanding submissions:
    /// a shared external fence may advance while this ledger has no work.
    pub fn retire_through(&mut self, completed_fence: u64) -> Result<Retired, Rejection> {
        if completed_fence < self.last_completed {
            return Err(Rejection::FenceRegression);
        }
        let mut retired = Retired { jobs: 0, bytes: 0 };
        while self
            .outstanding
            .front()
            .is_some_and(|job| job.fence <= completed_fence)
        {
            let job = self.outstanding.pop_front().expect("checked nonempty");
            self.used_bytes -= job.bytes; // invariant: outstanding sum == used
            retired.jobs += 1; // bounded by MAX_JOBS
            retired.bytes += job.bytes; // cannot exceed limit_bytes
        }
        self.last_completed = completed_fence;
        Ok(retired)
    }
}
