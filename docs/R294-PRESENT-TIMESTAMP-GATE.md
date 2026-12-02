# R294 — Timestamp admission for FPSBox

Date: 2026-12-03
Phase: Experimental / integration
Original sources: `src/frame_timing.rs`, `tests/frame_timing.rs`
Base: `3ffc8f24e2215b485ced27feb5eae2e0247eac4327d282ef9e5be105a0030fcb`

## Boundary

R292 accepts positive u32 microsecond intervals but a future frame presentation
clock produces absolute timestamps. Naive `as u32` conversion silently wraps
intervals longer than u32::MAX microseconds. Unsigned subtraction of a
backward timestamp wraps or panics depending on build mode. Neither outcome
may be presented as a valid frame interval.

## Invariants

`PresentStampGate::ingest(timestamp_us, &mut history)` takes externally
measured, integer-microsecond timestamps from a single monotonic clock.

- First timestamp primes a clock epoch; no interval recorded.
- Timestamp equal to or below the last **accepted** timestamp:
  `Err(NonMonotonic)`, ring and clock unchanged.
- Delta above `u32::MAX`: `Err(IntervalTooLarge)`, no state mutation.
- Positive representable delta: record exactly once and advance accepted epoch.
- Explicit `reset(&mut ring)` clears both clock epoch and ring, so unrelated
  timestamp epochs cannot quietly mix.
- Caller owns serialization and the physical timestamp source. No timer, DXGI
  hook, input, game execution, GPU measurement, heap allocation or wall-clock
  calibration is introduced.

Rejecting a backward timestamp does not implicitly repair the source clock.
After a clock reset the owner must explicitly call `reset`. Otherwise only
later stamps greater than the last accepted stamp are admissible.

## Negative tests

`r294_timestamp_gate_first_sample_then_exact_intervals`
`r294_timestamp_gate_rejects_equal_reverse_and_overlarge_without_mutation`
`r294_timestamp_gate_u32_max_and_clock_reset`

Test code was committed at `d3e32fc87a3a8ee02e14366dfbfc5730c32d205b20b3b073c809ffd555bd68b4`
before implementation `4d3a9585262a8eb8639713cecc184c8f34a0a29afa92872a1f560a6555d5eee5`.
Pre-fix hosted CI run 46971920849 FAILED at `cargo fmt --all -- --check`
before Rust compilation. This is a formatting failure, NOT a meaningful
missing-symbol RED; the intended semantic RED remains NOT OBSERVED.
Subsequent formatting corrections are independent commits. Only an exact
final-head Rust test run can establish the implemented behavior.

## Replay

```powershell
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --locked -- -D warnings
cargo test --workspace --locked --test frame_timing -- --test-threads=1
cargo test --workspace --locked -- --test-threads=1
cargo build --workspace --locked
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
```

Hosted exact-HEAD required contexts: `publication-policy`, `windows-native`.
Owner-local native invocation and title workload: NOT TESTED in R294,
because Desktop Commander monthly quota is exhausted and DEADBYTE MCP
returned downstream degraded. No gameplay/FPS/long-soak receipt.

## Remaining gates

No physical Present callback, source identity attestation, FPS overlay,
keyboard F1 settings, shader binary translation, original Victory backend
migration or title execution is added. Runtime boot BLOCKED. Gameplay,
native FPS and long-session title stability NOT TESTED. Completion date UNKNOWN.

## Rollback

Revert scoped R294 commits on a new branch, rerun exact-SHA CI. Preserve
original `main`, protected R50, `GAME`, `ref`, `dev` and previous history.
