# R275 — main PR trigger and merge-context witness

Date: 2026-12-03
Repository: NEPTUNEEDER/NEPTUNE
Source baseline: 277372f1a6b09f4bb46f55c423aaa475f06d592592d3c075d8a9b1d4af47f7e0
R275 CI contract commit: c2624aafa1ddd043fef6facdde1feb597e44907cc685acbee3042be6eb2e4607
Branch: integration/r272-dxil-include-gate-20261202
Default branch: main
Status: INTEGRATION, no playable title.

## Observed failure boundary

DIVERGENCE STATUS: BLOCKED
EVENT: PR #125 after R274 hosted feature branch validation
SUBSYSTEM: GitHub Actions required PR merge-context status checks
EXPECTED: two SUCCESS checks on the current synthetic pull-request merge
ACTUAL: hosted workflow_dispatch 46930221709 SUCCESS on feature
  commit 277372f; PR mergeable_state=blocked; subsequent
  pull_request runs 46931339023 and 46931690489 targeted older
  head dc61f9b. This observation does not establish why the PR
  synchronization failed to produce current-head checks.
FIRST DIFFERENCE: workflow_dispatch branch source is not the
  pull_request synthetic merge source required by the main ruleset
REPRO COMMAND: gh pr view 125 -R NEPTUNEEDER/NEPTUNE --json headRefOid,mergeStateStatus
ARTIFACT: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46930221709
REGRESSION TEST: tests/source-policy.ps1 -SelfTest R275 negatives

## Actual local defect and correction

Before R275, Assert-NativeCi checked only workflow_dispatch and named
Windows job controls. A workflow that removed the pull_request trigger
or retargeted its main branch passed static policy inspection.

Reproduced owner Windows RED:
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
R275_EVENT_TRIGGER_FAIL_OPEN
exit 1

One bounded fix requires exactly one canonical main push trigger
and exactly one canonical main pull_request trigger. The same
SelfTest mutates each by removal and retargeting to dev.

Reproduced owner Windows GREEN:
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
R275_DEFAULT_BRANCH_EVENT_NEGATIVES_PASS cases=4
R211_POLICY_SELFTEST_PASS
exit 0

pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
R216_RUNTIME_SOURCE_REQUIRES_NATIVE_CI_PASS
R211_TRACKED_TEXT_POLICY_PASS files=159
R211_HISTORY_PATH_INVENTORY_PASS paths=1659
exit 0

## Strict gate and limitations

The active NEPTUNE MAIN GUARD ruleset requires publication-policy and
windows-native, strict status checks, linear history and squash-only PR
merge. No bypass actor or human review requirement is configured.
A passing workflow_dispatch run never substitutes for current PR merge
status checks. The observed stale pull_request synchronization cause
remains UNKNOWN until a new commit produces exact check evidence.

GAME input and R50 protected checkpoint are unchanged. No title boot,
gameplay frames, title long soak, native renderer FPS or PSO title
performance was measured by this CI-only change.

Rollback: git revert c2624aafa1ddd043fef6facdde1feb597e44907cc685acbee3042be6eb2e4607
(perform on an isolated integration branch and rerun native CI;
the revert deliberately restores the documented CI trigger defect).
