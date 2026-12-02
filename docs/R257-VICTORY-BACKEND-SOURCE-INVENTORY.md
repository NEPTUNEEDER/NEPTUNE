# R257 — VIctory backend source inventory (read-only decision evidence)

Date: 2026-12-02
Class: INVESTIGATION
Scope: locally pinned public references under D:\Projects\NEPTUNE\ref
Current target: Windows x86-64 / Nvidia RTX 4060 / Rust 1.100.0 MSVC
No backend was imported, built, executed, benchmarked or selected for production.
No game assets, derived shader binaries or licensed SDK payloads are copied.

## Actual source identities

| Local clone | Remote | HEAD | Tracked files | Git status |
| --- | --- | --- | ---: | --- |
| VIctory | https://github.com/DexNom/VIctory | 64bd58f5fb794216894bc0e33e03a3a64d19c347 | 210 | 9 dirty entries; NOT a clean reference |
| VIctory-NVIDIA | https://github.com/trustno1-coder/VIctory-NVIDIA | e1f2eb60492d94dd0230606b453ba82b34e1b98d | 321 | clean |
| foxhound | https://github.com/readmet3xt-lab/foxhound | 297f58aee64f5141e6601909702ffeaf264565fc | 293 | clean |
| ReVIctory | https://github.com/ReTerryDavis/ReVIctory | 925ac0a32f6a05c31373a2843bc555f57afba4f7 | 352 | clean |

These are measured LOCAL pinned commits, not verified latest upstream heads.
Comparing repository file counts is NOT a runtime-speed benchmark or a measure
of source correctness. All four root LICENSE files begin with GNU GPL v3;
actual file origin, notices, exceptions and compatibility still require audit.

## Source code boundaries and dependency chain

Each reference defines separate Cargo crates:
victory-core, victory-formats, victory-game, victory-gpu, victory-hle,
victory-loader, victory-pe, victory-pipeline and victory-shader.
The victory-gpu Cargo manifest depends on victory-formats, victory-pipeline,
victory-shader, blake3, zlib-rs, tracing, anyhow, and Windows-specific APIs.
ReVIctory additionally lists victory-core and egui. A raw copy of
victory-gpu without those precise contracts is NOT a usable GPU backend.

Inspected source path lengths from local pinned worktree:

| Source | VIctory | VIctory-NVIDIA | foxhound | ReVIctory |
| --- | ---: | ---: | ---: | ---: |
| victory-gpu/src/memory.rs | 822 | 1527 | 1244 | 1697 |
| victory-gpu/src/fence.rs | 180 | 378 | 261 | 230 |
| victory-gpu/src/queue.rs | 1057 | 1442 | 1339 | 1455 |
| victory-gpu/src/shader_cache.rs | 432 | 623 | 437 | 588 |

The RTX-focused VIctory-NVIDIA reference is a reasonable *investigation
candidate* for Win64 D3D12 memory/fence and descriptor semantics, not a
verified best performer. foxhound and ReVIctory are differential witnesses
for alternate implementations. Select only after same-workload native
tests and a measured correctness-first comparison, never by lines of code.

NEPTUNE current Cargo.toml has zero external [dependencies] and identifies
GPL-3.0-only. Current src/gpu_trace.rs, dxgi_admission.rs, work_budget.rs
and the R240 owner-physical MSVC D3D12 fixture prove bounded synthetic
admission, copy, fence and CPU/GPU readback. They DO NOT implement guest
D3D12.X command stream translation, guest GPU virtual address mapping,
shader lifting, DXIL emission or a guest frame present path.

## Publication hazard: BCPack tables

The pinned VIctory-NVIDIA, foxhound and ReVIctory trees TRACK the file
crates/victory-formats/src/bcpack-tables.bin. Their docs/asset-policy.md
explicitly carves out an exception for the roughly 78-KB format tables
and does not claim that their ordinary GPL source notice licenses all
of those table bytes. The VIctory clone instead describes a separately
supplied table dependency and is dirty.

Do not copy the tracked BCPack blob, game-specific shader cache, title
executable data, binary patches, vendor SDK redistributables or other
proprietary data into NEPTUNE. Their presence in a public fork does not
establish redistribution rights. Preserve original attribution and all
license notices when reusing any demonstrably permissible source code;
changing Cargo metadata is not relicensing. Prior NEPTUNE history already
contains a tracked restricted asset path and release/provenance remains
BLOCKED until separately cleared.

## Evidence versus inference

OBSERVED: specified source trees and local Git SHA; source manifest
dependencies and LICENSE text; asset policy exception; owner RTX 4060
R240/R254 physical D3D12 4x4096-byte copy/fence/readback PASS; full
R255/R256 offline Rust/Clippy/fmt and CI source policy PASS locally.

NOT TESTED: building any imported VIctory GPU crate in NEPTUNE,
function-by-function ABI parity, queue throughput, frame-time and memory
headroom comparisons, title GPU command semantics, rendering, frame
presentation, FPS and gameplay soak.

BLOCKED: wholesale source/vendor import or declaring a best/faster
backend without per-file provenance, exact interface requirements and
same-workload first-difference evidence.

## One next safe action

On a separate R257 branch inspect the smallest typed queue/fence seam
between NEPTUNE's existing R256 gpu_trace + BudgetQueue and the pinned
victory-gpu queue/fence implementations, then create independent
original synthetic tests for ownership/lifetime, completion ordering and
invalid overflow *before* any source import. Keep local external refs
read-only and preserve main, R50 and GAME.
