# R515–R516 native GPU queue evidence

Date: 2026-12-07. Owner-local Windows x86-64 / RTX 4060. Evidence-only engineering record. No title files, captures, private logs or proprietary binaries included.

This follows `docs/R514-NATIVE-FRAME-PACING-EVIDENCE.md`. NEPTUNE protected baseline and the locally held title remain untouched.

## Preserved identities

- Experimental R506 executable SHA-256 `87a97057a5f06ed349cf7b6141854c5ee7b0d419773ce6d50222580daa4b3cde`.
- Original title executable SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`; native runner verified unchanged.
- Source snapshot examined: `85036fc0e766f5608061cb437ff02b21189ef74d` plus nine pre-existing dirty candidate files. This round did **not** edit, rebuild, activate or publish candidate source.
- 12 preload workers; Series S profile; 2500 MB stream budget; 30 FPS cap; shader cache file hashes pinned; DRED requested. No driver-profile mutation or Scheduled Tasks activation.

## R515 575-second launch admission

New guarded R515 script `D:\Projects\NEPTUNE\private-evidence\R515-PIPEWAIT8-RES1920-R506-DRED12-575S.ps1`, SHA-256 `095eec21f9e7ad5d5b4a886f08dd9a7cac756dc3bb8739994da6dee4fa308346`.

Compared to R510: accepted `1920x1080`, graphics pipeline worker wait budget 8 ms, log actual native window size before a capture, reject failed PrintWindow, and retry transient captures at most four times within 22 s. Original available-RAM guard 8 GiB, 20 GiB private-byte guard and owner/creation-time process binding retained.

PowerShell AST parse PASS, 7/7 verdict self-tests PASS. Signed file-write receipt `e544622b1b6ce18b8123b88f` verified. Real launch attempt returned `CONCURRENT_COMPILER_OR_GAME`, exit code 1, **before a new native process was created**, because another owner session was already running R506 (PID 6184). Signed observed-failure command receipt `4eb59a36c505d3e6604700da` verified. Existing process was deliberately not terminated.

**R515 native soak: NOT RUN.**

## Independent R513-936P 575-second owner run

The separately owned R513-936P runner reached `OBSERVED_WALL_S=577.721`, with original title unchanged, seven or more timed screenshot checkpoints and Win32 process exit confirmed. Final run state SHA-256 `6b1baae34416c161cd8ed445b27cdf0213fa4cc8573c5fdb68dc9ffcc167994d`. Stdout SHA-256 `df131a945e56b37f63678579866a675d84c979da458d2832835d701647ea719d`; stderr SHA-256 `bd9ff1b5700e6f97fdb24902adde1fc202c7b4a6351f8f884e093ab9ac10df06`.

```text
CLOSE_REASON=TIME_BOUND SC_CLOSE_ACCEPTED=1
OBSERVED_WALL_S=577.721
NATIVE_EXIT_CODE=-2005270523
SOAK_VERDICT=NATIVE_EXIT_NONZERO
```

The negative exit is HRESULT `0x887A0005` (DXGI device removed). Actual stderr emitted GPU device suspension/resource creation errors at 2026-12-07T12:19:32Z, at approximately the shutdown boundary; the process exited at 12:19:34Z. The runtime reported one landing submission `121968`, graphics fence `162224`, and empty DRED breadcrumbs. Its diagnostic opening warns NVIDIA shader heap is at its 512 MiB default, **not proof that this caused the fault**. A scoped Windows System event query found no matching display/WHEA event; it is not proof no driver failure occurred.

This run passed the **time threshold**, but **failed native correctness/stability**. It must not be called a 575 s soak PASS. Gameplay after scheduled GameInput A presses remains unverified; screenshot byte changes do not demonstrate player control.

## R516 instrumented 185-second native run

R516 script `D:\Projects\NEPTUNE\private-evidence\R516-CARDTIMES-185S.ps1`, SHA-256 `34c51925c7f6b48f7f30df64f52f971e4d62857b0d05b0e5957ff51b18741e90`. Uses the exact same R506 EXE with accepted `LARP_RESOLUTION=1920x1080`, `LARP_PIPELINE_WAIT_MS=8`, `LARP_CARD_TIMES=1` and existing DRED/guard. No new profiler framework or game binary.

Source implementation already exists in `crates/larp-gpu/src/cardzones.rs` and `framewaits.rs`: graphics queue GPU timestamps, D3D12 query marks, title frame waits and fence observations. The source explicitly excludes direct copy-queue timestamp marks because of a documented backend limitation. GPU queue duration includes device busy, waits and gaps; it is **not pure shader time**.

```text
OBSERVED_WALL_S=187.947
CLOSE_REASON=TIME_BOUND SC_CLOSE_ACCEPTED=1
HAS_EXITED=1 NATIVE_EXIT_CODE=0
SOAK_VERDICT=PASS
```

Native command execution took 189.655 s including wrapper work. Seven of seven intended Win32 captures succeeded; hash-pinned original title and two cache indexes were unchanged. Peak sampled private bytes 18,118,144,000; minimum sampled free physical RAM 12,427,088 KiB. State SHA-256 `e3f9fbaf044fc9881638ded2a9f1cabd6976e9f791778a70f48c43e3705cc32e`. Stdout SHA-256 `e215e3a88b8a676137b1d13bba76591bfb7f0f70d67dda1713a080e0b1731bd8`; stderr SHA-256 `bdf8a6044656503a51d2c4752636ad0ce104ac811b36ebc86336d83449d36093`. Signed execution receipt `d169c4e297ee102a2371cef0`, receipt SHA-256 `388381d8b20247830955affb7e366f54ef856a824d13fb5067f70dd507bf4977`, independently verified `signature_valid=true`.

The full stderr transfer through the compact coding read failed at the remote transport publication layer; it was instead read **locally by explicitly authorized Host PowerShell**, checked for its on-disk SHA-256 and parsed in place. No unverified transport result was counted as a PASS.

### Actual timing audit

35 FPS windows, 35 graphics-queue windows, 35 title `ExecuteCommandLists` timing windows and 35 copy-wait windows aligned in the native log. Filter: at least 2,000 draws/frame and pending pipeline count zero. 14 high-draw windows.

| Per-window metric | P50 (lower median) | P95 |
| --- | ---: | ---: |
| FPS | 24.5 | 25.1 |
| Frame time | 40.6 ms | 47.3 ms |
| Graphics queue elapsed | 33.86 ms | 39.04 ms |
| Inter-command-list gaps | 7.074 ms | 13.2 ms |
| Of those gaps: submission not yet sent | 4.978 ms | 10.836 ms |
| Title CPU `ExecuteCommandLists` | 11.21 ms | 14.33 ms |
| CPU frame preparation | 8.5 ms | 10.6 ms |
| Copy-queue wait attribution | 0.91 ms | 1.289 ms |

Each P50/P95 is the empirical order statistic among only those 14 windows, not a frame-level percentile and not a controlled comparison to R514. These categories **overlap**: the not-yet-sent category is part of the inter-list gap; the CPU durations and GPU queue durations can run concurrently. Do not add their medians.

The final heavy-draw window recorded 5,009 draws/frame, pending 0, 21.2 FPS, 47.3 ms/frame, 41.66 ms graphics-queue elapsed, 4.641 ms between lists, 2.778 ms of that with submission not sent, and 12.89 ms `ExecuteCommandLists`. GPU timestamp instrumentation itself changes overhead; do not claim causal speedup or slowdown versus runs without it.

### Engineering decision

Evidence identifies a **submission pacing/graphics queue work budget** to inspect, and rejects the claim that ongoing pipeline compilation is necessary for sustained sub-30 FPS. It does **not** prove a particular synchronization or driver bug.

Next smallest code change should be preceded by frame-ID-equivalent workload reproduction and a checked timeline of command-list creation, close, batch size, ExecuteCommandLists entry/exit, queue fence signal, queue idle and texture residency. Check which gaps are caused by CPU submission vs intentional waits before modifying synchronization. Preserve old behavior and frame output; never drop draws merely to make a high FPS counter.

Investigate the R513-936P device removal at shutdown separately from throughput. Retain DRED, 8 GiB available-RAM guard and unmodified driver profile until a failure can be isolated. Recover to the protected known-good release if a new candidate fails. For UI retain the current compact `NEPTUNE STATUS` square panel; no `NEPTUNE / MONITOR` branding or gratuitous framework.

**Verdict:** `R515_NATIVE=ADMISSION_BLOCKED`; `R513_LONG_SOAK=FAIL_DEVICE_REMOVED`; `R516_185S_NATIVE=PASS`; `GPU_TIMELINE=MEASURED`; `STABLE_WORLD_30FPS=NOT_ACHIEVED`; `PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED`; `PRODUCTION_RELEASE=BLOCKED`.
