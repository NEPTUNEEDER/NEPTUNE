# R256 — R235 accounting against R240/R254 owner GPU event trace

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Class: INVESTIGATION
Base: 0cd3210395530e9eb824c9b9077571361126f64b71a352bb7b66debc360cbcc5
Branch: investigation/r256-gpu-fence-ledger-witness-20261202
No legacy source copied, no owner title data published.
Production: BLOCKED. Title boot: BLOCKED. Gameplay/FPS/title soak: NOT TESTED. ETA: UNKNOWN.

## First difference

Before R256, R235 BudgetQueue kept monotonically submitted and completed
fence charges for a synthetic CPU ledger. R240/R254 separately exposed a
physical RTX 4060 DXGI admission, GPU fence completion, exact readback and
resource-owner release sequence. The two evidence sources were not checked
against each other. A premature release or duplicated admission in a
collected GPU event record could pass separate tests.

R256 adds src/gpu_trace.rs with ONE bounded offline verifier. It parses
owner-visible R254/R240 event lines and replays each planned allocation
charge through the pre-existing R235 BudgetQueue, capacity 1 MiB and one
slot. Admission must occur before both LOCAL/NON_LOCAL live observations.
Only observed, exact, monotonic fence completion retires a pending charge.
Exact 4,096-byte readback must precede the corresponding resource-owner
release. The entire stream must contain four iterations and the exact
physical 10DE:2882 marker. Bytes and lines are capped at 65,536 and 512;
no game/shader buffer payload is parsed.

The source is original. No migrated VIctory code, old binary tables, old
Git objects, unreviewed game artifacts, or external runtime dependency.
R256 reuses R235 directly instead of adding another allocation queue.
This is an OFFLINE LOG CONSISTENCY CHECK, not an in-process GPU scheduler,
not proof of a cryptographically authenticated driver log, not residency,
not MakeResident/Evict, not a memory-allocation promise, not an FPS gain.
The underlying R240 physical fixture already verifies its four real GPU
copies and their fences separately.

## Test-first sequence

RED:
  commit 014a37499189cb69cf9c72170b3c52a285078ee2dc687dba1d806b97a54bf03a
  cargo test --locked --offline --test r256_gpu_fence_trace --no-run
  Windows native rustc E0432: unresolved import neptune_pe::gpu_trace
  Exit 101. Targeted RED, no tests executed.

GREEN:
  commit faccac37c15eb42c74be8c3eda1750a22dba02cef7bd288c0d3039ac6551a90d
  cargo test --locked --offline --jobs 1 --test r256_gpu_fence_trace -- --test-threads=1
  10 PASS, 0 FAIL, 1 ignored owner-only
  Tests reject fence-before-admission, premature readback/release, bad
  completed value including UINT64_MAX device-removal sentinel, incorrect
  driver-aligned charge, insufficient DXGI headroom, duplicate in-flight
  admission, untrusted adapter, inconsistent iteration, duplicate/missing
  physical completion, and oversized input.

One first GREEN cargo process ended with Windows 0xC000013A while compiling.
No code correctness claim was taken from that run. After checking active
compiler state, an isolated serial rerun exited 0 and executed 10 tests.

## Owner physical receipt

Exact original owner command (R240/R254 synthetic hardware only):
  pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

Captures original stdout in an owner-local private file; sets
NEPTUNE_R256_GPU_LOG to that pathname before running:
  cargo test --locked --offline --jobs 1 --test r256_gpu_fence_trace owner_real_gpu_receipt_replays_r235_ledger -- --ignored --nocapture --test-threads=1

Observed:
  R240_PHYSICAL_D3D12_PASS adapter=10de:2882 loops=4
  R240_OWNED_SCRATCH_CLEANED
  R256_R235_OWNER_GPU_EVENT_LEDGER_PASS jobs=4 high_water=196608 bytes=16384
  Owner-only Rust test: 1 passed, 0 failed; log read-only
  R235 outstanding planned byte charge after final fence = 0.

The high-water 196,608 is a CONSERVATIVE PLANNED CHARGE, NOT real VRAM
residency. Copy bytes are four separate 4,096-byte synthetic buffers.
The receipt is owner-local and must not be published with unredacted
private game paths. No gameplay frame was captured.

## R50 old binary differential (owner-local only)

The protected owner R50 native executable was verified against its
previous SHA-256 checkpoint and invoked non-elevated execution DISABLED.
The run command WITHOUT --execute prepared and mapped a private owner
title image, loaded 4 title DLLs and reported main image imports:
88 HLE, 427 host, 72 title, 0 missing. Private title file hash was
unchanged. This was a real legacy-runtime map/bind probe, NOT new-main
compatibility, NOT game execution, boot or gameplay.

Actual --execute is BLOCKED because the connected PowerShell session has
an elevated Administrator token. Desktop Commander refused runas through
its command policy. Do not bypass that denied execution boundary or
start unknown guest code elevated. No title CPU instruction executed in
this run and no game soak or FPSBOX data exists.

Current clean-room main CLI still has only its narrowly verified
synthetic entry and two typed Win32 imports; missing title loader,
all guest services, command lowering, shader emission and presentation.
The old VIctory-derived runtime is GPL-declared, but known inherited
historical proprietary object and current DMCA concerns prevent
unreviewed publication or 1:1 Git history mirroring. Source provenance
remains BLOCKED; no migration was attempted.

## Divergence

DIVERGENCE STATUS: PASS (physical GPU event-order witness only)
EVENT: each of four synthetic GPU fence transitions
SUBSYSTEM: R240/R254 physical D3D12 observations against R235 queue
EXPECTED: admission -> live LOCAL/NON_LOCAL -> confirmed fence -> readback -> owners released
ACTUAL: four accepted and fully retired planned work reservations
FIRST DIFFERENCE: negative mutation's first out-of-order or mismatched event
REPRO COMMAND: cargo test --locked --offline --test r256_gpu_fence_trace -- --test-threads=1
ARTIFACT: owner-only GPU stdout (never checked into Git)
REGRESSION TEST: tests/r256_gpu_fence_trace.rs

## Integration and rollback

R256 was reconciled with team R255 native CI policy main
d229f8c62a7c8f27370b3cf27eb9138a4e3c0b03ff1f2363f6dff7820bccb868
without modifying or dropping team worktree history.
Only own GPU evidence source/test and README/timeline/docs changed.

Do not weaken existing R222/R240/R250/R253/R255 gates. Source-bound
Windows Actions must pass before default-main merge. No independent
human review requested per owner direction; test/CI gates remain.

Rollback: review and revert R256 new module, mod declaration, tests and
docs on a clean successor branch, then run native CI again. Keep R50,
GAME, ref, dev, github-workspace, local evidence and teammate worktrees.
Do not force push or perform broad filesystem cleanup.

Next safe action: extend a bounded original physical GPU fixture to
actually reserve and retire resource owners in process through an
explicit GPU fence, maintaining ownership through all uncertain waits.
Until then R256 is diagnostic, not GPU scheduling or optimization.
