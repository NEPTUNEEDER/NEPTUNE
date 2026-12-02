# R244 — Native CI required-command reachability

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Work class: INVESTIGATION
Parent delivery: PR #57 R242, source head at start cc90b4aa4d0c3f28e54d2a17381c2fa8a72f512d138153beac945137ce23a1c8
Protected: R50/NEPTUNE.exe, GAME/, dev/, github-workspace/, ref/, other agent worktrees

## Invariant

A mandatory native differential step must contain the required command as an
executable, direct top-level PowerShell statement. Seeing the command as text
does not prove it can run. For intentionally static CI-source checks, this is
a fail-closed *syntactic* contract, not a general execution-path proof.

DIVERGENCE STATUS: FAIL (original R242)
EVENT: 1
SUBSYSTEM: tests/source-policy.ps1 / Assert-NativeCi
EXPECTED: required R236 invocation in an unreachable if($false) block is rejected
ACTUAL: previous source-policy accepted the mutant (required YAML line present)
FIRST DIFFERENCE: required invocation was an IfStatementAst child rather than
  a direct AssignmentStatementAst in ScriptBlockAst.EndBlock.Statements
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
ARTIFACT: R244 owner Windows console RED exit 1, failing commit f4529d01fe4cb154f96e9356e517085e965e024e595e84e85c6741e809700952
REGRESSION TEST: R244_NATIVE_TOPLEVEL_COMMAND_REJECTED

## Test-first evidence

Checked original source, GitHub exact PR head and owner Windows worktree
before changing the validator. Added three adversarial mutations to the
existing original synthetic native-job fixture:

1. if ($false) containing the exact required R236 assignment
2. single-quoted PowerShell here-string containing that literal command line
3. function NeverCalled containing the command but never invoked

All three retain the exact raw required YAML line. None executes the command.
Control: original fixture retains the top-level invocation and must be accepted.

RED: pwsh SelfTest exit 1:
  R244_NATIVE_UNREACHABLE_COMMAND_ACCEPTED case=false-branch
This is the product diagnostic, not an inferred failure.

Fix commit: dbc87b356ec4c3774690af794f310d992e1426252a552df757b91374a359dfec
Use the existing PowerShell AST parsed by R242, inspect only
ScriptBlockAst.EndBlock.Statements and require exactly one
AssignmentStatementAst whose trimmed original Extent.Text equals the required
command's exact source. Nested if/function statements and here-strings do not
qualify; no new parser dependency or runtime behavioral change.

GREEN: pwsh SelfTest exit 0, actual log:
  R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED cases=7 literal_control=1
  R244_NATIVE_TOPLEVEL_COMMAND_REJECTED cases=3 positive=1
  R211_POLICY_SELFTEST_PASS

Owner repository check:
  R216_RUNTIME_SOURCE_REQUIRES_NATIVE_CI_PASS
  R211_TRACKED_TEXT_POLICY_PASS files=71
  R211_HISTORY_PATH_INVENTORY_PASS paths=509
  exit 0.

## Acceptance commands

```powershell
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/rust-language-policy.ps1 -RepoRoot .
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
```

The source-only R244 mutation requires fresh GitHub exact-head Windows CI
after push; previous PR #57 run 46850570680 is not proof of the new head.
The local Rust, GitHub CI, physical GPU and executable checks are recorded
separately; no validation status is promoted without execution.

## Scope, failure boundary, protection

R244 does not validate full PowerShell control flow, external-script bodies,
conditional top-level invocation via indirect functions, all YAML syntax or
potentially malicious workflow text. This conservative check rejects required
commands moved inside otherwise legitimate function or conditional bodies.
That choice preserves the intended explicit always-run mandatory CI steps.

No third-party game assets, proprietary code, shader cache or Xbox binaries
are added. GAME entry execution, GPU command translation, frame rendering,
gameplay, FPSBOX and long soak remain NOT TESTED. Production release and
unverified inherited source provenance remain BLOCKED. Completion date UNKNOWN.
R50 SHA-256:
FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A

Rollback: reviewed revert of the R244 three-mutant SelfTest and AST direct
statement check on PR #57; do not reset main or touch unrelated worktrees.
