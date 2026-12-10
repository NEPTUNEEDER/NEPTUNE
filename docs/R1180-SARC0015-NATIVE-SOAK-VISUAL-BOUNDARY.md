# R1180 — SARC0015 native game-world soak and visual-correctness boundary

2026-12-10 | Windows x64 / NVIDIA RTX 4060 | **docs-only report** | no production release

## Grounded result

An existing external PowerShell runner `E:\NEPTUNE-R1180-TRIM-CAUSE-STICKS-NATIVE-575S.ps1` was observed controlling the Windows native game process. This audit did **not** launch a second game or change the running process.

- Native `NEPTUNE.exe` PID **1684**, parent **4508**, created **2026-12-09T20:24:26.542Z**.
- Original title `game_scarlett_master.exe`, Xbox Series S profile, `--stream-budget 2500`, 1664×936, native TAA2, 30-FPS cap.
- Observed wall time **578.401 s**; `TIME_BOUND`, cooperative SC_CLOSE, **exit 0**, process independently found absent after completion.
- **575-second timed-soak PASS** for launch/process lifecycle only. **STABLE_30_FPS=FAIL**, **RENDER_PARITY=UNVERIFIED**, **INPUT_TO_ACTOR_CAUSALITY=UNVERIFIED**.
- Wait policy was retained at `LARP_PIPELINE_WAIT_MS=8`; this was **not** R1145's crashed wait-all configuration.

### Exact files / source pins

| File | SHA-256 |
| --- | --- |
| R1175 `NEPTUNE.exe` | `CF56A181E4F4FC3527595AE53665D4B791BF0B0E597B68BAA04FE6DC1A47EA64` |
| Original title executable | `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993` |
| Original SARC0015 Save Game Data | `67B259C7193159AEB0044A6B1CE918B878FA62918ECE24CAD369FC9D5511EB4E` |
| Original SARC0015 Save Game Header | `E6123C837689DCFA49935E57A9D85911C03DA970256A01BD125D12F024612F10` |
| R1180 runner | `0A781F18597F9E38D675C3984B1588F010E4EFAEBA2509B88E540F64CF08AD3B` |
| Final private state | `B1BC195E9D3C1829F27078129039EB16692D5C3E60EF8F979ABCA488690A80D9` |

Owner-local private evidence: `E:\NEPTUNE-R1180-TRIM-CAUSE-STICKS-575S-20261210`. Original title and save were independently rehashed unchanged; runner used an **isolated copy of SARC0015**.

## Fresh independent postrun verification

- Native Win32 process exit separately observed.
- **27/27** checkpoint PNG SHA-256 matches its final state receipt.
- **14/14** Win32 memory-census SHA-256 matches.
- **2/2** raw stdout/stderr SHA-256 matches.
- **15 capture-failure attempts** occurred; at checkpoints **535, 548, 556 and 564**, the Win32 window rectangle was **160×28**, causing `WINDOW_SIZE_INVALID`.
- **Last hashed PNG: checkpoint 510.** PNG integrity does **not** prove the pixels were displayed by D3D12 Present or match the original game.

### Native performance

These are percentiles of 5-second **reporting-window values**, not percentiles across all game frames. Of 111 frame-summary lines, **109 host timing windows** matched the independent parser.

| Measure | Observed |
| --- | ---: |
| Host-window FPS P50, 109 matched windows | **17.9** |
| FPS P50 for 54 windows after t≥300s | **16.3** |
| FPS P50 for 57 windows with ≥6,000 draws/frame | **15.8** |
| Host CPU prep P95 | **25.4 ms** |
| Graphics GPU queue P50 / P95 (109 matched) | **31.02 / 44.01 ms** |
| MIP missing/frame P50 / P95 (411 windows) | **1.24 / 32.19** |
| MIP missing/frame peak | **236.77** |
| Missing-host-pipeline draw windows | **3/109** |
| Those with zero concurrent compiling PSOs | **1/109** |

Final rolling 60-second FPS **17.81**, low 1% **9.31 FPS**, low 0.1% **8.67 FPS** and **717** intervals ≥50 ms in that rolling window. Across **11,119 observed inter-present intervals**, **4,860** were ≥50 ms. These values include loading/phase transitions and the invalid-window-rectangle period; **gameplay-only lows were not established**.

Private-byte peak **18,546,925,568 B**; last sampled **18,140,176,384 B**; minimum observed free RAM **8,679,460 KiB**. Win32 write-combined-class committed bytes grew from **1,758,273,536 B at t20s** to **7,005,503,488 B at t565s** (allocations **22→127**). This does **not** prove a leak or resource ownership. The in-process WC allocation tracer remained **compiled out**.

Runtime reported **18 MIP-trim reason windows**, with named reasons `cache-cap`, `reserve-pressure`, `no-budget`. The source reuses `cardmem.rs` and `mips.rs`; no new adaptive governor was installed. Previous R1171 build evidence reported **52 passing GPU tests, 1 ignored**, **2 passing shader tests**, and optimized native release build with non-fatal warnings. Compilation/unit tests do not establish rendering parity.

## Separate visible defect — magenta foliage edges

Two user-supplied desktop screenshots display violet/magenta fringes on shoreline vegetation and nearby dock leaves. The uploaded screenshots are **not cryptographically bound to R1180's native PNGs**, so they support an observed defect, not an R1180 pixel-causality claim.

- Local tracking: [#286](https://github.com/NEPTUNEEDER/NEPTUNE/issues/286).
- Upstream related report: [larpcity/larp#1816](https://github.com/larpcity/larp/issues/1816), with native TAA / GPU-independent observations and render-size-dependent A/B. The shared root cause is **unverified**.
- Separate local cyan/garbled Win32 capture problem: [#285](https://github.com/NEPTUNEEDER/NEPTUNE/issues/285). Do not conflate with the shoreline fringe.

**Next falsification:** same save, camera and title time-of-day. Compare pre-Present D3D12 backbuffer versus PrintWindow and native TAA at 1664×936 versus 1280×720, with controlled cache/PSO state. Isolate material/alpha, depth/water/resolve, temporal history and post-processing one at a time. Collect GPU timestamps, PSO identities, MIP missing and pixel evidence before accepting any FPS change.

## Signed owner-local gameplay evidence file

`D:\Projects\NEPTUNE\private-evidence\NEPTUNE-GAMEPLAY-RECEIPT-R1180-20261210.TXT`

SHA-256 `80a37a4aa6bef8aa7897e0d0df62492ff75572a5b385451650ce52108d7eb5a8`

Signed coding-write receipt `0a8777dfcf98a87d55023aa0`, independently verified **Ed25519 signature valid** and local file readback hash exact. This authenticates the file-write operation, not graphics correctness or total gameplay success.

No private binaries, game assets, save bytes, screenshots or driver-state changes were published.

**ACCEPTANCE:** native timed soak **PASS**; visual soak completeness **FAIL**; graphics fidelity **UNVERIFIED**; stable 30 FPS **FAIL**; player-driven actor motion **UNVERIFIED**; production release **BLOCKED**.
