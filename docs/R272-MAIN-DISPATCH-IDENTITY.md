# R272 - Exact main manual CI event binding repair

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE, default main
Work class: INTEGRATION, original CI correctness only
Affected: tests/ci-identity.ps1
Integration baseline: fb2bf70dcf830dee12ae16d5a5b487f95ac69c41c1b24b923fa26f81a01c6312
Branch merge commit: 071e4a77a3246f62b892169047b47e607b39af532fa9589205237259386ac5c0
Code fix: b4128fb685fbcf043296323ed811d6e17b1e38965301998ea7b5d49767ec2681

## Observed first difference

The newly merged R271 exact-main replay workflow added `workflow_dispatch`
but the existing native `tests/ci-identity.ps1` only admitted
`pull_request` and `push`. A real manual workflow_dispatch run
46927167271 on exact main fb2bf70 passed the publication-policy job;
the Windows job aborted in Exact native source identity after confirming
the exact Git object ID and Rust 1.100.0, at line 109 with the precise
error `R231_UNSUPPORTED_CI_EVENT`. That is a fail-closed event coverage
defect, not a compiler, gameplay or binary loader failure.

Evidence: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46927167271

## Surgical fix and invariant

Add one direct `workflow_dispatch` case after the existing
`push` and `pull_request` paths. It is accepted ONLY when both
`GITHUB_REF=refs/heads/main` and
`GITHUB_REPOSITORY=NEPTUNEEDER/NEPTUNE`; `Assert-Identity` still
binds checked-out Git HEAD to the exact requested `GITHUB_SHA`,
Rust toolchain to 1.100.0 and tracked worktree cleanliness.
No source/path/license/Windows native CI gates are bypassed.
All other GitHub Actions event kinds remain rejected.

Negative controls run on the owner host with actual `pwsh` and the
real unchanged checkout:
- manual main/repository: exit0,
  `R272_MAIN_DISPATCH_SOURCE_BINDING_PASS`
- manual other branch: exit1, `R272_DISPATCH_NON_MAIN_REF`
- manual wrong repository: exit1, `R272_DISPATCH_FOREIGN_REPO`
- original push event: exit0, `R231_PUSH_CHECKOUT_IDENTITY_PASS`
- in-script synthetic ref-prefix lookalike: rejected; the
  synthetic mutation set prints `R272_DISPATCH_IDENTITY_NEGATIVES_PASS cases=3`.

The four end-to-end owner event-path probes passed:
`R272_EVENT_BINDING_DIFFERENTIAL_PASS positive=2 negative=2`.
Owner raw logs: `%TEMP%\NEPTUNE-R272-IDENTITY-20261202`.
Positive main stdout SHA256:
`6554DAC693D5626F98C56AE3E6E5820A5B64CEA9543D4F0F18C340E443414A0F`.
Bad branch stderr SHA256:
`7251CD280E0EE130BF5CE3D7179FBB3D90083C2005DF0E9FB58599B9267E7B5B`.
Wrong repo stderr SHA256:
`3783FE8D3E6866B0174469CFD8ABCD5B2AFD4510030970F3ACB21EABE4E53987`.

## Command reproduction

```powershell
Set-Location D:\Projects\NEPTUNE\integration\NEPTUNE-R271-DXIL-PREWARM-20261202
$commit = (git rev-parse HEAD)
$env:GITHUB_ACTIONS = 'true'
$env:GITHUB_EVENT_NAME = 'workflow_dispatch'
$env:GITHUB_REF = 'refs/heads/main'
$env:GITHUB_REPOSITORY = 'NEPTUNEEDER/NEPTUNE'
pwsh -NoProfile -NonInteractive -File .\tests\ci-identity.ps1 -ExpectedCommit $commit -ExpectedRustVersion 1.100.0
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
```

Test the negative ref and repository mutations in an isolated process
environment; never overwrite real owner GITHUB_* values in production.
These local event simulations do not count as hosted workflow_dispatch.

## Known limits

- A successful local GITHUB_EVENT_NAME simulation is not a GitHub
  hosted manual run. Verify actual exact-main workflow_dispatch output
  after this fix merges to main. Any new head needs its own CI evidence.
- No title or guest bytes were loaded by this CI-only fix. GAME boot
  remains BLOCKED; gameplay, native renderer FPS and title long soak
  remain NOT TESTED.
- Root cause of earlier absent automatic push workflows remains UNKNOWN;
  workflow_dispatch is an operator replay, not an excuse to weaken CI.
- No release ETA can be inferred before verified guest service contracts,
  title boot, frame production and long-session evidence.

Rollback: revert the R272 source-only main integration commit after
checking current HEAD and run both required native CI jobs. R50,
GAME, ref, dev and team worktrees remain untouched.
