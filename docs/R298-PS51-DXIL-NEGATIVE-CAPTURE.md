# R298 - DXIL negative capture on Windows PowerShell 5.1

Date: 2026-12-03
Class: INTEGRATION / test harness correctness
Source baseline: 311c1b28daced80bdd93966f0343525fd3093e1c3085b4c332d3ee6dc0462bb1
Files: tests/r271-precompile-cache.ps1, .github/workflows/ci.yml

## Observed RED on owner Win64

Command, through locally authorized, hash-pinned DEADBYTE MCP PowerShell script profile:

    powershell.exe -NoProfile -File tests/r271-precompile-cache.ps1 -RepoRoot <exact-main-checkout>

The original R271 test emitted:
- R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2
- R271_DXIL_PRECOMPILE_NO_REWRITE_PASS
- R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1
- R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1
- R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2
- R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2
- R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3
- R271_OWNED_TEST_SCRATCH_CLEANED

Then the parent process exited 1 while collecting the first deliberately
failing child, at tests/r271-precompile-cache.ps1 line 167. Raw child
diagnostic identified scripts/precompile-dxil.ps1 line 135, which throws
R271_DXC_COMPILE_FAILED for invalid HLSL. Receipt:
b5a5d4102de69a3c2ff846ea.

## Root cause and smallest fix

On Windows PowerShell 5.1, native stderr redirected through 2>&1
becomes ErrorRecord objects. The test sets ErrorActionPreference=Stop.
When the negative-case child correctly rejects invalid input, the
parent can terminate before inspecting LASTEXITCODE and compiler
failure marker. The hosted pwsh 7 path had passed; this is host-version
coverage divergence, not a shader or cache algorithm defect.

A scoped Invoke-ExpectedFailure helper temporarily uses
ErrorActionPreference=Continue only around expected-failure subprocesses.
It captures output and exit status, then restores the original action
preference in finally. Positive compile runs retain strict Stop behavior.

A dedicated Windows CI step runs the entire R271 differential using
powershell.exe 5.1 in addition to the existing pwsh 7 step, and requires
four negative-case and two source-directive outcomes plus scratch cleanup.
Failing children must still return nonzero. The test never admits an
invalid shader or writes outside the owner temp directory.

## Verification state

Owner Windows pre-fix RED: OBSERVED, exit 1.
CI test-first commit: 577932a2524498a3f4f77d7e080729ae38a61f7c14e0d0fe051371c96b0bd305.
Helper fix commit: c36af62b869fec35058f7dff0c6f34059f398f9b99f5e382c39c394d8d04692d.
Exact final-head hosted CI: NOT TESTED at document authoring time.
Post-fix owner Windows PS5.1 replay: NOT TESTED at document authoring time.
Do not promote either to PASS without a fresh matching receipt.

## Scope and limits

These are original, synthetic HLSL/DXIL inputs. No title shader
precompilation, Xbox shader translation, gameplay, title FPS or game boot
is established. This patch changes test capture only, not shader bytes,
cache keys, graphics API routing, guest imports or title entry.
The GAME input remains at 582 unresolved imports and guest execution=0.

Rollback: revert only the R298 squash on a new branch. Preserve R50,
GAME, ref, dev, historical checkouts and all protected artifacts.
Calendar ETA: UNKNOWN.
