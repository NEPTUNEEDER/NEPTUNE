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
source-policy modes. An earlier GitHub event=push query returned zero runs.
A later direct query confirmed exact-main push run 46923351380 on
afbc0dbe6fedc3e291590f5d7bdbb6a6f2160655de5f1f332011f677939d215c:
publication-policy and windows-native both completed SUCCESS.
The earlier empty-query observation is superseded; its timing cause
remains UNKNOWN. A later exact-main manual workflow_dispatch run
46927167271 FAILED in the old ci-identity.ps1 because the event
was not yet admitted. R274 corrected branch dispatch identity and
R275 ran exact-head 46928410072 and exact-synthetic-merge
46930026321 manually, both with native jobs SUCCESS. GitHub does
not count workflow_dispatch jobs as required pull-request checks.
PR #129 therefore remains BLOCKED; its pull_request runs are absent.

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
