# R235 — Bounded residency admission and fence ownership

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Base: main 9dbc517d1ff993b7fdc380b05dd475ed08c903248c12c351da52effa4fc11c2e
Target: x86-64 Windows, Rust 1.100.0, original synthetic CPU-side fixtures
Source: src/residency.rs, src/lib.rs, tests/residency.rs, tests/source-policy.ps1, .github/workflows/ci.yml
Source commits: 45576838d0b863440e4877f9817cb57d0df8f1f921c543951ed3fcaed9906e27; 4f888de3849144249f599efa05dc4e5a1f53041650c7a9b39dba234548a31465

## Purpose and constraints

The original R234 fixed Win64 import bridge is retained without changes.
R235 does not introduce an Xbox service implementation, GPU allocations, a shader compiler or a game launcher.
This is the first *CPU-side* admission / lifetime boundary needed before work queues, GPU uploads, and streaming can be added safely.

`BudgetQueue<T>` owns all admitted resource values and accounts declared payload bytes.
The queue rejects zero size, zero budget, zero item capacity, an occupied slot, budget overrun, and checked-arithmetic overflow.
A rejected enqueue returns the exact original object to the caller.
A successful enqueue reserves a slot AND declared bytes.
Submission moves ownership from pending to in-flight only with strictly increasing fence IDs.
Neither pending cancellation nor a non-completed fence may release an in-flight resource.
Completion may return values only in submitted fence order, when the caller supplies an observed completed fence.
No background worker, thread pool, driver call, timer, or GPU query was added.
There are no new dependencies.

The byte budget is *declared payload accounting*, not measured process RAM/VRAM.
Queue container overhead is bounded by `max_resources` but not included in the declared byte budget.
This model cannot establish physical GPU fence completion; the future driver-facing adapter must obtain fence values from the real API and reject forged completion notifications.

## First difference and test-first repair

DIVERGENCE STATUS: FAIL
EVENT: 1
SUBSYSTEM: CPU resource admission
EXPECTED: CapacityExceeded when both slot capacity and byte budget are full
ACTUAL: BudgetExceeded because the byte-budget check ran before the slot check
FIRST DIFFERENCE: src/residency.rs try_enqueue admission order
REPRO COMMAND: cargo test --locked --offline --test residency -- --nocapture --test-threads=1
ARTIFACT: owner Windows process PID 14856 stdout / stderr (RED)
REGRESSION TEST: admission_rejects_without_consuming_caller_ownership

Observed RED: 6 passed, 1 failed, exit 101, left BudgetExceeded versus right CapacityExceeded.
A first fix adding the slot check **after** budget still failed with the identical observed first difference.
Final smallest fix checks outstanding pending + in-flight slots before byte-budget arithmetic.
Observed GREEN: 8 passed, 0 failed; one additional in-flight slot negative controls cross-fence admission.

## Controls and verification

Commands executed in owner Windows worktree:

```powershell
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
cargo test --locked --offline --test residency -- --nocapture --test-threads=1
pwsh -NoProfile -NonInteractive -File .\tests\r222-native-loader.ps1 -RepoRoot .
```

R235 Rust integration: 8/8 PASS. 20,000 deterministic enqueue / submit / completion cycles PASS;
this is a small CPU state-machine stress control, not a long-session GPU soak.
Byte and slot exhaustion, U64 overflow, cancellation, duplicate/regressed/ahead-of-submission fence,
in-flight retention and batch release are covered.

Dedicated R235 windows-native CI step executes the target test with nocapture,
checks exit status and three exact in-test markers:
R235_BOUNDED_ADMISSION_PASS
R235_FENCE_LIFETIME_PASS
R235_STRESS_ACCOUNTING_PASS cycles=20000

R235 source-policy self-test rejects seven distinct CI mutants: removed step, command replaced
with no-op, step `if: false`, `continue-on-error: true`, command moved into wrong step,
shadow Windows job, marker assertion removed. Source-policy RED when R235 step was missing,
GREEN after addition; preserve R230/R233/R234 existing mandatory gates.
Owner local strict Rustfmt, Clippy, complete default Rust suite, native build PASS.
R222 physical owner Windows MSVC DLL/TLS differential 2/2 PASS and scratch cleaned.
R234 original fixed import bridge remains at 6/6 in the default suite.

## Release and runtime boundaries

R50 checkpoint preserved. No private GAME bytes are published or embedded.
No reading from or execution of GAME is performed by this milestone.
Graphics commands, VRAM budget queries, GPU fence waits, residency eviction,
shader prewarming, FPSBOX, gameplay, actual title boot, frame-rate,
GPU hardware performance and long soak: NOT TESTED.

Inherited source/history rights and production release: BLOCKED.
Completion date: UNKNOWN.
Independent review and exact-head GitHub PR CI remain required before main integration.
Rollback: do not merge investigation branch; after reviewed integration revert the scoped commit
and rerun owner native plus GitHub exact-source CI.
