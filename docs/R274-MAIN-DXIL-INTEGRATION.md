# R274 — Integrate original synthetic DXIL cache into R273 main

Date: 2026-12-03
Class: Experimental native Windows GPU fixture and CI integration
Repository: NEPTUNEEDER/NEPTUNE
Starting main: 85d8d45f9a6e9cf0a82362722b70bd74e5a73c7035aeac0b52fb5450b19fe021
Original feature: 950898b2b29687dc2f6cca7a283f41f7b033f5922ad854597ea5bc599facc301
Integration merge: 0888a3b1ba524bdd958da88cad988930a01a96b85d625fc613116af6f982dfad
Preprocessor repair: 6e42baae9cd611ef0fed2f39894f950023614099e4cec5db45561840fc8a0b2f
Repair evidence: 6d7d1bd355a8e0e09f37a2ce6884cb0f7630f947cc9808a76ed13965e7064d4d

## Evidence boundary

Only original R259 synthetic HLSL and Windows SDK x64 dxc.exe are
compiled. The output is cached under the owner's Windows TEMP.
No GTA VI shader, GDK leak, game executable, game assets or keys were
copied or executed. R259 GPU execution uses the original native D3D12
compute harness with scalar CPU readback comparison.

The attempted direct merge had exactly three text conflicts:
README.md, docs/ENGINEERING-TIMELINE.md and tests/ci-identity.ps1.
R273 source-bound CI identity was kept from current main.
The inherited synthetic DXIL source and tests were integrated without
reimplementing the existing compiler or compute harness.

## Test results on owner Windows

Exact code head for final physical and full regressions: 6d7d1bd355a8
Test process return codes and raw logs were captured, not inferred.

| Command | Result |
| --- | --- |
| cargo fmt --all -- --check | PASS |
| cargo clippy --all-targets --locked --offline -- -D warnings | PASS |
| cargo test --locked --offline -- --test-threads=1 | PASS |
| cargo build --locked --offline | PASS |
| pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest | PASS |
| pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot . | PASS |
| pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot . | PASS |
| pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot . -ProbeHardware | PASS |

Cache: 2 hit/miss cases, no rewrite on cache hit, 3 invalidation cases,
4 input/cache path negatives, 2 rejected preprocessor inputs and
1 invalid DXBC magic with a forged matching SHA-256 digest negative.
The forged digest cannot bypass the independent DXBC magic check.
The shader source hash and compiler binary hash are part of the
content key. Preprocessor inputs are deliberately rejected because
transitive include hashes are not part of that key.

Physical Windows GPU: vendor 10de device 2882 (NVIDIA).
R259 compute PSO created; fence value 1 completed; 256/256 readback
words agreed with scalar reference, 1024 bytes.
This is physical synthetic GPU computation, NOT GTA VI rendering.

## Raw owner receipts

Under %TEMP%\\NEPTUNE-R274-EVIDENCE-20261203

- r271-precompile-cache.txt SHA256
  EF33D8838B95F423F04EDAB7C0B511CB6916108F445649053779A7523064FE1D
- r272-preprocessor-negatives.txt SHA256
  65EFD59EFAE000682F8F67F987B42D95254B4F80F02015C9903145DD159344BB
- r259-physical-dxil-after-guard.txt SHA256
  E9E3F0929F029651CA8E3B579C3E58CBCCB89077B0234FC5A4922D5ADBDD90FD
- r274-forged-digest-magic-neg.txt SHA256
  9AC27DF76202FA9FB212C7C4C030789D25329A6089A08DDB58F752B5E1FC6853
- full-rust-tests.stdout.txt SHA256
  3D75BAB724650895CE84B3CD91E1D3C13EEFC6F7F545E6A4A4C98FD4E96DA9F9
- source-policy-selftest.stdout.txt SHA256
  F88B2F45507D1D43E3328261867EB3ECD772E6E13D3BFCB0B7DCDDF29D31861C
- source-policy-root.stdout.txt SHA256
  0FEC8BC83E9EC580E558E47F9409D5566BCDA45E3EFE5DD56F92F4D86ED55B79

These hashes refer to owner-local logs. GitHub CI on the integrated
branch and squash-merged main must be observed independently.

## Scope / limitations

No Xbox GDK service binding, title shader lifting, cross-vendor
semantics or game boot is proved. GPU memory residency, frame
presentation, title FPS and long title soak are NOT TESTED.
Production release remains BLOCKED; calendar completion ETA UNKNOWN.

The script caches bounded single-file HLSL under owner TEMP.
It is not a PSO serialization or async pipeline prewarm engine.
Cross-process single-writer safety is NOT implemented.
Non-synthetic shader sources and untracked preprocessor directives
are outside the proven contract.

Rollback: on an authorized integration branch, revert this evidence
commit, the R272 docs commit 6d7d1bd, preprocessor fix 6e42baa,
then use git revert -m 1 on merge commit 0888a3b. Re-run the
unmodified native CI gates on the resulting source.
Do not force-push main or touch the owner's GAME/ref/R50 artifacts.

Next safe action: exact-head hosted pull_request CI then clean squash merge.
