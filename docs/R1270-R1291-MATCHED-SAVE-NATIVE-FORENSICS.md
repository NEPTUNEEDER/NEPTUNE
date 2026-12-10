# R1270 and R1290/R1291 — Native stall, matched-save alias experiment

2026-12-10 Thailand | NEPTUNE Win64 D3D12 RTX 4060 | **docs only / no production mutation**

This is a **continuation** of [R1240/R1260 native alias re-demand forensics](R1240-R1260-NATIVE-ALIAS-REDEMAND-FORENSICS.md), not a fresh implementation or a second test framework. Reuses the same R1235 executable, existing GPU capture, XGameSave provider, MIP re-demand tracer, memory census, and bounded shutdown guards.

## Native identity and original files

- Executable: `E:\NEPTUNE-R1235-WAVE64-LDS-RUNTIME\NEPTUNE.exe` SHA-256 `AC487CD460DFF29F496FC0F17BE7952A6E25415CFA90BD14907DAF871E0767BB`.
- Game: `D:\Projects\NEPTUNE\GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe` SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.
- User original Save Game Data SHA-256 `67B259C7193159AEB0044A6B1CE918B878FA62918ECE24CAD369FC9D5511EB4E`; header SHA-256 `E6123C837689DCFA49935E57A9D85911C03DA970256A01BD125D12F024612F10`. Independently rehashed unchanged after these runs.

## R1270 — real 575-second target, resource guard stopped at 470.258s

- Native PID `7056`; wall `470.258s`; `RESOURCE_GUARD`; cooperative native exit `0`; **575s soak FAIL**.
- State SHA-256 `4C056752872E060EB64B2B6A90B43F361C38785164A51C0CD8AB31F67B3BEF57`; stderr SHA-256 `F3434116F165B87BDB2CB4FC94EA7BB8FCD619EADC0769BF19D4C52A53DE04AC`.
- 24 Win32 checkpoint images, 11 external Win32 memory census samples. Native visual sequence T145 dock, T180 walkway, T210 dock, T270 water/swimming, T300 walkway. This shows gameplay-world progression, not input-to-actor causality. Read-only image derivative `E:\NEPTUNE-R1294-R1270-CHECKPOINT-VISUAL-FORENSICS-20261210\R1270-T080-T300.jpg` SHA-256 `91B0927EDE188E9A964341B5B1AAD9F8D5546F3EB28BA99CF55A5086974A666A`.
- `LARP_STALL_S=3` is the pre-existing watchdog threshold (three seconds without a newly begun frame), **not** an added three-second sleep in title execution. Longest reported inter-present spike was 1875.1 ms, so zero watchdog messages is not zero stutter.

| R1270 reporting-window metric | Measured |
| --- | ---: |
| FPS P50 / host windows | 18.6 / 89 |
| Heavy FPS P50 (≥6000 draws) / heavy windows | 14.3 / 29 |
| CPU prep P95 | 26.4 ms |
| Graphics queue P95 | 39.53 ms |
| Missing MIP/frame P95 | 43.20 |
| Pipeline-drop reporting windows | 4, all with zero PSOs currently compiling |
| Last rolling 60s 1% / 0.1% low | 2.696 / 1.083 FPS |
| Observed inter-present ≥50ms | 3841 / 8755 |
| MIP re-demand cumulative cache-cap | 9523 |
| MIP re-demand bounded history lost | **33134** |

**Interpretation:** the 4096-entry eviction-name history loses older candidates, so 9523 is not all underlying re-demands, and re-demand is not confirmed disk I/O. Missing-pipeline draws occurring without an active compile queue cannot be resolved by indiscriminately increasing shader precompilation alone.

## R1290/R1291 — same pinned v6 XGameSave initial content, DIFFERENT later scenes

Both copied **the same post-R1210 v6 snapshot** to separate, fresh isolated XGameSave roots. Original user save was never modified. Both copies initially verified as:

- Blob `0` SHA-256 `21CF976F5E3996F2EE12FDD530EA204E7CF247BFDAE022DB91029AA06A18EE47`.
- Blob `1` SHA-256 `385399EFA9145B4D7EAC8B2F566BA8F5B099601E8C4BEB28634C345C03E5AE33`.
- Manifest SHA-256 `523658B4BEA6B6B94F8D5051D284DA6C95C242652C0A160D850DB7EFABD362BE`.
- Neither isolated save had progressed past `v6` after test; scripted movement was **disabled** in the experiment.

Both requested **140-second visual diagnostics**, not a substitute for 575-second soak. The exact native executable, resolution, and capture mode were reused. The chosen difference was `LARP_ALIAS_SHARE=1` (R1290) versus `0` (R1291). **Actual world positions/timeline diverged**, so this is not matched-scene or controlled FPS A/B.

| Observation | R1290 alias ON | R1291 alias OFF |
| --- | ---: | ---: |
| Native wall | 100.870s | 143.051s |
| Shutdown | RESOURCE_GUARD | TIME_BOUND |
| Native process exit | 0 | 0 |
| Runner exit / short diagnostic | **1 / FAIL** | **0 / PASS** |
| Failure if any | `R1290_REDEMAND_TRACE_NOT_PROVEN=0` | none |
| State SHA-256 | `65CCBDE25FAB188FC38FF70FA4B1EC01A64770E45F6E8DE9CD40F0E2B45C56E9` | `B050CF570BAFB51D37940E68A9E42C526BBFEDE478442D1DAB6EDD66409ED99A` |
| Win32 PNG state-pinned SHA-256 | **2/2** | **4/4** |
| Census state-pinned SHA-256 | **4/4** | **5/5** |
| stdout/stderr pinned SHA-256 | **2/2** | **2/2** |
| D3D12 GPU copy PNG valid signatures | **151/151** | **170/170** |
| Host FPS P50 | 30.0 | 29.9 |
| CPU prep P95 | 19.0 ms | 17.7 ms |
| Graphics queue P95 | 33.94 ms | 33.27 ms |
| Missing MIP/frame P95 | 168.77 | 78.65 |
| Pipeline-drop windows | 2 | 2 |
| Last DXGI usage / budget MB | 5156 / 7188 | 6160 / 6878 |

R1290 state includes an **inherited incorrect `RUN_TYPE=...ALIAS_OFF...` text label**. It is not sufficient provenance of the actual switch; the exact source runner and `UPSCALER_POLICY=...ALIAS_SHARE=1` state value establish explicit alias-on configuration. Correct this label in any new runner, do not retrospectively mutate signed original execution receipts.

R1290 log did not contain the redemand tracer's branch-start message before early resource guard. The runner correctly failed its strict tracer contract; absence of that message is **not proof** that the title failed to launch. GPU readback from its late frames shows nighttime harbor. Its Win32 T30/T80 checkpoints show loading screens.

R1291 passed **only the 140s time-bound lifecycle** and reached outside shops and nighttime streets/vehicle. Its latest rolling 60-second frame summary is 18.724 FPS, low1 1.553 FPS and low0.1 0.670 FPS: **pacing still FAIL**. R1291 last observed re-demand cumulative cap393, reserve126, history lost1061. R1290 stage ran less time and did not reach comparable images.

Raw stderr SHA-256 R1290 `81725E7A29CFCB1E712091A9740863093B7DB859F95F793860B3E438BC1619E4`; R1291 `46FFC09401018186674A529610224536B05530D3239B7558E0B134B0AEEC27DB`.

Read-only side-by-side owner-local:
`E:\NEPTUNE-R1296-MATCHED-V6-VISUAL-REVIEW-20261210\R1290-R1291-COMPARISON.jpg` SHA-256 `DA84395745F8B8331D75704F0FF54AE123A42E698C58D5946AA25733354A3D0F`.
R1290 GPU last is a marina; R1291 GPU last is a car on urban road; R1291 Win32 T105 is outside shops and T125 a car. **There is no matched vegetation edge across both captures, so magenta/yellow fringe repair remains UNVERIFIED.**

Native D3D12 capture `crates/larp-gpu/src/capture.rs` halves its **source texture dimensions**, not necessarily the requested Win32 window size. Example from R1260 actual PNG IHDR: Win32 T145 **1664×936** while D3D12 pre-Present frame3207 **1920×1080**. Follow `host.rs` present and swapchain backbuffer transitions when reconciling. Full-resolution forensic patch R1293 was prepared separately but **not applied or built**; no production source edits.

## Public independent report (hypothesis, not NEPTUNE proof)

[larpcity/larp #1816](https://github.com/larpcity/larp/issues/1816#issuecomment-7565722049), Dec 9 UTC: another tester reports the rainbow fringe disappears after 28min with `LARP_ALIAS_SHARE=0` on an RTX3070, at a reported ~750MB extra VRAM. This supports the experiment but not root cause on NEPTUNE. Missing aliasing synchronization / stale reused texels remain hypotheses; do not clear whole heaps blindly or drop rendering correctness to save FPS.

## Acceptance and next discriminating experiment

- Keep existing native game, save, shaders, known-good runtime, and resource guards.
- To test edge repair, capture the **same camera orientation / water foliage silhouettes / lighting and render-target resolution** on both alias modes; use frame-identical GPU readback or aligned captured transforms, and record PSO/resource lifetime plus DXGI residency.
- Separate frame pacing from visual A/B. P95 graphics queue >33.33ms, low1/low0.1 FPS fail, and mip re-demand with history loss require measured causality.
- No production alias default change. No source merge or release.
- Signed private receipt *not uploaded* `D:\Projects\NEPTUNE\private-evidence\NEPTUNE-GAMEPLAY-RECEIPT-R1291-20261210.TXT`, SHA-256 `57905BDEC076173E04BDE2F4A64E02CC8E7F90217A65CFF68166A5F5236D99CD`, signed write receipt `712a3d8e7c34e92fd65953a4` verified and readback checked.

**R1270 575s soak FAIL | R1290 diagnostic FAIL | R1291 140s lifecycle PASS | Integrity checked PASS | Pixel parity UNVERIFIED | Fringe fix UNVERIFIED | 30FPS stability FAIL | Production BLOCKED**
