# R244 — PowerShell break/continue CI fail-open

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Base commit: cc90b4aa4d0c3f28e54d2a17381c2fa8a72f512d138153beac945137ce23a1c8 (R242)
Branch: investigation/r244-native-ci-break-continue-20261202
Modified source: tests/source-policy.ps1

## Contract

Each mandatory named Windows CI native step must execute its required command and
check its result. A source-text occurrence alone is not sufficient.

R242 added AST rejection of exit/return. R244 closes another concrete escape:
PowerShell 7.7.0 exits with code 0 when bare break or continue is used outside
an enclosing loop and skips subsequent statements. This was reproduced with
pwsh -NoProfile -NonInteractive -Command and with -File on owner Windows.
Synthetic command output for both was exactly BEFORE, not AFTER, exit 0.
The temporary -File fixture was deleted after the run.

## Test-first observed failure

Added six R244 negative controls before the fix. The existing R242 AST gate
accepted a native CI step whose required R236 command was still present as
text but preceded by a bare break.

```text
R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED cases=7 literal_control=1
R244_NATIVE_CONTROL_TRANSFER_ACCEPTED case=before-break
R244_RED_EXIT=1
```

The targeted invariant failed; this was not an unrelated toolchain error.
Existing R242 tests still passed during RED.

## Small fix

Inspect the already parsed PowerShell run-block AST for BreakStatementAst and
ContinueStatementAst, with nested blocks included, rejecting the step with
R244_NATIVE_SCRIPT_EARLY_TRANSFER and the original script line number.

Negative cases: break and continue before or after the required command,
plus nested forms. Positive case: the same words inside a string literal.
The existing R242 exit/return controls remain unchanged.

```text
R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED cases=7 literal_control=1
R244_NATIVE_BREAK_CONTINUE_REJECTED cases=6 literal_control=1
R211_POLICY_SELFTEST_PASS
R216_RUNTIME_SOURCE_REQUIRES_NATIVE_CI_PASS
R244_LOCAL_SOURCE_POLICY_GREEN
```

## Verification commands

```powershell
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline --quiet -- --test-threads=1
cargo build --locked --offline
git diff --check
```

Owner Windows command gates above passed after the fix.
Toolchains: cargo 1.100.0, rustc 1.100.0, pwsh 7.7.0.
No new source dependencies. Existing user worktrees, R50 and GAME untouched.

## Limits and release decision

This is intentionally a conservative, narrow static source gate, not a
complete PowerShell control-flow verifier. It also rejects legitimate
break/continue nodes inside loops in these critical CI run blocks; changing
that rule requires separately tested proof of safe scope.

The guard does not prove an arbitrary command was executed, guard against
other dynamic flow changes, or replace runtime witnesses on exact source.
Hosted CI, independent human review and post-merge CI must be recorded
separately, never inferred from local green tests.

R244 depends on the unmerged R242 AST change. The GitHub CI workflow triggers
on pull requests targeting main; hence the cumulative PR may temporarily
contain R242 and R244 together. Avoid overwriting either branch.
Production and former-runtime provenance: BLOCKED.
Game execution, renderer, FPS, graphics translation, soak: NOT TESTED.
Completion date: UNKNOWN.
Rollback: reviewed revert of the R244 patch and evidence commits followed by
fresh source-bound CI; preserve R242 and R50 protected artifacts.
