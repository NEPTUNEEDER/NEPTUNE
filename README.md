<p align="center">
  <img src="docs/assets/neptune-mark.svg" alt="NEPTUNE — native Windows compatibility runtime" width="700">
</p>

<p align="center">
  <strong>native execution. native graphics. no full-system emulation.</strong>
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

**Latest recorded experiment:** [R494 guarded native soak](docs/R494-NATIVE-SOAK-PERFORMANCE.md) on 2026-12-07. The experimental R488 candidate completed **543.377 seconds** and exited cleanly, but measured high-draw-window FPS P50 was **16.8 FPS**, and stable 30 FPS **failed**. Captured imagery still included credits, so player-controlled gameplay remains unverified. [R493](docs/R493-NATIVE-SOAK-CRASH.md) crashed after 179.535 seconds; [R496](docs/R494-NATIVE-SOAK-PERFORMANCE.md#remaining-blockers) later reported GPU device removal. One surviving run does not prove long-term stability.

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
- [Original investigation README — archived verbatim](docs/archive/README-2026-12-06.md)
- [Engineering history](TASK-LEDGER.TXT)

Derived experiments retain their own license and provenance. Public code, private hardware tests and gameplay claims must never be conflated.

<p align="center">
  <sub>NEPTUNE · THE MACHINE IS THE EVIDENCE</sub>
</p>
