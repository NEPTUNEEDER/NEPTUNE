//! R235 synthetic resource admission and fence-ordered lifetime accounting.
//!
//! This is a single-owner CPU-side model. The caller must supply *observed*
//! GPU completed fence values. It does not call a GPU driver or allocate VRAM.
//! The reserved byte budget covers declared resource payloads, not container
//! overhead. One bounded slot stays occupied until cancellation or completion.

use std::collections::VecDeque;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AdmissionError {
    ZeroBudget,
    ZeroCapacity,
    ZeroSized,
    CapacityExceeded,
    BudgetExceeded,
    Overflow,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FenceError {
    NoPending,
    NonIncreasing,
    Regressed,
    BeyondSubmitted,
}

/// Caller retains the original object on any failed admission.
#[derive(Debug)]
pub struct Rejected<T> {
    pub reason: AdmissionError,
    pub item: T,
}

#[derive(Debug)]
struct Entry<T> {
    item: T,
    bytes: u64,
}

#[derive(Debug)]
struct InFlight<T> {
    entry: Entry<T>,
    fence: u64,
}

/// A bounded admission queue. There is no implicit background worker.
#[derive(Debug)]
pub struct BudgetQueue<T> {
    budget_bytes: u64,
    max_resources: usize,
    reserved_bytes: u64,
    pending: VecDeque<Entry<T>>,
    inflight: VecDeque<InFlight<T>>,
    last_submitted: u64,
    last_completed: u64,
}

impl<T> BudgetQueue<T> {
    pub fn new(budget_bytes: u64, max_resources: usize) -> Result<Self, AdmissionError> {
        if budget_bytes == 0 {
            return Err(AdmissionError::ZeroBudget);
        }
        if max_resources == 0 {
            return Err(AdmissionError::ZeroCapacity);
        }
        Ok(Self {
            budget_bytes,
            max_resources,
            reserved_bytes: 0,
            pending: VecDeque::new(),
            inflight: VecDeque::new(),
            last_submitted: 0,
            last_completed: 0,
        })
    }

    pub fn reserved_bytes(&self) -> u64 {
        self.reserved_bytes
    }

    pub fn pending_count(&self) -> usize {
        self.pending.len()
    }

    pub fn inflight_count(&self) -> usize {
        self.inflight.len()
    }

    pub fn pending_front(&self) -> Option<&T> {
        self.pending.front().map(|entry| &entry.item)
    }

    /// Rejections have no side effects and return ownership of the object.
    pub fn try_enqueue(&mut self, item: T, bytes: u64) -> Result<(), Rejected<T>> {
        if bytes == 0 {
            return Err(Rejected {
                reason: AdmissionError::ZeroSized,
                item,
            });
        }
        let Some(occupied) = self.pending.len().checked_add(self.inflight.len()) else {
            return Err(Rejected {
                reason: AdmissionError::Overflow,
                item,
            });
        };
        if occupied >= self.max_resources {
            return Err(Rejected {
                reason: AdmissionError::CapacityExceeded,
                item,
            });
        }
        let Some(next_bytes) = self.reserved_bytes.checked_add(bytes) else {
            return Err(Rejected {
                reason: AdmissionError::Overflow,
                item,
            });
        };
        if next_bytes > self.budget_bytes {
            return Err(Rejected {
                reason: AdmissionError::BudgetExceeded,
                item,
            });
        }
        self.pending.push_back(Entry { item, bytes });
        self.reserved_bytes = next_bytes;
        Ok(())
    }

    /// Move exactly one pending resource into fence-owned lifetime.
    /// `fence` must be strictly increasing for every submission.
    pub fn submit_one(&mut self, fence: u64) -> Result<(), FenceError> {
        if self.pending.is_empty() {
            return Err(FenceError::NoPending);
        }
        if fence <= self.last_submitted {
            return Err(FenceError::NonIncreasing);
        }
        let entry = self.pending.pop_front().expect("pending checked");
        self.inflight.push_back(InFlight { entry, fence });
        self.last_submitted = fence;
        Ok(())
    }

    /// Recycle resources ONLY after the caller has observed that the GPU
    /// completed `fence`. A caller-supplied guess is not sufficient.
    pub fn complete_through(&mut self, fence: u64) -> Result<Vec<T>, FenceError> {
        if fence < self.last_completed {
            return Err(FenceError::Regressed);
        }
        if fence > self.last_submitted {
            return Err(FenceError::BeyondSubmitted);
        }
        self.last_completed = fence;
        let mut result = Vec::new();
        while self
            .inflight
            .front()
            .is_some_and(|entry| entry.fence <= fence)
        {
            let entry = self.inflight.pop_front().expect("front checked").entry;
            self.reserved_bytes -= entry.bytes;
            result.push(entry.item);
        }
        Ok(result)
    }

    /// Pending objects can be canceled; in-flight objects are never canceled.
    pub fn cancel_pending(&mut self) -> Vec<T> {
        let mut result = Vec::new();
        while let Some(entry) = self.pending.pop_front() {
            self.reserved_bytes -= entry.bytes;
            result.push(entry.item);
        }
        result
    }

    pub fn resource_limit(&self) -> usize {
        self.max_resources
    }
}
