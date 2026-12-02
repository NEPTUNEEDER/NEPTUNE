# R238 — Native CI early-success escape rejection

Date: 2026-12-02
Classification: INVESTIGATION
Destination: NEPTUNEEDER/NEPTUNE
Source baseline: main 1388cb96c49065647fe89e13b75313cf3bb51b8039a1495b5e56683712018500
Owner workspace: D:\Projects\NEPTUNE\investigation\NEPTUNE-R238-CI-EARLY-EXIT-20261202
Scope: tests/source-policy.ps1 only for behavior, docs for evidence.
No change to game files, PE loader, work scheduler, DXGI probe or CI workflow itself.

## Failure

The required-step contract checked that each native differential command was
present in its named pwsh run block. It did not reject an unconditional
success exit inside that block. Inserting `exit 0` before the DXGI
`$observedDxgi` assignment caused the script to finish without querying
DXGI and the source-policy contract accepted the mutant.

DIVERGENCE STATUS: FAIL
EVENT: 1
SUBSYSTEM: source-policy Assert-NativeCi
EXPECTED: Mandatory R236 probe and markers execute before CI reports SUCCESS
ACTUAL: An early `exit 0` mutant passed static step/command checks
FIRST DIFFERENCE: R236 native DXGI budget ABI selftest / run block
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
ARTIFACT: owner-local PowerShell stdout and exit status
REGRESSION TEST: R238_NATIVE_EARLY_EXIT_REJECTED

RED: R238_NATIVE_EARLY_EXIT_ACCEPTED, process exit 1.
GREEN: R238_NATIVE_EARLY_EXIT_REJECTED cases=3, process exit 0.
Additional mutations: `exit 0` after the nominal command (before result
assertions), and `return` before the nominal command.

## Repair

Inside the existing `Assert-NativeCi` named native differential loop,
inspect the bounded matched step for a standalone pwsh `exit 0`,
bare `exit`, or `return` at the original run-block indentation.
Reject `R238_NATIVE_GATE_EARLY_SUCCESS` for those control transfers.

Do NOT blanket-ban legitimate `exit 0` in unrelated R228 negative
CLI inspection: that exits only after checking the intentional negative
process exit code and expected error. This repair deliberately covers
only the six mandatory native differential step blocks.

## Windows verification

```powershell
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
```

Initial baseline policy passed before adversarial test. RED and GREEN
were executed on DESKTOP-VI6B955; repository tracked text and source
history inventories passed after repair. Full Rust/CI execution
and exact GitHub CI must be reported separately after they actually run.

## Limits

This is a static source-level fail-closed check of one class of unconditional
success escapes. It is not a full PowerShell control-flow proof or an
exhaustive YAML interpreter. Obfuscated expressions, dynamic YAML action
references and other ways of suppressing checks require separate tests.

No gameplay, authorized game entry, GPU renderer, FPS, shader
preloading, VRAM eviction or long-session soak has been demonstrated.
The DXGI probe still only observes local/non-local process budgets;
it is not connected to R235 `BudgetQueue`.

Production release: BLOCKED.
Gameplay/FPS/soak: NOT TESTED.
Calendar deadline: UNKNOWN.
Rollback: revert only R238 source-policy test and guard commit on the
investigation branch, preserve original main and R50.
