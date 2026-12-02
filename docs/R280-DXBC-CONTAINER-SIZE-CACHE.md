# R280 — Reject forged DXBC container sizes before cache reuse

Date: 2026-12-03
Scope: original synthetic HLSL to DXIL precompile cache
Branch baseline: dec5b50012948777f9b3ad22e3563d320e1105b22558e91b086f5cb80ad84675
Repository: NEPTUNEEDER/NEPTUNE
Title execution: BLOCKED; gameplay and title FPS: NOT TESTED

## Root cause and first difference

The R271 cache hit required DXBC magic and a .sha256 manifest matching
the artifact. An attacker or corrupt cache with both modified bytes and a
new matching manifest could retain DXBC magic and lie about the size.
ContainerSizeInBytes is the little-endian u32 at byte offset 24.

New synthetic negative: rewrite container size to physical length + 4096
without changing DXBC magic; recompute the adjacent SHA-256 manifest.
Unmodified production cache logic admitted the object as a HIT.
Test-first RED: exit 1, R280_DXBC_CONTAINER_SIZE_FORGED_ACCEPTED.

## Minimal repair

scripts/precompile-dxil.ps1 now reads a bounded 32-byte header on cache
admission; it checks the declared container byte size against the actual
file size and a bounded, nonempty part offset table. The existing SHA-256,
magic and ownership checks remain. No GPU driver call or game file access.

The same test then rebuilt the invalid cache and matched pristine output:
R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1, exit 0.
Earlier R271/R272/R279 cache controls remained green.
tests/source-policy.ps1 now requires the R280 witness in the exact
Windows CI step, with a deletion mutant (R271 negatives 13 cases).
Local source-policy SelfTest exit 0; RepoRoot exit 0; git diff --check 0.

## Limits and verification

Structural admission is not a complete DXIL validator or trusted
cache provenance; a structurally plausible forged container still
requires a real validator before any arbitrary shader execution.
No assertion about game shader precompilation, GPU throughput or FPS.
Hosted CI on the final pushed commit: NOT TESTED at document creation.
No title boot or title soak was attempted in R280.

Primary format references:
https://github.com/microsoft/DirectXShaderCompiler/blob/main/include/dxc/DxilContainer/DxilContainer.h
https://llvm.org/docs/DirectX/DXContainer.html

## Repro and rollback

pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
git diff --check

On a clean branch based on the exact integrated commit, revert only
the R280 fix/CI/document commit and rerun those commands.
Preserve protected GAME, ref, R50, dev and teammate worktrees.
