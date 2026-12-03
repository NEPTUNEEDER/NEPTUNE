# R307 — Owner-native title process, DXGI Present and offscreen scene evidence

Snapshot: 2026-12-04 Asia/Bangkok. Classification: INVESTIGATION.
Repository: NEPTUNEEDER/NEPTUNE, `main` base `2bbc8cc9d38bab38d6e4abc3c7fdcfc9b5ad1fe6a139b0bd2712a9345bef0c80`.
Physical owner machine: Windows 11 x64 / Intel i5-12400F / RTX 4060, D3D12.
Owner legacy Victory source: `a4d6749a553b1213c7818ca84860781833122ae7`, preserved clean tracked tree at `D:\Projects\NEPTUNE\github-workspace` (branding files untracked, preserved).
This R307 PR integrates **only original public-safe evidence tools and metadata**, **not** the old nine-crate Victory runtime or game binaries. The old Game, R50 and dirty `dev` workspace were not modified.

## Native launch — ACTUAL OWNER TITLE EXECUTION

Previous R304 process-session launch failed with `process arguments exceed profile bounds`. The **exact active signed generation** `v0.15.112-ade9763d37be42d1` was inspected: `powershell` profile uses `-NoLogo -NoProfile -NonInteractive -Command`, `max_args=1`, `max_arg_bytes=8192`, `root_id=local_d` allowed. The old command incorrectly sent several PowerShell argv elements. Reissued the same process-session gateway with **one allowed argument** invoking the original SHA-pinned owner launcher; neither policy nor authorization was changed.

```text
PROCESS_SESSION_ID=c43be2b91cf9aab12a1a4cc73bd9f87ba77b19ff8ded3942307e531f960975af
POWERSHELL_CHILD_PID=20964
VICTORY_CHILD_PID=3252
GAME_LAUNCHER=D:\Projects\NEPTUNE\investigation\R304-GAME-LAUNCH-INFO.ps1
LAUNCHER_SHA256=A40637E6E2BE24F02472837DBB1EE156BCCDC6E9059429794684B9026E598003
SOURCE_COMMIT=a4d6749a553b1213c7818ca84860781833122ae7
RUNNER_SHA256=DE460C1F561D644FC45B01C5AE356B641CC1A2A3E01332A27589B588AC2709C3
GAME_SHA256=E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993
CONSOLE_PROFILE=series-s
TITLE_EXECUTE=1
STARTED_UTC=2026-12-03T18:07:00.2767765Z
FINISHED_UTC=2026-12-03T18:19:53.2464141Z
DURATION_SECONDS=772.970
EXIT_CODE=0
PROCESS_TERMINAL=verified_stop
FORCED_TERMINATION=NO
RUNNER_UNCHANGED=1
GAME_UNCHANGED=1
```

The game process exited naturally. A zero exit status proves no OS-observed process failure at termination, **not gameplay**.
Actual owner-only terminal artifacts:
```text
investigation/R304-EXEC-STATE.private.txt
investigation/R304-EXEC-STDOUT.private.log    SHA256 80A142819DB7EA22B1F989021AA16058DD97359A0734F118E1C1FE84A767AE54
investigation/R304-EXEC-STDERR.private.log    SHA256 9BE1BF53AE3B16940FC6801CCB5CB78EC5A7DB4DA194D37DF979F14CA8D1C7E7
```
Never publish the private logs/screenshots, title executable, proprietary assets or caches.

## Genuine physical per-process PresentMon data

Owner-executed Intel-signed PresentMon 2.5.1, Authenticode Valid/Intel Corporation,
SHA256 `9BEC3083069F58F911E6A512F4806DB51A27BD096103087BC1D05EF54C80A191`.
Its hash-pinned native process exited 0 without terminating PID 3252.
12-second capture (owner-private):
`investigation/R306-GUEST-PRESENTMON-3252.private.csv`,
CSV SHA256 `9BEC8007A45366F7658528EF1FA95CB0CC829578283A6C14DA242C73C2B6D19B`.

```text
PRESENTMON_ROWS=357
PID=3252
FOREIGN_PID_ROWS=0
POSITIVE_PRESENT_INTERVALS=357
POSITIVE_DISPLAY_INTERVALS=357
POSITIVE_GPU_BUSY_SAMPLES=357
MS_BETWEEN_PRESENTS_P50=33.3308
MS_BETWEEN_PRESENTS_P95=33.8771
MS_BETWEEN_PRESENTS_P99=34.4325
MEDIAN_PRESENT_CADENCE_HZ=30.002
GAMEPLAY_FPS=NOT_TESTED
```

Exact-byte UTF-8, pinned SHA/PID parser `tools/r307-title-presentmon-replay.ps1` with native replay receipt `0a1a416fd7db1aa287c3eee9`. It recomputes nearest-rank statistics from observed CSV, checks PID and malformed interval data. **Present cadence is not gameplay FPS, shader work or frame parity.**

## Bounded 120-second native process soak

Reused owner R300 read-only process soak source (pinned SHA256 `D5A2918DEAE63D9106004C5545BDE98D36FD1645B69434730F479DF6820C6C32`), attached to PID 3252 and expected creation UTC/runner SHA. Signed contained process session `edd6343a4c410ed7d5f15fdef3988d67cc071c1f2fd943d662382016ed68dc9c`, terminal exit 0 verified, no forced termination.
Private CSV `investigation/R306-NATIVE-GUEST-3252-SOAK.private.csv`, SHA256 `9310575884910B3B813084F0804DC0770A677703D554CAC15DCE9BC4048B99C1`.

```text
ROWS=120
LAST_ELAPSED_MS=120006
PRIVATE_BYTES_FIRST=5893976064
PRIVATE_BYTES_LAST=5894066176
PRIVATE_BYTES_DELTA=+90112
PRIVATE_BYTES_HIGH_WATER=5894066176
WORKING_SET_FIRST=3159199744
WORKING_SET_LAST=3159396352
THREADS_HIGH_WATER=98
HANDLES_HIGH_WATER=1711
GAME_PROCESS_STILL_ALIVE_AFTER_SOAK=1
```

This is bounded process survival and 120-s memory sampling, **not indefinite leak safety, frame stability or gameplay**.

## Two native offscreen Win32 window captures

Window PID 3252 HWND verified, visible and not minimized, client 1818x993, **not foreground**. Original read-only `PrintWindow` capture tool `tools/r306-owner-offscreen-capture.ps1` checks process start/name/SHA, HWND ownership, no focus or mouse input. Capture is not equivalent to a trusted D3D12 backbuffer readback.

Private A `investigation/R306-GUEST-OFFSCREEN-A.private.png` SHA256
`59C3CCB78BB099F8F46D48E42752ABBE441B7B20FFF7A5DDBDF62ACD9FB9A32A`,
UTC 18:12:01.3154091Z, receipt `dfe30c1107dae3a1aec57e56`.

Private B `investigation/R306-GUEST-OFFSCREEN-B.private.png` SHA256
`8E35EE0F166D4EE212D71F8656FCCB99898F5330CAA10FC8A5C57CCA7A25A631`,
UTC 18:12:23.3001843Z, receipt `5efd2ae7981d0d06c5e2ed4b`.

Native exact SHA-pinned full 24-bit frame comparator `tools/r306-owner-frame-diff.ps1`:
```text
SIZE=1818x993
EXAMINED_OUTSIDE_HUD_PIXELS=1718874
CHANGED_PIXELS=0
FIRST_BLACK_PIXELS=1718874
SECOND_BLACK_PIXELS=1718874
FIRST_BRIGHT_PIXELS=0
SECOND_BRIGHT_PIXELS=0
METHOD=PRINTWINDOW_NONFOREGROUND
```
Native negative wrong SHA rejected receipt `ad2f5d42f2959ea26c015271`; actual positive replay receipt `4c68b7f5d02efb445af95275`. These are **two black offscreen captures**. Their blackness may be actual scene output **or** a nonforeground DXGI capture limitation.

## Source-bound GPU commands

Original legacy source `crates/victory-gpu/src/queue.rs` lines 1366–1386 prints frame as power of two, counters `draws/drawn/dispatches/dispatched` **since previous emitted line**, not full-run totals. Owner-private stderr snapshot `investigation/R306-STDERR-SNAPSHOT-3252.private.log` SHA
`4324D2371F177E2A86F823F8A1CCDE16A9E4ECD1B8424E2CE589D15A4BB56021`.
At frame 8192 (18:11:35Z), observed `draws=77824 drawn=77824 dispatches=4096 dispatched=4096` as a **per-report interval**, together with GPU queue/fence/host activity. Confirms a host draw/dispatch path ran, not that pixels were correct. Earlier frame 4 counters `draws=3 drawn=2`, frame8 `draws=4 drawn=5` can reflect asynchronous counter intervals; do not claim a dropped draw solely from these pairs.

Legacy `crates/victory-gpu/src/capture.rs` and `shot.rs` already provide feature-gated `diagnostics` capture of GPU targets before Present:
`VICTORY_CAPTURE`, `VICTORY_CAPTURE_FRAMES`, `VICTORY_SHOT`, `VICTORY_SHOT_AT`. Do not rewrite a second screenshot engine. They were **inspected**, not run in this release runner; current Victory release executable has **not been verified** as a diagnostics feature build.

## Native tests and safety

Test-first R307 RED: `R307_RED_TOOLS_MISSING`, exit1 receipt `38e586092fb710f2557b7a46`.
Implemented original SHA-pinned capture diff from owner-private verified source, GREEN suite fresh nonce (deduplicated identical requests never count as fresh replay) exit0 receipt `9f8430ee728bf7cb7a1c3830`:
```text
R307_SYNTHETIC_POSITIVES_PASS cases=2
R307_SYNTHETIC_NEGATIVES_PASS cases=8
R307_OWNED_SCRATCH_CLEANED
```
All cited coding receipts checked independently: `ok=true` and `signature_valid=true`.
GitHub-hosted Windows CI runs **only synthetic tests**, not the title executable or physical GPU.
Repo source, game files and old captures are not modified by test suite. This public evidence document contains only metadata, code paths and cryptographic hashes, not game data.

## Status, divergence and next evidence

```text
PHYSICAL_PROCESS_EXECUTION=PASS
NATIVE_EXIT=PASS
120_SECOND_PROCESS_SURVIVAL=PASS
PER_PROCESS_DXGI_PRESENT_CADENCE=PASS
HOST_DRAW_DISPATCH_COUNTER_PATH=PASS
OFFSCREEN_WINDOW_PIXEL_CLASSIFICATION=PASS
VALID_GAME_SCENE_IMAGE=UNKNOWN
GPU_BACKBUFFER_BEFORE_PRESENT=NOT_TESTED
GAMEPLAY=NOT_TESTED
RENDERING_PARITY=NOT_TESTED
PRODUCTION_READY=BLOCKED
```

DIVERGENCE STATUS: UNKNOWN
EVENT: first pre-Present GPU render-target/backbuffer readback still missing
SUBSYSTEM: legacy Victory GPU render target vs Windows DXGI presentation
EXPECTED: an authorized reference image/semantics when available, **not assumed**
ACTUAL: nonzero draw/dispatch, DXGI Presents, black nonforeground Win32 captures
FIRST DIFFERENCE: **UNKNOWN**
REPRO: explicit owner title R304 launcher process_session with one PowerShell `-Command` argv under authorized process profile
ARTIFACT: all owner-private R306 paths/hashes above
REGRESSION: `tests/r307-evidence-tests.ps1`

**NEXT SAFE ACTION:** once owner game process exited normally (it has), build the existing Victory source with feature `diagnostics` to a separate disk-bounded owner artifact (without replacing the protected runner), then capture **first actual render target/backbuffer before Present** on an authorized fresh test. Don't optimize/enable FPSGen until scene correctness is known.

Release ETA: **UNKNOWN**, no fabricated schedule.

Rollback: revert only R307 PR squash; preserve R50, title GAME, legacy `github-workspace`, dirty `dev`, R304 original logs and private captures.
