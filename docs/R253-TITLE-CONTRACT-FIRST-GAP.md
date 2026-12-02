# R253 — First unsupported title service contract

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE (Git SHA-256)
Class: INVESTIGATION -> INTEGRATION, NOT a release
Pre-integration upstream main: 6d2d95304629be5610e1ee7888099520b7f7b98a3e25c39fe130e1c320cb56b8
Independent source branch: investigation/r253-symbol-contract-audit-20261202
Source commits: d034990, c31f3b9
R251/R253 reconciliation: 04cb5e6394e2b6554cae9892763a6e40aa1e41dcaaca41ae7c7ddf950644b056b8
Native CI correction: b4c7aee
Completion date: UNKNOWN

## Implemented boundary

The existing bounded PE32+ import parser calls a non-retaining visitor for
each validated named/ordinal thunk. Only one transient symbol string is held.
src/import_contract.rs classifies exactly two independent, tested Win64
DWORD WINAPI(void) signatures: KERNEL32.DLL!GetCurrentProcessId and
KERNEL32.DLL!GetCurrentThreadId. These are possible Windows prototype
matches, not guest Xbox ABI bindings. Export case matters. DLL case does not.

The redacted `neptune-pe contracts <path>` CLI reports module, named,
ordinal, recognized prototype and unresolved counts plus the FIRST unsupported
(module_index, thunk_index, reason). No proprietary name, ordinal or imported
image bytes are emitted by this command. Whole-image validation must complete
before any result is returned. A malformed later thunk rejects the entire
audit; earlier partial match counts are not emitted.

The new R253 Windows CI step executes the exact `tests/import_contracts.rs`
test binary and requires four independent positive/negative raw-output
markers. `tests/source-policy.ps1` binds the step, top-level invocation,
exit-code throw and marker-loop throw in its parsed PowerShell AST.

## Test-first fail-open and owner Windows verification

RED: missing R253 native step was accepted by previous CI policy;
`R253_IMPORT_CONTRACT_FAIL_OPEN` observed with nonzero SelfTest.
GREEN: `R253_IMPORT_CONTRACT_CI_NEGATIVES_PASS cases=5`, including
missing step/command/marker/throw and a disabled step.
Preexisting R252 negative gate remains `cases=4`.
Fresh `cargo test --locked --offline --test import_contracts -- --nocapture
--test-threads=1`: 7/7 PASS, including invalid late ordinal,
inconsistent IAT, case-sensitive names, unsupported ordinal and no-imports.
Fresh Windows Rustfmt, strict Clippy, full offline Rust regression and native
debug executable build exited 0. Existing explicitly ignored tests are not
silently counted as executed.

## Private owner GAME — read-only metadata, never title execution

The owner's existing PE32+ input was scanned locally using the just-built
NEPTUNE CLI. Exact source content stayed local; the command did not write
to the game directory. SHA-256 read before and after matched.

```text
R253_INPUT_BYTES=120181760
contract_modules 68
contract_named 563
contract_ordinal 24
contract_recognized_win32_u32_void 0
contract_unresolved_named 563
contract_unresolved_ordinal 24
contract_first_gap module=0 thunk=0 reason=unsupported-module
contract_boot_gate BLOCKED
contract_title_executed 0
R253_CONTRACT_SCAN_EXIT=0
R253_GAME_UNCHANGED=True
```

These are aggregate/private-source observations. Zero recognized signatures
under this *two-export whitelist* does not prove none of the other imports
are usable. Missing import coverage is a hard entry gate. Source checksum
matching is not proof of legal title provenance.

DIVERGENCE STATUS: BLOCKED
EVENT: 0 (before any title entrypoint)
SUBSYSTEM: First-hop guest import service/typed ABI
EXPECTED: Each title import maps to reviewed host service with typed
  calling convention, ownership, lifecycle and error semantics
ACTUAL: 587 validated import thunks; zero candidates under two-prototype
  whitelist; no verified guest bindings
FIRST DIFFERENCE: module_index 0 / thunk_index 0 / unsupported-module
REPRO COMMAND: neptune-pe.exe contracts <owner-authorized-private-pe>
ARTIFACT: owner-local read-only terminal result (no private names exported)
REGRESSION: tests/import_contracts.rs; source-policy SelfTest

## Reference safety and architectural constraints

Local reference notes and Victory Diagnostics documentation were inspected
as diagnostic background only. No leaked GDK, proprietary game content,
unlicensed binaries, private symbols or inherited source were imported.
Victory Diagnostics documents that zero captured PresentMon rows means no
frame rate can be claimed. There are no admitted title frames to measure.

R251 real Win32 dual-import native fixture tests do not prove Xbox service
coverage. R240 physical D3D12 resource copy/readback is not game graphics,
shader translation or title residency. Gameplay/FPS and game soak: NOT TESTED.
Title boot and production release: BLOCKED. Timetable: UNKNOWN.

## Rollback

R253 lives on a clean, separately tracked SHA-256 integration branch.
To undo its additions after integrating, revert the reviewed R253 commits
and rerun exact-source native CI. Never reset/force-push main or remove
R50, GAME, ref or teammate worktrees.

## Concurrent main reconciliation and second admission boundary

Team main advanced concurrently from 6d2d953 to
93404fbf18d7010ca8e7a273297dbd944809734f2f353f77d732d8f0aa08541c.
Non-fast-forward main push was correctly rejected without force.
The new upstream preserves `neptune-pe first-hop` candidate counting and
its mandatory Windows CI witness, as documented independently in
[R253-FIRST-HOP-COVERAGE.md](R253-FIRST-HOP-COVERAGE.md).

Reconciliation retains BOTH diagnostic CLI contracts and BOTH native CI
steps. One original validated thunk visitor in src/import_scan.rs now
drives import_contract::audit_import_contracts and
scan_first_hop_coverage. The latter recognizes the same exact two names
and module as the original teammate source; no second parser or
guest loader is introduced.

Owner Windows re-verification against the actual reconciled worktree:
- R253 contract tests 7/7 PASS.
- Teammate R253 first-hop redacted differential 1/1 PASS, two negative
  controls, unchanged source, zero title instructions.
- Both CI policy suites PASS, including R253 contract negatives=5,
  R253 first-hop negatives=4 and inherited R252 negatives=4.
- Full offline Rust tests, Rustfmt, Clippy -D warnings and native build PASS.
  Existing ignored tests remain explicitly ignored.
- Owner physical D3D12: 4 x 4096-byte exact GPU fence/readback, mutation
  rejection and resource-owner cleanup PASS.
- Same private title bytes were scanned read-only through BOTH commands;
  each reported 68/563/24, zero name candidates and blocked title entry.
  The title's SHA-256 before/after matched.

Another independent obstacle was confirmed by the read-only PE header:
```text
R253_IMAGE_SIZE_BYTES=184995840
R253_SYNTHETIC_MAPPER_MAX_BYTES=16777216
R253_IMAGE_EXCEEDS_SYNTHETIC_MAPPER=True
R253_HEADER_INPUT_UNCHANGED=True
```
The 16 MiB mapper is deliberately restricted to original synthetic
fixtures. Increasing this constant does not make a general game image
loader correct. Actual guest virtual memory, imports, relocation and
lifetime must be independently specified and verified.

Title execution remains BLOCKED. Gameplay, FPS and game long soak remain
NOT TESTED. The finish date remains UNKNOWN. CI on the exact reconciled
Git SHA and then the post-main Git SHA must succeed before integration
can be reported PASS.

Next safe action: obtain a legal, independently specified service contract
for the first unsupported import, then implement a small synthetic typed ABI
differential with a negative mismatch case before any executable guest entry.
