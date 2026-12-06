# R358 — warm194 native title run, protected by memory guard

Date: 2026-12-06 (Asia/Bangkok)  
Stage: INVESTIGATION  
Native title execution: **PASS** (process launched and exited cooperatively)  
240 s long-soak: **FAIL** (memory guard before bound)  
Image samples: **PASS for nonblack first-plane source in selected frames only**  
World gameplay / full composition / FPS uplift: **NOT TESTED / UNKNOWN**

## Source and provenance

This is a new evidence-only report based on the existing owner-authorized GPL-derived Victory runtime and private artifacts. No game executable, asset, shader, raw capture, cache, inherited GPL source, or private diagnostics is uploaded here. Source remains in an independent owner worktree, not in the original NEPTUNE public PE32+ crate.

- Source revision `29f19ec4fe75ef0af051a6f72cb440e624705d5d` (clean on inspection).
- Owner private executable `D:\Projects\NEPTUNE\bin\R356C\victory.exe`, inherited R356C build SHA256 `4784F9001FF0568C1225AB1F811FA4158A187C1F9AE9CD58A2BDA447E2E82B16` (hash recorded in source-specific R357 ledger; executable was NOT rehashed in this R358 inspection).
- Owner runner `D:\Projects\NEPTUNE\tools\R358-OWNER-WARM194-PLANE1-240S.ps1` SHA-256 `D2FDF18B6B8DA893FAF4E7A8C551145B17AF79B32DF2DF5687537CA59640F880`.
- Runner sets `VICTORY_PRESENT_PLANE=1`, `VICTORY_BACKBUFFER_WITNESS=0`, `VICTORY_WINDOW_BURST_WITNESS=0`; no gameplay input.
- Cache seed is private R357 preloaded pipeline cache; [prior R357 evidence](R356-R357-PIPELINE-BOOK-PRELOAD.md) documents 194 ready PSOs under its earlier bounded test.
- Original game SHA-256 remained `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993` as recorded by the completed runner.

## Physical Windows result

Observed owner native title process:

```text
PID=7432
START_UTC=2026-12-06T08:56:01.1684314Z
SOURCE_COMMIT=29f19ec4fe75ef0af051a6f72cb440e624705d5d
SAMPLE_SECOND=85.125 PRIVATE_BYTES=10303430656
SAMPLE_SECOND=90.125 PRIVATE_BYTES=14990999552
WINDOW_WITNESS_SEEN=0
CLOSE_REASON=RESOURCE_GUARD WM_CLOSE_ACCEPTED=1
EXIT_CODE=0 END_UTC=2026-12-06T08:57:46.4780542Z
INPUT_SHA256_UNCHANGED=PASS
```

The `SAMPLE_SECOND` labels are **nominal watchdog ticks**, not verified exact elapsed wall time. UTC wall time was approximately 105.31 seconds. At the guard sample, private memory was **14,990,999,552 bytes**. The bounded runner's cutoff is 12,884,901,888 bytes and it reported resource guard and cooperative `WM_CLOSE`. The observed process exited. Native process exit0 does **not** negate the memory stability failure.

The raw evidence is owner-only at
`D:\Projects\NEPTUNE\private-evidence\R358-OWNER-WARM194-PLANE1-240S-20261206`.

- `state.private.txt` SHA256 `EF69556081CD81138FD97BC4F1E70D02DFF0701E3364A8D47F5B8666B915714F`
- `stderr.private.log` SHA256 `05AA4D44E239148DCA74813A1D1F575147CB237BA481C80BA4E266C8E213D536`
- `stdout.private.log` SHA256 `ED18EF7AD42F1D022B317F7CBE150DAA2BDA7D41256A5781BED2BB083433D055`

The stdout/stderr SHA values were checked by reading the completed private files rather than by copying the order of the runner's generic `LOG_SHA256` lines.

## Sampled first-plane source pixels

The owner-only first-plane capture files were opened **after the game process exited** and sampled at a 24-pixel grid. An earlier attempt to hash an in-progress `frame-2048-ops.txt` failed with a Windows sharing violation, and was not treated as a complete record.

| Frame | Captured source | Grid nonblack | Distinct sampled colors | Interpretation |
| --- | --- | --- | --- | --- |
| 1 | 1920×1080 | 0 / 3,600 | 1 | black |
| 256 | 1920×1080 | 3,593 / 3,600 | 4 | nonblack source |
| 512 | 1920×1080 | 3,600 / 3,600 | 3,482 | varied source pixels |
| 1024 | 1920×1080 | 3,600 / 3,600 | 1 | solid nonblack fill |
| 1536 | 1920×1080 | 3,600 / 3,600 | 1 | solid nonblack fill |
| 2048 | 1920×1080 | 3,600 / 3,600 | 1 | same sampled solid fill as frame1536 |

Sampled images are **not** published. In particular, `frame-512.png` SHA256 is `BDF00331FC2133C38C7CE12DB6C729C2079E339B4779B797532B02FF20BC3178`; `frame-1024.png` SHA256 is `13C50AECA76B7655B652DD6B01F6489FCD23CDBEA78BB0591D1C46092910926F`; both `frame-1536.png` and `frame-2048.png` SHA256 are `78CF3BFC96339A726E11D84B96D1A71035EC7581AC1CC2EA43A2A6842A9B6000`.

These results show actual different native GPU source outputs at the specified sampled frames. They are **not** synchronized window screenshots, gameplay scene identification or output parity evidence. The earlier R340 synchronized window witness remains a separate, narrower confirmed case.

## Memory and graphics investigation

On raw R358 `copystat` logs, the recorded graphics-side pressure included:

- Up to **19,124 shader containers**, estimated **189 MB**.
- Up to **1,161 translations**, estimated **90 MB**.
- Shapes of placed views kept grew from **1,748** to **19,354** within sampled telemetry.
- Host lists moved from **638** to **717**; a sampled log attributed approximately **592 MB** of private-memory growth to lists being made.
- Pipeline library's file was reported around **10 MB** in the tracked source view and last write around **120 MB**; these are different metrics and must not be conflated with process private bytes.
- The coexisting GPU or title memory owners and allocators contributing the remaining multi-GB process increase were **not established**.

### Window retention step-change at the latest census

An additional read of the completed raw `stderr.private.log` found the
already-present R350 window ownership census at two adjacent timestamps:

| UTC timestamp | Window copies | Slot-and-list references | Slot-and-list bytes | Host lists alive |
| --- | ---: | ---: | ---: | ---: |
| 08:57:33.556 | 24 MB | 0 | 0 | 640 |
| 08:57:41.285 | 2,040 MB | 472 | 2,126,512,128 | 717 |

At the latter sample the log reported `unheld_count=2`,
`unheld_bytes=12582912`, `slot_only_count=0`, `list_only_count=0`,
`slot_and_list_count=472`, `slot_and_list_bytes=2126512128`.
The reported retained reference categories are disjoint. The window
estimates are not additive to all process private bytes and can overlap
other accounting. The same time interval reported host-list scratch
memory increasing from ~1 MB to ~39 MB.

The final title run shutdown counters:
`made=892 loaded=200 started_early=1516`; `abandoned=431`
queued pipeline jobs cancelled at shutdown. This is evidence of actual
host PSO loading, **not** a verified in-title FPS win or successful
completion of every pipeline.

The window ownership step-change narrows the investigation to the
descriptor-slot/list overlap and release boundary, but it does not
prove these copies are leaked or independently explain the entire
14.99 GB high-water mark. Negative test to run next: remove the
last slot and list reference in a synthetic fixture and verify the
host window is eligible to release once all GPU fences complete.

The temporal correlation is not a causal attribution. Cache preload did not make this 240-second run stable. A clean comparable cold-vs-warm physical gameplay FPS benchmark was **not** performed.

## Reference provenance

`gamingwithhomie/larp` was inspected in isolated detached worktree
`D:\Projects\NEPTUNE\investigation\R357-LARP-SOURCE-20261206`, pinned commit `459db1396fe1703265add4bccf81753bbd016c0c`; license is **GPL-3.0-or-later**, local `LICENSE` SHA256 `230184F60BAE2FEAF244F10A8BAC053C8FF33A183BCC365B4D8B876D2B7F4809`. Its `crates/larp-gpu/src/pipeline/blobs.rs` implements per-PSO blobs with scope including Windows adapter/driver identity and a writer lifecycle. Its `pipeline/make.rs` allows releasing speculative graphics PSO objects after creation. Those are **candidate techniques**, not validated NEPTUNE improvements or a license to relicense inherited code. Existing NEPTUNE Victory branch uses D3D12 Pipeline Library; no LARP source was copied into the original public NEPTUNE runtime.

## Reproduction and first difference

```text
DIVERGENCE STATUS: FAIL
EVENT: nominal watchdog sample 90.125
SUBSYSTEM: host process memory stability / GPU resource lifetime
EXPECTED: bounded native title run remains below resource-guard limit
ACTUAL: 14,990,999,552 private bytes, cooperative RESOURCE_GUARD
FIRST DIFFERENCE: retention/allocation owner still UNKNOWN
REPRO COMMAND: owner-only R358-OWNER-WARM194-PLANE1-240S.ps1
ARTIFACT: private-evidence/R358-OWNER-WARM194-PLANE1-240S-20261206
REGRESSION TEST: NONE for this growth; R356 GPU 370/0/37 is historical
```

## Rollback and next safe action

R358 was an isolated runtime invocation using previously built EXE and cache. No source, GAME or protected R50/R297 artifact was changed by this evidence study. Retain R357/R356C baselines; do not delete raw private captures.

**Next safe action:** on the unchanged source, add bounded owner/reference counters for the large retained placed-view shapes and host list ownership; measure them at each telemetry interval and in the last interval before the memory guard. Establish a reproduction with and without each group before changing resource lifetime. No new shader prewarm strategy or claimed gameplay uplift until then.

Release ETA: **UNKNOWN**.
