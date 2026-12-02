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


## NEPTUNE combined R271 + R272 + R273 owner regression (2026-12-02)

Source: b6fc6b4bce929447cd1102ad7a9691c87c2513292968031e32b8484a1e3f27ce
Team first hosted manual branch source:
1383f30a214ef688b9bf58da2e29be1ca87bb0ffb46c06154d3d893b8f1b4d21
Run: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46928622342
Both publication-policy and windows-native completed success on that
team source. That success is not yet evidence for the combined commit.

The combined source preserved R271 HLSL/DXC-keyed precompile cache, R269
six-argument native ABI tests, original R214/231 source identity, and
the team R273 hosted manual branch ref validation with real PowerShell
integration negatives. R272 main-only validation is superseded on this
combined branch by R273, which accepts an authorized named branch ref,
requires GITHUB_ACTIONS=true and exact full/short ref identity,
validates ref grammar with git check-ref-format and retains exact
Git SHA, Rust 1.100.0 and worktree checks. No runtime guest service was
added or admitted.

Fresh owner Windows after merge:
- Focused r273_dispatch_identity: 4 passed, 0 failed; valid main
  and feature branch cases=2; malformed/tag/pr/mismatch cases=5
  rejected; unhosted=1 rejected; original push regression=1 passed.
- Full Rust suite: 223 passed, 0 failed, 5 ignored, 31 harnesses.
- source-policy -SelfTest and -RepoRoot: exit0
- cargo fmt --all -- --check, strict offline Clippy, locked offline
  build: exit0
- R271 DXIL cache HIT/MISS 2, no-rewrite, invalidation 3, negative 4,
  exit0
- Physical RTX 4060 original R259 compute dispatch/PSO/fence/
  readback 256/256 oracle words PASS, owned scratch cleaned

Owner-only logs: %TEMP%\NEPTUNE-R273-TEAM-INTEGRATED-20261202
- r273-focused.out SHA256
  018C5AD8DC08DFA4F7A6D29538A2637D836B1C9E182E788B605968D0A0EF63D3
- cargo-full.out SHA256
  88EEDD72248576406291FE4B4455F6DE2F0AA871FB4C7703718E4975B6A449B3
- r259-gpu.out SHA256
  15C9D4F25D02255BC0EF5B81285D796519F8D86EE508F0B2AEAFC997CE15731F
- source-reporoot.out SHA256
  17F44291EDB386C3F73EEAE5B2F8B6E39CAAD943357E18DD08E089014D727E29

The latest owner GAME admission remains BLOCKED at guest ABI/binding.
No title render PID, frame stream, FPS or long title soak is available.
Only a complete hosted CI replay on the exact combined source and a
verified non-force main integration permit declaring R273 merged.
