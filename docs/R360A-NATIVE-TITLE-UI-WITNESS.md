# R360A — Physical Windows title UI and Present witness

Date: 2026-12-06 (Asia/Bangkok)  
Stage: INVESTIGATION  
Public target: NEPTUNEEDER/NEPTUNE, `main` is the original bounded `neptune-pe` fixture runtime, **not** the owner-only GPL-derived executable used in this test.

## Verdicts

| Boundary | Status | Exact observation |
| --- | --- | --- |
| Native Windows title launch | PASS | Win64 process PID344 ran the owner-authorized title, and exited cooperatively |
| Game title UI rendered to native window | PASS | Foreground-owned 1834x1032 screen capture visibly shows the game's **Terms & Policies** UI with controls, text and HUD |
| Selected GPU source → swap-chain back-buffer PNG parity at frame2048 | PASS | The two captured 1920x1080 PNG files are byte-identical by SHA256 |
| Synchronized foreground window witness | PASS | Frame2048 held for 1500ms; screenshot capture start was inside hold interval and foreground owner PID matched |
| Full pixel-exact source → window parity | NOT TESTED | Window capture dimensions differ from GPU source; no aligned full-image pixel comparison |
| Scripted player input capability | PASS (bounded) | Existing runner requested one scripted Enter at 35s; subsequent visible title UI does not by itself prove every input contract |
| Acceptance of title Terms of Service | BLOCKED | Screen is a Terms & Policies agreement. No autonomous acceptance of legal terms was performed |
| World gameplay, world FPS, 240s stability, production compatibility | NOT TESTED | The witnessed screen is a menu, not gameplay |

## Pinned inputs, exact execution

- Owner-local source commit recorded by runner: `eca6ec6181ef1a9ac4c363f06f2ef85ce53f6f7b` (later ledger-only commit `29adeb591b2d81efb91b888460cb4cc3ee39ab1d`).
- Original Victory executable: `D:\Projects\NEPTUNE\bin\R356C\victory.exe`, SHA256 `4784F9001FF0568C1225AB1F811FA4158A187C1F9AE9CD58A2BDA447E2E82B16` as pinned in state and previously verified.
- Guarded owner runner: `D:\Projects\NEPTUNE\tools\R360A-OWNER-SCRIPTED-A35.ps1`, SHA256 `6B56CB5E5131969CEF15D9AD361BF6D82CBB23DAC27A2D9D84BDF775C1C470B7`.
- Game SHA256 before/after the run: `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`; executable unchanged.
- Console profile: Series S. Runtime flags: `VICTORY_PRESENT_PLANE=1`, `VICTORY_BACKBUFFER_WITNESS=1`, `VICTORY_WINDOW_WITNESS_FRAME=2048`, `VICTORY_KEYS=35:Enter`.
- PID344 start `2026-12-06T09:09:43.5853131Z`; exit `2026-12-06T09:11:33.5778917Z`; `CLOSE_REASON=TIME_BOUND`; `WM_CLOSE_ACCEPTED=1`; `EXIT_CODE=0`. The 12 GiB private-bytes guard **did not trigger** in this bounded run.
- Last nominal watchdog sample 90.125: `PRIVATE_BYTES=7395147776`. The `SAMPLE_SECOND` field is nominal 125ms ticks, **not exact elapsed wall seconds**.

## First witness boundary

1. `frame-2048.png` captured at `09:10:54.502032Z`.
2. Native frame2048 marker file appeared. Runner recorded `MARKER_DETECTED_UTC=09:10:54.6193231Z`.
3. Foreground native window capture started `09:10:55.0152166Z`. The registered Win32 window PID matched the owner title PID. The 1834x1032 screen capture is the actual foreground title window.
4. Native queue reported `frame=2048 before=2048 after=2048 held_ms=1500 concurrent_present=false` at `09:10:56.005302Z`.
5. The source and back-buffer PNG both have SHA256 `EA1ACA0A70C5B4AE0B74053C2ECEAC32422185076D201C5C84DB155EE08FB89B`; both are 1,763,739 bytes.
6. At frame1024, source/back-buffer PNG hashes also match `BDEB1DFC97EE3202695B2FF83AF4E5620A2BD4C679854D757F443ECA50171286`.
7. A direct visual inspection of the actual 1834x1032 captured native window (private PNG) identified a **Terms & Policies** screen with privacy and terms text, a Confirm control, and FPS HUD. This is game UI, **not open-world gameplay**. It is not a claim that title data reached a gameplay scene.

The window screenshot differs in resolution and chrome from the GPU capture; it is not valid to claim byte-identical **window** output from the GPU PNG hash alone. The image shows a point-in-time FPS HUD, not an FPS distribution.

## Private file evidence, never publish images or game-derived data

All raw sources are owner-only under:

`D:\Projects\NEPTUNE\private-evidence\R360A-OWNER-SCRIPTED-A35-20261206`

| Private artifact | SHA256 |
| --- | --- |
| `state.private.txt` | `449FC3C5134EB90508829F043DE9897608053132DA99DADE1DEF7B77BFBEBAB0` |
| `window-screen.png` | `765BA528385FB25586B4ED2651020AB6BB95180FEB757A34CF2BC7C717A353C4` |
| `window-print.png` | `944D0768F43AF538EEF254050D076E946A3FA87018EC4A7A7CCDED619EA33D36` |
| `capture/frame-2048.png` and `capture/frame-2048-backbuffer.png` | `EA1ACA0A70C5B4AE0B74053C2ECEAC32422185076D201C5C84DB155EE08FB89B` |

A small derived owner-private review JPEG was made for **local visual inspection only**:
`review-window-800x450.jpg`, SHA256
`2A1177B6D158846B84E71D7677D3A81F301970EA3EFA7775FBEEB761D722E839`.
Neither original nor derivative screenshots are committed or uploaded publicly.

## Divergence, limitations, next safe action

```text
DIVERGENCE STATUS: BLOCKED
EVENT: native title menu after scripted Enter at 35s; Present frame2048
SUBSYSTEM: player progression beyond initial game UI
EXPECTED: world gameplay after completing any owner-required user/legal steps
ACTUAL: native foreground Terms & Policies menu, no world scene
FIRST DIFFERENCE: owner acceptance / further player progression NOT OBSERVED
REPRO COMMAND: private owner runner R360A-OWNER-SCRIPTED-A35.ps1 (output path one-use)
ARTIFACT: private-evidence/R360A-OWNER-SCRIPTED-A35-20261206
REGRESSION TEST: NONE for full gameplay; synchronized GUI capture verified
```

R358/R359 separate long-soak failures remain **FAIL**. R360A is a shorter, different-input session and does **not** demonstrate a memory fix. Its time-bound exit0 does not establish long-session stability or any average/percentile FPS.

No owner legal agreement was clicked or submitted in this investigation. Do not automatically click `Confirm` on the owner's behalf. Before a next real gameplay run, the owner must personally complete any required title agreement.

Rollback: documentation-only public branch; preserve all owner-local source, GAME bytes, protected R50 and native executable. The original public main remains source/license isolated. Production release ETA: **UNKNOWN**.
