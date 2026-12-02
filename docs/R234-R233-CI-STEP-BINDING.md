# R234 — R233 native CI command ownership

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Main baseline: 10478ae6b7bedc7fe0dbc1979b9f98d075ccc972a5d69fc957dea9ee11704642
PR #26 head before reconciliation: 92be10e0be10c414cb14aeeab32b4ffb036a613e364f7d9203843b4c1d538b97
Target: Windows x86-64, Rust 1.100.0, PowerShell 7
Owner working tree: D:\Projects\NEPTUNE\investigation\NEPTUNE-R234-CI-R233-20261202

## Defect: command in the wrong CI step

The base R233 policy recognized two independent patterns in the complete
workflow: the step name and the cargo invocation. R229/R230 later restricted
the search to windows-native but still did not bind the R233 cargo command
to the R233 step that checks its output markers.

Mutation: remove the real `$mappedResults = @(& cargo.exe test --locked
--offline --test mapped_entry ...)` command from the R233 run block, then
insert the exact command in the preceding R230 run block. The title-named
R233 step no longer initializes `$mappedResults`, so it would fail at runtime.
The previous static policy nevertheless accepted this malformed workflow.
No production CI workflow was mutated. The mutant exists only in SelfTest.

DIVERGENCE STATUS: FAIL
EVENT: 1
SUBSYSTEM: tests/source-policy.ps1 Assert-NativeCi
EXPECTED: R233 test invocation inside the named R233 run block
ACTUAL: the invocation was accepted in the R230 run block
FIRST DIFFERENCE: R233 run block lacks the mapped_entry assignment
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
ARTIFACT: owner Windows PowerShell command output
REGRESSION TEST: R234_R233_WRONG_STEP_REJECTED

RED (before repair): `R234_R233_WRONG_STEP_ACCEPTED`, exit 1.
GREEN (after repair): `R234_R233_WRONG_STEP_REJECTED cases=1`, exit 0.

## Smallest source correction

`Assert-NativeCi` now checks that the exact R233 step name, pwsh shell,
run block, stop-on-error setting, and first `mapped_entry` command are
adjacent in the `windows-native` job. The source-policy SelfTest fixture
was updated to include the corresponding real workflow lines. The existing
R233 missing-step/command negative controls and R229/R230 shadow/skip/no-op
controls remain active. The full CI workflow file and production native
executor source were not changed.

## Owner Windows verification

Executed directly on DESKTOP-VI6B955 from the R234 worktree:

```powershell
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
cargo test --locked --offline --test mapped_entry -- --nocapture --test-threads=1
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
```

Source policy self-test PASS: R234 wrong-step mutant rejected; 4 cargo no-op,
5 skip/advisory, 1 native-job shadow; R233 11 mandatory-step mutants rejected.
Repository tracked-text and history policy PASS.
Rust suite PASS. Rustfmt, strict Clippy and native build PASS.
Mapped PE Win64 physical execution 5/5 PASS with original reviewed bytes.
R222 owner Windows/MSVC import/TLS differential 2/2 PASS and mutant rejected;
owned scratch cleaned.
Native exe `neptune-pe 0.1.0` exit 0 and PE32+ self-inspection exit 0.
Native executable SHA-256:
007692C70A84ADA394785852AAED4583C130EAAC625F79158396A2DFCEF0EC97

These are CPU/loader **synthetic fixture** proofs. They do not prove
title entry, runtime graphics, shader translation, performance or gameplay.

## Concurrency, rights and integration

Main independently advanced through R233 while PR #26 was open. R234
reconciles on a fresh worktree from exact 10478ae6 while preserving R233
implementation and tests, R229/R230 CI controls and R232 Git EOL repair.
The original R50 checkpoint, GAME directory and dirty legacy workspaces
are preserved. No proprietary title content or inherited legacy source
is published. Main merge requires review and exact-head GitHub CI.

Production release: BLOCKED.
Game execution, GPU command mapping, residency, FPSBOX and soak: NOT TESTED.
Completion date: UNKNOWN.

Rollback: leave PR #26 unmerged. If reviewed integration is later approved,
use reviewed revert and run full exact-source Windows CI to re-establish
known-good state.
