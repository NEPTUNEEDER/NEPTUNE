# R1350–R1400 — PSO stall identities and exact-quad prewarm native evidence

Observed on native Windows x64 / NVIDIA RTX 4060 / D3D12, **10 December 2026 (Thailand)**.

This is a forensic record, **not** a rendering or performance fix claim. All game runs used the user's single local original game executable, an independently staged **SARC0015 v1 XGameSave copy per run**, the same exact compiled instrumented NEPTUNE executable, the same 1664×936 resolution, shader cache policy, 9 preload workers, 8ms existing first-frame PSO wait policy and 8GiB free-physical-memory guard. We did **not** modify production renderer or default parameters.

## Provenance / build

- Executable SHA-256 `24BBCAB00C84CE01E8AE4BEC6AADBB38BC1D55F2E2E0DCE8DA8E4763E189D86B` at owner-local `E:\NEPTUNE-R1350-PSO-TAP-RUNTIME\NEPTUNE.exe`. The corresponding existing isolated candidate `E:\NEPTUNE-R1330-PSO-WAIT-TAP-CANDIDATE\crates\larp-gpu\src\pipeline\make.rs` SHA-256 `664C9E2F0BA80D84EF393AB245B710E86EBA6C28B7975C24A330E14D89396C88`. Existing R1332 build reported cargo GPU tests **65 passed, 1 ignored**, shader tests **2 passed**, release build completed. This is build/test evidence, **not native-world correctness**.
- Original game SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`; original SARC Save Game Data SHA-256 `67B259C7193159AEB0044A6B1CE918B878FA62918ECE24CAD369FC9D5511EB4E`; original Save Game Header SHA-256 `E6123C837689DCFA49935E57A9D85911C03DA970256A01BD125D12F024612F10`. Original save hashes verified after runs. Paths and game data stay on the owner machine; **no game files are published here**.
- The existing source already supports `LARP_PRELOAD_EXACT_QUADS=1` via `preload_quad_variant` and a persistent record of draw-requested quad-mask keys. It also supports the existing pipeline wait and worker policies. The new **opt-in** `NEPTUNE_PSO_STALL_MS=250` diagnostic logs the `wait_for` PSO key/shaders, route and duration **after releasing pipeline locks**, max 128 events. It does not instrument every possible PSO path.
- Source/runtime identity is pinned, signed staging commands were run, preexisting known-good R1310 binary was preserved. No unreviewed reference-source import, license migration, sweeping LARP-to-NEPTUNE API rename or production merge.

## Native runs — exact observed outcomes

| | R1350 speculative | R1380 exact | R1400 speculative reverse control |
|---|---:|---:|---:|
| Native process PID | 12260 | 16992 | 16520 |
| Native process wall time | 342.667 s | 126.292 s | 490.107 s |
| Native Win32 exit code | 0 | 0 | 0 |
| Close reason | RESOURCE_GUARD | RESOURCE_GUARD | RESOURCE_GUARD |
| 575-second native soak | **FAIL** | **FAIL** | **FAIL** |
| Exact quad mode | off | on | off |
| Listed pipeline creations | 83,617 | 83,617 | 83,617 |
| Quad-mask variants prewarmed | 13,732 | **483** | 13,732 |
| `NEPTUNE_PSO_STALL_ID` events ≥250ms | 66 | 0 | 10 |
| GPU Present watchdog ≥1s | 5 | 2 | 2 |
| Stall watchdog ≥3s | 2 | 0 | 0 |
| Pipeline-drop reporting windows | 4 | 1 | 2 |
| CPU prep P95 | 27.9 ms | 25.9 ms | 22.7 ms |
| GPU graphics queue P95 | 41.09 ms | 32.90 ms | 36.27 ms |
| MIP missing/frame P95 | 34.4 | 122.23 | 42.4 |
| GPU graphics queue P50 | 29.65 ms | 1.39 ms | 1.57 ms |
| Screenshots hash-verified | 13/13 | 3/3 | 21/21 |
| Memory census hash-verified | 9/9 | 5/5 | 12/12 |
| stdout/stderr hash-verified | 2/2 | 2/2 | 2/2 |

The R1380 and R1400 graphics P50 values are **strongly contaminated by menu/loading** and are not gameplay GPU optimization metrics.

R1350 state SHA-256 `7999AC6535A0A88D9E2FC20031B1D84E96080F1FB77A648F9AE81115413B116B`; R1380 `7F29938B6766EAC54D3DF50CAF93B4CE0872DC33795490456087F194A92D2855`; R1400 `577F5AD074D5A2E448A6198D61B4B69B2ACD175A9399A142D1885BB93C82AF13`.

**Runner transport boundary:** R1350 and R1400 remote coding-tool invocations returned `tool failed internally` and **no signed launcher terminal receipt**. Windows process creation, PIDs, identity, hashed output, native exit and close reason were observed independently. Neither game was relaunched after the uncertain tool outcome. R1380 returned a signed command `observed_failure` exit 1 with `R1380_MEMCENSUS_LATE_COVERAGE_FAIL`, because the native session stopped early despite native cooperative exit 0.

## Slow PSO identities / bounded proof

At R1350 **frame 3842** there were **41** of the **66** parsed ≥250ms waits; **59 unique PSO keys** overall; total 19 `title_make` and 47 `worker_wait`. Same frame generated watchdog reports at 3s and 9s.

Observed individual identities:
- `d95690d0963a3103b9b59183ee7624cf`: `worker_wait` 1746 ms; mesh `903776ba469c8bac`, pixel `47ec43235084505f`.
- `7e8ac42c301540aed279377e2bf25823`: `title_make` 1481 ms; mesh `df4b2c7798c14c90`, pixel `d9fcb8a4425fc59b`.
- `138cadf23fe098c259b1f610f54f6ba0`: `worker_wait` 1466 ms.
- `180594e6f9b48acf97dc07e60610bdbe`: `worker_wait` 1351 ms at frame 4358.

**Do not sum waits across different threads**; waits overlap. PSO makes/waits correlate with long CPU submission gaps but the collected samples do not prove one pipeline caused all 9s of stall. Do not shorten mandatory waits or drop draws to inflate FPS; first demonstrate correct rendered outputs.

## The 3R opportunity and the confounded A–B–A

R1350/R1400 source-side heuristic queued 13,732 quad variants because one recorded variant in a target set can cause **speculative** variants sharing the target set to prewarm. In R1380 exact mode the already recorded 483 draw-requested keys alone were prewarmed. Thus **13,249 fewer speculative quad variant prewarm tasks (96.48% of that category)**, measured in the **native runtime startup log**. This is **not** a claim of 96.48% of all shader compilations, nor that these variants will never be required by future draws. Alpha/quad mask fade correctness at first use is **unverified**.

**Critical image/scene counterexample to naive FPS comparison:**
- R1350 Win32 PNG T105 SHA-256 `A7D6D1AD54561B3270C3E016BBF6C942F2BA312F71D117F58020B6785A454B41` is only a dark loading/menu-like screen with overlay; a 30 FPS readout here is not gameplay.
- R1380 Win32 PNG T105 SHA-256 `C1F9186DF7E6178B0829145B7746DE6CBD6CF45DA96BE74775804BDC82619FC1` is visible **3D nighttime waterfront house** with low framerate; this shows in-world progress by T105 but does **not** prove exact-quad caused it.
- R1400 at wall T210–223 had a minimized window (ICONIC=1, rect 160×28 at -32000). Its T240 Win32 PNG SHA `72478994D4BDB80C03AE78296733D8DF975A857A846E2A3A424E66ADF4DB6BDC` [see exact source receipt; spacing in this human-readable line is not a digest] showed **brightness-calibration menu**, capped 30 FPS, GPU busy 5%; do not treat as gameplay.
- R1400 T300 screenshot SHA-256 `4D4D9540060E3FAC80B44A5740B5266DE132003C9B0854CDDC017511BB4EC7B0` shows real 3D character in a bathroom. A process wall-time sample is **not** a 575-second in-world gameplay soak. The existing sticks-only GameInput script does not include the A/start/menu confirmation button, so menu progression and actor input-to-motion causality cannot be attributed to that script alone.

**R1400 matched-scene status: FAILED.** The reverse control experienced different UI/window states and cache history. Same executable/save source is insufficient for matched load and gameplay. R1380's early RAM-guard exit may coincide with earlier world entry and earlier memory allocation.

## Memory-census finding

On native world-relevant sampling, committed memory by class:
- R1380 T120: `host_writecombine` 6,342,377,472 B; `guest_private_under_1tib` 4,709,634,048 B; `host_private_large` 2,967,756,800 B. Census SHA `AF3594BFD50FA732A0E17EF47E9FD2015E0E84B68439ECDA331C0CDE08135739`.
- R1350 T300: `host_writecombine` 6,417,772,544 B; `guest_private_under_1tib` 4,630,843,392 B; `host_private_large` 3,479,920,640 B. Census SHA `9B2D83B4AB5EEE2FB7D6E1988E5585C9BE2A3F3341BF778C1A85DFF0D5369633`.
- R1400 T300: `host_writecombine` 6,445,821,952 B; `guest_private_under_1tib` 4,716,163,072 B; `host_private_large` 3,597,979,648 B. Census SHA `7D49818F25008CE11CC52773B308014F8FFBFBF8C63848EEAA02105F28F1F2C4`.

These are **process committed-memory classifications**, not resident VRAM nor direct proof of memory leaks. The ~6.4GB write-combined class persists despite eliminating speculative quad prewarm. Review existing `wcheap.rs`, `hostmem.rs` and actual lifetime/reference owners before memory budget changes; preserve correctness and live resources. Do not create a second governor.

## Fresh independent acceptance check

Reused exact-hash-verifying R1370 contract and created:
`E:\NEPTUNE-R1410-R1380-R1400-FORENSIC-VERIFY.ps1` SHA-256 `4A4AA64F97E0733758BA7B64614AC0C10B33AFFE5748FB1CFD6B9A93D2BC6B7F`. It pins native output state, tested EXE/source, game/save, SARC provenance, runner SHA, process PID/exit, all present screenshots and census hashes, logs, worker count, quad policy and quantified PSO counts, and parses CPU/GPU/MIP/PSO raw data. Signed execution receipts:
- R1350 verifier: `a5562b25638f41e73086ea18` (verified).
- R1380 R1410 verifier: `a40440eb3dee065aa7bef17c` (verified).
- R1400 R1410 verifier: `6157d570c2622b827f1ee4d4` (verified).
- **Negative test** supplied an invalid state SHA-256; verifier returned **exit 1, `STATE_SHA_MISMATCH`** with signed receipt `bc88d3394ea7226f4e1e4318` (verified). This test checks a real failure gate, not just a pass label.

Owner-machine private cumulative gameplay receipt (not pushed to GitHub):
`D:\Projects\NEPTUNE\private-evidence\NEPTUNE-GAMEPLAY-RECEIPT-R1350-R1400-20261210.TXT`, SHA-256 `50BFF6AC6FE2BBC3AB095753A4926F2ABCF4175F2362A57A029A359890E1D640`; signed coding write receipt `0e7f8e9856e289919fc18df2` verified. Read-back hash verified.

## Engineering decision

1. **Do not make exact-quad default yet**: the preload reduction is real, but unrecorded fade variant behavior, matched visual parity and in-world stable frame times are unverified.
2. **Do not make four preload workers default yet**: R1330 versus R1310 looked promising for 1s/3s stalls but had nonmatched state/cache and no stable FPS proof. R1350/R1380/R1400 held worker count constant at nine to isolate preload mode.
3. **Fix test comparability at the boundary:** a deterministic, instrumented, *visually confirmed* world-entry gate, no unintended calibration/menu state, same camera/time/weather/input, no minimized window, cache snapshot/identity, and measure a 575-second **in-world** soak rather than raw process-wall runtime.
4. Once comparable, capture both native window PNG and existing GPU readback for the vegetation alpha/quad-fade purple fringe. Do not clear all aliased resources blindly and do not drop draw/dispatch to meet FPS.
5. PSO key correlation now exists: use real repeated PSO identities and prewarm cache hits as a scheduling criterion, not a new compiler framework. Separately classify material WC memory ownership and MIP cache capacity re-demand. Wave64 compute PSO coverage outside the 2 passed targeted shader tests is UNVERIFIED.

**Verdicts:** native 3D GAMEPLAY OBSERVED; native 575s SOAK FAIL (all three); world 575s gameplay soak NOT OBSERVED; FRAME_PACING FAIL; RENDER CORRECTNESS / vegetation fringe parity UNVERIFIED; PSO key trace VERIFIED; 13,249 speculative quad prewarms eliminated OBSERVED; PRODUCTION RELEASE BLOCKED. No source merge or production default change. Known-good rollback retained.
