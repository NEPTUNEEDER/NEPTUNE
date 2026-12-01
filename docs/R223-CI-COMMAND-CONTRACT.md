# R223 — Native CI command and execution control contract

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Base main SHA-256 commit: 2734e593f6992bb61ba10d4684b7681e9fd1c2eb35a14e5320cc3010cb4527d8
Branch: investigation/r223-ci-command-contract-20261202
Host: owner Windows x86-64, Rust 1.100.0, PowerShell, Git SHA-256 object format
Current release: BLOCKED
Completion ETA: UNKNOWN

## First difference

Expected: Required native CI steps execute their original mandatory commands,
do not skip the native job or a required step, and propagate failures.
Observed pre-fix: Assert-NativeCi in tests/source-policy.ps1 recognized only
the names of the native test/build steps, not their command bodies.
A mutant replacing a Rustfmt command with a no-op passed the old policy.
A second mutant appended an if: false condition after an unchanged cargo
test command and also passed the first implementation.

The fix binds adjacent step name and exact cargo command for Rustfmt,
strict Clippy, complete Rust regression and native executable build.
A bounded windows-native job scan rejects native job- or step-level
if: and continue-on-error: keys. It does not change the CI workflow.

DIVERGENCE STATUS: FAIL (pre-fix static CI policy)
EVENT: 1
SUBSYSTEM: CI native-gate contract
EXPECTED: reject a named gate whose mandatory command does not run
ACTUAL: name-only policy accepted a no-op command
FIRST DIFFERENCE: Assert-NativeCi required patterns lacked run: bindings
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
ARTIFACT: owner-local R223 pre-fix-name-only-noop-red.log
REGRESSION TEST: R223_NATIVE_COMMAND_NOOP_NEGATIVES_PASS cases=4

DIVERGENCE STATUS: FAIL (pre-fix step-skip policy)
EVENT: 2
SUBSYSTEM: CI native job and step execution
EXPECTED: reject if: false and continue-on-error: true for mandatory gates
ACTUAL: unchanged command still matched despite disabled execution
FIRST DIFFERENCE: Assert-NativeCi did not reject skip/error-suppression keys
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
ARTIFACT: owner-local R223 pre-fix-step-job-skip-red.log
REGRESSION TEST: R223_NATIVE_CI_SKIP_AND_IGNORE_NEGATIVES_PASS cases=4

## Evidence

Pre-fix name-only RED: exit 1 and R223_NOOP_ACCEPTED Rust format
SHA-256: BBF84612BB6BBD4B34011D7558970138A75683BF6C79B300B0724848529E4019
Pre-fix skip RED: exit 1 and R223_SOFTEN_ACCEPTED STEP_SKIP
SHA-256: F5DE37F815D5DF481810F71D0F60653A1136A5EC5AD539650EE0689AA15A8A62
Post-fix skip GREEN: exit 0, four skip/ignore and four no-op controls
SHA-256: B46FA773CDD36D965FF546C11E6F4E5A81AA01B07557C76FD3E02446E78CE82F
Owner-local original-base full regression (42 Rust tests) PASS
SHA-256: BF360F91AB2DAE22665A4B7B8CFB042737751F91FFA7E2E2DFA58BA18953E754
Post-merge R221 main 01fbcfc84ff361170b6e7893f39c7c97889d122c0ac01675fc624c2cb1c8c96c
61/61 combined Rust regression PASS with policy, strict Clippy, Rustfmt and build.
Combined raw Windows log SHA-256:
5D89D946236261D6727D6F3A94FFC55F7693694927997E9A787DD71F99F988DC
Combined neptune-pe.exe SHA-256:
6C7468960538369C9C522AEE68FB73D36A3C9C805D1C5AEDF98DDD4E9C372F04
Modified tests/source-policy.ps1 SHA-256:
DAC616F761FF11BBE5244C5A0D7D3DEC7E36FD5FBED978A9CD7DB80DCB44886A
Unchanged .github/workflows/ci.yml SHA-256:
7BDCC54D8EA713D442A03AE194CFA95751CC82D4550BE7B13C90F5C3DD52ACCA
Native executable (neptune-pe CLI self-inspection only) SHA-256:
C41C4E5A068F451477E67F1CC2EFDA178D007BB5A140EF2BA514B98030AB24CE

All raw logs are owner-local under:
C:\Users\DEADBYTE\AppData\Local\NEPTUNE\r223-ci-contract-evidence-20261202
No game bytes, restricted inherited source, or private diagnostic archives were published.

Commands run on owner Windows:
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
target\debug\neptune-pe.exe --version
target\debug\neptune-pe.exe inspect target\debug\neptune-pe.exe

## Limitations and integration gate

This is static CI source verification plus native GitHub CI execution,
not a general YAML security parser. A malicious rewrite of both the workflow
and its validating policy, alternate YAML controls, or unexamined multiline
script bodies require source review and actual CI log verification.
The scope is intentionally four exact cargo steps and native job/step
skip/ignore flags. Do not extrapolate PASS to every future CI design.

No executable game loader, Xbox ABI compatibility, D3D12 renderer, shader,
GPU residency, frame presentation, gameplay FPS, HUD or long soak was added.
Actual game execution is NOT TESTED in this independent new repository.
Inherited source/history redistribution and production release remain BLOCKED.
R50 stays outside all working trees and unchanged:
FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A

Rollback: revert only R223 policy/test commits on the investigation branch.
Do not merge an unreviewed PR even if main protection is disabled.
