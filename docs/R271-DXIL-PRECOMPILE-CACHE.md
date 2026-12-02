# R271 - Content-addressed DXIL precompile on the original R259 GPU fixture

Date: 2026-12-02
Class: EXPERIMENTAL shader compilation boundary
Baseline main: 880381da32c9326d49a20967806c782538735a1f92ea2698265e085116c23a52
Source commit: 7ffda4e82e3a896d3b667501ab1105b94c92ebe446961877fa846198525e6ba9
CI/negative commit: c8316262e5b6540a2c69fe947925ac24e2b6427e4596f3576b9e69d83d0e15c0
Original upstream R259 synthetic DXIL path is preserved. No new dependency.
Status: synthetic DXIL precompile, reuse and physical compute PASS; game boot BLOCKED.
Gameplay, title FPS, title long soak and release NOT TESTED/BLOCKED as applicable.

## First difference

R259 tests/r259-dxil-compute.ps1 previously invoked Windows SDK dxc.exe
on the original tests/r259-dxil-compute.hlsl at every run. The resulting
DXIL was consumed by the original R259 D3D12 compute PSO/dispatch harness.
No cross-run precompile identity or cache-integrity gate existed.

The R271 minimal integration now invokes scripts/precompile-dxil.ps1,
then copies the verified DXIL into R259's existing owned scratch directory.
No changes to GPU dispatch code, shader instructions, buffer sizes,
barriers, fence wait, readback oracle or GPU resource ownership.

## Cache ownership and identity

- Only source text supplied through -ShaderPath and an installed Windows
  Kits x64 dxc.exe are inputs. Profile cs_6_0, entry main.
- Cache key is SHA-256 of R271 schema, profile/entry, source SHA-256 and
  actual dxc.exe file SHA-256. This prevents reuse after source/compiler
  changes, but is not an authenticated or signed build provenance.
- Cache is under owner TEMP, never under GAME/ref or the Git repository.
  CacheRoot outside TEMP and reparse-point cache/source paths are rejected.
- Input and DXIL output are each bounded to 1 MiB. Reused artifact must
  have a valid length, DXBC container signature and matching full SHA-256
  against its own digest file. A missing or tampered artifact is rebuilt.
- Each compile writes uniquely named temporary objects then installs the
  DXIL and digest by replace/rename. An interrupted or concurrent write
  may trigger rebuild or fail closed; cross-process single-writer locking
  is NOT implemented. No persistent PSO library is claimed.
- Raw DXIL is untrusted executable GPU input if the local TEMP owner is
  compromised. This test cache is NOT a security boundary.

## Test-first and observed owner Windows results

The test harness was written before the precompiler. Initial run
exited 1 because the required precompile entry script was missing;
after implementation exact synthetic test exited 0. The RED result
demonstrated a missing seam, not a DXIL semantic failure.

```powershell
Set-Location D:\Projects\NEPTUNE\integration\NEPTUNE-R271-DXIL-PREWARM-20261202
pwsh -NoProfile -NonInteractive -File .\tests\r271-precompile-cache.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File .\tests\r259-dxil-compute.ps1 -RepoRoot . -ProbeHardware
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
$env:CARGO_TARGET_DIR = Join-Path $env:TEMP 'NEPTUNE-R267-CARGO-TARGET-20261202'
cargo test --locked --offline -- --test-threads=1
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
cargo fmt --all -- --check
```

Owner Windows R271 original synthetic fixture:
- HIT/MISS: 2 cases PASS, including an owner-controlled last-write
  timestamp proving the second invocation did not rewrite cached DXIL
- Cache corruption, manifest corruption, source mutation: 3 cases PASS
- Invalid HLSL, oversized HLSL, missing source, cache outside TEMP:
  4 negative cases rejected
- Two separate original physical RTX 4060 DXIL compute runs: first
  reported R271_DXIL_PRECOMPILE_MISS_PASS and the second HIT_PASS.
  Both consumed the cached DXIL, created a compute PSO, completed fence
  value 1 and compared 256/256 GPU readback words with scalar oracle.
- Original DXIL both runs SHA-256:
  7A1F135C20FBFC157AD4B992825D10454F9D1AB0D1F0ECBC92B817454EABEDB5
- Full Rust regression: 219 passed, 0 failed, 5 ignored across 30
  test harnesses; strict Clippy, fmt and offline build exit 0.
- Required Windows CI source-policy selftest rejects ten distinct
  removed/disabled/mutated commands, throw and evidence markers.
  Source-policy RepoRoot final exit 0. Before adding the CI step it
  failed with R211_NATIVE_CI_INCOMPLETE (expected RED).
- A transient owner policy invocation emitted System.OutOfMemoryException
  launching git.exe. Follow-up machine check saw ample physical RAM and
  a fresh direct invocation passed. Underlying cause remains UNKNOWN.
- Two earlier ad-hoc cargo verification harness attempts aborted on
  PowerShell stderr treatment and reserved automatic $Args respectively;
  corrected owner process-bound Start-Process verification passed. The
  earlier failures are not represented as compiler defects.

## Raw receipt hashes (owner-only TEMP)

Directory: %TEMP%\NEPTUNE-R271-EVIDENCE-20261202
- r271-cache-final.txt
  B4EBEEC9429E271F91D590893863D6A0358CB0721DCB8E9C9636CB40449C7516
- r259-prewarm-physical-1.txt
  0634DDE9F0DBD94A1FA615CFF921ADF187938DE8C34A2C025FA6F50271792E5C
- r259-prewarm-physical-2.txt
  4CE769F19C8B2F3C5708C2F170364DA83161049E2F26938A9C2A105F7A7F50A1
- cargo-test.txt
  D32286A4C9E0DA44FB0C048143BA3141275E93F8DD1A67D020BED2CE2D3289D1
- game-probe-final.txt (redacted host-only facts)
  4CF6CAD5AFBFCE7A10CE595DC8D671092BD6363B57CAE51C06B344F757A2CA4F
- game-run-verified-final.stderr.txt
  03A682477D0FAEA7060C78BE4F03991FCD026BF39DFB3FC8A2276402D8AC062B

## Actual GAME admission

The current neptune-pe.exe was run with probe-first-gap-apiset
and run-verified against the sole owner-local GAME executable using
read-only commands. Probe exit 0: host KERNEL32 export present;
guest ABI verified 0, guest bound 0, guest executed 0. Run-verified
exit 2, R247_UNSUPPORTED_TITLE_NO_EXECUTION. The title SHA-256
before/after matched. No guest title entry, gameplay or long soak.

## Provenance, NVIDIA and performance boundary

The separately supplied get-nvidia-sdks.ps1 has SHA-256
8AB421074BE007585D54CA79306FCFC8249BD6AAC4DC3703CFDB8DE3E978B44F
identical to the owner local ref copy. It fetches third-party NVIDIA
DLSS/Streamline binaries without pinned downloaded payload hashes.
R271 did NOT execute it, download/import proprietary SDK files or add
NVIDIA DLLs to Git. The current repository LICENSE is GPL-3.0-only;
the blocked legacy full-source/history migration retains its own
separate provenance gate. Do not infer permission for game or SDK data.

This is offline HLSL -> DXIL reuse for ONE synthetic compute shader.
D3D12 CreateComputePipelineState still happens each R259 run; no
persistent PSO driver cache, game ISA lifting, shader preloading for
title assets, frame generation, performance improvement or reduction
of frame-time spikes has been measured. No representative title frame
stream exists, so FPS savings and title soak remain NOT TESTED.

Microsoft D3D12 cache can become invalid after driver or adapter
changes; future persistent PSO caching must key adapter and driver and
handle mismatches explicitly. See:
https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nf-d3d12-id3d12device1-createpipelinelibrary
https://learn.microsoft.com/en-us/windows/win32/api/d3d12/ns-d3d12-d3d12_cached_pipeline_state

## Rollback and next action

Revert only R271's targeted main integration after identifying its
squash commit, rerun native CI, and leave R50, GAME, dev, ref and all
other team worktrees untouched. Deleting the owned TEMP R271 cache is
optional; removing it causes an ordinary cache MISS, not loss of source.

Next: a separate owner-controlled synthetic D3D12 pipeline-library
cache experiment with explicit adapter/driver invalidation, positive
GPU readback and negative mismatch cases. Do not connect it to GAME
until a guest shader/graphics service contract is verified.
Completion calendar ETA UNKNOWN.
