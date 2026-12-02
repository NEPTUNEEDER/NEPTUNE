# R274 - Required PR status checks unavailable despite native CI success

Date: 2026-12-03 Asia/Bangkok
Class: CI Architecture / INTEGRATION
Repository: NEPTUNEEDER/NEPTUNE
Exact previously verified source:
81afbf7bf3c0f9ceaa842835db15ce6aa1731cf6479c325252befc352a0d95ae
Latest readback main: 85d8d45f9a6e9cf0a82362722b70bd74e5a73c7035aeac0b52fb5450b19fe021
Issue: https://github.com/NEPTUNEEDER/NEPTUNE/issues/136
Primary PR: https://github.com/NEPTUNEEDER/NEPTUNE/pull/131
Alternate exact-source PR: https://github.com/NEPTUNEEDER/NEPTUNE/pull/135

## Reproduced first divergence

The source under PR #131 passed owner Win64 225/0/5 Rust regression
and RTX4060 physical compute twice. GitHub hosted Actions run
46933178121, event workflow_dispatch, exact head 81afbf7, completed
publication-policy SUCCESS 7/7 and windows-native SUCCESS 39/39.
The commit check-runs endpoint reports both check contexts SUCCESS,
under the required GitHub Actions App integration id 15368.

NEPTUNE MAIN GUARD ruleset 28565245 on default main requires:
strict up-to-date publication-policy and windows-native status checks,
no non-fast-forward, linear history, squash-only PR merge,
human approvals=0, bypass actors=[].

The exact PR #131 rollup is empty, and no pull_request event-scoped
run for exact head 81afbf7 was observed. A normal protected squash
merge API call with expected_head_sha 81afbf7 returned HTTP 405:
```
Repository rule violations found
2 of 2 required status checks are expected.
```
No main branch change occurred.

Closed/reopened PR #131 via GitHub connector; opened CI-only PR #135
on a distinct named ref pointing to the same exact commit. Neither
produced immediately observable PR job contexts. Then closed/reopened
PR #135 using owner-local gh CLI authenticated as deadbytesolution,
with exact HEAD preserved. PR check-rollup remained empty afterwards.

GitHub documentation describes restrictions on recursive Actions events
created by a repository's GITHUB_TOKEN and alternatives using GitHub
App/PAT. But actual token type used for the earlier failed triggers is
not established; **do not call token suppression root cause**.
No rule was modified or bypassed; don't invent status checks.

## Required CI acceptance

The first observable difference is a missing required pull_request
check context, not a failing native compile or guest title crash.

- Require actual pull_request event with expected head/merge-source.
- Require publication-policy and windows-native SUCCESS on that PR.
- Normal GitHub squash merge must succeed without bypass.
- Read back main and verify resulting source tree and hosted CI.
- Any newly pushed source HEAD invalidates the older exact-head CI
  receipt for release/merge admission.

## Owner event reproduction commands

```powershell
gh api user --jq .login
gh pr view 131 --repo NEPTUNEEDER/NEPTUNE --json headRefOid,baseRefOid,mergeStateStatus,statusCheckRollup
gh pr view 135 --repo NEPTUNEEDER/NEPTUNE --json headRefOid,baseRefOid,mergeStateStatus,statusCheckRollup
gh pr checks 131 --repo NEPTUNEEDER/NEPTUNE
gh pr checks 135 --repo NEPTUNEEDER/NEPTUNE
gh run view 46933178121 --repo NEPTUNEEDER/NEPTUNE --json headSha,event,status,conclusion,jobs
```

All workload evidence is in docs/R274-MAIN-DXIL-RECONCILE.md.
No gameplay frames; the source-bound GAME run-verified exit2
R247_UNSUPPORTED_TITLE_NO_EXECUTION, guest ABI unverified.
Production and GAME boot remain BLOCKED; FPS/soak NOT TESTED.
Calendar ETA UNKNOWN.

Rollback: revert only documentation and CI identity correction
if later proof shows a regression; never reset/delete R50/GAME/ref/dev.
