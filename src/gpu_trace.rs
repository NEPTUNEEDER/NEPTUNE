//! R256 read-only R240/R254 GPU event verifier over the existing R235 ledger.
//! This checks event order and arithmetic, not GPU timing or trusted attestation.
use crate::work_budget::BudgetQueue;

const MAX_LOG_BYTES: usize = 65_536;
const MAX_LOG_LINES: usize = 512;
const ITERATIONS: u64 = 4;
const MAX_PLANNED_BYTES: u64 = 1_048_576;
const MARGIN: u64 = 8 * 1024 * 1024;
const COPY_BYTES: u64 = 4096;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TraceError {
    pub line: usize,
    pub reason: &'static str,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct GpuReceipt {
    pub jobs: u64,
    pub gpu_copy_bytes: u64,
    pub high_water_bytes: u64,
    pub remaining_bytes: u64,
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Stage {
    Admission,
    Live,
    Readback,
    Release,
}

fn field<'a>(line: &'a str, key: &str) -> Option<&'a str> {
    let prefix = format!("{key}=");
    let mut found = None;
    for part in line.split_ascii_whitespace().skip(1) {
        if let Some(value) = part.strip_prefix(&prefix) {
            if found.is_some() || value.is_empty() {
                return None;
            }
            found = Some(value);
        }
    }
    found
}

fn numeric(line: &str, key: &str) -> Option<u64> {
    field(line, key)?.parse::<u64>().ok()
}

fn has_headroom(budget: u64, usage: u64, planned: u64) -> bool {
    usage <= budget && MARGIN <= budget - usage && planned <= budget - usage - MARGIN
}

fn failure(line: usize, reason: &'static str) -> TraceError {
    TraceError { line, reason }
}

/// Verify one bounded owner-visible physical GPU event stream.
///
/// The R254 admission event is a *planned* resource charge. Each GPU fence
/// observation must retire that reservation through the existing R235
/// BudgetQueue before an R240 resource-owner release event can be accepted.
/// The report is an independent log consistency witness only; it cannot
/// authenticate a hardware driver, a log producer, or an actual game frame.
pub fn verify_r240_gpu_trace(raw: &str) -> Result<GpuReceipt, TraceError> {
    if raw.len() > MAX_LOG_BYTES || raw.lines().count() > MAX_LOG_LINES {
        return Err(failure(0, "oversized GPU event log"));
    }
    if raw.as_bytes().contains(&0) {
        return Err(failure(0, "invalid GPU event log"));
    }
    let mut ledger = BudgetQueue::new(MAX_PLANNED_BYTES, 1)
        .map_err(|_| failure(0, "R235 ledger unavailable"))?;
    let mut stage = Stage::Admission;
    let mut next_iteration = 1u64;
    let mut live_mask = 0u8;
    let mut active_charge = 0u64;
    let mut reported_jobs = 0u64;
    let mut physical_pass = false;

    for (index, line) in raw.lines().enumerate() {
        let at = index + 1;
        // Real R240 failures cannot be ignored just because a successful
        // transcript also contains all expected fence/readback witnesses.
        // Match only exact native error event tokens, not arbitrary log text.
        if matches!(
            line.split_ascii_whitespace().next(),
            Some(
                "R240_HRESULT_FAIL"
                    | "R240_GPU_COPY_FIRST_DIFFERENCE"
                    | "R240_UNCERTAIN_INFLIGHT_WORK_TERMINATE"
                    | "R240_CREATE_EVENT_FAIL"
                    | "R240_READBACK_MUTANT_ACCEPTED"
                    | "R240_D3D12_DEVICE_LUID_MISMATCH"
                    | "R240_ADAPTER_10DE_2882_NOT_FOUND"
                    | "R240_UNSUPPORTED_MODE"
            )
        ) {
            return Err(failure(at, "native GPU failure marker"));
        }
        if line.starts_with("R254_DXGI_PREALLOCATION_ADMITTED ") {
            if physical_pass
                || stage != Stage::Admission
                || next_iteration > ITERATIONS
                || numeric(line, "iteration") != Some(next_iteration)
            {
                return Err(failure(at, "unexpected admission"));
            }
            let aligned = numeric(line, "aligned_buffer")
                .ok_or_else(|| failure(at, "aligned buffer charge mismatch"))?;
            let charge = numeric(line, "batch_charge")
                .ok_or_else(|| failure(at, "aligned buffer charge mismatch"))?;
            if aligned < COPY_BYTES
                || aligned % 65_536 != 0
                || aligned.checked_mul(3) != Some(charge)
                || numeric(line, "margin_per_group") != Some(MARGIN)
            {
                return Err(failure(at, "aligned buffer charge mismatch"));
            }
            let numbers = (
                numeric(line, "local_budget"),
                numeric(line, "local_usage"),
                numeric(line, "nonlocal_budget"),
                numeric(line, "nonlocal_usage"),
            );
            let (
                Some(local_budget),
                Some(local_usage),
                Some(nonlocal_budget),
                Some(nonlocal_usage),
            ) = numbers
            else {
                return Err(failure(at, "DXGI budget headroom denied"));
            };
            if !has_headroom(local_budget, local_usage, charge)
                || !has_headroom(nonlocal_budget, nonlocal_usage, charge)
            {
                return Err(failure(at, "DXGI budget headroom denied"));
            }
            ledger
                .try_admit(charge, next_iteration)
                .map_err(|_| failure(at, "R235 reservation rejected"))?;
            active_charge = charge;
            live_mask = 0;
            stage = Stage::Live;
        } else if line.starts_with("R240_DXGI_SAME_PROCESS phase=live ") {
            if stage != Stage::Live || numeric(line, "iteration") != Some(next_iteration) {
                return Err(failure(at, "unexpected live DXGI observation"));
            }
            let bit = match field(line, "group") {
                Some("local") => 1,
                Some("non_local") => 2,
                _ => return Err(failure(at, "unknown live DXGI segment")),
            };
            // The native DXGI fixture prints all four UINT64 fields. A
            // missing, duplicate, nonnumeric or overflowing value cannot
            // become a verified receipt. WDDM may report usage > budget, so
            // this is a format check, not a fabricated residency guarantee.
            for key in ["budget", "usage", "available", "reservation"] {
                if numeric(line, key).is_none() {
                    return Err(failure(at, "malformed live DXGI snapshot"));
                }
            }
            if live_mask & bit != 0 {
                return Err(failure(at, "duplicate live DXGI observation"));
            }
            live_mask |= bit;
        } else if line.starts_with("R240_GPU_FENCE_COMPLETED ") {
            if stage != Stage::Live
                || live_mask != 3
                || numeric(line, "iteration") != Some(next_iteration)
                || numeric(line, "submitted") != Some(next_iteration)
            {
                return Err(failure(at, "unexpected fence completion"));
            }
            if numeric(line, "completed") != Some(next_iteration) {
                return Err(failure(at, "incomplete GPU fence"));
            }
            let retired = ledger
                .retire_through(next_iteration)
                .map_err(|_| failure(at, "R235 fence retirement rejected"))?;
            if retired.jobs != 1 || retired.bytes != active_charge {
                return Err(failure(at, "R235 retirement charge mismatch"));
            }
            stage = Stage::Readback;
        } else if line.starts_with("R240_GPU_READBACK_EXACT ") {
            if stage != Stage::Readback
                || numeric(line, "iteration") != Some(next_iteration)
                || numeric(line, "bytes") != Some(COPY_BYTES)
            {
                return Err(failure(at, "readback iteration or size mismatch"));
            }
            stage = Stage::Release;
        } else if line.starts_with("R240_GPU_RESOURCE_OWNERS_RELEASED ") {
            if stage != Stage::Release || numeric(line, "iteration") != Some(next_iteration) {
                return Err(failure(at, "owner release before verified readback"));
            }
            let snapshot = ledger.snapshot();
            if snapshot.used_bytes != 0 || snapshot.queued_jobs != 0 {
                return Err(failure(at, "resource owners before ledger retirement"));
            }
            reported_jobs += 1;
            next_iteration += 1;
            stage = Stage::Admission;
        } else if line.starts_with("R240_PHYSICAL_D3D12_PASS ") {
            if physical_pass || stage != Stage::Admission || next_iteration != ITERATIONS + 1 {
                return Err(failure(
                    at,
                    "duplicate or premature physical probe completion",
                ));
            }
            if field(line, "adapter") != Some("10de:2882") {
                return Err(failure(at, "untrusted physical probe identity"));
            }
            if numeric(line, "loops") != Some(ITERATIONS)
                || numeric(line, "bytes_per_buffer") != Some(COPY_BYTES)
                || numeric(line, "gpu_copy_bytes") != Some(COPY_BYTES * ITERATIONS)
            {
                return Err(failure(at, "physical probe totals inconsistent"));
            }
            physical_pass = true;
        }
    }
    if !physical_pass || next_iteration != ITERATIONS + 1 || reported_jobs != ITERATIONS {
        return Err(failure(
            raw.lines().count() + 1,
            "physical probe completion missing",
        ));
    }
    let snapshot = ledger.snapshot();
    if snapshot.queued_jobs != 0 || snapshot.used_bytes != 0 {
        return Err(failure(raw.lines().count() + 1, "R235 reservation leaked"));
    }
    Ok(GpuReceipt {
        jobs: reported_jobs,
        gpu_copy_bytes: COPY_BYTES * ITERATIONS,
        high_water_bytes: snapshot.high_water_bytes,
        remaining_bytes: snapshot.used_bytes,
    })
}
