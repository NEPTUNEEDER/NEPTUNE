# R271 — Exact-main CI replay

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Parent main: afbc0dbe6fedc3e291590f5d7bdbb6a6f2160655de5f1f332011f677939d215c
Milestone: CI correctness, INVESTIGATION
Title boot: BLOCKED
Gameplay, FPS, title soak: NOT TESTED
Calendar ETA: UNKNOWN

## Observed gap

R269 exact-source feature PR #123 passed GitHub publication-policy
and windows-native on exact head
ecc9c829085d2ef19cf82e1ff13064d435407b5b7e33285f8c7a7f9637415670.
The GitHub squash merge created afbc0dbe on default main.
An exact-main owner Windows checkout passed full Rustfmt,
strict Clippy, locked offline Rust regression/build and both
source-policy modes. The initial GitHub query with event=push on afbc0dbe returned zero
runs. A subsequent direct query found exact-main push CI run
46923351380: publication-policy and windows-native both SUCCESS on
afbc0dbe6fedc3e291590f5d7bdbb6a6f2160655de5f1f332011f677939d215c.
The first zero-result observation was stale; a delayed query alone
does not prove the absence of a workflow. Main workflow_dispatch
46927167271 failed later at R231_UNSUPPORTED_CI_EVENT.

## Small change

Add workflow_dispatch to the existing workflow. Preserve existing
push/main and pull_request/main triggers, all job commands, dependent
publication-policy => windows-native gate, credentials policy,
GitHub exact source-identity check, and the main branch ruleset.
A manual dispatch is an explicit second opportunity to run the same
native CI on the selected default-branch revision, not a replacement
for checks or a waiver.

## Reproduced TDD

Source-policy Assert-NativeCi now requires exactly one line-anchored
manual trigger and its synthetic fixture contains that entry.
The omitted-trigger negative rejects the mutant with
R271_EXACT_MAIN_DISPATCH_REQUIRED.

RED before changing ci.yml:

    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    exit 1; R271_EXACT_MAIN_DISPATCH_REQUIRED

Control and GREEN after changing ci.yml:

    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    exit 0; R271_MANUAL_DISPATCH_NEGATIVE_PASS cases=1
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    exit 0
    cargo fmt --all -- --check
    exit 0
    cargo clippy --all-targets --locked --offline -- -D warnings
    exit 0
    cargo test --locked --offline -- --test-threads=1
    exit 0
    cargo build --locked --offline
    exit 0
    git diff --check
    exit 0

## Post-merge verification contract

workflow_dispatch is only operational after the workflow definition
exists on the repository's default branch. Once integrated, issue:

    gh workflow run ci.yml -R NEPTUNEEDER/NEPTUNE --ref main
    gh run list -R NEPTUNEEDER/NEPTUNE --workflow ci.yml --limit 5
    gh run view RUN_ID -R NEPTUNEEDER/NEPTUNE --json event,headSha,status,conclusion

The run must have event=workflow_dispatch, headSha equal to the
observed default main SHA at dispatch, and successful
publication-policy and windows-native jobs with native witnesses.
An absent run, a mismatched SHA, or an unfinished job is NOT TESTED.

Rollback: reviewed revert of the exact R271 integration commit,
then rerun source-policy SelfTest and repository source policy. No
branch reset, policy disablement, direct force push or protected
artifact deletion. This changes no guest title execution path.

## R273 observed replay and bounded event repair

Observed owner GitHub main `fb2bf70dcf830dee12ae16d5a5b487f95ac69c41c1b24b923fa26f81a01c6312`:

- Push run `46927069373`: publication-policy and windows-native success on exact main.
- Manual `workflow_dispatch` run `46927167271`: publication-policy success, windows-native failure at `Exact native source identity`. Raw CI log: `R214_CI_IDENTITY_PASS`, then `tests/ci-identity.ps1:109` throws `R231_UNSUPPORTED_CI_EVENT`, exit 1. No later native steps were executed.
- FIRST DIFFERENCE: new GitHub Actions event trigger was allowed by `.github/workflows/ci.yml` but rejected by `tests/ci-identity.ps1` event switch.

R273 candidate repair reuses the existing exact HEAD SHA, Rust version, dirty-state and PR merge-source checks. It explicitly admits a manual event only when `GITHUB_ACTIONS=true`, `GITHUB_REF=refs/heads/main`, `GITHUB_REF_TYPE=branch` and `GITHUB_REPOSITORY=NEPTUNEEDER/NEPTUNE`. Four synthetic negative controls reject wrong branch, tag, repository and non-hosted context. A generic unknown event remains denied. Title binary, GPU ISA translation and game entry are unaffected.

Post-merge evidence requires `R273_MAIN_DISPATCH_SOURCE_BOUND_PASS` on a fresh exact-main `workflow_dispatch` workflow with both hosted jobs successful, not merely owner-local synthetic controls. Until then: manual CI replay BLOCKED, gameplay NOT TESTED, title boot BLOCKED.
