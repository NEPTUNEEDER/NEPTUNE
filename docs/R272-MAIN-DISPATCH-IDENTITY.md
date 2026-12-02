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


## Exact combined branch owner verification and title read-only attempt

On owner Windows x86-64, branch `cc2056b5db290d49ca7190382351035fe078bc485bc91a5bba5550b5dfd5c16b`
is the first exact combined source after reconciling the team main
`fb2bf70` with R271 shader cache and R272 manual event binding.

Local native verification:
- GITHUB_ACTIONS= true, event=workflow_dispatch, ref=refs/heads/main,
  repo=NEPTUNEEDER/NEPTUNE, Rust 1.100.0, exact HEAD SHA: PASS.
  Negative ref/fork controls: two rejected in independent processes.
- Rust full suite 219 passed, 0 failed, 5 ignored, 30 test harnesses.
- Source-policy SelfTest/RepoRoot, offline Cargo build, strict Clippy,
  rustfmt: exit 0.
- R271 DXIL precompile HIT/MISS 2 PASS, cache no-rewrite PASS,
  invalidation 3 PASS, negative paths 4 rejected.
- Owner physical RTX 4060 R259 D3D12 compute PSO dispatch, fence
  completion and readback vs scalar oracle: 256/256 words PASS.

Raw owner-local log directory:
`%TEMP%\NEPTUNE-R272-COMBINED-20261202`
- cargo-full-test.stdout.txt SHA-256:
  ECA5BCB43D05BDFA06397D7721B1B75D0B048521CA8F389F527402A3C7B96962
- dxil-gpu.stdout.txt SHA-256:
  0AB82B053B176AF0E2D9E2E818E189A14CF89C4CE0991E28E942B3EA9BC8DC3F
- manual-main-identity.stdout.txt SHA-256:
  A1124DE7D5E8F3E11B367AC69689813A0471A9451B0BAA34C24C3EFB0164FFB7

Owner GAME admitted only to read-only metadata probe:
- EXE SHA-256:
  32A9BF26DE1012C61888603C24A92002306A66F3F4BAB60CDA797DE6C2814B1F
- Private GAME file size: 120181760 bytes. The hash before and
  after both commands is identical; actual hash remains owner-private.
- `neptune-pe.exe probe-first-gap-apiset <owner-game>` exit 0:
  host KERNEL32 provider and export were found, but guest ABI verified,
  guest bound, and guest executed fields are all 0.
- `neptune-pe.exe run-verified <owner-game>` exit 2:
  `R247_UNSUPPORTED_TITLE_NO_EXECUTION`. No gameplay.
- Metadata probe stdout SHA-256:
  4CF6CAD5AFBFCE7A10CE595DC8D671092BD6363B57CAE51C06B344F757A2CA4F
- Run-verified stderr SHA-256:
  03A682477D0FAEA7060C78BE4F03991FCD026BF39DFB3FC8A2276402D8AC062B

Verdict: combined source local native checks PASS. Actual title boot
BLOCKED at unverified guest ABI boundary. Game frames, title FPS,
frame generation and title long soak NOT TESTED. No game content or
derived shader files were committed.
