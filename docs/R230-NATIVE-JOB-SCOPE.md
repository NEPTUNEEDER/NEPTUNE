# R230 — Native CI job scope, 2026-12-02

Classification: INVESTIGATION. Source: NEPTUNEEDER/NEPTUNE.
Base: R229 d0228616f195accc3b8c7f43c5f79bdaada73af1de0183c68e3278f4f5d6f34e.
Production release / inherited-source migration: BLOCKED.

## First difference

EXPECTED: the required native tests execute inside the required windows-native job.
ACTUAL: Assert-NativeCi searched required steps in the entire workflow while only
checking skip/ignore controls inside windows-native.
FIRST DIFFERENCE: tests/source-policy.ps1, Assert-NativeCi foreach required pattern.

A valid-shaped mutant renames the real native job to windows-probe and adds
if: false. It appends a windows-native dummy job with needs, runs-on, and a
no-op step. All required step patterns remain in the disabled probe.
The prior validator ACCEPTED the mutant.

REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
RED: R230_NATIVE_JOB_SHADOW_ACCEPTED; exit 1.
GREEN: R230_NATIVE_JOB_SHADOW_REJECTED cases=1; exit 0.

## Surgical repair

Match every required pattern against $nativeJob.Value, not the entire workflow.
If windows-native is missing, fail closed. Keep four R229 cargo-command
mutants, five skip/ignore mutants, six R227 removal controls and R211 policy.

## Verification and limitations

Owner Windows GREEN self-test and repo inventory: exit 0.
Signed DEADBYTE coding receipts: caf95d75fe78c1a58116a6d5 (RED tests),
ced296a952ea06aa36743d6b (implementation), both verified valid.
Owner Windows follow-up: 65/65 Rust tests, rustfmt, strict Clippy and
native build PASS. R222 synthetic MSVC DLL vs OS loader differential 2/2
PASS, event-order mutant rejected, owned scratch cleaned, exit 0.
R222 DLL SHA256 DFCC149F7BB9E60D378E060EF7A75553D8937B7BDBF1B2B99529E7FD32650570.
R222 HOST SHA256 45E438C65B043CC3DF11BA7FEBDB35B6ACAAEEA402C026C0659DCBDF6184B19D.
Exact-head R230 GitHub CI must be verified separately.
This is a bounded text policy, not a general YAML parser.
No source/history rights, CPU title execution, GPU, shader, FPS or gameplay
compatibility is inferred. GAME and protected R50 are untouched.

Rollback: do not merge the branch; after merge, reviewed revert of the
R230 scoped commit. No known completion date for game compatibility.
