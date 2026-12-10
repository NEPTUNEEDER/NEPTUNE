# R948 Windows native late-allocation census and gameplay negative evidence

Date: 2026-12-09. Target: physical Windows x64 owner-local machine, original title supplied by owner. This repository's public `main` is not the private game runtime. This document publishes *only a text summary*: no original game binary, shader, capture PNG, JPEG, raw log or private runtime source.

## Baseline and execution

- Known-good R879 executable remains intact. R948 reused existing R942 `NEPTUNE.exe` **without rebuilding or mutating executable code**. R942 SHA-256: `51e03cd88c11bccc72dab79c5b8a70986fbdfd883c6b2d79f105d31dffc7c7f0`. Original input title executable SHA-256: `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`. R948 hash-pinned PowerShell runner SHA-256: `0c8d0e4ea2130eb335e7927eada666458288bd3760cbbd4278870d4395221ffe`.
- The launcher connector returned **internal error** after starting the native game. The Windows process list **independently confirmed** `NEPTUNE.exe` PID **2236**, created **2026-12-09T16:16:09.201Z**. We did not retry while that process ran.
- Actual native process stopped at **556.146 s** with `CLOSE_REASON=RESOURCE_GUARD`, `SC_CLOSE_ACCEPTED=1`, `NATIVE_EXIT_CODE=0`. The native **575-second soak FAILED** because exit was before the requested duration. An exit code 0 is not a performance/stability PASS.
- The last watchdog sample at wall **552.289 s** recorded private **19,528,720,384 bytes** and free host RAM **8,319,736 KiB**. The free-RAM guard threshold was **8,388,608 KiB** (8 GiB). That threshold, not the 20-GiB private-memory bound, triggered controlled shutdown.
- Owner-local original `state.private.txt` SHA-256: `93d1884f435267c0c751c4ea0adf5b76d71e568a7966fcc2512c8e6a4de72810`; local `NEPTUNE-NEGATIVE-GAMEPLAY-RECEIPT-R948.TXT` SHA-256: `a689113d306efa174cc7b8e9181313e7a82ccd3fcc09d3e98426272a2059ad96`.

## R949 independent read-only verification

R949 script SHA-256: `ec93c48636f81d040b2c7b2cd6774ad3be4dd61cb5f510ca2cdfdc629715ec47`, exit 0. It verified exactly **29/29 original PNG SHA-256 hashes**, **13/13 memory census text SHA-256 hashes**, **2/2 native stdout/stderr hashes**, **4/4 game/EXE/source pins**, individual `WC_CENSUS_MARK` counts against independent census contents, process identity, resource-guard reason, and final state hash.

Signed R949 `coding_command_run` receipt ID `b2b50b58593ecf81061b9662`, receipt SHA-256 `8d9fc2cd7ea7158ec1148774d03c686584629599da748db58c2097103b23051b`; Ed25519 signature independently verified valid. The **audit passed**; the **native soak failed**. No signed successful *launcher* receipt exists because of the internal connector error.

## Win32 allocation timeline

Existing native C `MEMCENSUS.exe` uses `VirtualQueryEx` and reports an address-classified write-combined allocation count at each sample. R948 reused it; **no new runtime telemetry subsystem was added**.

| Wall checkpoint | Write-combined committed bytes | Allocations |
|---:|---:|---:|
| 20s | 1,751,621,632 | 20 |
| 45s | 1,751,621,632 | 20 |
| 70s | 1,905,827,840 | 24 |
| 95s | 4,761,968,640 | 75 |
| 120s | 6,532,182,016 | 119 |
| 145s | 7,241,138,176 | 127 |
| 200s | 7,312,523,264 | 132 |
| 240s | 7,345,864,704 | 134 |
| 300s | 7,340,974,080 | 135 |
| 360s | 7,555,862,528 | 138 |
| 420s | 7,576,870,912 | 140 |
| 480s | 7,596,720,128 | 143 |
| 535s | **7,731,183,616** | **145** |

The major increase occurred before 145s and growth slowed afterwards but did not stop. Between 20 and 240s, host-mapped committed bytes increased about **2.147 GB** and low-address guest private bytes about **1.379 GB**. Win32 `PAGE_WRITECOMBINE` classification does **not** prove a memory leak or identify a specific resource owner.

Source reference `D:\Projects\NEPTUNE\ref\Darner\crates\darner-gpu\src\procmem.rs` documents observed NVIDIA setups where write-combined private pages include GPU memory mapped into a process by the driver. That observation is from different hardware and is a **hypothesis**, not proof on this test RTX 4060. The earlier R943 census stayed near 1.75 GB write-combined through 145s despite later process memory growth, so ownership and scene dependence remain unresolved. **Do not force-free pages before a verified GPU fence/lifetime contract**.

## Performance and visual/gameplay proof

R949 extracted 107 native FPS reporting windows: **22.3 FPS median overall**, **19.95 FPS** over 80 windows with >=1,000 draws/frame, and **19.3 FPS** over 63 windows with >=3,000 draws/frame. **68** reporting windows had missing draws despite zero concurrent pipeline compilation; MIP missing peak was **209.77/frame**; **3** host compute PSOs were refused with `0x80070057`.

R954 paired 107 adjacent host and GPU queue reports from the hash-pinned native stderr log, and passed read-only audit. Signed receipt ID `0bebc6b884dc726d13cc9bd2`, SHA-256 `3ac7027a7003c8a7c8de7d8b5d49dad0d39369df8b7fda38e7c7c1374524cb25`, signature valid. In 63 high-draw windows:
- host preparing time P50 **10.6 ms**
- graphics queue P50 **30.26 ms**, P95 **35.9 ms**
- compute queue P50 **3.76 ms**
- **54/63** windows had FPS below 25; **44/63** had both FPS below 25 and graphics queue >=28 ms.

These measurements are **reporting-window means**, not individual frame GPU timestamps, and queues may overlap. No matched-scene FPS improvement can be inferred by comparing R943 and R948.

The R952 read-only visual pass hash-verified raw captures, generated three owner-local 960×540 JPEG *inspection derivatives* without changing original PNG bytes. Signed receipt `3a88d2edd8403dd0221a0486`, SHA-256 `734811bc78f8fb22ad476a1e1351d1094df0e4de36e5e004aa6f52cb8685d651`, valid signature. Visually inspected scenes:

| Wall checkpoint | Original PNG SHA-256 | Visual witness |
|---|---|---|
| 270s | `81bdd06968bdd3f22bdb80e4e86c68bb2a108e0ed0a6026f6882e2b683e59cf3` | Third-person character and NPCs in prison hall |
| 400s | `dd1fe0936819f4664a05f1c0357e81ea4692bc0509e9f72bd2d842faeb11d271` | Indoor character knockdown scene |
| 535s | `f80eb487e99fa0299de618bcede41f556ef04bf960fd7ddb4d9415580477959f` | Street, box truck, minimap, `Crime reported` HUD |

This establishes visible scene progression beyond boot into in-world activity. It does **not** establish a precise input-to-actor-position causal witness. Rendering parity with the title also remains unverified.

## Existing governor and 3Rs decision

Current native `crates/larp-gpu/src/cardmem.rs` (SHA-256 `f6e8f83eae46b57d357b56cb35182d525c81bb76ecd0304cf6950d925640f99e`) **already reads OS/DXGI video memory budget and current usage**, makes a target with safety margin and classifies `Cache`, `Placeable`, `TitleDemand`, `Required`. It already attempts to trim kept texture cache and place eligible copies off-card. Adding a second governor or demanding a fixed same-policy behavior for 4/6/8 GB cards without verifying this existing owner would duplicate logic.

The previous R941 write-combined in-process tracer still was *not compiled into R942* because `copystat.rs` is feature-gated `diagnostics` but R942 used only `mip-tap`. R948 correctly used R860 external sidecar. No claim that the uncompiled tracer ran.

The next performance test must hold **the same rendered scene and same frame IDs** while measuring GPU queue timestamps/CPU submission/texture residence and fence lifetimes. Stream-budget decreases that cause loading refusal and lower fidelity are **not** optimizations. Distinguish 30-FPS low-draw intros from heavy 3D render throughput. Do not mass merge external sources with unverified ownership/licensing/API contracts.

## Cleanup and repository boundary

R950 read-only targeted disk audit observed C: ~12.43 GB free, D: ~13.51 GB, E: ~142.19 GB, but **26 temp-directory permission-denied subtrees** made its C: Temp count incomplete. Accessible C: Temp files totaled ~165 MB, C: Cargo ~947 MB, C: Rustup ~3.07 GB, and an old E: target directory was ~6.8 MB. None of these is established as a large, disposable NEPTUNE leak. `E:\DumpStack.log.tmp` also denied whole-E-root enumeration; that access boundary was not bypassed. **No C/D/E file deletion performed.** Keep the original game, R879 known-good, R942 EXE, and owner-local evidence. No public runtime/source merge in this draft PR.

```text
NATIVE_WINDOWS_GAME_RUNNING=OBSERVED
R948_DIAGNOSTIC_575_SECOND_SOAK=FAIL_RESOURCE_GUARD
R948_556_SECOND_NATIVE_PROCESS=OBSERVED
R948_NATURAL_EXIT_CODE=NOT_APPLICABLE_COOPERATIVE_CLOSE
R949_INDEPENDENT_NEGATIVE_EVIDENCE_AUDIT=PASS
R952_IN_GAME_3D_CAPTURE_VISUAL=OBSERVED
R954_CPU_GPU_WINDOW_CORRELATION=PASS
PLAYER_CONTROL_CAUSAL_PROOF=UNVERIFIED
STABLE_30_FPS=FAIL
RENDER_PARITY=UNVERIFIED
PRODUCTION_RELEASE=BLOCKED
```

```text
NEPTUNE OPTIMIZATION DOCTRINE
01 REDUCE WHAT MUST NOT EXIST
02 REUSE WHAT ALREADY EXISTS
03 RECYCLE WHAT IS NO LONGER USED
EXECUTE ONLY WHAT MUST BE EXECUTED
CORRECTNESS BEFORE PERFORMANCE
EVIDENCE BEFORE CLAIMS
```

## R956 exact compute PSO refusal IDs (read-only follow-up)

A separate hash-pinned, read-only local PowerShell scan of the **original** R948 stderr (`1a0273515054e2f751144f1b6a71a9c1f9436c9f48b008b2f63566c51a4e24f0`) found exactly three `host pipeline: refused` lines, at log lines 39–41 (`2026-12-09T16:16:12Z`), each with Windows `0x80070057`:

```text
compute eae3498e6553afa8
compute 67353810417f6c19
compute 4e9b58cc637d9272
```

In the private runtime source `crates/larp-gpu/src/pipeline/host.rs`, the compute branch constructs `D3D12_COMPUTE_PIPELINE_STATE_DESC` (lines 767–785); on failed `CreateComputePipelineState`, `tracing::warn!(..., "host pipeline: refused")` returns `None` (lines 787–793). This means these three PSOs are absent, but **does not prove all 68 missing-draw reporting windows are caused by them**; they can be a distinct coverage defect. Invalid translated DXIL, root-signature interface, cached PSO input or driver support have not been distinguished.

R956 scanner source script SHA-256 `1ef32041fa2d1a86a4784be61b1275c6ecfc2fa346fb69d51ec0dca9780dbc80`; read-only exit code **0**, Ed25519 signed execution receipt `5585507b3485c92404bec445` and receipt SHA-256 `b1daa7ec0af0afc801228ddb673799a4caec22e67e4e732b80de900675398216`, verified valid.

Next scoped shader action: trace each identifier to its exact guest shader and translated DXIL/root-signature inputs, reproduce the same API refusal with a minimal native test, then repair only the verified failure mechanism. Keep original resources and DXIL inputs hash-pinned.
