# R232 - Windows checkout Git-attribute normalization failure

Date: 2026-12-02
Classification: INVESTIGATION / CI REPAIR
Repository: NEPTUNEEDER/NEPTUNE
Base main SHA-256: 927c0c58c27a119b903468e126f3867cafeaea17cb6afd6db9682c83c5d75862
Production: BLOCKED
Gameplay / GPU / FPS / long soak: NOT TESTED
Source ownership / legacy 1:1 migration: BLOCKED

## Observed failure

Exact main GitHub push runs:
- 46783817132 at a04d3a06891e992f6add0e6791127bf589185ff429dbe42d3c2a6ccc22722e36
- 46783994851 at fd28436e75994a0df4e3955575699f8798ea9aee98c691fd2cc448bc6752080a
- 46784036614 at 927c0c58c27a119b903468e126f3867cafeaea17cb6afd6db9682c83c5d75862

In each run publication-policy succeeded but windows-native failed at
Exact native source identity with R214_TRACKED_SOURCE_MODIFIED (exit 1).
This stopped Rust native tests from running; it is not a regression in CPU code.

The three commits after last green main 32ae008e introduced .gitattributes
and CONTRIBUTING.md. On a newly created owner-local Windows worktree at the
failing main HEAD, with no user edits, git status showed exactly:
 M tests/source-policy.ps1

Observed before fix:
git ls-files --eol tests/source-policy.ps1
i/crlf  w/crlf  attr/text eol=crlf  tests/source-policy.ps1

git diff --numstat -- tests/source-policy.ps1
172 172 tests/source-policy.ps1

pwsh -NoProfile -NonInteractive -File ./tests/ci-identity.ps1 -ExpectedCommit (git rev-parse HEAD) -ExpectedRustVersion '1.100.0'
R214_TRACKED_SOURCE_MODIFIED
exit 1

The original blob stored CRLF in Git while the new attributes required
normalization of .ps1 files into LF Git blobs and CRLF Windows worktree bytes.
Git correctly reported the mismatch after checkout. Bypassing this with
git diff --ignore-space, skipping source identity, or hiding dirty files
would weaken the gate and was not used.

## Smallest repair

Execute only:
git add --renormalize -- tests/source-policy.ps1

The tracked Git blob now contains LF, while checkout still uses CRLF.
No code tokens, command semantics, policy predicates or private input changed.

Evidence on owner-local Windows after staging:
git ls-files --eol tests/source-policy.ps1
i/lf  w/crlf  attr/text eol=crlf  tests/source-policy.ps1

git diff --cached --numstat
172 172 tests/source-policy.ps1

git diff --cached --ignore-space-at-eol --exit-code
exit 0

Commit:
b337229c933b6499dcd735acde3fc6cb9dd7db8c64e62e1feaf24473c079040a
Normalize Windows CI policy source bytes

## Owner Windows verification

- ci-identity.ps1 exact HEAD and Rust 1.100.0: PASS, exit 0, three negative controls
- source-policy.ps1 -SelfTest: PASS, exit 0, nine native CI contract negative cases
- source-policy.ps1 -RepoRoot .: PASS, exit 0, tracked text/history checks
- cargo fmt --all -- --check: PASS, exit 0
- cargo clippy --all-targets --locked --offline -- -D warnings: PASS, exit 0
- cargo test --locked --offline -- --test-threads=1: PASS, 86 tests executed, 2 MSVC fixture tests ignored by the default runner
- cargo build --locked --offline: PASS, exit 0
- git status --porcelain=v1 after the fix commit: empty

The R222 native MSVC DLL fixture has not been executed by the default cargo test
command in this R232 report. Separate explicit fixture/hosted CI must be checked
before claiming it for this revision.

## Hosted integration

Exact-head PR CI: NOT TESTED in this local snapshot.
Post-merge main CI: NOT TESTED in this local snapshot.
Independent human review: NOT TESTED.

Do not call these PASS until the specific run IDs, exact commit SHAs, CI job
conclusions and native log markers have been verified. Keep the failing runs
in the timeline; never rewrite history or flatten a FAIL into green.

Rollback: close the R232 PR before merge, or reviewed revert of the normalization
commit if integrated. Do not remove .gitattributes or disable the identity gate.

Next safe action: run exact-source GitHub Windows CI for the R232 branch,
then reconcile changed main before integration.
