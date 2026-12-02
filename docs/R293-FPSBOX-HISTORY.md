# R293 — FPSBox chronological graph feed

Date: 2026-12-03
Base: 3d71b5b20281c1e4bc8dddd50f499e4f3d7223a23bf87c894503057a53a1e490
Phase: INTEGRATION CANDIDATE; no title runtime or graphics overlay
Paths: src/frame_timing.rs; tests/frame_history.rs

## First difference

R292's `FrameRing::snapshot` sorts frame intervals to compute percentiles.
Sorted data is not chronological. A live FPSBox sparkline must preserve the
sequence of recorded presentations so time-local stalls stay visible.

R293 adds `copy_recent_into(&self, output: &mut [u32]) -> usize`.
It copies the latest min(output.len(), recorded_count) interval values
in **oldest-to-newest** order into caller-supplied storage. The output
tail is unchanged. It handles an empty buffer, partly filled ring,
one and repeated wraps, reset, and rejection of zero intervals.
No new ring fields, heap allocation, clock, threads, renderer hook or
system API. Existing O(1) recording and stats remain unchanged.

## Test-first commits

- Test commit `7fc99bb43d6df12e8ca53e4c0ccf91b50ecf609082a1198427217a308b86e4fb`
  adds 3 synthetic tests that refer to the absent method.
  Hosted test-only Actions run 46970314252 concluded FAILURE, but
  `cargo fmt --all -- --check` rejected unformatted test source before
  the compile phase. The expected missing-method RED was NOT OBSERVED.
  Commit `8ab487d507ce70fba786aa3303b7e1b094233fb4fcc595c96044c0ffebe492cc`
  adopted the exact rustfmt diff from that runner.
- Implementation commit `e27ae494f1454a300eec20ab58f3febb9b74e78a326450895e08c789029c47df`
  adds an explicit two-span circular copy (no per-sample modulo).
- Regression oracle uses an independent VecDeque to retain 3 full wraps
  and tests destination capacities 0 through >4096. Tests also reject
  a zero sample, test reset, and preserve output sentinels.

## Required verification

```text
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --locked -- -D warnings
cargo test --workspace --locked --test frame_history -- --test-threads=1
cargo test --workspace --locked -- --test-threads=1
cargo build --workspace --locked
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
```

Use GitHub hosted exact HEAD and post-merge results. No local Windows
execution is available in this session: DEADBYTE MCP reported downstream
degraded and Desktop Commander reported monthly usage exhausted. Those
tools were not reauthorized or bypassed.

## Boundary and false-positive controls

- All test intervals are synthetic. They are NOT game frame measurements.
- No GAME executable, proprietary bytes, shaders, caches or Victory
  source are read or uploaded by this change.
- No actual Present callback, HUD window, F1 settings, GPU frame time,
  FPS generation or cross-hardware verification exists.
- The writer/reader require single-owner serialization, not concurrent
  access to the same `FrameRing` without synchronization.
- Caller is responsible for clock units and real-present provenance.
- Histogram/percentile methods are *not* used as an oracle for time order.
- Owner gameplay, shader translation, boot and title soak remain BLOCKED
  or NOT TESTED. This change cannot resolve missing guest ABI bindings.

## Rollback and next safe action

Revert only R293 changes from an integration branch; preserve R50,
GAME, ref, dev and prior R292 frame interval semantics. Do not reset
or force-push main.

After exact-head CI, bind the history API to a source-pinned, **real**
present event under a measurable, authorized workload. Without that
event, leave all performance claims NOT TESTED. ETA UNKNOWN.
