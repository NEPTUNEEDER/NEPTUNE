# R513 native 936p experiment — long-run GPU removal and frame pacing

Date: 2026-12-07. Scope: owner-local Windows x86-64 native game compatibility experiment. **This is research evidence, not a playable/production release.**

## Exact test configuration

| Property | Observed or pinned value |
| --- | --- |
| Runtime | Experimental R506 `NEPTUNE.exe`, SHA-256 `87a97057a5f06ed349cf7b6141854c5ee7b0d419773ce6d50222580daa4b3cde` |
| Protected title executable SHA-256 | `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993` |
| Source worktree HEAD reported by strict runner | `85036fc0e766f5608061cb437ff02b21189ef74d` |
| Console and streaming budget | `series-s`, 2500 MB |
| Pipeline preload workers | 12 |
| Pipeline wait override | unset |
| Frame rate cap | 30 |
| Driver GPU diagnostics | DRED requested |
| Upscaler | off, native TAA2 fallback |
| Shader source | Existing compiled DXIL cache and replacement manifest, unchanged as an input |
| Input | Process-time GameInput pad-slot-0 script, SHA-256 `cad0135833e26853b088c6b4fb9692b560491f2f52970df86137861c52f88dde` |
| Requested resolution | **`LARP_RESOLUTION=1664x936`** |

This experiment exposed a real configuration defect in the earlier R510/R511/R512 scripts: `LARP_RESOLUTION=1080p` is rejected by the R506 settings parser and produces the log `settings: LARP_RESOLUTION=1080p is not a value this option takes, not used`. A valid value is `1920x1080` or `1664x936`, not an alias such as `1080p`.

For R513, the title printed `resolution the title's output size this run: 1664x936 from LARP_RESOLUTION`; the title settings apply also confirmed the change from default 1920x1080. Raw PNG IHDR for the 240-second native-window capture measured 1664×936. This proves the selected output resolution **was actually used**, without claiming an FPS improvement from the resolution change.

## Native process and strict outcome

The R513 hash-pinned owner-Windows script was launched through DEADBYTE-MCP. The **remote command transport returned an internal error**; this is not a successful long-command receipt. The native process was separately observed running with PID 6184, producing owner-bound PrintWindow checkpoints through 573 s, and exiting with a complete state and SHA-256 digests.

| Check | Observation |
| --- | --- |
| Scheduled wall bound | 575 s |
| Observed wall duration | **577.721 s** |
| Last image checkpoint | **573 s**; actual Windows window PID 6184 |
| Stop request | `TIME_BOUND`, cooperative `SC_CLOSE` accepted |
| Native exit code | **-2005270523 / 0x887A0005** |
| Exact strict soak verdict | **NATIVE_EXIT_NONZERO — FAIL** |
| Original game SHA-256 after test | unchanged, verified |
| State SHA-256 | `6b1baae34416c161cd8ed445b27cdf0213fa4cc8573c5fdb68dc9ffcc167994d` |
| Standard error SHA-256 | `bd9ff1b5700e6f97fdb24902adde1fc202c7b4a6351f8f884e093ab9ac10df06` |
| Standard output SHA-256 | `df131a945e56b37f63678579866a675d84c979da458d2832835d701647ea719d` |
| Crash log SHA-256 | `498ee2c9278af60bca2ffec6d8f2aa8f38bcd8ff80f528e33e76c31485ad97df` |

The last normal Present statistics were timestamped `2026-12-07T12:19:31.509Z`. The first matching GPU-device-removal warning was at `2026-12-07T12:19:32.147Z`, **575.738 s** after the native start, close to the 575 s requested stop; final process exit was `12:19:34.403Z`. The diagnostic indicated 2 submissions started with one still outstanding and no useful DRED breadcrumbs. **Shutdown ordering is a hypothesis, not an established root cause**; a prior live GPU fault or driver pressure cannot be ruled out. A resource-guard stop was not observed for this run.

The image captured at 548 s visually showed a native 3D prison interior from third-person perspective with other characters. It does **not** prove player-controlled movement: the in-process input file was loaded (30 actions, slot 0), but no causal input-to-visual displacement comparison was obtained. Game input code schedules those script commands by **seconds since process creation** and logs action execution only at debug level. **Player-controlled gameplay receipt remains UNVERIFIED.**

## Frame pacing and memory — raw-log audit

All timing values are parsed from exact-hash owner-local raw stderr. There were **107 paired Present/FPS windows** and **one additional unpaired FPS record** during a multi-second stall; the audit reports the unpaired record explicitly, rather than silently omitting it. High-draw windows below are those with >500 draws/frame and zero pending host PSOs. This is a workload proxy, not a guarantee that the scene is user-controlled.

| Metric | R513 |
| --- | ---: |
| High-draw windows | 93 |
| High-draw FPS P50 | **24.9 FPS** |
| High-draw FPS P05 across windows | 10.9 FPS |
| Median across high-draw windows of Present P95 | **59.5 ms** |
| P95 across high-draw windows of Present P95 | 134.6 ms |
| Worst longest Present gap | **9771.9 ms** |
| High-draw windows with longest gap >500 ms | 14 |
| High-draw windows with longest gap >1000 ms | **10** |
| High-draw windows with Present P95 >50 ms | 77 |
| Peak sampled private bytes | **20,331,352,064 bytes** |
| Lowest sampled available physical RAM | **9,923,636 KiB** |

At about 472 s, the host reported a 9771.9 ms Present gap in a 5801-draw window (about 2.0 FPS in that window) while its **CPU preparing** timer reported only ~10.0 ms. There was also an unpaired FPS line reporting 0.2 FPS shortly after. The prepared-work metric cannot explain the full stall; CPU title work, synchronization, driver work, streaming, memory residency, and pipeline time are not yet correlated by frame ID. No single cause is proven.

The final-minute 11 high-draw windows had FPS P50 23.7 and median across Present P95 windows 62.2 ms. **Stable 30 FPS FAIL**, even though many individual frames met or approached the 33.3 ms budget.

The process private-byte sample and the HUD's `RAM` value are different observables. The source's `RAM` label is based on `private_resident()`; do not equate it to process private committed bytes without confirming how the Windows telemetry is collected.

The R513 and R510 runs are **not controlled same-scene A/B**; their initial shader-cache state, exact cinematic progression and other runtime conditions may differ. No performance gain from 936p is claimed.

## Reproducible verifier and negative controls

- Private owner-local runner `D:\Projects\NEPTUNE\private-evidence\R513-936P-R506-DRED12-575S.ps1`, SHA-256 `d88b5213b0ad64514ceac6d8017066895174d407321766f23abb01ca816cefeb`; self-test 7/7 PASS, signed receipt `87eaf7f5806fd0f48f89e18a`.
- Public verifier `tools/r514-r513-verdict-audit.ps1` SHA-256 `9a24d7f3723318cec0370b239c609380dd6c1f6d293fd72b47bab66afc6e0c51`, SHA-pinned to the owner-local logs, stdout, state, and crash log.
- R514 verifier negative/positive self-tests: **10/10 PASS** (7 strict-verdict examples and 3 resolution examples); signed execution receipt `9e887745c56074862b234634`, signature verified.
- One parser counterexample was **actually observed**: the initial verifier wrongly assumed all FPS lines had a paired Present line and failed `FPS_MISSING_PRESENT`. It was repaired with an explicit count of the sole unpaired record; the accepted verifier requires 107 pairs, 1 unpaired record, 93 high-draw windows and exact expected observed metrics.
- The full SHA-checked R514 audit **PASS** with signed execution receipt `f7bc85e81b0ffe4906d497f9`, signature verified. The **verifier passing does not convert the native game test into PASS**.
- GitHub Windows CI invokes only `tools/r514-r513-verdict-audit.ps1 -SelfTest`; it never reads the owner's proprietary title, game data, GPU captures or private logs. This CI can validate the negative controls but **cannot** replay owner-GPU execution.

## Engineering decision and protection

Preserve R458 known-good, the original game bytes, source refs and experimental R506 executable. No NVIDIA driver profile, Scheduled Task or production activation changes. No new optimized EXE built or shipped in this report. Existing NEPTUNE STATUS in-game HUD remains unchanged. Importing new retained resident graphics PSOs without a proven memory budget risks increasing memory pressure and is therefore not merged.

Next order: instrument and isolate GPU device removal during cooperative shutdown; capture tightly paired title-frame, host submit/fence, streaming and PSO activity for the 9.77 s gap; isolate RAM growth; establish an input-action-to-scene-response visual witness; run reproducible same-scene A/B and strict >540 s soak with native exit 0.

**Verdicts: native 3D rendering PASS; R513 575-second strict soak FAIL; stable 30 FPS FAIL; player-controlled gameplay UNVERIFIED; publication-only audit PASS; production release BLOCKED.**
