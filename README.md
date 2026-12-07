<p align="center">
  <img src="docs/assets/neptune-owner-banner.svg" alt="NEPTUNE — native x86-64 Windows compatibility and graphics runtime" width="643">
</p>

<p align="center">
  <img alt="Windows x86-64" src="https://img.shields.io/badge/target-Windows%20x86--64-24343f?style=flat-square">
  <img alt="Rust" src="https://img.shields.io/badge/language-Rust-24343f?style=flat-square">
  <img alt="Research status" src="https://img.shields.io/badge/status-investigation-587f83?style=flat-square">
  <a href="LICENSE"><img alt="GPL-3.0-only" src="https://img.shields.io/badge/license-GPL--3.0--only-24343f?style=flat-square"></a>
</p>

---

NEPTUNE is an independent, low-level compatibility and graphics runtime for native Windows x86-64. The work focuses on execution, ABI boundaries, memory, D3D12, shaders and reproducible hardware evidence.

**Not a game port. Not a full-system emulator. Not a playable release.**

## CURRENT STATE

The public `main` branch provides **`neptune-pe`**, a bounded PE32+ reader and synthetic Win64 ABI and D3D12 fixtures. It does **not** run commercial titles. The owner-local experimental title runtime is separate; its results are research evidence, not features shipped by this repository.

| Area | Public `main` | Owner-local research |
| --- | --- | --- |
| PE32+ and Win64 | bounded reader, synthetic fixtures | native execution experiments |
| D3D12 and shaders | synthetic fixtures | GPU translation and pipeline studies |
| Game execution | not supported | native title launch observed |
| Stable 30 FPS | unverified | not achieved |
| Player-controlled gameplay | unverified | unverified |
| Production readiness | blocked | blocked |

**Latest recorded experiment:** [R513 strict 936p native soak and R514 postmortem](docs/R513-NATIVE-936P-SOAK-AND-DEVICE-REMOVAL.md), 2026-12-07. The owner-local R506 runtime rendered real 3D scenes at verified **1664x936** and reached **577.721 s** of native execution, but exited with **0x887A0005 DXGI device removed** just after the 575 s cooperative close request; strict soak **FAIL**. In 93 high-draw timing windows FPS P50 was **24.9**, worst Present gap **9771.9 ms**, and 10 windows had >1000 ms gaps. R514 hash-pinned postmortem and negative controls **PASS** (not a game PASS). Stable 30 FPS **FAIL**, player-controlled gameplay **UNVERIFIED**, production release **BLOCKED**.

[R510 native memory guard, frame pacing and retained evidence](docs/R510-RESOURCE-GUARD-AND-STUTTER.md)

## ENGINEERING

1. **CPU** — direct x86-64 execution, Win64 ABI, loader, threads and exceptions
2. **GPU** — native D3D12 command mapping and correct resource lifetimes
3. **SHADERS** — translation, pipeline caching and bounded precompilation
4. **MEMORY** — raw ownership, residency, synchronization and streaming
5. **EVIDENCE** — exact hashes, native execution logs, negative controls and rollback

Correctness before performance. Evidence before claims. Remove a layer before adding one.

## BUILD

Public source only. Requires a Rust toolchain on the target machine.

```powershell
cargo test --locked
```

This checks the public `neptune-pe` source. It is **not** a compatibility test for a commercial title. There is no public game binary, shader cache, decrypted asset, key or proprietary data in this repository.

## DOCUMENTATION

- [Contribution rules](CONTRIBUTING.md)
- [R371 F5 and preloader native investigation](docs/R371-NATIVE-F5-240S-PRELOADER-FORENSICS.md)
- [R493 crash and failed long soak](docs/R493-NATIVE-SOAK-CRASH.md)
- [R494 guarded native soak and performance audit](docs/R494-NATIVE-SOAK-PERFORMANCE.md)
- [R501 eight-worker crash and frame pacing evidence](docs/R501-NATIVE-DEVICE-REMOVED.md)
- [R502 DRED native GPU failure and R505 cache evidence](docs/R502-NATIVE-GPU-REMOVAL-AND-CACHE.md)
- [Original investigation README — archived verbatim](docs/archive/README-2026-12-06.md)
- [Engineering history](TASK-LEDGER.TXT)

Derived experiments retain their own license and provenance. Public code, private hardware tests and gameplay claims must never be conflated.

<p align="center">
  <sub>NEPTUNE · THE MACHINE IS THE EVIDENCE</sub>
</p>
