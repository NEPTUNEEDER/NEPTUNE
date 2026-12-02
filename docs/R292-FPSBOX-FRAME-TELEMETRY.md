# R292 — bounded FPSBox frame timing core

Date: 2026-12-03
Phase: EXPERIMENTAL. Original telemetry primitive, not a HUD or title renderer.
Source: src/frame_timing.rs; tests/frame_timing.rs
Base: main a5013a53edfd452918e863d077ce3e5290dae2b9579de68bc46470783873b5d3

## Boundary

An FPS counter is evidence only if it samples consecutive real presents from a running renderer. Current main does not enter a game or present title frames. R292 provides a bounded container to hold future frame interval observations. It does NOT connect to D3D12, ETW, DXGI, the console GPU, WER, GAME, or a window. Frame generation, upscaling, fake intervals and synthetic compute are not native title FPS.

## Implementation

- One 4096-entry u32 fixed array, two usize indices. One owner serializes calls.
- O(1) record path, zero heap allocation, no clock calls or FPS calculation in the record path.
- Reject zero-length observations without changing state.
- Overwrite the oldest interval when full. Reset only indices.
- Snapshot copies at most 16 KiB into a stack buffer, sorts it, computes nearest-rank p50/p95/p99.
- FPS and 1%/0.1% low reported as milliFPS. Overall FPS = 1000000000 * sample_count / sum(intervals_us).
- 1% low is the reciprocal of mean duration of the slowest ceil(n/100) frames; 0.1% uses ceil(n/1000). Neither is a percentile duration.
- u64 sums and products bound arithmetic for 4096 x u32::MAX.
- Snapshot intended for occasional diagnostics, not on each frame.
- No UI, worker, GPU calls or dependencies.

## Verification contract

Tests assert empty and zero fail-closed; asymmetric four-sample nearest-rank oracle; 4097 ring rollover; 8192-sample independently sorted scalar differential; u32::MAX arithmetic and fixed struct size.

Tests were committed before implementation, but RED was NOT OBSERVED on Windows before the fix. Hosted Windows CI must prove final HEAD.

Commands:

    cargo fmt --all -- --check
    cargo clippy --workspace --all-targets --locked -- -D warnings
    cargo test --workspace --locked --test frame_timing -- --test-threads=1
    cargo test --workspace --locked -- --test-threads=1
    cargo build --workspace --locked
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

## Limits and next milestone

No measured CPU overhead or FPS claim. Windows renderer, actual Present boundary, low-impact sampling, F1 settings, overlay drawing, GPU timing, HDR, frame generation and title soak are NOT TESTED. Full title boot remains BLOCKED.

Future gameplay receipt: accept samples only at a real source-pinned Present boundary with frame/source identity and raw time log. Gated on actual guest execution and presentation. ETA UNKNOWN.

Original implementation; no Victory fork source, title game data or shader cache included. GPL-3.0-only repository licensing remains unchanged.

Rollback: revert dedicated R292 integration on a clean branch and rerun CI; preserve R50, GAME, ref and dev.
