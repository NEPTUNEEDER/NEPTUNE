# R294 — chronological FPSBox graph series

Date: 2026-12-03
Phase: EXPERIMENTAL
Repository: NEPTUNEEDER/NEPTUNE
Source: src/frame_timing.rs
Tests: tests/frame_timing.rs

## Behavior

FrameRing::copy_latest_into(&mut [u32]) returns the number of frame
intervals copied in chronological (oldest to newest) order.
Only the most recent min(recorded_count, output_capacity) samples are
returned. Unwritten output slots stay unchanged.

The implementation uses a caller-provided buffer; zero heap allocations,
no timer, no GPU calls, no new synchronization, no sorting.
Existing record() and snapshot() contracts remain unchanged.
One owner must serialize mutation and observation. Samples are elapsed
microseconds, not fabricated FPS values.

## Failure reproduced

Test-first commit baedde2f added zero, partial, full-wrap, short-window,
reset, zero-rejection and 8192-sample VecDeque differential cases.
The first hosted CI run 46970324414 failed cargo fmt --check because of
an extra blank line; that is a formatting defect, NOT an observed behavior RED.
Formatting commit 3a38b741 then ran hosted CI 46970569403.
That exact Windows Rust Clippy step failed E0599 at nine independent
test call sites because FrameRing::copy_latest_into did not exist.
This is the observed missing-function RED, not a runtime discrepancy.

Production commit 6317213a adds the bounded copy method after that RED.
Require exact-final-HEAD GitHub Actions publication-policy and windows-native
SUCCESS, including workspace Rustfmt, strict Clippy, Rust tests, build and
existing native differential gates before integration.

## Evidence limits

Synthetic input interval correctness is not a frame-rate measurement.
The current NEPTUNE executable does NOT enter the authorized console game.
A Present source, interval timestamp origin, HUD graph, F1 quality menu,
frame generation, GPU telemetry and title stability are NOT TESTED.
GAME BOOT remains BLOCKED; gameplay FPS remains NOT TESTED.
No third-party backend, proprietary title bytes, shader cache or
unauthorized material has been copied.

## Reproduce

    cargo fmt --all -- --check
    cargo clippy --workspace --all-targets --locked -- -D warnings
    cargo test --workspace --locked --test frame_timing -- --test-threads=1
    cargo test --workspace --locked -- --test-threads=1
    cargo build --workspace --locked
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

Rollback: targeted revert of the integration/squash commit and fresh CI.
Protect main, R50, GAME, ref, existing worktrees and owner artifacts.
Completion deadline: UNKNOWN.
