# R288 — 120-second owner physical-GPU synthetic soak

Date: 2026-12-03 Asia/Bangkok
Class: INVESTIGATION / synthetic physical hardware
Base: 2fd8cc133dabb7799768907040b889761479d7f13c8d9540ffdda3b4cf60b5a5 (main)
Host: owner Windows x86-64, NVIDIA RTX 4060
Title execution: BLOCKED
Gameplay, game FPS, game frame timing, title soak: NOT TESTED

## Observed result

Status: PASS, **only** for repeated synthetic DXIL compute execution.
A detached, clean checkout of the exact main commit ran the existing
tests/r259-dxil-compute.ps1 with -ProbeHardware repeatedly under
a 120-second wall-clock condition. No source, game or reference code
was edited. The Windows machine executed 38 successive probe processes.

- Total measured wall duration: 120.729 seconds
- Samples: 38
- Exit code: 0 for every sample
- GPU physical-DXIL oracle: 38 / 38 PASS
- GPU fence completion: 38 / 38 PASS
- 256-word / 1024-byte GPU readback scalar oracle: 38 / 38 PASS
- Process-loop failure count: 0
- RAM guard: 2048 MiB minimum available, never tripped
- Available OS physical RAM across sample observations:
  minimum 21134 MiB; first 21674 MiB; final 21544 MiB
- NVIDIA-SMI read-only queries at beginning and end: both exit 0
- Game input SHA-256 unchanged before/after:
  E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993
- Git checkout clean after execution
- D: free observed before 6.468 GiB, after 6.209 GiB.
  This is host free-space telemetry, **not** measured test allocation;
  other simultaneous host activity is not isolated.

Full original owner-only raw file:
%TEMP%\NEPTUNE-R288-MAIN-GPU-SOAK-20261203\samples.csv

SHA-256 of that CSV:
D1C022B070AE33A71B9777BED97EA89842D4E3BBC4685D7D97570E459CD99E27

Per-probe process elapsed times, computed from the 38 observed
sample messages (milliseconds; linear-interpolated quantiles):
min 2706; p50 3080.5; mean 3119.4; p95 3903.25;
p99 4211.96; max 4246.
These **include startup / CLI / compiler / probe overhead**.
They are not GPU command latency, frame time, 1% low or FPS.
No performance win or memory-leak freedom is claimed.

## Reproduction boundary

Checkout:
git -C D:\Projects\NEPTUNE\github-workspace-sha256 fetch --no-tags origin +refs/heads/main:refs/remotes/origin/main
git -C D:\Projects\NEPTUNE\github-workspace-sha256 worktree add --detach D:\Projects\NEPTUNE\integration\R288-MAIN-SYNTHETIC-SOAK-20261203 2fd8cc133dabb7799768907040b889761479d7f13c8d9540ffdda3b4cf60b5a5

On that checkout the repeated native physical probe was:
pwsh -NoProfile -NonInteractive -File .\tests\r259-dxil-compute.ps1 -RepoRoot D:\Projects\NEPTUNE\integration\R288-MAIN-SYNTHETIC-SOAK-20261203 -ProbeHardware

The owner wrapper recorded one CSV row per invocation with:
iteration, elapsed_ms, exit, physical_pass, readback_pass,
fence_pass and free_ram_mib.
Each iteration required exit 0 and exactly one occurrence of
R259_PHYSICAL_DXIL_COMPUTE_PASS,
R259_GPU_DISPATCH_ORACLE_PASS words=256 bytes=1024,
R259_GPU_FENCE_COMPLETED_PASS value=1.
The wrapper stopped only after elapsed >=120 seconds,
with max iterations 80, fail-fast for errors and
available RAM <2048 MiB. It hashed the original input
before and after and did not invoke title guest execution.

## What this does not establish

- A title process, Xbox HLE coverage, TLS, guest IAT binding, or boot.
- Console GPU command stream compatibility or shader ISA translation.
- Native D3D12 renderer FPS, frame pacing or residency correctness.
- A production long soak or absence of resource leak.
- The original game was not executed; read-only hashing is not gameplay.

At this main base the redacted GAME import audit had 587 imports,
583 unresolved and zero verified guest bindings. The native
run-verified command rejected arbitrary title entry with exit 2.
No gameplay, FPS or game-soak claim is permitted.

## Required next boundary

Implement one explicitly reviewed *synthetic* guest IAT binding
with exact Win64 ABI, ownership, negative tests and native evidence
before admitting any additional title instructions. This work is
separate from the existing source-bound binary CI.

## Source, publication and rollback

No outside Victory source, game bytes, private shader caches,
SDK binaries, proprietary BCPack tables or decompiled content
were imported. Keep the owner CSV in its existing private temp
location; this document records its reproducible digest only.
This document is evidence, not a release artifact.

Rollback: revert the R288 documentation squash commit in a
dedicated branch. Do not modify protected R50/GAME/ref trees,
force-push main, or delete the owner raw CSV without approval.

Completion ETA: UNKNOWN until supported guest entry and
frame evidence exist.
