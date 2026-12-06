# R360A — Native title GameInput script and window witness

Snapshot: 2026-12-06 Asia/Bangkok. Category: INVESTIGATION. This is an original, source-bounded evidence report, not a game binary, screenshot, or claim of interactive gameplay.

## Immutable execution identity

- Isolated owner-local GPL-derived Victory source checkpoint `eca6ec6181ef1a9ac4c363f06f2ef85ce53f6f7b`, unchanged code from the R356C source baseline (ledger-only ancestry).
- Pinned `D:\Projects\NEPTUNE\bin\R356C\victory.exe` SHA-256 `4784F9001FF0568C1225AB1F811FA4158A187C1F9AE9CD58A2BDA447E2E82B16`.
- Owner-authorized input title `GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe` SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`, checked unchanged.
- Source `crates/victory-hle/src/modules/gameinput.rs` SHA-256 `21489D31DDD5721D5B9B484B92FAE57720235DB495A6F1CEFD465AE3FAD1C19F` at the pinned input implementation. GameInput `VICTORY_KEYS=35:Enter` maps VK Enter 0x0D to Xbox A button 0x4 in the diagnostics host input path. Source mapping is **not** a title-consumption witness.
- Native machine: Windows x86-64, NVIDIA RTX 4060, D3D12. A physical Xbox 360 Controller for Windows device was listed during setup.
- Execution script `D:\Projects\NEPTUNE\tools\R360A-OWNER-SCRIPTED-A35.ps1`, SHA-256 `6B56CB5E5131969CEF15D9AD361BF6D82CBB23DAC27A2D9D84BDF775C1C470B7`.

## Actual bounded title execution

- Signed coding command `powershell_script`, execution nonce `360a360a360a360a360a360a360a360a`, timeout 240000 ms.
- Authenticated receipt ID `df6b7dfd66207dbcfd0023ae`, SHA-256 `ae6ca509a156d232d578151914ba8a2607d9e2c2a7f84185e49429b8540d35b1`; the DEADBYTE MCP independent receipt verifier returned `ok=true signature_valid=true` in this session.
- Actual native PID344, start `2026-12-06T09:09:43.5853131Z`, end `2026-12-06T09:11:33.5778917Z`. Process exit0, `CLOSE_REASON=TIME_BOUND`, `WM_CLOSE_ACCEPTED=1`, no RAM guard. Original title hash preserved.
- Opt-in one-shot diagnostics input scripted as Enter / Xbox A button for 200 ms after input-start. This verifies configuration and runtime source injection logic, not delivery to the title.
- `VICTORY_PRESENT_PLANE=1`. Backbuffer/source frame2048 PNG SHA-256 equal byte-for-byte: `EA1ACA0A70C5B4AE0B74053C2ECEAC32422185076D201C5C84DB155EE08FB89B` at 1920x1080.
- The runtime held frame2048 on its presentation path for 1,500 ms, between `2026-12-06T09:10:54.5039741Z` ready marker and `2026-12-06T09:10:56.005302Z` hold completion. During the hold an external desktop observer saved the owner-verified foreground HWND image at `2026-12-06T09:10:55.1916181Z`. The native window had 3,176 nonblack samples of 3,182 and 663 unique ARGB colors on its sampled 1834x1032 dimensions. The 1920x1080 GPU selected source had 3,255/3,256 nonblack samples and 738 unique ARGB colors.
- `PrintWindow` returned 1 but its image write UTC `09:10:56.1786491Z` occurred **after** the hold. This is not an exact-frame parity witness. Source/backbuffer matching does **not** prove same-size window pixels, and the native window/selected source dimensions differ.
- Command line reported exit0 and elapsed 112,017.231 ms. A single nonblack native window was observed during the frame hold. World scene, gameplay, title-accepted Enter, interactive control, complete compositing parity and sustained FPS are **NOT TESTED or UNKNOWN**.
- GPU worker shutdown reported `MADE=222 LOADED=200 STARTED_EARLY=1494 abandoned=1072`. These are pipeline counts, not observed title draw-use or performance.

## Negative control and proof gap

One previous plane-1 frame without controlled scripted input differed in coarse pixel samples. But run timestamps, loading phases and view control were not matched. Therefore a visible change after an Enter script is **not sufficient** to prove the title consumed input. A diagnostics-only host-pad delivery counter and matched timed no-input control must be compared before making causal claims.

Raw private evidence remains at `D:\Projects\NEPTUNE\private-evidence\R360A-OWNER-SCRIPTED-A35-20261206`. Its screenshot data was not readable under the available Host paged-read policy; a denied read was not bypassed. Only source-bound numeric receipt findings were published.

## LARP research boundary

Owner-local `ref\larp` is a GPL-3.0-or-later research source. A separate isolated LARP GPU PSO cold/warm fixture already proved cold PSO creation, warm cached blob loading and matching 64-u32 readbacks on physical RTX 4060. Signed coding receipt ID `8874b8a12613406e718c613f`, SHA-256 `fbf6909913166059ee7f87c3e6be2f359d487862a74dfcb5b2658d03a634ed02`; independent receipt verification returned `ok=true signature_valid=true`. **NEPTUNE runtime integration and title performance benefits remain NOT TESTED.** Do not copy LARP or Victory code into public main without preserving copyright/license and attribution.

## Change, regression and rollback

Changed publicly: documentation only. Private executable, title, caches, screenshots, and source patch are not published. Protected R50 remains unchanged.

Native title process and window witness: PASS under the bounded experimental configuration. Title input-consumption proof: UNKNOWN. Gameplay: NOT TESTED. Long-session stability: FAIL in separate R358/R359 guarded tests.

Reproduction uses pinned owner-local R360A script, preconditions and private assets; do not publish those assets. Rollback to R356C unchanged artifact. Public report can be reverted through a normal Git revert commit, never a force push.

Next safe action: finish the isolated diagnostics-only R361 input-delivery witness, run its negative mapping test and build an independently hashed R361 EXE. Only after its native title result may a controlled-input gameplay claim be considered.
