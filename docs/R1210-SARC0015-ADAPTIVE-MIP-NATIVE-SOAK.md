# R1210 — Native SARC0015 adaptive-MIP soak and frame-pacing evidence

2026-12-10 (Thailand) | Windows x86-64 / RTX 4060 | **docs-only** | **production not accepted**

## Actual native title process

- An independently launched owner-local native `NEPTUNE.exe` process, PID **10764** (PowerShell runner PID **3872**), was observed executing the original game. This report did not launch a competing process, stop the owner runner, or change its files.
- `series-s`, `--stream-budget 2500`, 1664×936, native TAA2, 30 FPS cap, scripted stick-only input and staged **isolated SARC0015**.
- Exact active EXE SHA-256: `922a42262e2179696f170dac3debfaca47d68bec8078156019c5564f9ed2b8cc`.
- Original game EXE SHA-256: `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`.
- Original Save Game Data SHA-256 `67b259c7193159aeb0044a6b1ce918b878fa62918ece24cad369fc9d5511eb4e`; Save Game Header `e6123c837689dcfa49935e57a9d85911c03da970256a01bd125d12f024612f10`. Independently rehashed after run.
- Runner `E:\NEPTUNE-R1210-ADAPTIVE-MIP-WINDOW-STATE-575S.ps1` SHA-256 `9049a2bb1f5cd12ade8b538eb40a01335e04aa7130b70d0d7b4cc800250a51b9`; output `E:\NEPTUNE-R1210-ADAPTIVE-MIP-STICKS-575S-20261210`.
- `NEPTUNE_ADAPTIVE_MIP_CACHE=1` explicitly enabled by the runner and logged by the compiled `mips.rs` runtime at 2026-12-09T20:57:27.963777Z. This is the R1200 opt-in increase to **unused cache** ceiling (up to +128 MiB with DXGI headroom). It is not a new framework or proof of improving residency.

**Final native lifecycle:** started 2026-12-09T20:55:13Z, `TIME_BOUND`, `SC_CLOSE_ACCEPTED=1`, observed wall **578.756 s**, Windows `HAS_EXITED=1`, **exit code 0**, end 2026-12-09T21:04:52.1976145Z. Independent Win32 process query found both native PID 10764 and runner PID 3872 absent after completion. **575-second timed soak PASS**; not pixel/render acceptance.

## Independent postrun file-integrity check

All checks recomputed **from actual stored files after process exit** against state-file hash records:

| Artifact | Exact matches |
| --- | ---: |
| `capture/checkpoint-*.png` | **31/31** |
| `memcensus/census-*.txt` | **14/14** |
| `stdout.private.txt` and `stderr.private.txt` | **2/2** |
| Capture failure events in state | **0** |

Checkpoints **535, 548, 556, 564** each had a proper `1664×936` Win32 rectangle, `ICONIC=0`, `PRINT_WINDOW=1` and a state-pinned PNG. This is a meaningful **capture coverage** improvement over R1180, whose capture failed late with a `160×28` rectangle. It is **not** proof that the capture failure root cause was fixed; foreground and desktop conditions differed. PrintWindow is not pre-Present D3D12 readback.

Final `state.private.txt` SHA-256 `8c94577af42bac0f3e31908a398f0151a304892058fe6c42fa160d2cf0052121`.

## Measured performance and streaming

Percentiles below are percentiles **of telemetry reporting-window values**, not raw per-frame percentiles. The two runs did not reproduce identical scene/camera/load timing. The R1180 checkpoint-210 view was near a house doorway; R1210 checkpoint-210 showed an indoor staircase. R1210 checkpoint-330 and -400 showed a nighttime bicycle route. Do not claim matched-scene A/B performance improvements.

| Measure | R1180 original cache policy | R1210 adaptive unused-MIP cache |
| --- | ---: | ---: |
| Host report windows | 109 | 108 |
| FPS P50 | 17.9 | **17.6** |
| Heavy ≥6,000 draws/frame windows | 57 | 45 |
| Heavy FPS P50 | 15.8 | **16.2** |
| CPU prepare P95 ms | 25.4 | **24.2** |
| GPU graphics queue P50 ms | 31.02 | **33.76** |
| GPU graphics queue P95 ms | 44.01 | **41.65** |
| MIP-tap reporting windows | 411 | 401 |
| MIP missing/frame P50 | 1.24 | **8.81** |
| MIP missing/frame P95 | 32.19 | **41.28** |
| MIP missing/frame max | 236.77 | **201.9** |
| Host windows with missing-pipeline draws | 3 | **7** |
| Of those with 0 PSOs compiling | 1 | **4** |

**R1210 last rolling 60-second frame window:** FPS 15.23748, low1 1.74599 FPS, low0.1 0.76025 FPS, 658 intervals ≥50 ms, longest frame **1315.36 ms**. Across 10,607 observed inter-present intervals in this run, 4,347 were ≥50 ms. These are **not gameplay-only** or whole-run low1/low0.1 values.

Runtime telemetry near exit still showed texture streaming and cache churn, e.g. last MIP taps around frame 10635 `missing/frame=26.93`, `evicted/frame=61.00`. The last host report was 8.0 FPS / 124.5 ms with 6,626 draws/frame and **one PSO still being made**. One appearance of `0x887A0005` in logs was startup informational guidance about NVIDIA shader-heap sizing, **not an observed device-removed event**. No `DXGI_ERROR_DEVICE_REMOVED` or actual failing GPU-device exit was found in this native run.

R1210 memory: sampled peak private **18,607,960,064 bytes** and minimum free physical RAM **8,687,048 KiB**. Win32 write-combined-class committed bytes **1,753,104,384** at t20 and **7,295,291,392** at t565, allocations **20→136**. This regional classification alone does not identify a leak or allocation owner. In-process WC allocation trace was not enabled.

The R1201 candidate unit evidence preceding launch: shader 2 tests pass; GPU 55 pass and 1 ignored; optimized native release built. **Tests and compilation do not prove pixel correctness.**

## 10.55-second unsent-submission interval — isolated evidence, no root cause claim

A postrun read-only temporal correlation found a much longer stall than the last rolling-window longest frame:

- **2026-12-09T20:57:49.944011Z**, `larp_gpu::host`: **0.1 FPS / 10,551.3 ms/frame**, only **20.2 ms CPU preparing**, 7,797 draws/frame, **27 dropped without a host pipeline**, 25 PSOs compiling and 214 indirect executions dropped.
- **2026-12-09T20:57:49.944457Z**, `larp_gpu::cardzones`, over **one frame**: GPU graphics execution **19.63 ms**, GPU compute execution **9.31 ms**. `between lists: a submission not yet sent` **10,495.729 ms** on graphics queue and **10,516.663 ms** on compute queue. These are *time without submitted queue work*, **not 10.5 seconds of GPU shader execution**.
- **2026-12-09T20:57:39.392652Z** (earlier scene transition window): 9.1 FPS, 33 draws/frame, **81 missing-pipeline draws**, **703 PSOs compiling**, **539 indirect executions dropped**. The later 10.55s stall is temporally adjacent, not proven to be caused by the earlier missing PSOs.
- **2026-12-09T20:57:34.270907Z** MIP-tap observed `missing/frame=201.90` around a near-empty 3-draw transition. `NEPTUNE_BLOB_QUEUE_TAP queue_now=0` at 20:57:47Z, but that log alone does not prove all PSOs have compiled or all asset streaming finished.
- The rolling-window `longest_ms_rolling60` reached **10,551.41796875 ms** at 20:57:49 and later fell to **1,315.3558 ms** by the last report because the extreme stall left the rolling 60s history. Never describe the last rolling value as the whole-run maximum.

**Source meaning was checked directly**, not guessed from the log label. `crates/larp-gpu/src/cardzones.rs` at R1200 candidate SHA-256 `df628e25dcc6f144600f903d22c596f95703c15faa6a661e284ca8c8c3423604`, lines **731–737** defines `unsent` as the interval between the previous list ending and the next submission being sent; lines **770–815** compute this from `spans.reach`, `s.sent.clock` and `s.start`. Line **871** prints `a submission not yet sent`. Exact owner-local stderr SHA-256 `aaccaebe18c68833cf393d50fbd42e19f8d021a2124400081d27d3783b631cde`.

**Engineering consequence:** this particular 10.55s frame is dominated by a **host-submission availability gap**, not the graphics shader's execution time. Need isolate title loading, preloader/PSO waits, CPU command submission and fence/queue synchronization with frame-identity and wall-clock probes. No single caller or exact cause was established; it may be a loading transition rather than steady-state playable frame. Do not optimize GPU ALU or disable a graphics feature to hide this stall without separate evidence.

## Image correctness and separate alias-sharing hypothesis

- The screenshot with magenta shore vegetation still needs a controlled same-camera/water/light readback; R1210's nighttime bicycle checkpoints do not establish whether that defect was repaired.
- Upstream [larpcity/larp#1816](https://github.com/larpcity/larp/issues/1816) includes an uncontrolled report that `LARP_ALIAS_SHARE=0` removes the colored fringe. In existing local source `cardmem::share_pool` and `poolheap::place`, the switch avoids shared heap placement; it may cost memory. It is a hypothesis, not an accepted patch.
- A *separate* local R1210 alias-disabled R1175 runner launched PID 2180 but lost both runner and child before receiving an exit code or screenshot. Its alias-off trial is **INCOMPLETE** and must not be conflated with the **successful R1210 adaptive cache** run PID 10764.
- Controlled native pre-Present D3D12 readback and exact gameplay actor-transform causality remain **UNVERIFIED**.
- Source, reference crates and public rebranding changes were not broadly modified in this audit. Existing reference roots (larp, larp-amd, both Gimzzy variants, OceanDrive) each contain a **GNU GPL v3** license file; reusing source still requires license and attribution review.

## Independent owner-local receipt

`D:\Projects\NEPTUNE\private-evidence\NEPTUNE-GAMEPLAY-RECEIPT-R1210-20261210.TXT`

SHA-256 `322d003cbbadfe6982e9e0f5ba427a92a745f9511eaa6cc48ff83964846e3bd0`; local signed coding-write receipt `82846cfba23cdd2946ac0fb2`, Ed25519 signature and file readback independently verified. These attest evidence-file integrity, not graphics correctness. Raw logs, native binaries, screenshot PNGs and saved game data remain owner-local, **not published to GitHub**.

**Engineering verdict:** TIMED_SOAK=PASS, CAPTURE_HASHES=PASS, CAPTURE_COVERAGE=PASS, FRAME_PACING=FAIL, RENDER_PARITY=UNVERIFIED, ALIAS_FRINGE_CAUSALITY=UNVERIFIED, GAMEPAD_TO_ACTOR_CAUSALITY=UNVERIFIED, PRODUCTION_RELEASE=BLOCKED.

Do not merge an adaptive cache policy or default-disable alias sharing based on this unmatched workload. Next controlled tests should isolate alias sharing and temporal water/resolve paths using a runner-owned process and pre-Present capture, while separately addressing the 30-FPS sustained graphics-queue bottleneck and missing MIPs.
