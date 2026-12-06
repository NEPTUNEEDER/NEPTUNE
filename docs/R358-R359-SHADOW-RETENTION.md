# R358–R359 — Shadow window retention A/B and failed long soak

Snapshot: 2026-12-06 Asia/Bangkok. Stage: INVESTIGATION. Title and GPU observations were made on the owner's authorized Windows x86-64 / RTX 4060 / D3D12 machine. This report contains original measured facts only; no game data, executable, cache or screenshots.

## Pinned source and runtime
- Owner-local GPL-derived Victory worktree: `D:\Projects\NEPTUNE\investigation\R335-WINDOW-FRAME-HOLD-20261204`, branch `investigation/r335-window-frame-hold-20261204`.
- Functional source code baseline: `6cb9e772f7054919945659a1b28ebfdb7746396c`; latest observed HEAD `29f19ec4fe75ef0af051a6f72cb440e624705d5d` differs only in 73 added `TASK-LEDGER.TXT` lines. No Rust implementation diff.
- Pinned native `bin/R356C/victory.exe` SHA-256 `4784F9001FF0568C1225AB1F811FA4158A187C1F9AE9CD58A2BDA447E2E82B16`.
- Protected `GAME/GTA6.Xbox.v1.0.2.1/game_scarlett_master.exe` SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993` unchanged before/after trials.
- Same R357 offline cache seeded with 194 host PSOs, Series S console and `VICTORY_PRESENT_PLANE=1`; no player input. The exact in-title warm PSO hit count in these two sessions was not independently proven.
- Source `crates/victory-gpu/src/shadow.rs` lines 4693–4751: default grid 4 MiB, opt-in `VICTORY_WINDOW_KB=1024` valid, lengthless root asks still use a 4 MiB cell; `VICTORY_WINDOW_TAILS` remained OFF.
- Existing 12 GiB process-private guard and physical/disk guards, original protected R50 and game bytes preserved. Window closure requested cooperatively (WM_CLOSE), no forced process kill.

## Physical execution and guarded verdicts

| Measure | R358 default 4 MiB | R359 opt-in 1 MiB |
| --- | --- | --- |
| Runner | `tools/R358-OWNER-WARM194-PLANE1-240S.ps1` | `tools/R359-OWNER-WARM194-GRID1M-240S.ps1` |
| Script SHA-256 | `D2FDF18B6B8DA893FAF4E7A8C551145B17AF79B32DF2DF5687537CA59640F880` | `22E308CACA0C34EFF89F18798DA5D52D9AA771E07A0E9FFB3DC02E93549B3FED` |
| PID | 7432 | 17752 |
| Time bound | 240 nominal seconds | 240 nominal seconds |
| First private-memory guard sample | 90.125 s (nominal) | 195.125 s (nominal) |
| Guard private bytes | 14,990,999,552 | 16,287,105,024 |
| Close | RESOURCE_GUARD, WM_CLOSE_ACCEPTED=1 | RESOURCE_GUARD, WM_CLOSE_ACCEPTED=1 |
| Native process exit | 0 | 0 |
| Protected game input hash | UNCHANGED | UNCHANGED |
| Long soak verdict | **FAIL** | **FAIL** |

The nominal sample labels are loop index times 125 ms, not wall-clock chronology. Exit 0 proves the guarded shutdown completed, **not** that the memory test passed.

### R359 remote execution receipt boundary

The initial R359 Host remote call returned `DOWNSTREAM_TIMEOUT` after dispatch with the side-effect state **UNKNOWN**. It was **not replayed**. Read-only machine observation independently found process PID17752 created at `2026-12-06T08:58:58.831Z`, live state logs, and later no active `victory.exe`. The state recorded `EXIT_CODE=0 END_UTC=2026-12-06T09:02:44.1442637Z`, `CLOSE_REASON=RESOURCE_GUARD`, `WM_CLOSE_ACCEPTED=1`, and input SHA unchanged. This proves the on-machine behavior but does not manufacture a missing signed Host execution receipt. An attempted read of a growing live log separately failed `R196 opened file size drifted after precheck`; the stable log was inspected **only after shutdown**.

## First measured window ownership divergence

| Runtime source signal | R358 4 MiB at frame2580 | R359 1 MiB at frame5993 |
| --- | ---: | ---: |
| `slot_and_list_count` | 472 | 1,753 |
| `slot_and_list_bytes` | 2,126,512,128 | 2,614,099,968 |
| Host copies: outside-buffer windows | about 2,040 MB | about 2,943 MB |
| Shared buffers made | 3,953 / about 2,998 MB | 5,717 / about 3,904 MB |
| Graphics-card memory in use | 4,046 MB | 4,264 MB |
| Runtime VRAM budget | 7,188 MB | 7,188 MB |
| Frame-time/world input oracle | NONE | NONE |

In R358 the preceding frame2509 had **zero** `slot_and_list` windows; by frame2580 472 had appeared. This is a reproducible **ownership transition associated with the burst**, not proof that all these references leak. In R359 the latest census showed 223 asks without a length accounting for about 892 MB despite the finer 1 MiB grid; this follows the explicit root-view exception in source, not a compiler bug claim. Neither run exhausted its reported graphics-card budget. Simply increasing VRAM or process-memory limits would conceal the problem.

R358 GPU log SHA-256 `05AA4D44E239148DCA74813A1D1F575147CB237BA481C80BA4E266C8E213D536`; R359 GPU log SHA-256 `2B71F5ED360095F8C7286E06A32B68A2E283197968E774E9C761D1ECF5728FED`.
Raw private directories:
- `D:\Projects\NEPTUNE\private-evidence\R358-OWNER-WARM194-PLANE1-240S-20261206`
- `D:\Projects\NEPTUNE\private-evidence\R359-OWNER-WARM194-GRID1M-240S-20261206`

Shutdown defect: R359 reported `final pipeline cache save skipped: workers did not stop cleanly`. The R358 log did not contain that warning. This is separate from memory-budget failure and needs a distinct lifecycle test.

## Phase mismatch forbids performance attribution

Selected-source PNGs were 1920x1080. A fixed sample grid of 9,216 pixels found:
- R358 frame512: 9,216 nonblack, 8,373 distinct colors, SHA-256 `BDF00331FC2133C38C7CE12DB6C729C2079E339B4779B797532B02FF20BC3178` (complex splash artwork).
- R358 frame1024: 9,216 nonblack, **one** color, SHA-256 `13C50AECA76B7655B652DD6B01F6489FCD23CDBEA78BB0591D1C46092910926F`.
- R359 frame512: 9,204 nonblack, seven colors, SHA-256 `9A2A2C50D4F9ED773C3F5EFDA314BC927AC80AB4AFCD8807345A3967C1FC1FC1`.
- R359 frame4096: 9,216 nonblack, 7,989 distinct colors, SHA-256 `3C0069F94ADF149C0B2A99387177655AC78706F70212D7F53B5334625329C333` (complex artwork).

The scene phase occurs at substantially different captured frame numbers in the two runs. **R359's later guard is not proven to be caused by the smaller grid.** No matched workload, FPS variance or input-driven world scene was reproduced. `WINDOW_WITNESS_SEEN=0` in both. These are source-plane captures, not gameplay, complete two-plane compositing or window parity.

## Failure boundary, regression, rollback, next action

DIVERGENCE STATUS: FAIL for bounded memory stability; UNKNOWN for allocation-leak root cause and gameplay.
FIRST DIFFERENCE: descriptor-slot and command-list joint ownership of shadow windows rises abruptly during title memory burst.
REGRESSION TEST: native two-configuration guarded title runs; **NO new synthetic ownership/fence regression test yet**.
PRODUCTION: BLOCKED. FPS, gameplay and completion ETA UNKNOWN.

The pinned source/executable, R50 checkpoint and original title were not mutated. Keep R358/R359 launchers and receipts isolated. Runtime fallback is the preserved R356C script with default shadow grid. Public documentation rollback requires a separate Git revert/PR, not branch reset or force push.

Next safe action: instrument/verify whether descriptor-slot and command-list references surviving fence completion are released, with a synthetic reference-lifetime negative test before changing reclamation or making 1 MiB the default. Do not delete in-flight resources to lower RAM.
