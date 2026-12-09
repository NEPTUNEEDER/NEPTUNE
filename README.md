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

**Latest recorded experiment:** [R961 Windows native wave32 / frame-pacing diagnostic long soak](docs/R961-WAVE32-FRAME-TRACE-NATIVE-SOAK.md), 2026-12-09. Owner-local original title executable and isolated **R960 NEPTUNE.exe** (SHA-256 `335750962143e731336434f0c92921433a1766268caf8726c169d9d7d5396764`) executed natively for **578.541s**, cooperative `TIME_BOUND` exit code **0**: **575-second diagnostic soak PASS**. The launcher connector returned an internal error after spawn; live Windows process and 32 checkpoint PNGs plus final state were independently observed, not a signed launcher completion. Signed R962 read-only audit checked **32/32 original PNGs, 14/14 Win32 censuses, 2/2 logs, 7/7 game/EXE/source pins**, and 112 frame-time summaries (receipt `bffa266bddf8432049b8bbe0` verified). Last **rolling 60s** from actual inter-present samples: **20.15 FPS, 1% low 4.30, 0.1% low 1.88, 454 stutters >=50ms**; cumulative **1,298 stutters** over 15,312 intervals. Heavy >=3,000 draws median **20.3 FPS** over 23 host reporting windows; **PSO refusals for the same three compute shader IDs persist** despite reference-sourced `Rule::LanePairs`; MIP missing/frame P95 **117.67**; visual prison/cinematic world scenes observed but **scene parity and input-to-character-motion are UNVERIFIED**. The known-good R942/R879 binaries and original title were preserved. Previous [R948 memory-guard native negative evidence](docs/R948-WIN32-LATE-MEMCENSUS-NEGATIVE-EVIDENCE.md) remains intact; wall-time scenes differ, so no matched-scene FPS optimization claim. Public change is documentation only; **STABLE_30_FPS=FAIL, RENDER_PARITY=UNVERIFIED, PRODUCTION_RELEASE=BLOCKED**.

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
