# R940 Adaptive Preloader Native Negative Evidence

Recorded 2026-12-09. Owner-local Windows x86-64, 32 GiB physical RAM, NVIDIA RTX 4060, Windows D3D12. This is private-title **experimental** evidence summarized without transferring game files, screenshots, shaders, process logs, executable code, or runtime binaries to the public repository. Public `main` remains the separate `neptune-pe` project.

## Objective and invariant

Test whether **reducing simultaneous pipeline preloader workers only**, based on actual current host RAM, mitigates previously observed memory-pressure termination, without reducing resolution, texture quality, streaming budget, or changing any renderer or game code.

Reused the byte-identical R911 known-good NEPTUNE.exe SHA-256 `3a7e7d73602641e66bb9b70e99f7182709e6d434ed8e715637941b2fc9a962ee`. Original game executable SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993` unchanged. Same title arguments and game content under owner's D: drive.

R940 script derives worker cap from `Win32_OperatingSystem.TotalVisibleMemorySize` and `FreePhysicalMemory`. It chooses 1–4 workers with tiers for 4, 6, 8, 16 and 32 GiB and current host pressure. This is a **test-only runner policy**, not production `Adaptive Runtime Governor` implementation. It leaves `LARP_PRELOAD_EXACT_QUADS=0`, Series S, 1664×936, native TAA2, frame cap 30, 2500 MB title streaming budget, 8 ms pipeline wait, original compiled shader replacements and GameInput instrumentation unchanged. No ownerless-view eviction or emergency texture-quality reduction.

The first R940 `-SelfTest` failed because PowerShell does not accept the type alias `[ulong]` in this environment. Corrected this to `[uint64]`, then reran. Exact policy test **6 PASS** covering memory tiers, resource-pressure case; **2 negative controls PASS** (zero physical memory; available > total); inherited soak verdict tests **10 PASS**. Final script SHA-256 `079c86693f4a20ebdf63200889b380b4bba214b88f8637a303001a0f1167e490`.

The first native request with 680,000 ms was rejected by the local execution policy, maximum 600,000 ms. **No native execution from that rejected invocation.** Retried once with 600,000 ms, successfully invoked and observed a real Windows game process.

## Actual native run and failure

Source diagnostics from actual invocation:

```text
R940_HARDWARE_BUDGET total_bytes=34183467008 available_bytes=21188702208 preload_workers=4
OBSERVED_WALL_S=94.004
CLOSE_REASON=RESOURCE_GUARD SC_CLOSE_ACCEPTED=1
WIN32_EXIT_QUERY=1 HAS_EXITED=1 NATIVE_EXIT_CODE=0
DIAGNOSTIC_SOAK_VERDICT=RESOURCE_GUARD
GAME_INPUT_SHA256_UNCHANGED=PASS
```

Windows native window PID 8580. The runner stopped cooperatively after free physical RAM fell below its existing 8 GiB guard. Its `exit 0` indicates the stop worked correctly, **not** that the 575-second native soak passed.

| Wall time | Private bytes | Free physical RAM KiB |
| --- | ---: | ---: |
| 20.588s | 7,716,212,736 | 12,829,064 |
| 45.813s | 8,801,824,768 | 10,771,636 |
| 71.068s | 9,507,696,640 | 9,663,792 |
| 91.342s | 11,258,380,288 | **6,392,316** |

The host had about 21.19 GB available at preflight. The observed fall reflects a mixture of process memory pressure and **unisolated host/system activity**. It does not establish which component held each byte or a memory leak. Raw time-of-run cache and scene identity were not held equal to R912/R932; **no valid matched-scene performance gain or regression can be asserted from this run.**

Three recorded Win32 memory censuses (20s, 45s, 70s) in R940:
- Host write-combined committed: 1,751,777,280 → 1,751,777,280 → 2,040,135,680 bytes.
- Process heap 0xfd0000 segment class: 929,140,736 → 1,699,889,152 → 1,791,864,832 bytes.
- Guest private committed below 1 TiB: 2,994,872,320 → 2,994,937,856 → 3,293,515,776 bytes.

The game launch queued 83,595 prior pipelines. The native log says the queue was exhausted at 2026-12-09T15:23:42Z (made counter 97,318), **before** the memory guard. Yet it still reported short 1–3-draw/30 FPS frames, 4.0 FPS/251.6 ms hitch, and bursts of **109.34 missing mip hits per frame** after the preloader completed. Three compute PSOs were rejected by Windows D3D12 (`0x80070057`). **No player movement confirmed**; first scripted input is at ~130s, after R940 terminated at 94s. Do not mislabel the menu/overlay's displayed 30 FPS as gameplay throughput.

## Evidence authenticity

Read-only post-run check compared file SHA-256 against exact original state record and returned **7/7 matched**: two stdout/stderr logs, two original PNG captures (30s, 80s) and three census text snapshots (20s, 45s, 70s).

- Original R940 terminal state SHA-256 `109e0e68f9c718cdf146c0c3ebb161266fe74e8dd9dbc8604310bbca749bbd6e`.
- Original stdout SHA-256 `dff80e5a0b981eca7ab9adbe6846d81578007e8161b50499e9e825325185793b`.
- Original stderr SHA-256 `e771ad234cbbdbfa954fc6e58675033da09f3845547d2a03f8107ffcc0e48325`.
- Signed R940 self-test receipt ID `94f446b94f0221eda6a018c7`, SHA-256 `49c39b2c278218b04fb3c64f6b722167575ae1fb092406ecbb27e1f609eb2944`, signature verified.
- Signed R940 actual native runner receipt ID `258d69dc98a083c285dd0393`, SHA-256 `712cf5384bfecda5a591ee030b36b702bad99318a2f96a65c262b04c422c824a`, signature verified.

**Signed receipt supports the real 94s resource-guard failure, not 575s success.** No original evidence uploaded.

## R941 instrumentation stage blocked safely

Prepared an isolated diagnostic source staging script `NEPTUNE-R941-STAGE-WC-ALLOC-TRACE.ps1`, intended to add a bounded opt-in `VirtualQuery` write-combined `AllocationBase`/reserved/committed snapshot to the existing `copystat.rs` memory mapper, with no renderer or default resource-policy mutation. **This script was not applied**. Preflight returned `R941_CONCURRENT_PROCESS` before copying the project or editing any source file. Subsequent read-only machine process list showed an external `NEPTUNE.exe`, PID **2912**, created at `2026-12-09T15:25:45.914Z`, distinct from R940; provenance of this other run unknown. It was left alone: no kill, no conflicting GPU run, no source mutation.

No broad C:/D:/E: deletion performed. Preserve game files, known-good R911/R912 executable and existing evidence. The attempted R941 instrument remains **PREPARED / NOT BUILT / NOT EXECUTED**, not a fix.

## Status and next falsifiable step

```text
R940_NATIVE_WINDOWS_LAUNCH=OBSERVED
R940_POLICY_SELFTEST=6_PASS_2_NEGATIVE_CONTROLS
R940_ORIGINAL_LOG_IMAGE_CENSUS_SHA256=7_OF_7_PASS
R940_575_SECOND_SOAK=FAIL_RESOURCE_GUARD
R940_PLAYER_CONTROL_TO_ACTOR_MOTION=UNVERIFIED
R940_STABLE_30_FPS=NOT_PROVEN
R940_ADAPTIVE_PRELOADER_OPTIMIZATION=NOT_PROVEN
R941_INSTRUMENTATION_STAGE=BLOCKED_BY_CONCURRENT_PROCESS
PRODUCTION_RELEASE=BLOCKED
```

Next bounded test: only after the other native process is no longer active, build owner-private R941 instrumentation and capture repeated allocation base/size/age from the existing memory map around the world-streaming transition, alongside GPU-fence and texture-miss frame IDs. Compare allocation identities and scene state, not wall clock alone. Do not make speculative frees, upload host frames, drop descriptors, or remove visual fidelity to manufacture an FPS number.

```
NEPTUNE OPTIMIZATION DOCTRINE
01 REDUCE WHAT MUST NOT EXIST
02 REUSE WHAT ALREADY EXISTS
03 RECYCLE WHAT IS NO LONGER USED
EXECUTE ONLY WHAT MUST BE EXECUTED
CORRECTNESS BEFORE PERFORMANCE
EVIDENCE BEFORE CLAIMS
```
