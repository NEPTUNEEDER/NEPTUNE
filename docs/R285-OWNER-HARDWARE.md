# R285 owner Windows GPU execution and authorized title boundary

Date: 2026-12-03
Branch: investigation/r285-dxbc-overlap-20261203
Source preflight head: c7b4832e1432dfe391d97111b4076357ee20c83037d0325d08ebe5a2c96a31b4
Machine: owner Windows x86-64, NVIDIA adapter 10de:2882 (RTX 4060)
Class: EXPERIMENTAL owner-local native synthetic verification

## Executed owner-native commands

cargo build --locked --offline --bin neptune-pe -j 2
pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot . -ProbeHardware
neptune-pe.exe run-verified <owner GAME PE>

## Observed owner results

R285 native CLI: 599552 bytes, build exit 0.
Owner supplied title PE size: 120181760 bytes.
run-verified: exit 2, R247_UNSUPPORTED_TITLE_NO_EXECUTION.
Title PE SHA-256 before/after: identical; do not publish title digest.
Guest instructions executed: zero. This was rejection, not a title launch.

R240 original MSVC synthetic D3D12:
R240_OWNER_PHYSICAL_D3D12_PASS gpu_copy_bytes=16384 loops=4
Four 4096-byte GPU copies, completed fences, exact CPU readbacks.
Failure injection including GPU timeout/removal rejected; exit 0.

R259 original synthetic source-keyed HLSL precompile and native GPU:
R271_DXIL_PRECOMPILE_HIT_PASS
R271_R259_DXIL_CACHE_CONSUMED_PASS
R259_SCALAR_ORACLE_PASS words=256
R259_GPU_FENCE_COMPLETED_PASS value=1
R259_GPU_DISPATCH_ORACLE_PASS words=256 bytes=1024
R259_PHYSICAL_DXIL_COMPUTE_PASS; exit 0.

Raw logs in owner local TEMP directory:
  %TEMP%\NEPTUNE-R285-OWNER-20261203\r240-physical.log
  size: 9918 bytes
  SHA256: B83C885E5AF90F419B2A362F4F078F30247A97A1B57E85D4B91A330148726A70
  %TEMP%\NEPTUNE-R285-OWNER-20261203\r259-physical.log
  size: 1956 bytes
  SHA256: BE46B4BFB812B8EA6059442E9AA4218C2AA39986CD55A545BE937DC23B6943A4

No raw GPU logs, private title binaries or shader cache artifacts
are copied to Git. SHA256 binds the referenced private evidence,
not hardware performance across machines.

## Boundaries and risk

The owner GPU ran original synthetic shader/copy fixtures, not
an Xbox title shader translator or actual GAME renderer.
This does not establish title startup, FPS, shader parity,
framegen, long-session stability or gameplay.
Gameplay, actual-title FPS and long title soak remain NOT TESTED.
Production release BLOCKED. Completion date UNKNOWN.

R285 hosted exact PR head CI is NOT TESTED at this document
checkpoint; older main and R284 CI cannot be carried forward.

Rollback: revert only R285 commits on a dedicated branch, restore
main from its last observed passing revision, rerun exact-source CI.
R50, GAME, ref, dev and other worktrees remain unmodified.
