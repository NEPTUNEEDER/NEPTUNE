# R261 — Fail-closed live DXGI telemetry

Date: 2026-12-02
Class: INTEGRATION; bounded GPU evidence verifier, not renderer
Base: main 81a49a00d54a2b8992d87b7321226d382c09d76f06c8d2035c348c28ac1f41c9
Worktree: integration/NEPTUNE-R261-GPU-LIVE-20261202
Branch: investigation/r261-dxgi-live-telemetry-20261202
Hardware: owner Windows x86-64, Rust 1.100.0 MSVC, NVIDIA 10de:2882 (RTX 4060)
Title boot: BLOCKED
Gameplay, real-game FPS and gameplay soak: NOT TESTED
Release/provenance: BLOCKED
Completion date: UNKNOWN

## Finding

The existing R256 src/gpu_trace.rs counted a "phase=live" R240
DXGI same-process sample when it had an in-order iteration and
local/non_local group. It did not parse the four UINT64 values
printed by tests/r240-d3d12-lifetime.cpp:
budget, usage, available, reservation.

Consequently, an original synthetic trace with budget removed from
the first live observation returned the same accepted GpuReceipt
(4 jobs, 16384 copied bytes, 196608 planned high-water, 0 remaining).
This was a false positive in offline telemetry integrity, not a physical
GPU fault. The bug was reproduced at the public verifier boundary.

## Test-first and minimal fix

RED commit: d078af858d5ad48bc2d5d4076fc38100612d5538c5e47335eab1acb9cab6103f
Command:
  cargo test --locked --offline --test r256_gpu_fence_trace r261_rejects_missing_non_numeric_overflow_and_duplicate_live_dxgi_fields -- --exact --nocapture --test-threads=1
Observed exit=101, assertion "mutant must not pass".
First difference: missing first live "budget" key silently accepted.

GREEN commit: 8e6ed5ab712e1580fd25f73aed28c2b31e6275ddff009fe490ae61b452dfd34d
Change: only src/gpu_trace.rs within the existing Live stage.
Require all four fields to parse as unique decimal u64 before accepting
the live observation. The existing field()/numeric() parser rejects
missing, nonnumeric, overflow and duplicate field names.
No new queue, heap, background worker, allocation, dependency or
GPU API is introduced. No guest, title or shader payload is accessed.

Negative tests: four fail-closed mutants of the original live log.
Positive control: CurrentUsage can exceed Budget on WDDM.
The verifier accepts over-budget numeric telemetry as data; it does
NOT treat it as GPU residency admission or a guarantee of headroom.
Primary semantics:
https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/ns-dxgi1_4-dxgi_query_video_memory_info

Focused original synthetic suite: 12 PASS, 0 FAIL, 1 ignored.
The one ignored case is an owner-only fresh physical-log replay.

## CI contract

Source-policy RED: tests/source-policy.ps1 -SelfTest exit 0,
with R261_NATIVE_CI_NEGATIVES_PASS cases=6.
RepoRoot gate exit 1 before adding the step:
  R211_NATIVE_CI_INCOMPLETE ... R261 bounded live DXGI telemetry differential

Source-policy commit: d38b8a4ed1e7b781c0f42a0290499e53d45c02262d0783906cc1c369cae5bbb5
Workflow GREEN commit: 402a11877c6307b1de001ddd1e3c99681b5df357a49cfc58e582add68b75f0b9
Distinct Windows runner step calls cargo test --test r256_gpu_fence_trace
r261_ with --nocapture. It requires both original test markers
(R261_LIVE_DXGI_FIELDS_REJECTED cases=4 and
R261_LIVE_OVERBUDGET_ALLOWED cases=1) plus exit 0.
A top-level PowerShell throw is required on missing witnesses/failed child.
AST/source checks reject missing step, missing command, missing throw,
either missing witness and disabled step: 6/6 negative mutations PASS.
No independent human reviewer gate was added.

Owner local full Rustfmt, strict Clippy, offline cargo test, offline
cargo build and source-policy -SelfTest/-RepoRoot: all exited 0.
Actual native direct R261 witness: 2 PASS.

## Owner physical differential

Owner Windows command:
  pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

Actual result: R240_PHYSICAL_D3D12_PASS adapter=10de:2882
loops=4 bytes_per_buffer=4096 gpu_copy_bytes=16384,
with R240_OWNED_SCRATCH_CLEANED.
Four admission rows and eight live DXGI rows were preserved to an
owner-local untracked source log outside all Git worktrees:
  D:\Projects\NEPTUNE\investigation\R261-PHYSICAL-GPU-402a118-20261202.log
Log size: 4633 bytes
Log SHA-256: 25BBC04AC087936698659363238405E43C7D0F469D6A880AA0F3C2A43E14DCC7

With NEPTUNE_R256_GPU_LOG set to this exact log:
  cargo test --locked --offline --test r256_gpu_fence_trace owner_real_gpu_receipt_replays_r235_ledger -- --exact --ignored --nocapture --test-threads=1

Observed: 1 PASS, 0 FAIL
R256_R235_OWNER_GPU_EVENT_LEDGER_PASS jobs=4 high_water=196608 bytes=16384
Outstanding ledger charge after retirement: zero.

The 196608-byte number is conservative PLANNED work, not
physical VRAM residency. This is real owner hardware for an
original 4096-byte synthetic GPU copy fixture, not title rendering
or frame-time performance. An untrusted log is not a hardware
attestation; original physical success and log replay are separate checks.

## Owner GAME negative admission

Read-only native neptune-pe.exe (built from R261 source) inspected the
owner-provided private executable: 120181760 bytes, 68 descriptors,
563 named and 24 ordinal imports. Three exact typed Win32/API-set
prototype candidates, 584 unresolved. First gap:
module=1 thunk=0 named unsupported-name.
run-verified exit 2, R247_UNSUPPORTED_TITLE_NO_EXECUTION.
Owner GAME SHA-256 unchanged; native CLI SHA-256 unchanged.
Guest instructions executed: 0. No title bytes, shader cache or
proprietary data copied into source control.

## Limits and rollback

The verifier does not check temporal GPU budget correctness against
a driver, enforce residency, implement MakeResident/Evict, or prove
GPU-to-CPU memory visibility of an Xbox workload. R240 does that
only for its own original synthetic 4096-byte readback.
Source refs from VIctory, VIctory-NVIDIA, foxhound and ReVIctory
remain read-only; no GPU backend imported. Restricted BCPack tables
remain excluded by the inherited provenance gate.

GitHub PR/main exact-source CI: NOT TESTED at this documentation snapshot.
This does not change existing R50 or any owner GAME, ref, dev,
github-workspace or team worktree.

Rollback: create a successor branch from known-good main and revert
only the R261 squash merge after inspection. Re-run the same native
CI/source-policy/physical regressions. Never force-push main.

Next safe action: advance the current team's R259 native API-set
PID/TID guest IAT work under an exact Win64 ABI differential,
without using arbitrary GAME imports or bypassing the title admission gate.
