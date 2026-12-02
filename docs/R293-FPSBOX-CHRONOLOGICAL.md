# R293 — FPSBox chronological history substrate

Date: 2026-12-03
Scope: experimental original Rust source. Not a gameplay renderer or actual telemetry.
Base: `main` at `3d71b5b20281c1e4bc8dddd50f499e4f3d7223a23bf87c894503057a53a1e490`
Changed: `src/frame_timing.rs`, `tests/frame_timing.rs`

## Observed deficiency

R292 `FrameRing` records intervals and computes sorted aggregate percentiles, but does not expose the original chronological intervals. An FPS graph needs an ordered history. Re-sorting the data or allocating on each frame is the wrong boundary.

## Smallest change

Add `copy_recent_into(&self, output: &mut [u32]) -> usize`.

- Copies at most min(recorded_count, output_capacity) newest intervals.
- Returns them oldest-to-newest, including when the fixed 4096-entry ring wraps.
- Splits the read into at most two contiguous slice copies.
- Uses caller-provided storage only, with no new dependencies, allocation, timer, GPU access or synchronization.
- Leaves extra destination elements untouched. Empty ring and zero-size output copy zero entries.
- Does not mutate the producer ring, advance timestamps or claim a frame was presented.
- One owner externally serializes reads and writes. Concurrent unsynchronized usage remains unsupported.
- Existing percentile snapshot and `record` semantics stay unchanged.

The write path remains O(1). Read cost is O(N) copied integers, not a measured performance improvement. GUI rendering and actual sampling are outside this change.

## Regression contract

Tests were committed before implementation as `db7f7573`. No pre-fix RED execution was observed: tests were not run between commits. Source fix was committed as `78e3bf1d`.

- Empty ring, empty output and undersized output
- Positive samples read oldest-to-newest; most recent samples chosen on truncation
- Destination sentinel beyond copied length is preserved
- Rejected zero interval and empty read do not mutate statistics
- Reset then new sample does not leak old history
- Scalar deque differential after 8449 samples and a wrapped 4096-slot ring
- Windows native hosted CI must run full workspace Rust tests including both R293 cases

Reproduce on a supported Rust toolchain:

```powershell
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --locked -- -D warnings
cargo test --workspace --locked --test frame_timing -- --test-threads=1
cargo test --workspace --locked -- --test-threads=1
cargo build --workspace --locked
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
```

Exact final-head hosted GitHub `publication-policy` and `windows-native` checks are required before merge. No local Windows or real-GAME execution is asserted for this change.

## Remaining gates

Actual Present source + timestamp provenance, DXGI window, F1, overlay, frame generation, GPU memory residency, game boot, gameplay and title long soak: BLOCKED or NOT TESTED. No FPS or performance benchmark claimed. Completion date UNKNOWN.

All code is original. No `GAME`, proprietary material, cached title shaders, inherited Victory source or binary artifacts were copied. Repository GPL-3.0-only terms unchanged.

Rollback: revert this scoped PR with a new commit on an isolated integration branch, rerun exact-head CI and retain R50, GAME, ref, dev and prior source.
