# R283 — Exact-main owner native evidence

Date: 2026-12-03
Classification: INVESTIGATION / source-bound native integration
Repository: NEPTUNEEDER/NEPTUNE
Exact main baseline: ef2c9198a87bf3738c3389ad3f6a95790e150acff561e26a3985fd8fd6b29cda
Owner Windows 11 x86-64, i5-12400F, RTX 4060
Toolchain: rustc 1.100.0; Windows Kits native DXC
Default branch: main. Completion ETA UNKNOWN.

## Why this baseline matters

main ef2c919 has already integrated the original R272 HLSL
preprocessor refusal, R279 forged SHA-256 plus invalid DXBC magic,
R280 forged DXBC container-size refusal, and R275/R277 source-bound
CI event gates, along with read-only Win64 CreateThread prototype
classification. These were competing with open PR #137 014c5bdb.
A two-source file comparison found no differences in main vs old PR
native runtime, shader compiler, or workflow code, but the old PR
removes 179 lines and adds 16 across four main regression test files.
Do not squash the stale PR into main. That would drop new negative
coverage. Preserve PR history and the owner R281 local checkpoints.

This is a source comparison, NOT any claim that title rendering works.

## Repro on clean exact main

cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot . -ProbeHardware

All commands above exited 0 on the owner native Windows host.
Full offline Rust: 230 passed, 0 failed, 5 ignored, 31 test groups.
Full Rust stdout SHA256:
8C8A9FE2666A9B76B372E297522A0F68ABA185C13ABFF0E4EE1709A712B668E1

R271 shader cache hit/miss/invalidation and R272/R279/R280 negatives
PASS. R275 default-branch trigger negatives 4, R277 event-map negatives
2, and R271 CI mutation negatives 13 all PASS.
Real RTX 4060 physical D3D12 compute PSO, fence and GPU readback:
vendor 10de, device 2882, 256/256 scalar-oracle words PASS.
GPU stdout SHA256:
9D66335E4D04385F3C32BA72A8937A92629120145898CB81D98D676ACD8D7991

Exact built neptune-pe.exe SHA256:
4A22F00EC009179CB6DB8D337FB005553853B06FA518ECDF4CCC54A47FFE1B26

## Owner GAME read-only first difference

The owner-exposed original input SHA256
E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993
was unchanged after read-only tests. No game or derived asset bytes
were published or staged in Git.

run-verified exited 2 with R247_UNSUPPORTED_TITLE_NO_EXECUTION.
first-uncovered read-only import probe exited 0.
587 imports; four recognized host candidates; 583 not covered.
First uncovered module index 1, thunk index 1.
Verified guest ABI bindings 0; guest code executed 0.
Title boot BLOCKED; gameplay/FPS/frame presentation/long title soak
NOT TESTED. Synthetic GPU readback is NOT title rendering parity.

Private raw logs: %TEMP%\NEPTUNE-R283-EXACT-MAIN-VALIDATION.
R50 checkpoint executable SHA256:
FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A

## Exact-main hosted GitHub CI observations

The same protected main source
ef2c9198a87bf3738c3389ad3f6a95790e150acff561e26a3985fd8fd6b29cda
has two completed hosted GitHub Actions runs:

- push 46942568538: publication-policy SUCCESS, windows-native SUCCESS,
  workflow completed SUCCESS on exact source
- workflow_dispatch 46942515687: publication-policy SUCCESS,
  windows-native SUCCESS, workflow completed SUCCESS on exact source

These are positive main-source checks. Neither is a replacement for
the required pull_request merge-context checks on PR #140. Never
mark the documentation-only PR mergeable from earlier main checks.

## Publication boundary and rollback

This record describes exact-main owner-local observations. It is not
a pass for a later commit and not an independent source review.
GitHub-hosted exact-source checks must be observed separately for
a future evidence-only PR. No policy bypass or direct main rewrite.

Rollback documentation changes using a reviewed revert of their
small GitHub integration commit. Do not remove R50, GAME, ref, dev,
github-workspace or teammate worktrees.
Next safe engineering action: implement the next synthetic Win64 ABI
binding contract under bounded test fixtures, then recheck owner
admission without executing unverified guest code.
