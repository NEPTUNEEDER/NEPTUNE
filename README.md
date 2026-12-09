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

**Latest recorded experiment:** [R948 Windows native late allocation census and GPU-throughput negative evidence](docs/R948-WIN32-LATE-MEMCENSUS-NEGATIVE-EVIDENCE.md), 2026-12-09. The same owner-local R942 EXE and unchanged original title ran under a revised *observation-only* R948 runner: a real native game-world process reached **556.146s**, then an **8-GiB-free-host-RAM resource guard** closed it cooperatively (native exit 0). **575-second soak FAIL**, not crash. Signed R949 independent read-only audit verified 29/29 PNG SHA-256 hashes, 13/13 Win32 memory census hashes, 2/2 logs and 4/4 game/EXE/source pins. Write-combined-class committed pages grew from **1.75 GB at 20s to 7.73 GB at 535s** (20 to 145 allocations); mapping to GPU driver/card memory remains unproven on this RTX 4060. R954 paired 107 CPU/GPU reporting windows: **heavy ≥3000-draw P50 19.3 FPS**, graphics queue P50 **30.26ms**, CPU preparing P50 **10.6ms**, 68 reporting windows missing draws with zero PSOs being made, three PSO refusals and a MIP miss peak **209.77/frame**. R952 hash-verified 3 actual game-world captures including prison scenes and an outdoor truck crime-report scene; **input-caused character movement remains unverified**. The existing runtime already queries actual GPU memory budget in `cardmem.rs`; do not add a second governor or delete GPU resources before fence proof. R950 read-only storage audit found 26 inaccessible C: Temp subtrees; **no indiscriminate C/D/E cleanup**, no private title assets uploaded. Previous [R943 successful 578.608-second native soak](docs/R943-WIN32-NATIVE-GAMEPLAY-VISUAL-EVIDENCE.md) preserved. R948 launcher connector returned internal error after initiating process; signed verifier receipts cover observed outputs, **not a signed launcher completion**. Public branch remains docs-only draft; **PRODUCTION_RELEASE=BLOCKED**.

[R510 native memory guard, frame pacing and retained evidence](docs/R510-RESOURCE-GUARD-AND-STUTTER.md)

## ENGINEERING

1. **CPU** — direct x86-64 execution, Win64 ABI, loader, threads and exceptions
2. **GPU** — native D3D12 command mapping and correct resource lifetimes
3. **SHADERS** — translation, pipeline caching and bounded precompilation
4. **MEMORY** — raw ownership, residency, synchronization and streaming
5. **EVIDENCE** — exact hashes, native execution logs, negative controls and rollback

Correctness before performance. Evidence before claims. Remove a layer before adding one.

## NEPTUNE OPTIMIZATION DOCTRINE

```text
01 REDUCE WHAT MUST NOT EXIST
02 REUSE WHAT ALREADY EXISTS
03 RECYCLE WHAT IS NO LONGER USED

EXECUTE ONLY WHAT MUST BE EXECUTED
CORRECTNESS BEFORE PERFORMANCE
EVIDENCE BEFORE CLAIMS
```

Prefer existing cache keys, allocations and fence-bound retirement over new subsystems. Base runtime resource budgets on observed hardware state and pressure; do not drop required textures or draws solely to increase the FPS counter.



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
