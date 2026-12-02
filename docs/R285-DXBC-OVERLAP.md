# R285 — reject overlapping DXBC cache parts

Date: 2026-12-03
Base: ff926961d52491fbef302b95852de64a533ace0b858e262ba7a22c92edcff7be
Branch: investigation/r285-dxbc-overlap-20261203
Class: EXPERIMENTAL source-only HLSL to DXIL cache admission

## Finding

R284 bounded each DXBC part independently but did not reject two
offset-table entries that address the same bytes. A forged cache object
with a recomputed SHA-256 manifest returned HIT despite duplicate
part offsets. This is not a GPU validation failure; it is a parser
admission defect.

## Test-first sequence

RED before code fix:
  pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot .
  R285_DXBC_DUPLICATE_PART_ACCEPTED
  exit 1

Green code:
  scripts/precompile-dxil.ps1
  Two fixed-size UInt64 arrays store each part's [start,end) range.
  For every later part reject any intersecting earlier range.
  Part includes its eight-byte header and declared payload.
  Bounds still use UInt64 arithmetic, max 128 parts and 1 MiB file.

GREEN after code fix:
  R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2
  R271_DXIL_PRECOMPILE_TEST_PASS
  R271_OWNED_TEST_SCRATCH_CLEANED
  exit 0

Cases:
  1. Duplicate second part offset, forged matching SHA-256
  2. A valid bounded second header embedded in the first part payload,
     forged matching SHA-256
Both must trigger a rebuild producing the original DXC output hash.

CI source-policy RED before workflow update:
  R271_NATIVE_CI_GUARD_MISSING R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2
  exit 1

After CI witness update:
  source-policy -SelfTest exit 0
  source-policy -RepoRoot . exit 0
  R271_NATIVE_CI_NEGATIVES_PASS cases=14
  git diff --check exit 0

At authorship the exact R285 hosted PR CI and owner GPU replay are
NOT TESTED. Do not inherit R284 hosted CI as R285 evidence.

## Boundaries

The R271 path compiles one original synthetic HLSL compute fixture.
It does not translate Xbox shader ISA, prewarm title PSOs, execute
the title or establish rendering parity. SHA-256 is not an
authenticity guarantee when an adversary can replace manifest and
artifact together. Overlap detection validates structure only.
Content provenance, DXIL semantic validation and TOCTOU resistance
remain separate requirements.

Title boot BLOCKED; title gameplay, FPS and long soak NOT TESTED.
No completion calendar estimate can be supported.

## Reproduce

pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
git diff --check

## Provenance and rollback

Original repository code only. No GAME/ref/dev binary or shader copied.
The GAME, R50 baseline and other worktrees remain unchanged.
Rollback via targeted revert of R285 commits on a new branch followed
by exact-source CI, never by deleting a protected checkpoint.

Reference container layout:
https://github.com/microsoft/DirectXShaderCompiler/blob/main/include/dxc/DxilContainer/DxilContainer.h
