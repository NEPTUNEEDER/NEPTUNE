<p align="center">
  <img src="docs/assets/neptune-owner-banner.svg" width="643" alt="NEPTUNE — native x86-64 Windows compatibility and graphics runtime">
</p>

<p align="center">
  <a href=".github/workflows/ci.yml"><img src="https://github.com/NEPTUNEEDER/NEPTUNE/actions/workflows/ci.yml/badge.svg?branch=main" alt="Windows CI"></a>
  <img src="https://img.shields.io/badge/platform-Windows%20x86--64-24343f?style=flat-square" alt="Windows x86-64">
  <img src="https://img.shields.io/badge/language-Rust-24343f?style=flat-square" alt="Rust">
  <img src="https://img.shields.io/badge/status-research-587f83?style=flat-square" alt="Research status">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0--only-24343f?style=flat-square" alt="GPL-3.0-only"></a>
</p>

<p align="center">
  <a href="#what-is-neptune">About</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#build-and-test">Build</a> ·
  <a href="#evidence">Evidence</a> ·
  <a href="CONTRIBUTING.md">Contributing</a>
</p>

---

## What is NEPTUNE?

NEPTUNE is an independent, low-level compatibility and graphics runtime research project for **native Windows x86-64**. Its work covers PE loading, the Win64 ABI, memory ownership, D3D12, shaders and repeatable native test evidence.

**Not a commercial game port. Not a full-system emulator. Not a playable public release.**

The public repository is intentionally smaller than the private hardware research environment. Public claims refer to the code actually published here.

## Current state

| Area | Public `main` | Owner-local experiment |
| --- | --- | --- |
| PE32+ and Win64 | bounded `neptune-pe` reader and synthetic ABI tests | native title-execution experiments |
| D3D12 and shaders | synthetic validation fixtures | command mapping, shader and pipeline studies |
| Commercial title | **not supported** | native launch and 3D rendering observed |
| Player-controlled gameplay | not supported | **unverified** |
| Stable 30 FPS | not claimed | **not achieved** |
| Production release | **blocked** | **blocked** |

An owner-local R494 strict 540-second test survived **543.377 seconds** with a clean exit but achieved only **16.8 FPS** median in high-draw telemetry windows. Later R494, R501 and R502 native tests ended early with GPU removal or resource guards. The latest R501 and R502 tests both failed the requested 540-second soak. A screenshot is not proof of player control, and one completed run is not proof of stability.

## Architecture

The work is concentrated in five boundaries:

| Subsystem | Engineering target |
| --- | --- |
| **CPU** | direct x86-64 execution, Win64 ABI, loader, threads and exceptions |
| **GPU** | native D3D12 command mapping, synchronization and resource lifetime |
| **SHADERS** | translation, validated PSO reuse and bounded precompilation |
| **MEMORY** | ownership, residency, streaming and bounded retention |
| **EVIDENCE** | exact revision, binary hashes, negative controls, native captures and rollback |

These are areas of development, **not** a list of completed features.

## Build and test

Build and test the published Rust code with a matching toolchain:

```powershell
cargo test --locked
```

This command checks the public `neptune-pe` code. It does **not** test a commercial title or reproduce owner-local GPU workloads. No game binaries, keys, proprietary source, decrypted assets or private shader caches are distributed.

## Evidence

- [R494 - guarded native soak and frame pacing](docs/R494-NATIVE-SOAK-PERFORMANCE.md) — 543.377-second owner-local native process exit 0; 16.8 FPS high-draw-window median, 30 FPS stability FAIL.
- [R501 - eight-worker native postmortem](docs/R501-NATIVE-DEVICE-REMOVED.md) — 451.294-second GPU removal; 15.9 FPS heavy-draw median; 512 MiB driver heap hypothesis unverified.
- [R499 - GPU pipeline and DRED forensic audit](docs/R499-GPU-PIPELINE-FORENSICS.md) — DRED already implemented behind an opt-in; 166,569-line stderr census, root cause not established.
- [R504 - R501 and R502 native comparison](docs/R504-R501-R502-NATIVE-COMPARISON.md) — two native runs failed: GPU device removal at 451.294 s and memory-guard close at 449.362 s; stable 30 FPS not achieved.
- [R498 - late camera-input probe and GPU failure](docs/R498-LATE-INPUT-GPU-FAILURE.md) — camera motion consistent with right-stick test, no negative control; native device removal after 545.353 s.
- [R497 - streaming-budget A/B and native crash comparison](docs/R497-STREAM-BUDGET-AB.md) — 2500 MB: access violation after 179.535 s; 3000 MB: D3D12 device removed after 409.436 s. Both requested 540-second soaks **failed**.
- [R493 - native repeat-soak failure](docs/R493-NATIVE-SOAK-CRASH.md) — exception `0xC0000005`; runtime script exit alone is insufficient evidence.
- [R371 - F5 and preloader native investigation](docs/R371-NATIVE-F5-240S-PRELOADER-FORENSICS.md)
- [Engineering history](TASK-LEDGER.TXT)
- [Original investigation README](docs/archive/README-2026-12-06.md) — preserved in full

Performance measurements require comparable scenes, hardware and GPU timelines. A change in FPS from two different scenes is **not** a proven speedup.

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md). Keep patches narrow, preserve machine-state evidence and document the failed checks as well as the passes. Derived projects retain their own license and provenance.

<p align="center">
  <sub>NEPTUNE · THE MACHINE IS THE EVIDENCE</sub>
</p>
