# R235 - Native Windows CI step command ownership

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE (Git SHA-256)
Base main: 9dbc517d1ff993b7fdc380b05dd475ed08c903248c12c351da52effa4fc11c2e
Owner workstation: DESKTOP-VI6B955 / Windows x86-64 / PowerShell 7.7.0 / Rust 1.100.0
Classification: INVESTIGATION (CI correctness)
Title boot, GPU rendering, FPS, stability soak: NOT TESTED
Production release and inherited-source migration: BLOCKED
Calendar delivery estimate: UNKNOWN

## Objective and first difference

Prevent a required GitHub Windows job from silently replacing, skipping, or moving
a mandated executable test command while preserving a green source-policy job.

DIVERGENCE STATUS: FAIL (original policy)
EVENT: 1
SUBSYSTEM: tests/source-policy.ps1 :: Assert-NativeCi
EXPECTED: a Rust format step that does not invoke cargo fmt must fail policy
ACTUAL: the original policy accepted a Rust format step running only Write-Output
FIRST DIFFERENCE: required regex checked the step name in the whole workflow but not its run command
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
ARTIFACT: owner workstation read-only command transcript, R235_RED_NOOP_CI_ACCEPTED
REGRESSION TEST: R235_CARGO_NOOP_MUTANTS_REJECTED cases=4

The pre-fix owner-local mutation modified only an isolated R235 worktree copy
of .github/workflows/ci.yml, replacing its single native cargo fmt run line
with an inert Write-Output command. The unmodified script returned exit 0:
R235_CONTROL_POLICY_EXIT=0; R235_NOOP_MUTANT_EXIT=0.
Both runs used the original base main revision.
The original workflow file SHA-256 was
15C0203EAF3BD8EC797592B274D3775EB0DD41A805FFA66E4241CAE3DB7841E7.
The harness restored the exact original bytes in finally, hash matched,
and the worktree was clean. This RED is a static policy fail-open,
not evidence that GitHub ran an altered pipeline.

## Correction

Only tests/source-policy.ps1 was changed, without changing the GitHub workflow:

- Require exactly one native job named windows-native and scope required
  regex markers to that job rather than searching across unrelated jobs.
- Fail closed on native-job or native-step if or continue-on-error keys.
- Bind named cargo fmt, strict Clippy, full Rust test and native build
  steps to their exact adjacent run lines.
- Bind the named R222, R230, R233 and R234 native test commands to their
  own PowerShell step blocks with explicit shell, run and Stop settings.
- Do not introduce a YAML framework, disable tests, modify releases, copy
  protected title assets or add dependencies.

Existing R230/R233/R234 removal controls are retained.

## Test-first and owner Windows evidence

Test-only R235 change was executed before production validation:
  R235_CARGO_NOOP_ACCEPTED [Rust format]
  R235_TEST_FIRST_EXIT=1

After source-policy fix, the original test harness initially failed with
R235_NATIVE_CARGO_COMMAND_MISMATCH R because the test gate matrix used nested
PowerShell array literals that enumerated into individual strings.
That failure was not accepted as GREEN. The implementation switched to
named hashtable entries, retaining the original RED controls.

Final owner Windows:
  R235_CARGO_NOOP_MUTANTS_REJECTED cases=4
  R235_SKIP_CONTROL_MUTANTS_REJECTED cases=5
  R235_SHADOW_NATIVE_JOB_REJECTED cases=1
  R235_CROSS_STEP_COMMAND_MUTANTS_REJECTED cases=4
  R235_CI_BINDING_NEGATIVES_PASS cases=14
  R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9
  R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11
  R234_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=13
  R211_POLICY_SELFTEST_PASS
  R216_RUNTIME_SOURCE_REQUIRES_NATIVE_CI_PASS
  R211_TRACKED_TEXT_POLICY_PASS files=51
  R211_HISTORY_PATH_INVENTORY_PASS paths=281
  R235_SELFTEST_EXIT=0
  R235_POLICY_EXIT=0

A separate real-workflow mutation harness (outside the committed test file)
then reproduced four negatives with independently captured process exit 1
and expected error-code match:
  - no-op Cargo fmt: R235_NATIVE_CARGO_COMMAND_MISMATCH
  - disabled windows-native: R235_NATIVE_CI_SKIPPED_OR_ADVISORY
  - disabled shadow job with dummy native job: R211_NATIVE_CI_INCOMPLETE
  - R234 bridge command moved to R233 step: R235_NATIVE_STEP_COMMAND_MISPLACED

The first external harness iteration stopped on an unexpanded newline
literal before testing all four. It was discarded without asserting PASS.
The corrected harness produced R235_LIVE_WORKFLOW_NEGATIVES_PASS cases=4.
The original workflow was restored byte-for-byte in finally and the
SHA-256 check matched 15C0203EAF3BD8EC797592B274D3775EB0DD41A805FFA66E4241CAE3DB7841E7.

## Fresh native regression commands

Run in the isolated R235 worktree on the owner Windows machine:

```powershell
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
cargo test --locked --offline --test import_bridge -- --nocapture --test-threads=1
git -c core.whitespace=cr-at-eol diff --check
```

The commands above completed exit 0 before commit on this owner machine.
Default Rust suite: 97 passed, 0 failed, two R222 MSVC fixture tests
ignored by default. Running the separate R222 script explicitly compiled
an original synthetic DLL/host with MSVC, ran the native Win32
LoadLibraryExW/TLS differential, and ran the two fixture tests: 2/2 PASS.
R222 native event-order mutant was rejected and owned scratch cleaned.
Separate R234 Win64 import bridge: 6/6 executed real machine-code
synthetic tests with original host callback. No guest title instructions,
proprietary game code or shader data were executed.

Index EOL: tests/source-policy.ps1 i/lf w/crlf with text eol=crlf,
as required by the previously corrected R232 checkout policy.
Original source-policy edit commit:
47808eac45bccd027f023dcdf2d28a79181be77f9754a5d00a58ed55826b4427

## Concurrent bounded-work integration (owner Windows)

Main advanced to 494c0442a40811fb8479b9d7a390a63dbe6b7265a45a6776c7a31765f7849a15
while PR #38's exact-base Windows CI 46835667553 passed both jobs. The new
original work_budget Rust gate added a required Windows step. Merging main
non-force into the R235 investigation branch exposed a README text conflict,
resolved by preserving both independent R235 reports and the updated R231
source-identity witness. Main's work_budget source, tests and CI workflow
remain intact.

The combined native CI policy still accepted relocating the work_budget
command into an earlier step. An added test-first fifth cross-step mutation
printed R235_WRONG_STEP_COMMAND_ACCEPTED work_budget, exit 1. The policy
now binds the new R235 command and PowerShell run block to its named step.
SelfTest after correction: R235_CROSS_STEP_COMMAND_MUTANTS_REJECTED cases=5
and R235_CI_BINDING_NEGATIVES_PASS cases=15, exit 0. This is synthetic
static-policy correctness, NOT DXGI physical residency or game boot.
Exact reconciled PR and post-merge main CI have separate verification gates.

## Limits and integration obligations

This is a conservative bounded text/indentation contract, not a general YAML
interpreter or a cryptographic proof of arbitrary workflow behavior.
It detects the named failure surfaces but does not replace exact-source
GitHub Actions execution, human review, native ABI verification or license checks.
PR exact-head CI: NOT TESTED at the time this document was written.
Post-merge main CI: NOT TESTED at the time this document was written.
No independent human review is claimed.
Actual Xbox title boot, D3D12 translation, GPU memory residency,
FPSBOX, gameplay and soak remain NOT TESTED.

Protected R50, D:\Projects\NEPTUNE\GAME, user ref directories,
legacy dirty checkouts and unrelated worktrees are unchanged.
Former inherited runtime source/history provenance is BLOCKED.

Rollback: leave the R235 PR unmerged or close it.
After merge, use a reviewed revert of its scoped merge commit
and rerun both exact-source Windows CI jobs. Never force-reset main.

NEXT SAFE ACTION: verify the exact-head R235 pull_request synthetic merge
source-parent identity and all native commands from raw GitHub Actions logs.
