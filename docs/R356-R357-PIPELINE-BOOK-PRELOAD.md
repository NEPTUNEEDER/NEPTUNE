# R356–R357 — Pipeline recipe book and offline D3D12 preload

Snapshot: 2026-12-06 Asia/Bangkok. Stage: INVESTIGATION. This file documents owner-local experimental evidence, not a current-main title compatibility claim.

## Identity, ownership, and provenance

- Local source worktree: `D:\Projects\NEPTUNE\investigation\R335-WINDOW-FRAME-HOLD-20261204`.
- Checkpoint: `6cb9e772f7054919945659a1b28ebfdb7746396c` on `investigation/r335-window-frame-hold-20261204`.
- R356 commits: `da46cf01` bounded recipe book and preload; `6cb9e772` preserves the early pipeline list during offline preload.
- Owner-local runtime inherits GPLv3 material; Darner and other implementations were studied as references. This public change publishes original factual reporting only, not inherited source or any game executable, shader payload, cache, screenshot, assets, or private raw evidence.
- Public main still ships original `neptune-pe` synthetic PE/Win64/D3D12 fixtures, not the Victory-derived title runtime.

## R356 evidence from December 5

- Opt-in pipeline recipe recording `NEPTUNE_PIPELINE_BOOK=1` writes bounded shader/graphics-state recipes and flushes without a permanent writer thread.
- GPU diagnostic library tests: 370 passed, 0 failed, 37 ignored with `--test-threads=1`; a separate parallel execution reproduced two global-counter `copystat` test failures. Parallel test isolation is NOT PASS.
- Native diagnostics build, non-diagnostics check, and app tests (3) reported PASS in the owner evidence.
- 8-recipe cold/warm fixture: 8 host PSOs created then 8 loaded with zero new creation; SHA-256 of the original `early-pipelines.txt` stayed unchanged.
- 128-recipe selection with 20-second soft budget: 91 attempted, 91 ready, 0 failed; warm repeat loaded all 91 in 369 ms.
- Pinned R356 executable SHA-256: `4784F9001FF0568C1225AB1F811FA4158A187C1F9AE9CD58A2BDA447E2E82B16`.
- R356C owner-title 55-second run: cooperative WM_CLOSE and wrapper exit 0; process-private bytes at sample 50.125 s = 7,727,476,736; protected input hash unchanged; no native window witness was captured.
- Runtime `early_pending` exceeded 1,000; shutdown reported `abandoned=873` and `final pipeline cache save skipped: workers did not stop cleanly`. These are missing coverage and shutdown-persistence signals, not a proven cache or black-frame root cause.
- R356C used Present plane 0 and cannot establish plane 1 or world rendering behavior.

## R357 new physical GPU experiment from December 6

- Owner-only wrapper: `D:\Projects\NEPTUNE\tools\R357-OFFLINE-PRELOAD-512.ps1`.
- Wrapper SHA-256: `42F137A7D9BD0B41CAD25678AD00C38DC3C093437913E2E57B7E5F185BAD77EF`.
- 226 seed files copied with SHA-256 equality checks. The original early pipeline list SHA-256 matched the experiment copy.
- Exact unchanged R356 executable; selected up to 512 recipes, 75 s soft budget. Actual output: `recorded=83574 selected=512 attempted=194 ready=194 failed=0 host_created=194 host_loaded=0 elapsed_ms=75762`.
- Host library saved to a new experiment cache: 10,994,544 bytes, SHA-256 `1EA5C2B3A0835F2653D054261617C193FDA5B09A4DA1261312B8BCA406B94D51`.
- Original protected title SHA-256 unchanged. Wrapper exited 0. The wrapper's `EXIT_CODE=` child-process field was empty, so independently recorded numeric child exit status remains UNKNOWN.
- Attempted guarded plane-1 title experiment using `R357-OWNER-WARM194-PLANE1-95S.ps1` (SHA-256 `8359851D295A156ECCC16BC97400C69550DDACC379B27C1CA543820884365B9E`) was rejected before starting. Raw result `R340_PRESTART_DENIED=CONCURRENT_RUN`, exit 110; a separate title-bearing `victory.exe` was already running. No competing title process was started or terminated.
- Once the earlier independently owned title session ended with cooperative exit, the **same guarded R357 plane-1 runner executed successfully** with no competing title process. The newly started owner-title process PID 1620 reached its 95 s time bound, accepted WM_CLOSE, exited 0, and kept the protected title SHA-256 unchanged. Source worktree remained clean.
- Private memory at second 90.125 was **9,357,733,888 bytes**; the 12 GiB guard did not trip, but memory grew during the late interval. This is bounded native execution PASS, **not** long-soak stability.
- Pinned R357 cache seed contains 194 precompiled PSOs. Title-side cache hit counts and causal speed improvements have **not** been established. Runtime still reported `early_pending=647` near shutdown and **637 queued pipeline jobs abandoned** at shutdown; do not mistake cancellation for completed work.
- Native selected Present-plane capture includes frames 128, 256, 512, 1024, 1536 and 2048 (all 1920x1080). A deterministic 9,216-pixel sample grid gave **0 nonblack at frame128**, **9,204 at frame256**, **9,216 at frame512** (7,890 distinct ARGB colors), **9,211 at frames1024/1536** (their PNG SHA-256 equal), **9,216 at frame2048** (1,017 distinct colors). Frames 512/1024/2048 have different PNG SHA-256. Pixel evidence proves changing nonblack selected-source output; it does not prove the desktop compositor showed that exact frame, visual correctness, world control, or gameplay.
- Selected-source frame512 SHA-256: `C001CE9B34E8C4D87EAC81782AB4F3B5C475AAA84C4F3B3EACD9AA5E3971AAA4`. Frame1024 and frame1536 SHA-256: `0C4AE2385078E092E11FAB69FFE988A9218444DAD65DF93ECCEB30B8DB4A44BC`. Frame2048 SHA-256: `CDB12677FF57D1B14C2FEC4C4FCDD4D774E0D01201AF6DD400625620EB3AC3F8`.
- GPU queue log at frame1024 reported `draws=7312 drawn=7312 dispatches=512 dispatched=512`, and at frame2048 reported `draws=21893 drawn=21893 dispatches=1024 dispatched=1024`; these are **interval counters between log messages**, not draws per frame. `WINDOW_WITNESS_SEEN=0`; no game input was issued. **Gameplay, FPS improvement, final window parity, and long-session stability remain NOT TESTED/UNKNOWN.**

## Evidence, regression, rollback

- R356C private evidence: `D:\Projects\NEPTUNE\private-evidence\R356C-OWNER-WARM91-55S-20261205`.
- R357 offline private evidence: `D:\Projects\NEPTUNE\private-evidence\R357-OFFLINE-PRELOAD-512-20261206`.
- R357 physical title execution and captures: `D:\Projects\NEPTUNE\private-evidence\R357-OWNER-WARM194-PLANE1-95S-20261206`.
- Separate new wrappers, no modifications to R356 source, GAME, or protected R50 artifacts. The current source remains at `6cb9e772` and its worktree was observed clean.
- R357 wrapper/experiment is not a replacement for R356. Restore by running the pinned R356 baseline, not by deleting or rewriting protected receipts.
- Public documentation rollback uses a normal revert commit from the reviewed merge SHA; never reset or force-push main.

## Next safe action

Trace the first missing title-side host PSO hit and pipeline worker backlog boundary in source and raw R357 logs, then add the smallest reproducible test before changing default scheduling. Do not assert gameplay or FPS without a repeatable on-screen witness and controlled input.
