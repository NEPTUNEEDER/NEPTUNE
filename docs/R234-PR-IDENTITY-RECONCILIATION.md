# R234 - Reconcile PR source identity with current main

Date: 2026-12-02
Classification: INVESTIGATION / CI INTEGRATION
Repository: NEPTUNEEDER/NEPTUNE
PR: https://github.com/NEPTUNEEDER/NEPTUNE/pull/29
Base main: 10478ae6b7bedc7fe0dbc1979b9f98d075ccc972a5d69fc957dea9ee11704642
Prior branch: f70604ed6e57fa2f8a581c8d9d2593da91d049d58afa4aa440064f87f6b5e458
Local reconciled commit: 865fcdc5e9c21b3b57b7d1ba4fae4e393aff84d6995c35cf818e4ba7e1e0adb0
Production release: BLOCKED
Game boot / graphics / gameplay / FPS / soak: NOT TESTED

## Problem and failure surface

R231 was based on main 62a689ef, while main advanced through R232
Windows CRLF normalization and R233 synthetic mapped PE execution. GitHub
PR #29 reported mergeable=false before reconciliation, though its initial
exact-PR workflow run 46778004410 succeeded on the older base. That old
success is not evidence for the current main revision.

The R231 script fixes a source-identity omission: normal CI previously
checked only checkout HEAD against GITHUB_SHA, not the pull_request webhook
source commit against the second parent of GitHub's synthetic merge commit.

## Reconciliation and invariants

The owner-local R231 branch and matching remote branch were clean and at
the expected original SHA. Latest origin main was fetched and required to
match 10478ae6 exactly before mutation. A non-force, two-parent merge
reconciled R231 with main, preserving the original two R231 commits and
all existing R232/R233 source. No old runtime source or title bytes were
migrated. No protected R50 artifact was touched.

git merge --no-ff --no-edit -m 'Reconcile PR source identity with current main' 10478ae6b7bedc7fe0dbc1979b9f98d075ccc972a5d69fc957dea9ee11704642

After merge, the only tree delta against main was:
- tests/ci-identity.ps1
- docs/R231-PR-MERGE-SOURCE-WITNESS.md

Tracked PowerShell scripts were correctly normalized:
i/lf w/crlf attr/text eol=crlf.
Git diff --check: exit 0; clean worktree.

## Owner Windows controls

Hardware: real owner Windows x86-64; Rust 1.100.0; PowerShell 7.7.0;
Git 2.54.0.windows.1.

R231 synthetic local positive: an actual two-parent local merge commit
with source head set to its second raw parent printed
R231_PR_MERGE_SOURCE_BINDING_PASS, exit 0.
A deliberate invalid source SHA in a temporary pull_request webhook was
rejected with R231_PR_SOURCE_SECOND_PARENT_MISMATCH, exit 1.
Temporary event files were removed. The first negative-test harness tried
to collect pwsh stderr under ErrorActionPreference=Stop and stopped on
the expected child error before inspecting exit code. This is a harness
failure, not a product PASS. The rerun used Start-Process with redirected
stdout/stderr and independently confirmed exit 1 plus the expected
error. Do not silently ignore the initial harness failure.

R231_PR_MERGE_NEGATIVES_PASS cases=3.
R214_CI_IDENTITY_PASS exact local merged commit.
R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9.
R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11.
R211_POLICY_SELFTEST_PASS and tracked text/history policy PASS.

After the merge on owner Windows, the following completed exit 0:

cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
cargo test --locked --offline --test mapped_entry -- --nocapture --test-threads=1

Ordinary Rust regression: 91 passed, 0 failed, two R222 native
fixture tests ignored by default. The separate R222 script compiled the
synthetic DLL and host with MSVC, ran real LoadLibraryExW/TLS differential,
explicitly executed both formerly ignored fixture tests (2/2 PASS),
rejected missing DLL/export and event-order mutant and cleaned scratch.

R233 real Windows fixed mapped PE-entry tests: 5/5 PASS, with
R233_MAPPED_PE_NATIVE_ABI_PASS cases=4 and expected negative markers.

## Hosted integration gates

The old PR #29 CI (46778004410) was SUCCESS for an obsolete merge base.
New reconciled PR CI: NOT TESTED in this owner-local checkpoint.
Post-merge current main CI: NOT TESTED in this checkpoint.
Independent human reviewer: NOT TESTED.

Verify current PR HEAD, synthetic merge commit SHA and parent headers.
Require source binding marker in the exact hosted Windows native log.
Require publication-policy and windows-native on both the PR and
the actual post-merge main commit before claiming integration PASS.

## Rollback and next safe action

Before merge, keep PR #29 unmerged or close it; owner-local
non-force reconciliation can be reverted by a reviewed branch commit.
After merge, revert the integrated PR squash through a new reviewed PR.
Do not reset main, remove .gitattributes, disable identity checks, or
force-push. Keep all private game files outside the public repository.

Next safe action: run exact-source PR Windows CI on the reconciled
branch and verify parent binding in raw logs. Not a release gate.
