# R961 native D3D12 wave32 candidate: timed soak and frame-time evidence

Evidence observed on owner-local Windows x64 / NVIDIA RTX 4060, 2026-12-09 UTC (local date through 2026-12-10). This report is a **text-only summary**. Original game executable, proprietary shader blobs, DXIL, screenshots, logs, and private runtime binaries remain on the owner machine and are NOT published.

## Objective / acceptance order

1. **render/image correctness** (no blank/color/noise surfaces, no dropped mandatory shader PSOs, texture and material parity).
2. **stable frame pacing** using actual inter-present samples, 1% and 0.1% low, stutters >=50 ms.
3. **mean FPS**, only under matched scene conditions.

The R961 result is a *successful native timed soak and a failed performance/render release candidate*. R958 LanePairs rule is **not a proven repair**: all 3 compute PSOs remained refused.

## Exact native execution

- Game executable: `D:\Projects\NEPTUNE\GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe`, SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993` unchanged.
- Candidate EXE: `E:\NEPTUNE-R960-WAVE32-FRAME-RUNTIME\NEPTUNE.exe`, SHA-256 `335750962143e731336434f0c92921433a1766268caf8726c169d9d7d5396764`, size `15,224,832` bytes. Release build `cargo build --release --offline --locked -p larp --features mip-tap`, exit 0.
- R942 executable SHA-256 `51e03cd88c11bccc72dab79c5b8a70986fbdfd883c6b2d79f105d31dffc7c7f0` and earlier R879 known-good preserved.
- R961 runner SHA-256 `acac9ddd8c09916f98ff32fecd5016962b77622fe0ab1fa66ba54916f9ec7449`, 10/10 self-tests. Started original native process **PID 17048**, created **2026-12-09T17:07:27.956Z**.
- Actual wall runtime **578.541 seconds**, `CLOSE_REASON=TIME_BOUND`, `SC_CLOSE_ACCEPTED=1`, `HAS_EXITED=1`, `NATIVE_EXIT_CODE=0`, `DIAGNOSTIC_SOAK_VERDICT=PASS`. The Windows process was independently observed during the run and **absent** after completion.
- Launcher connector returned an **internal error after native spawn**. No signed launcher completion receipt exists. Independent Windows process/final state/hash auditing establishes the run; **do not misrepresent the missing launcher receipt**.
- 1664×936, console `series-s`, native frame cap 30, upscaler off, stream budget 2500MB, preloader auto workers, shader override folder containing a separate hash-pinned 154-file owner-local manifest, Win32 `MEMCENSUS.exe` reused. These settings were *not varied mid-run*.

## Independent read-only verification

`E:\NEPTUNE-R962-R961-INDEPENDENT-NATIVE-VERIFY.ps1` SHA-256 `e0a0f7fbd88ec39e33c55e6ed7a7073126b7fc107d651e30235cf6a434e1626b`. Fresh execution `exit 0`, independent signed Ed25519 receipt `bffa266bddf8432049b8bbe0`, receipt SHA-256 `cdfa5436b1c8dd9736f924c8ac5e4e1d802c6a75df3a43def9a84bb0eaaca3dd`, **signature_valid=true**.

- R961 raw state SHA-256: `b6703a330fd0726ccdbc5bfb9511c9662204fb346e55c2f612e805e0991c60dc`.
- Original captures: **32/32** SHA-256; Win32 memory census: **14/14** SHA-256, matching process 17048/private bytes/WC classes and 12 top regions; stdout/stderr: **2/2** SHA-256; game/EXE/source/runner: **7/7** pins verified; 112 native frame summaries and 204 MIP telemetry reports parsed.
- Raw stdout SHA-256 `202cfaa5148de29242aec5cd643cae3ebfcb807295d7e3f71b6b615153ad2202`, stderr SHA-256 `dca63ff610802a05975f08c0c27227c3875c068dfeecf43f0c173170d7d75015`.
- Full owner-local receipt `E:\NEPTUNE-R961-R960-FRAME-LANE-NATIVE-575S-20261209\NEPTUNE-GAMEPLAY-RECEIPT-R961.TXT` SHA-256 `f5122bbd4367beeab94514b4d09a9f1e28837267d92a768a2f17ddae30dbe31d`, signed write receipt `775fd0d2e049eb6a4d9609b4`, verified valid. No raw private evidence uploaded.

## 575 second telemetry

The candidate reuses the existing F9 overlay's actual inter-present interval sampler. New *opt-in* `NEPTUNE_FRAME_DIAG=1` prints `NEPTUNE_FRAME_SUMMARY` approximately every five seconds, **only when at least 100 valid intervals exist**. It retains rolling last-60-second intervals, not a complete per-frame archive. It does not change resource residency or the renderer.

| Metric | Observed |
|---|---:|
| All 112 host reporting windows — FPS median | **30.0** (preloader contaminates this value) |
| >=1,000 draws/frame — FPS median (34 windows) | **20.95** |
| >=3,000 draws/frame — FPS median (23 windows) | **20.3** |
| Last rolling ~60s mean FPS (true present intervals) | **20.1486** |
| Last rolling ~60s 1% low FPS | **4.30335** |
| Last rolling ~60s 0.1% low FPS | **1.88409** |
| Last rolling ~60s frames >=50ms | **454** |
| Total observed present intervals | **15,312** |
| Total observed intervals >=50ms | **1,298** |
| Last rolling ~60s longest interval | **694.223 ms** |
| Host CPU preparing mean-window P50 / P95 | **0.3 / 15.5 ms** |
| MIP missing/frame sample P50 / P95 / peak | **4.32 / 117.67 / 204.68** |
| Host reporting windows with missing draws and zero active compilation | **11** |
| Compute PSO refused `0x80070057` | **3** |
| Last sampled private commit | **18,495,492,096 bytes** |
| Last free host physical RAM | **8,860,532 KiB** |

**Metric boundaries**: last rolling low figures are real present-sample tail means **only for that last minute**, not global run lows, and are not identified to a matched driving/flying/boat scene. Host CPU preparing P95 is across per-report means, not a per-frame P95. No trustworthy GPU per-frame timestamp/fence trace was obtained in this run. The last 60s low FPS values show persistent frame-time outliers, and 1,298 cumulative stutters are incompatible with stable 30 FPS.

## Actual visual checkpoints

Original SHA-256-pinned `PrintWindow` PNGs inspected, resized to local JPEG derivatives without touching source capture files.

| Wall checkpoint | Observation / acceptance |
|---:|---|
| 210s, 270s, 300s | Account picker; preloader GPU pipelines 70%, 83%, 87%, input held. **Not gameplay**, 30 FPS here is not a result. |
| 375s, 385s | Background build/input available; temporarily black/blank background, severe stalls and rising memory. Black capture cannot be automatically labeled valid render. |
| 400s | Night street, police vehicle, visible player/NPC cinematic, 18 FPS displayed. Original PNG SHA `a3dccd9dc3a06738ae98f14cc2ecd815280cc332ef5965dead64786a57b6bc98`. |
| 420s | Two characters with hands raised, 23 FPS displayed. Original SHA `cbbedccd7aeb37ca023af58ee1bf4de463b5d969a2fe4f8569db00ec98323377`. |
| 430s | Alternate shot of same character, 22 FPS displayed. Original SHA `39b8c5b4e50b07cd21608907b8bb7aea957f787695248eea85b2c629b8337cf0`. |
| 480s | End credits/sea-life graphic, 24 FPS displayed. Original SHA `faf833f8f7e646b45ca39022f0e3555ca434c2588ac457dbffdf642c33216e60`. |
| 535s | Prison room with standing NPC, 18 FPS displayed. Original SHA `c74c15e69c48b0e8a126bcd81ce66594b9cdfad21075a253fff97088294ef7b7`. |
| 564s | Character beside prison door, 21 FPS displayed. Original SHA `fc21d58de16ee102fa7f994206606b1abcbc84c3975b1322d39d8bd247d71b03`. |

Visual derivative scripts R963 and R964 both independently pin three original PNG SHA hashes before and after conversion; signed receipts `b0a0831a7295fa67ac4e1661` and `03d0ff77c363103e45a1aeaf` validated. Screenshots establish scene progression with recognizable geometry, materials, actors and UI, **not pixel-parity or input-caused actor motion**. R948 at 535s was a *different* outside truck scene: comparing frame medians by wall timestamp to R961 would be invalid.

## Source change and remaining shader failure

Isolated candidate source `E:\NEPTUNE-R957-REAL-FRAME-DIAGNOSTIC-SOURCE`, copied from hash-pinned R941 excluding `.git` and `target`; R941 original and R942 EXE untouched. Actual compiler tests: `larp-shader` **2 PASS**, `larp-gpu` **49 PASS / 1 ignored**, release binary build EXIT0. The shader rule change was sourced from the owner's local `D:\Projects\NEPTUNE\ref\larp-amd` GPL-3.0-or-later reference: three exact raster-classifier hashes assigned `Rule::LanePairs`, representing guest 64-lane logic on a 32-lane host wave. **This alone did not solve PSO failures**.

Native R961 stderr still reports `CreateComputePipelineState` refused with `E_INVALIDARG (0x80070057)` for all three:

```text
compute eae3498e6553afa8
compute 67353810417f6c19
compute 4e9b58cc637d9272
```

The R405 private 154-file compiled shader override manifest contains no named replacement for these three hash IDs. The exact cause remains **unverified** (translation fallback, invalid shader DXIL, root-signature binding mismatch, unsupported wave/shared-memory size or driver behavior); passing rule-selection unit tests does not establish PSO creation or render equivalence. Do not disable mandatory compute stages to improve frame rate.

## Win32 memory census / governor / scope

`MEMCENSUS.exe` reported write-combined-class committed bytes ~**1.756 GB at 240s**, **2.047 GB at 360s**, **6.414 GB at 420s**, **7.311 GB at 535s**, **7.246 GB at 565s**. The jump coincides with game loading/scene changes, and allocation count changed **22 → 136**; it does not by itself prove a leak or identify resource owner. GPU driver-mapped pages may be counted. Do not free fence-owned resources on suspicion alone.

The existing `crates/larp-gpu/src/cardmem.rs` already reads real DXGI video budget/current usage, maintains class distinctions and trimming. An extra independent governor is not warranted without identifying its actual failure. VRAM/device budget and host RAM need one bounded policy instead of fixed 4/6/8 GB settings, but we did **not** change runtime defaults in R960. No new GPU resource lifetime abstraction, no blanket rebranding of binary-compatible `larp_*` interfaces and no C/D/E mass deletion were done.

```text
NATIVE_WINDOWS_GAME_PROCESS=OBSERVED
NATIVE_575_SECOND_SOAK=PASS
R962_INDEPENDENT_HASH_AUDIT=PASS
R962_SIGNATURE=VALID
ACTUAL_GAME_WORLD_VISUALS=OBSERVED
FRAME_LINKED_USER_INPUT_TO_ACTOR_MOTION=UNVERIFIED
PSO_THREE_SHADER_REFUSALS=PERSIST
PIXEL_RENDER_PARITY=UNVERIFIED
TEXTURE_RESIDENCY_PARITY=UNVERIFIED
STABLE_30_FPS=FAIL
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
