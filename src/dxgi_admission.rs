//! R237 synthetic CPU-only DXGI budget admission boundary.
//!
//! Exactly one externally serialized owner passes the latest *same-process*
//! IDXGIAdapter3 local/non-local observation before each proposed job. No
//! COM pointer, D3D12 resource or actual GPU fence lives here. R235 planned
//! bytes are charged conservatively *in addition* to DXGI CurrentUsage;
//! this can double count work already reflected by the OS, but never silently
//! treats a separate probe process's usage as the runtime's own usage.
use crate::work_budget::{BudgetQueue, Rejection, Retired, Snapshot};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MemorySegment {
    Local,
    NonLocal,
}

/// Exact DXGI adapter/node identity. LUID components come from DXGI_ADAPTER_DESC1.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct AdapterKey {
    pub vendor_id: u32,
    pub device_id: u32,
    pub luid_high: i32,
    pub luid_low: u32,
    pub node_index: u32,
}

/// One caller-provided DXGI_QUERY_VIDEO_MEMORY_INFO readback.
///
/// This does not establish sample freshness or same-process provenance.
/// A future runtime must perform the actual QueryVideoMemoryInfo call
/// immediately before admission, in the same process and serialized scope.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Observation {
    pub adapter: AdapterKey,
    pub group: MemorySegment,
    pub budget: u64,
    pub current_usage: u64,
    pub available_for_reservation: u64,
    pub current_reservation: u64,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AdmissionError {
    WrongTarget,
    BudgetPressure,
    HostWork(Rejection),
}

/// Admission only, with explicit private ownership of the original R235 queue.
/// Neither system reservation hints nor physical GPU resources are modified.
#[derive(Debug)]
pub struct BudgetGate {
    adapter: AdapterKey,
    group: MemorySegment,
    safety_margin: u64,
    queue: BudgetQueue,
}

impl BudgetGate {
    pub fn new(
        adapter: AdapterKey,
        group: MemorySegment,
        max_planned_bytes: u64,
        max_jobs: usize,
        safety_margin: u64,
    ) -> Result<Self, Rejection> {
        Ok(Self {
            adapter,
            group,
            safety_margin,
            queue: BudgetQueue::new(max_planned_bytes, max_jobs)?,
        })
    }

    pub fn snapshot(&self) -> Snapshot {
        self.queue.snapshot()
    }

    /// Fails before mutating the queue if a new planned byte charge would
    /// exceed the conservative *current* per-process budget headroom.
    ///
    /// The binding tuple must match exactly. Any budget shrink only blocks
    /// NEW work; accepted jobs remain charged until observed retirement.
    pub fn admit(
        &mut self,
        observation: Observation,
        bytes: u64,
        fence: u64,
    ) -> Result<(), AdmissionError> {
        if observation.adapter != self.adapter || observation.group != self.group {
            return Err(AdmissionError::WrongTarget);
        }
        if bytes == 0 {
            return Err(AdmissionError::HostWork(Rejection::ZeroBytes));
        }
        if fence == 0 {
            return Err(AdmissionError::HostWork(Rejection::ZeroFence));
        }

        // Avoid overflow and never interpret reservation hints as capacity.
        // Conservative accounting can double-charge if CurrentUsage already
        // contains resources planned by the outstanding synthetic queue.
        let remaining = observation
            .budget
            .saturating_sub(observation.current_usage)
            .saturating_sub(self.safety_margin)
            .saturating_sub(self.queue.snapshot().used_bytes);
        if bytes > remaining {
            return Err(AdmissionError::BudgetPressure);
        }
        self.queue
            .try_admit(bytes, fence)
            .map_err(AdmissionError::HostWork)
    }

    /// Caller supplies observed monotonic completion; not a GPU fence poll.
    pub fn retire_through(&mut self, completed_fence: u64) -> Result<Retired, Rejection> {
        self.queue.retire_through(completed_fence)
    }
}
