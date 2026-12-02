# R280 — Preserve two integration histories without losing source gates

Date: 2026-12-03 Asia/Bangkok
Destination: NEPTUNEEDER/NEPTUNE, protected default main
Class: INTEGRATION
Source parents before merge:
  44fcf487730d9cfd2183bee15e8488e15ed03ee98c39f7200b3a2be0b691426b (R275)
  dec5b50012948777f9b3ad22e3563d320e1105b22558e91b086f5cb80ad84675 (R279 / team PR #137)
Shared main ancestor:
  85d8d45f9a6e9cf0a82362722b70bd74e5a73c7035aeac0b52fb5450b19fe021

## Observed source topology

Read-only Git merge-tree on the two exact parents reported four
documentation conflicts and no code conflict. Then the exact same
two commits were merged with git merge --no-commit --no-ff.
Four conflicts were README.md, TASK-LEDGER.TXT,
docs/ENGINEERING-TIMELINE.md, docs/R273-MANUAL-DISPATCH-IDENTITY.md.
Existing current R275 history text was retained for those four;
each side's original source remains addressable via the two Git
parents. This R280 note and existing README/timeline summarize
new team findings without pretending the old documents vanished.

New team documents retained intact:
docs/R272-DXIL-PREPROCESSOR-BOUNDARY.md
docs/R275-PR-TRIGGER-EVIDENCE.md
docs/R278-PR-EVENT-REPRO.md
docs/R279-FORGED-DXIL-MAGIC-CI.md
Existing docs/R274-MAIN-DXIL-RECONCILE.md and
docs/R275-CHECKOUT-ROOT-FORENSICS.md also retained.

Code and CI changes combined without resetting main or rewriting
the runtime: scripts/precompile-dxil.ps1 now refuses any HLSL '#'
byte because the R271 source-only cache key cannot track
preprocessor macro/include dependencies. After compilation,
a second SHA256 of source must match the original key.
tests/r271-precompile-cache.ps1 now demonstrates two
preprocessor negative cases plus one forged digest with wrong
DXBC magic. .github/workflows/ci.yml and
tests/source-policy.ps1 require the exact new witnesses.
tests/r273_dispatch_identity.rs still uses runtime checkout cwd
and retains R274 source-root off-checkout controls.
tests/cli.rs, tests/title_preflight.rs and
tests/title_import_admission.rs retain R275 off-checkout negatives.

## Focused precommit results

Owner host: Windows x86-64, synthetic HLSL and Microsoft DXC,
original owner private GAME bytes never copied to Git.
Logs location: %TEMP%\NEPTUNE-R280-20261203

source-policy -SelfTest exit0, stdout SHA256:
C63924C179D884C017B0D64BED01C471DA81D2914EAFADEBF9C2C3D91D22865A

source-policy -RepoRoot exit0, stdout SHA256:
2AF87E2172D71EB34F1AF3BB9AA7FFF91FDD7F2C255ACC682FFC14B50A2ADEB8

source-keyed DXIL cache test exit0, stdout SHA256:
F91CE1F7B51F69B8EC1385DEB3290A42FD8A6BAD93AB80B198D4F340BB8BDF3F

Observed output: HIT/MISS 2, no-rewrite PASS,
forged magic with matching digest rejected 1,
cache invalidation 3, existing negative cases 4,
preprocessor input rejection 2, owned scratch cleaned.
Regression control distinguishes cache artifact integrity
from shader semantic correctness; this is not shader lifting.

## Full source / PR / title boundaries

On exact clean two-parent source commit
1faa3ba27f6169c107b54435000210d852f66012ce2ed958b3fbc5adad51c20f,
owner Windows Rust suite finished 228 PASS / 0 FAIL / 5 ignored
across 31 harnesses, cargo fmt, strict Clippy, locked offline
build, source-policy SelfTest/RepoRoot all exit0.
Full Rust stdout SHA256:
B05C4BEE7F9614D15778D56724B0DDACAB697AD744828D3191B4CC2157025D5E
Physical RTX4060 original R259 D3D12 PSO/fence completion and
scalar-oracle readback 256/256 words passed on exact source.
Physical test stdout SHA256:
DDCF07E22D7588797DCE2D9F6E8714FA241A30FC99C7F7928598AE72C88DF455
Combined R272/R279 cache test remains PASS, stdout SHA256:
F91CE1F7B51F69B8EC1385DEB3290A42FD8A6BAD93AB80B198D4F340BB8BDF3F
These tests do NOT prove title shader lifting or actual graphics.

Exact merged commit hosted GitHub Actions and pull_request checks
are NOT TESTED until published and separately inspected.

On exact R280 commit, the 120181760-byte owner private GAME
was read-only probed; prior and final SHA256 matched local
expected SHA256 without mutation. R264 first-gap probe exit0:
HOST_EXPORT_PRESENT=1, GUEST_ABI_VERIFIED=0,
GUEST_BOUND=0, GUEST_EXECUTED=0, BOOT_GATE=BLOCKED.
run-verified uses the explicit original 1024-byte synthetic
fixture gate; two consecutive attempts on owner GAME exited 2
with R247_UNSUPPORTED_TITLE_NO_EXECUTION, no guest execution.
R280 first-gap stdout SHA256:
4CF6CAD5AFBFCE7A10CE595DC8D671092BD6363B57CAE51C06B344F757A2CA4F
R280 run-verified stderr SHA256 (both attempts):
03A682477D0FAEA7060C78BE4F03991FCD026BF39DFB3FC8A2276402D8AC062B
No change in this merge claims to enable gameplay.
Title boot BLOCKED. Gameplay, title FPS, FPSBox and title
long-session soak NOT TESTED. No calendar ETA supported.

The GitHub active main ruleset 28565245 requires:
publication-policy / windows-native GitHub Actions checks,
squash-only merge and linear history. Manual event success
does not populate PR check rollup. PR #131 and PR #137 have
no PR-head required checks in current observation. Root cause
of absent pull_request scheduling UNKNOWN. No bypass.
Owner DEADBYTE-MCP bridge reported degraded/no dispatch in this
session; owner Remote Desktop Commander was ONLINE.

## Commands

PowerShell 5.1 in the R275 source checkout:
```powershell
git fetch --no-tags origin refs/pull/137/head
git merge-tree --write-tree --name-only HEAD FETCH_HEAD
git merge --no-commit --no-ff --no-edit FETCH_HEAD
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File .\tests\r271-precompile-cache.ps1 -RepoRoot .
```
Negative controls in the source tests are the real checks.
No title-derived shader binaries, GDK leaks, external
proprietary code or third-party backend copied into NEPTUNE.

Rollback: restore only a reviewed integration branch via a
new targeted revert, preserve both parent SHA objects; never
force push, delete R50, or modify owner GAME/team worktrees.
