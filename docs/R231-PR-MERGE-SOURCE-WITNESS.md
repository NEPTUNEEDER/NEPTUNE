# R231 - PR merge/source revision witness

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Original main: 62a689ef316200fa7d4bae389b46e5cf9d743906fd36ce99a4a4a2414991d0e9
Target: Windows x86-64, PowerShell 7, Git SHA-256, Rust 1.100.0
Production: BLOCKED
Game execution / GPU rendering / FPS / long soak: NOT TESTED

## Failure boundary

GitHub Actions on pull_request checks out a synthetic merge commit by default.
The existing ci-identity.ps1 proved only that checkout HEAD equaled GITHUB_SHA.
It did not bind the source branch commit from the webhook to that synthetic merge.

RED on owner Windows, before the change:
- Set GITHUB_EVENT_NAME=pull_request and GITHUB_EVENT_PATH to a temporary synthetic event.
- The event declared an unrelated 64-digit hexadecimal PR source head.
- Run the existing ci-identity.ps1 with its actual local SHA and Rust version.
- Observed R214_CI_IDENTITY_PASS and R231_MISMATCHED_PR_HEAD_BASELINE_EXIT=0.
- The synthetic event was removed after the check; no private file was published.

The RED is an identity-check omission. It is not evidence that hosted GitHub
Actions executed a forged event or that GitHub's merge process was defective.

## Correction

On pull_request, parse the Git commit header from git cat-file -p HEAD, then
require exactly two parent object IDs and require the second parent to match
pull_request.head.sha from GITHUB_EVENT_PATH. Match object-ID length to the
checked-out repository (40 or 64 hex digits), and reject malformed or missing
webhook fields. The message body must never be parsed as a commit header.

On push, the pre-existing exact HEAD = GITHUB_SHA gate remains in force.
Other GitHub Actions events fail closed. Owner-local execution without the
GitHub environment is labeled CI_EVENT_BINDING_NOT_TESTED.

Synthetic positive: correctly ordered two-parent source binding is accepted.
Three deliberate negatives: missing parent, mismatched second parent,
malformed object ID must each be rejected.

## Owner Windows measurements

Source mutation: tests/ci-identity.ps1 only.

- Windows PowerShell parser errors: 0.
- Synthetic helper positive: PASS.
- Synthetic negatives: R231_PR_MERGE_NEGATIVES_PASS cases=3.
- Post-commit owner-local invocation: R231_LOCAL_CHECK_EXIT=0.
- Invalid PR event on an ordinary single-parent checkout:
  R231_PR_MERGE_PARENT_COUNT, R231_FALSE_PR_EVENT_EXIT=1.
- Pre-change synthetic invalid PR event: accepted with exit=0.
- Native title execution: NOT TESTED.

Reproduction (owner-local non-GitHub context):

pwsh -NoProfile -NonInteractive -File ./tests/ci-identity.ps1 -ExpectedCommit (git rev-parse HEAD) -ExpectedRustVersion '1.100.0'

PowerShell test invocation must run with the repository as the current directory.
To test event mismatch, supply a temporary synthetic JSON event outside the
Git checkout and set GITHUB_EVENT_NAME and GITHUB_EVENT_PATH for that child run.
Always remove the temporary event in a finally block.

## Integration obligations

- Both publication-policy and windows-native CI jobs must pass on the new PR's
  synthetic merge SHA, with R231_PR_MERGE_SOURCE_BINDING_PASS in raw native log.
- Compare actual workflow merge SHA, PR head SHA, and the raw commit parent.
- Reconcile against latest main before merge. Verify post-merge main push CI.
- Do not mislabel a passing PR merge checkout as testing source HEAD directly.
- Independent human review remains UNKNOWN until a review exists.
- Do not import inherited runtime, proprietary game files, or source of
  unresolved rights. R50 remains protected.
- Release and full compatibility remain BLOCKED.

Rollback: close the proposed PR without merging, or reviewed revert of its
isolated script/documentation commits. No force push or history rewrite.

GitHub event semantics:
https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows
