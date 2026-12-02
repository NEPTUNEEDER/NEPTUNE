# R246 — Native CI control-flow reconciliation

Snapshot: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Classification: INVESTIGATION
Branch: investigation/r246-ci-early-control-transfer-20261202

## Initial and protected state

R242 / R244 reachability branch head: 578981fc3ab9b7c8a466056328d26996be26588d9c2f0958dae1b7ddd5fac66c
Current main at reconciliation: e27a291d7db5662a2eb21e9982b8b5775a72930377c41b030e63ba2d2611e2b3
R246 merge commit: 3784ad938257d3096db5eb30773d4dfe4a1df46176565d57764b9a5d4d7b0dc5
Test-first RED commit: ac8527891a393140d63928c575f51a27eae73ad4f5e7dd08e3308fa643ff258f
GREEN fix commit: 5baad6d5dafa354290febdb060b152d89c8464222c33e7fa0745adc52f28b798

Protected and untouched: R50/, GAME/, dev/, github-workspace/, ref/, the existing R245 import-admission worktree and contributor branches. No force push or main mutation.

## Integration conflict and first failure

Merge-tree of the R242 branch with main identified exactly three content conflicts:
README.md, docs/ENGINEERING-TIMELINE.md, tests/source-policy.ps1.
Resolution preserved BOTH R242/CI reachability and the independently merged R244 GPU-fence failure tests. The merge commit retains both original parents.

The first merge-resolution shell used Windows PowerShell 5.1 and incorrectly
called SHA256.HashData, an API not present there. That shell had already
rewritten README.md. Worktree state was inspected explicitly before resuming.
No re-run of the initial mutation was assumed safe.

The combined source-policy -SelfTest initially failed:
R242_NATIVE_RUN_SCRIPT_UNPARSEABLE R240 native D3D12 copy fence selftest
(exit 1). The synthetic R240 run-block fixture included an R244 marker with
a trailing comma outside a PowerShell array, which the earlier text-only
policy did not parse. Adding one syntactically valid array context and a
second element fixed the synthetic fixture WITHOUT removing the marker
or weakening either existing gate.

Green merge baseline:
R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED cases=7 literal_control=1
R244_NATIVE_TOPLEVEL_COMMAND_REJECTED cases=3 positive=1
R244_NATIVE_CI_MARKER_NEGATIVES_PASS cases=2
R216_RUNTIME_SOURCE_REQUIRES_NATIVE_CI_PASS

## R246 independent fail-open reproduction

Invariant: an exact required command must not be bypassable by an early
PowerShell break/continue while the native CI step exits successfully.

A bare break or continue can stop script execution with an exit 0; this
was observed on owner Windows pwsh 7.7.0 in prior R244 investigation.
R246 reproduced the defect against the latest reconciled AST policy.

DIVERGENCE STATUS: FAIL (original merged policy)
EVENT: 1
SUBSYSTEM: tests/source-policy.ps1 / Assert-NativeCi
EXPECTED: reject native run-block containing an early break before required R236 invocation
ACTUAL: R246_NATIVE_CONTROL_TRANSFER_ACCEPTED case=before-break
FIRST DIFFERENCE: an AST BreakStatementAst unhandled by the R242 ExitStatementAst/ReturnStatementAst guard
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
ARTIFACT: exact source RED commit ac852789 and local owner Windows output, exit 1
REGRESSION TEST: R246_NATIVE_BREAK_CONTINUE_REJECTED

RED command exit: 1, exact failure reason R246_NATIVE_CONTROL_TRANSFER_ACCEPTED case=before-break.
This was a failing assertion on the intended mutation, not a broken fixture.

## Minimal fix and verification

Reject any BreakStatementAst or ContinueStatementAst, including nested
blocks, in the eight mandatory named native CI run-blocks. This is a
conservative static contract, not a complete PowerShell control-flow
verifier. Existing legitimate break/continue inside loops will also be
rejected for these eight specific steps; a relaxation requires a separate
observable proof.

R246 mutants: before-break, before-continue, nested-break,
nested-continue, after-break, after-continue; one positive literal
'break continue' must remain accepted.

Observed after change:
R246_NATIVE_BREAK_CONTINUE_REJECTED cases=6 literal_control=1
R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED cases=7 literal_control=1
R244_NATIVE_TOPLEVEL_COMMAND_REJECTED cases=3 positive=1
R244_NATIVE_CI_MARKER_NEGATIVES_PASS cases=2
R211_POLICY_SELFTEST_PASS
R216_RUNTIME_SOURCE_REQUIRES_NATIVE_CI_PASS

Commands executed on owner Windows:
```powershell
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline --quiet -- --test-threads=1
cargo build --locked --offline
git diff --check
```

Rust default suite, fmt, strict Clippy and native build passed
at the merged baseline before the R246-only PowerShell source change;
fresh exact-HEAD verification and GitHub Actions remain separate gates.

## Scope and required review

No game title executed. Original synthetic PE, physical owner RTX 4060
R240 evidence, native GPU fence failure injections, and PowerShell
AST checks are distinct evidence classes.

No title boot, Xbox runtime, shader translation, frame presentation,
real frame timing, FPSBOX HUD, game residency management or long soak
is established here. Production release BLOCKED, calendar completion
date UNKNOWN. This work does not authorize publishing proprietary
game assets, guest executable bytes, imported module lists or caches.

Independent review is still required for PR #57, #58, #59 and R246.
A green source-bound CI job is not a substitute for that review.
The GitHub main branch remains the default branch.

Rollback: reviewed revert of the R246 fix commit and the RED test commit,
then re-run source-bound policy and native CI; the R246 merge commit may
require git revert -m 1 if that exact merge topology must be undone.
Keep original R50 and original branches intact.
