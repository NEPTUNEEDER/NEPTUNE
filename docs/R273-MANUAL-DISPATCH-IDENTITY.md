# R273 — Source-bound manual CI dispatch identity

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Baseline main: fb2bf70dcf830dee12ae16d5a5b487f95ac69c41c1b24b923fa26f81a01c6312
Classification: CI CORRECTNESS / INVESTIGATION
Title boot: BLOCKED
Gameplay, title FPS, title long soak: NOT TESTED
Release: BLOCKED
ETA: UNKNOWN

## First observed difference

The team R271 workflow_dispatch trigger was merged to main as fb2bf70d.
The owner invoked `gh workflow run ci.yml -R NEPTUNEEDER/NEPTUNE --ref main`.
Run 46927167271 selected exactly that SHA with event=workflow_dispatch.

- publication-policy: completed success
- windows-native: completed failure
- First failing step: Exact native source identity
- Source/rust checks passed: R214_CI_IDENTITY_PASS
- Then tests/ci-identity.ps1 line 109 threw R231_UNSUPPORTED_CI_EVENT.
- All subsequent native job steps were skipped.

The workflow event was admitted by YAML but was missing from the
source-bound identity script. The existing positive pull_request / push
paths were not wrong and must not be weakened.

## Test-first reproduction

The original test-only commit 105184f introduced
`tests/r273_dispatch_identity.rs` and ran the *actual* PowerShell
identity script via `pwsh` on owner Windows. Before production change,
the focused test exited 101 with R273_DISPATCH_POSITIVE_EXIT and
R231_UNSUPPORTED_CI_EVENT. This is a real RED, not a test stub.

Repro command:

```text
cargo test --locked --offline --test r273_dispatch_identity dispatch_exact_source_accepts_main_and_named_feature_branch -- --nocapture --test-threads=1
```

## Minimal production change

Commit 9d71ffb changed only tests/ci-identity.ps1.
- After the original R214 SHA/rust/dirtiness check, recognize a
  workflow_dispatch event only when GITHUB_ACTIONS is exactly true.
- Require a named branch ref (refs/heads/), full/short ref agreement
  and Git's own check-ref-format. Tags, synthetic PR refs, malformed
  or empty refs are rejected.
- Preserve existing push identity and synthetic PR merge parent checks.
- Preserve the fail-closed unsupported hosted event fallback.
- Print R273_DISPATCH_CHECKOUT_IDENTITY_PASS with source SHA and ref.
- No bypass of authorization, no change to branch ruleset, no binary
  or guest execution, no dependency added.

## Owner-local proof

After the production commit the targeted integration test on
commit 9d71ffb exited 0: 4 tests, 0 failed, 0 ignored.
- Positive manual dispatch refs: 2
- Invalid refs rejected before admission: 5
- Nonhost manual event rejected: 1
- Original push event path retained: 1

Fresh full Windows owner-gates on 9d71ffb all exited 0:
```text
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
git diff --check
```

C: free 5,702,496,256 bytes; D: free 4,408,348,672 bytes
at the end of the owner-local verification sample. This is a disk
snapshot, not a soak memory receipt. Existing five owner-only physical
tests remain ignored where their inputs were not supplied.

## Hosted acceptance contract

Required after publishing these source commits:
1. Exact feature head Windows-native job must run from GitHub Actions.
2. `publication-policy` and `windows-native` must both complete success.
3. At the native identity step the script must print
   R273_DISPATCH_CHECKOUT_IDENTITY_PASS on a manually dispatched
   branch run, with sha equal to that run's head_sha.
4. Repeat an exact-main workflow_dispatch on the squash-merged commit,
   then verify both jobs and identity witness again.

Source-policy green or a local PowerShell-runner simulation does not
replace actual GitHub Actions execution.

## Limitations / rollback

R273 does not implement Xbox service binding, graphics translation,
shader lifting, title boot, FPS HUD or title long soak. The fix is
only about dispatch identity under existing CI checks. If it fails,
revert the R273 source/fixture/notes commits on a reviewed branch,
rerun source-policy, and retain the existing main checkout as known good.
No force push or protected artifact deletion is required.

## Observed hosted branch replay

GitHub Actions run 46928622342 executed `workflow_dispatch` on exact
feature source SHA `1383f30a214ef688b9bf58da2e29be1ca87bb0ffb46c06154d3d893b8f1b4d21`.
Both `publication-policy` and `windows-native` completed SUCCESS.
This satisfies the feature-branch hosted-execution part of the contract.
It does not substitute for required pull-request merge-context status checks
or a successful `workflow_dispatch` on the final merged main SHA.
Main 85d8d45 subsequently passed workflow_dispatch run 46932589590 with
both required jobs SUCCESS. This is an exact-main R273 receipt. New R276
pull_request merge-context checks remain NOT TESTED until published.
