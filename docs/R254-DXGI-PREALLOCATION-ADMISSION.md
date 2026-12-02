# R254 — physical DXGI preallocation admission

Date: 2026-12-02
Repo: NEPTUNEEDER/NEPTUNE
Base: 6d2d95304629be5610e1ee7888099520b7f7b98a3e25c39fe130e1c320cb56b8
Branch: investigation/r254-dxgi-preallocation-admission-20261202
Class: INVESTIGATION, original synthetic GPU fixture only
Target: owner Windows x86-64, NVIDIA 10DE:2882, native MSVC /W4 /WX
Title execution: BLOCKED. Gameplay/FPS/title soak: NOT TESTED.
Release/source provenance: BLOCKED. Completion date: UNKNOWN.

## Finding and first difference

Original tests/r240-d3d12-lifetime.cpp samples real DXGI per-process
LOCAL/NON_LOCAL budgets at before/live/after_release. Its run_one
function unconditionally called three CreateCommittedResource methods
BEFORE the first per-iteration budget read. No budget data prevented the
next allocation. This was observation, not admission.

R254 adds admit_before_gpu_buffers immediately before those three
CreateCommittedResource calls. The selected physical DXGI adapter is
verified against the D3D12 device LUID by existing R240 code.
ID3D12Device::GetResourceAllocationInfo on the one original buffer
descriptor returns a driver-dependent aligned SizeInBytes and Alignment.
Reject zero/invalid/non-power-of-two alignment, unaligned data and
UINT64_MAX or 3x overflow. The three buffer sizes are charged against
BOTH LOCAL and NON_LOCAL QueryVideoMemoryInfo samples to avoid assuming
which memory segment owns upload/readback on this adapter. This can
overreject. It is not an exact residency allocation count.

Each group independently must satisfy
    planned != 0
    CurrentUsage <= Budget
    safety_margin <= Budget - CurrentUsage
    planned <= Budget - CurrentUsage - safety_margin
where safety_margin is an explicit 8 MiB per group. All operations use
subtraction to prevent integer addition wraparound. All samples occur
in the same process immediately before GPU buffer creation. If either
group fails, return failure before any of the three GPU buffers exist.

There is no DXGI reservation API, MakeResident, Evict, real per-resource
residency measurement, or scheduler. Budget is an OS estimate and may
shrink after sampling, while driver allocations may include overhead
not accounted for in GetResourceAllocationInfo. No guarantee of
allocation success, performance improvement or game compatibility.

## Test-first source and controls

RED: Tests for budget_headroom_allows and checked_three_buffer_charge
were committed before implementation.
  e2c5559c5717c1f97ad1e70897c458839310a8ff7df9efff38c1c2bf4d53cf53
MSVC /W4 /WX exit 82 in child compiler, outer script exit 1.
C3861 'budget_headroom_allows' / 'checked_three_buffer_charge'
identifier not found. The R240 scratch directory was cleaned.

GREEN: 13 deterministic scalar cases include exact-fit, one byte over,
usage > budget, oversized margin, zero planned/budget, UINT64_MAX
headroom, overflow and bad allocation alignment and size.
  9dfa0bbd7a39b9e964c0aa3c6f7548f3a9669b94ae91c3c5cc7eec85163512ce

Exact owner command (noninteractive; no game input):
  pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

Observed green:
  R254_BUDGET_SCALAR_NEGATIVES_PASS cases=13
  R254_DXGI_PREALLOCATION_ADMITTED iterations 1,2,3,4
  aligned_buffer=65536
  batch_charge=196608
  margin_per_group=8388608
  R240_GPU_FENCE_COMPLETED iterations 1,2,3,4
  R240_GPU_READBACK_EXACT iterations 1,2,3,4
  R240_PHYSICAL_D3D12_PASS adapter=10de:2882 loops=4
  R240_OWNED_SCRATCH_CLEANED
  R254_PHYSICAL_GPU_PREALLOCATION_PASS

Baseline without R254 was also run on this same physical owner PC
and completed 4/4 real copies. These results are **correctness**
observations; this project has not measured frame-time gains, GPU
workload FPS, resident bytes or shader behavior.

The hardware PowerShell harness additionally verifies exactly one
R254 admission event per iteration, ordered before the existing
post-allocation R240 live DXGI sample. Hosted Windows CI runs
selftests, not physical owner GPU unless -ProbeHardware is explicit.

## Divergence

DIVERGENCE STATUS: PASS (synthetic admission fixture only)
EVENT: 1 before the first CopyBufferRegion and GPU buffer creation
SUBSYSTEM: physical DXGI budget admission
EXPECTED: refuse oversubscribed or invalid aligned buffer requests
ACTUAL: subtraction-bounded admission on both DXGI groups
FIRST DIFFERENCE: before CreateCommittedResource (R240 only sampled later)
REPRO COMMAND: tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
ARTIFACT: owner-local raw R254/R240 stdout; not a game screenshot
REGRESSION TEST: native R240/R254 C++ selftest and PowerShell ordering checks

## License/rollback

Original owner-authored fixture in NEPTUNEEDER/NEPTUNE. No external
code, shader bytes, game assets, old forbidden Git objects or linked
libraries added. Microsoft's public DXGI/D3D12 references:
  https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/ns-dxgi1_4-dxgi_query_video_memory_info
  https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nf-d3d12-id3d12device-getresourceallocationinfo%28uint_uint_constd3d12_resource_desc%29

Retain R50, GAME, dev, github-workspace, ref, all teammates' worktrees,
existing R240 synthetic baseline and all compiled artifacts outside
owned scratch. Rollback after integration is a narrowly reviewed revert
of R254 C++ and harness changes on a clean successor branch followed
by fresh exact-source CI. No force push or destructive protected cleanup.

Next safe action: integrate this tested owner GPU admission into the
existing bounded R235/R237 work-ledger semantics with same-process
fence-confirmed retirement on a synthetic hardware path. Do not add
gameplay HUD or performance optimization until title frame presentation
actually exists.
