# R272 — DXIL source dependency cache fail-closed

Status: EXPERIMENTAL. Owner Windows x86-64. No title shader translation or game PSO.

## Scope and base

Base: `7ffda4e82e3a896d3b667501ab1105b94c92ebe446961877fa846198525e6ba9` (R271 original bounded HLSL -> DXIL precompile).

Only `scripts/precompile-dxil.ps1` and its existing `tests/r271-precompile-cache.ps1` differ from this base. The change is independent of R271's concurrent CI and source-policy integration work.

## Reproduced defect before fix

Create a wrapper shader with `#include "body.hlsl"`, precompile once, modify only `body.hlsl`, invoke precompile again. Both processes exited 0. First reported `R271_DXIL_PRECOMPILE_MISS_PASS`; second incorrectly reported `R271_DXIL_PRECOMPILE_HIT_PASS` with identical cache key and DXIL SHA-256. `R272_INCLUDE_DEPENDENCY_STALE_CACHE_REPRODUCED` observed on DESKTOP-VI6B955. All scratch bytes cleaned.

FIRST DIFFERENCE: changing a transitive HLSL input did not change R271's content key because only the top-level shader file and compiler executable were hashed.

RED regression: `tests/r271-precompile-cache.ps1` rejected the original implementation with `R272_SOURCE_DIRECTIVE_FAIL_OPEN wrapper.hlsl` and exit 1. This is a deterministic cache correctness defect, not evidence of title rendering.

## Repair

Until preprocessor dependency hashing and a verified include resolver exist, reject any source containing the byte `#`. This conservative restriction includes comments and macros, intentionally narrowing the accepted shader class. Do not claim generic HLSL precompilation. Read the bounded source bytes once and hash those exact bytes. After a DXC miss, rehash the source before publishing cache output; if changed, discard staging output via the existing cleanup path. No game files, external SDKs, or third-party source required.

## Exact owner verification

```powershell
$root = 'D:\Projects\NEPTUNE\integration\NEPTUNE-R272-DXIL-INCLUDE-GATE-20261202'
pwsh -NoProfile -NonInteractive -File "$root\tests\r271-precompile-cache.ps1" -RepoRoot $root
pwsh -NoProfile -NonInteractive -File "$root\tests\r259-dxil-compute.ps1" -RepoRoot $root -ProbeHardware
pwsh -NoProfile -NonInteractive -File "$root\tests\source-policy.ps1" -SelfTest
pwsh -NoProfile -NonInteractive -File "$root\tests\source-policy.ps1" -RepoRoot $root
cargo test --manifest-path "$root\Cargo.toml" --locked --offline -- --test-threads=1
cargo fmt --manifest-path "$root\Cargo.toml" --all -- --check
cargo clippy --manifest-path "$root\Cargo.toml" --all-targets --locked --offline -- -D warnings
```

R271 local cache suite: MISS/HIT, corrupt rebuild, changed source, invalid source, oversized source PASS.
R272 additional negatives: `R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2` (include and macro), exit 0; owned scratch cleaned.
R259 physical RTX 4060: adapter 10de:2882, DXIL compute PSO created, fence completed, 256/256 exact GPU output words vs scalar oracle, exit 0; no guest title execution.
Full Rust: 219 passed / 0 failed / 5 ignored, 30 test summaries, exit 0. Rustfmt, strict Clippy and source-policy SelfTest / RepoRoot exit 0.
No measured FPS, title frames or game-long-soak evidence.

## Remaining boundary and rollback

A verified transitive dependency graph is required before allowing `#include`, macro/preprocessor directives, or general game shader packs. The after-compile hash check catches observed source changes but cannot exclude an adversarial change-and-restore ABA during compilation. Do not call this a cryptographically authenticated cache or driver PSO cache.

Rollback only the R272 edit and its regression test on a new branch, rerun R271 and R259 GPU fixtures. Preserve R50, GAME, ref, dev, and the independently changing R271 CI worktree.
