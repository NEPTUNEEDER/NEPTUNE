# R367-R368 — Native title execution, guarded 240-second failure, F5 LARP branch

Snapshot: 2026-12-06, Asia/Bangkok. Stage: INVESTIGATION. This is original, evidence-only reporting. No game binaries, game-derived assets, screenshots, shader caches, local logs or inherited GPL source are committed.

## Provenance and scope

Production-main remains NEPTUNE's original bounded PE32+ and synthetic GPU fixture implementation. These native gameplay experiments use **isolated GPL-derived Victory and LARP worktrees**, not a shipped executable from main. A native title window or valid process exit cannot establish gameplay, graphics parity or commercial/production compatibility.

R367 source worktree: `D:\Projects\NEPTUNE\investigation\R367-JOINT-FENCE-CORRELATION-20261206`, clean HEAD `d7f83458652bbab102d6e02ee1afbe2023665a8d`. Existing source-bound x86-64 diagnostics binary `bin\R367\victory.exe` SHA-256 `6E4C330F867ACCA465E850AEE68C00E6966CED8355E4F181FCED7A404C750D31`. Authorized owner-local title SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`. The game and source hashes were checked unchanged by runner wrappers.

R367 diagnostics sampled `slot_and_list_count` and `slot_and_list_bytes` alongside `completed_fence`; counts are still sequential, not an atomic resource/fence lifetime proof. R367 GPU unit suite from local raw test file: 372 passed, 0 failed, 37 ignored. No per-shadow last-use fence/ownership or safe recycle proof.

## R368 owner-native first title run

New pinned wrapper SHA-256 `2b5eb07ed6a3c233242879ae7884a88254b3144d277e28cd0bec1f882865a95c` wrote `private-evidence/R368-OWNER-R367-FENCE-240S-20261206`. Despite its name, inherited source contained **960 iterations of 125 ms**, meaning nominal 120 seconds, not 240 seconds.

- Native PID10064. Owner-direct coding command signed receipt ID `cc02b8ea0ada439513dcbc8f`, SHA-256 `6633fa89093eb9abce0b7a87b9049ca1c6d9292275aa106822115909b6c76f6d`, signature independently verified true. Command elapsed 139,086 ms, exit 0 and no timeout.
- `CLOSE_REASON=TIME_BOUND`, `WM_CLOSE_ACCEPTED=1`, child exit 0. Last nominal 115.125-second private sample 7,070,076,928 bytes, below unchanged 12 GiB guard.
- 135 native `NEPTUNE_MEMORY_CORRELATION_V1` rows; 26 window censuses. Last frame3974: `submissions_started=15894`, `submissions_finished=15894`, `completed_fence=15894`, `slot_and_list_count=0`, `slot_and_list_bytes=0`.
- Screenshot path stayed private. `PRINT_WINDOW=1`, **`FOREGROUND_VERIFIED=0`** in wrapper state. No scene/input-caused gameplay witness. No 240-second PASS.

## R368B actual 240-second bounded attempt — FAIL

A second, distinct pinned wrapper corrected the loop to **1,920 iterations of 125ms**, leaving 12 GiB guard, executable, title path, warm-cache inputs and GPU telemetry unchanged. Script SHA-256 `28c6a9857216281817118ac9ddb4cb6acfcde885248fb9b2250480610d9f3ef9`. Signed command receipt ID `97e1bee235aca15c135be091`, receipt SHA-256 `2fe32b84945cda889609374da09f81dc55403b25300ba235b8f8c24677c7d22a`, signature independently verified true. Raw state: `private-evidence/R368B-OWNER-R367-TRUE240S-20261206/state.private.txt`, SHA-256 `0e217f4275e438ac7ec698ea26f96621749843cc29c6b8ed0ffb7cc2c5c114c4`.

- Native PID18920. At nominal sample 85.125, process-private memory was **14,920,916,992** bytes, exceeding 12 GiB guard.
- Guard triggered cooperative `WM_CLOSE_ACCEPTED=1`, child exit 0. **240-second soak FAILED** because guard stopped the run before the requested duration.
- Native window capture `1834x1032`, `PRINT_WINDOW=1`, `FOREGROUND_VERIFIED=1`. Still **no world scene or interactive gameplay proof**. Scripted keys absent; one guest A read witness alone does not prove user input causality.
- The difference between R368 and R368B shows recurrence/variance in memory growth, not a validated memory fix.

## F5 settings implementation — isolated GPL branch, NOT merged to main

Original `ref\larp` remains at `0f03265ae8737cad7e2825d9c4ca9c166af70a11`. Isolated worktree `investigation\R368-LARP-F5-20261206`, local clean commit `b892cbfd60a10c037b3f9ba633c2f136db2e0423` — `Add F5 alias for LARP settings menu`.

Scope: existing F10 settings menu now also maps F5 (`0x74`) to `settings::TOGGLE`; existing F10 (`0x79`) behavior preserved. Mouse capture release follows F5 or F10. Four files changed: `crates/larp-hle/src/modules/gameinput.rs`, `crates/larp-hle/src/modules/gameinput/mouse.rs`, `crates/larp-hle/src/settings.rs`, `docs/controls-and-input.md`.

Focused Rust test output from local disk: 1 passed, 0 failed (F5/F10 and negative F4/F7 assertions). Its originating coding-command tool failed internally after dispatch, leaving no signed completion receipt; **do not upgrade that tool failure to signed PASS**. A fresh direct Rust HLE suite ran `cargo +1.98.1 test -p larp-hle --lib --locked --offline --jobs 2 -- --test-threads=1`, observed process exit 0 and **48 passed, 0 failed, 3 ignored**. Two inherited `stop_rumble` warnings remain. This establishes source-level key binding only, **not** F5 on a game window or any production deliverable.

The existing LARP source includes disk shader/pipeline cache, prewarm and held-input-until-pipelines-ready. No new precompile engine was implemented here. Adding arbitrary preload count without a measured budget would risk the same OOM failure. LARP and larp-amd source are GPL-3.0-or-later; inherited source must preserve license and notices, and must not be silently pasted into NEPTUNE original-only main.

## Final classification and next gate

```text
R367 native EXE / authorized title launch: PASS
R368 sample under 12 GiB guard (nominal ~120s): PASS for bounded closure only
R368B requested 240s resource-guard soak: FAIL
GPU shadow lifetime root cause: UNKNOWN
Interactive world gameplay: NOT TESTED / UNKNOWN
F5 LARP HLE full unit tests: PASS 48/48 executed, 3 ignored
F5 new LARP title executable and in-game menu: NOT TESTED as of initial report
Preload shader/pipeline real FPS and latency: NOT TESTED
Production release: BLOCKED
```

Preserve the R50 known-good and all pinned R367/R365 binaries plus owner-private title/cache evidence. Neither public main nor proprietary inputs were modified by this report. Revert this documentation via ordinary Git revert; local GPL F5 branch can be rolled back by returning to its parent `0f03265...`.

Next safe action: build and hash the isolated F5 LARP executable using the existing E: Cargo target without racing another compiler or touching protected binaries; then bounded physical title test with the unchanged 12 GiB guard and actual scene/input/present witnesses.

## R368D/E — Agility SDK recovery, 240-second memory observation, and shutdown failure

Local F5 LARP source remains isolated at `b892cbfd60a10c037b3f9ba633c2f136db2e0423`; the built AMD64 PE32+ `larp.exe` is 20,683,776 bytes, SHA-256 `F118310FD4DB51FD9448AA56504F013A89F968F8B2F71948A08231EA5FF5DA47`, and passed `--version` and `run --help`. An owner-local **non-executing** `larp run` bind completed, reporting `0 missing` imports for the title and its loaded DLLs; this is a loader observation, not gameplay.

**R368D negative native run:** Without side-by-side Agility SDK files, title execution ended in approximately 1.34s before creating a window. Raw stderr: `larp_gpu::host: no D3D12 device; ... 0x887E0003` and the title's `D3D12SerializeVersionedRootSignature` failure. Script write receipt `7028a1b6610d8cd8f4057702` verified; command receipt `726142f595963eac3e84388c` signature verified with **observed_failure**. The original script recorded `NATIVE_EXIT_CODE=0` but then raised `LARP_TITLE_EXIT_0`; that contradictory exit observation is a harness defect and **not valid native exit-code evidence**.

**Agility root cause and provenance:** `apps/larp/src/agility.rs` exports `D3D12SDKVersion=620` and `D3D12SDKPath=.\\D3D12\\` from the EXE. The folder was absent beside the initial build EXE. Official Microsoft NuGet package `Microsoft.Direct3D.D3D12` version `1.620.2` downloaded from `api.nuget.org/v3-flatcontainer/`, exactly 35,006,223 bytes. Package SHA-256 `70489669C2BBEAF318B62D72B0AC3E753D521387BFC848C9763791C4E920BFCC`. Microsoft's `.nupkg.sha512` endpoint returned 404; no claimed comparison against a nonexistent remote digest. Package was received via TLS, ZIP entry lengths checked; extracted **only x64** signed redistributables and included `LICENSE.txt`.

- `D3D12Core.dll` SHA-256 `70A6D47D335B4A15180544C01A35B84474522A369DC582D85FE057313A3AEAA0`, Microsoft Authenticode `Valid`.
- `d3d12SDKLayers.dll` SHA-256 `3140822F550003D322B0A0681E0C40AF7364C561296A1D7EEB96B3258C9CD32D`, Microsoft Authenticode `Valid`.
- `Agility-LICENSE.txt` SHA-256 `C30B054818F141F016901BBB6260069BED3BDB0EE30BBAD52F389258EC1A50AF`.
- Isolated app-local runtime `E:\\NEPTUNE-R368-LARP-F5-RUNTIME` contains the unchanged EXE and `D3D12\\` DLLs, plus `runtime-manifest.txt` SHA-256 `C9BB2F53E0DE0021F854E2FFF01FBD27F69D77A4565BCA5A37995FF90C9B846E`. Nothing copied to Windows System32 or public GitHub.

**R368E actual title execution:** Source, executable, Microsoft DLLs and local authorized game pinned by hash. Settings `series-s`, `stream_budget=2000 MB`, `LARP_CONTROLS=auto`, no scripted inputs, cold title/pipeline cache in separate owner-private folder. Runner SHA-256 `1933d602e65a2c1df5e5541605d5291933004ac8ff9b411e064965982111e158` passed PowerShell 5.1 syntax parse with zero errors. Its signed file-write receipt `54c579a15e9b6a71273243c6` independently verified; its **execution tool returned internal failure with no completion receipt**. Raw state saved locally as `private-evidence/R368E-LARP-F5-AGILITY-240S-20261206/state.private.txt` SHA-256 `F7C0E56885FB232607FF51CF33E26507825F8DA3AF5520D34269C5012643573D`.

- Native title PID17504. **Observed wall time 240.079 seconds**, 48 sampled process-private memory values, maximum **8,803,889,152 bytes (8.20 GiB)** at wall sample 202.207s, below unchanged 12 GiB memory guard. Process private bytes last sample 8,496,996,352 at 237.633s. No memory guard hit.
- Owned window `1834x1032`, `PrintWindow=1` at wall15.252s. Private screenshot SHA-256 `1054C765279DF7ED5DD0120FBD531726A081D46E8C7CAE45E3686EF CBC950122` (verify raw file for exact capitalization/whitespace before using as machine digest). Visual inspection shows title **Account Picker / Player UI**, a `Compiling pipelines 48234 / 60621` progress bar, and a title-bar `29 fps` instantaneous HUD indicator. This is native title UI and shader preprocessing, **not interactive world gameplay or sustained FPS**.
- Shader/pipeline cache files appeared in owner-private cache, including `created-pipelines.bin` (~38 MB) and `created-shaders.bin` (~91 MB). A later stdout transcript recorded settings-menu changes including frame-generation and a 60 FPS target; **no key-origin witness** identifies whether F5, F10, a controller, or another input caused them.
- The earlier `0x887E0003` error was absent in R368E; creating native D3D12 and rendering a title window is evidenced.
- At 240.079s, `WM_CLOSE_ACCEPTED=1` for `CLOSE_REASON=TIME_BOUND`, but the child did **not exit within 25 seconds**. Runner state ends `ERROR=COOPERATIVE_CLOSE_TIMEOUT`, with **no observed native exit code and no signed completion receipt**. Later process census had no larp.exe. Cause of delayed termination remains UNKNOWN. Thus 240s **memory-observation PASS** and **clean-soak/shutdown FAIL**.

All game data, screenshots, native capture files, generated title caches, shaders and runtime binaries remain local/private. No legal screen, sign-in or account Terms were automatically accepted.

```text
AGILITY LOCAL PACKAGE / DLL SIGNATURES: PASS
R368E 240.079s GUARDED MEMORY OBSERVATION: PASS
R368E NATIVE UI / PIPELINE PROGRESS: PASS (bounded witness)
R368E COOPERATIVE CLEAN SHUTDOWN: FAIL
LARP F5 PHYSICAL INPUT CAUSALITY: UNKNOWN
INTERACTIVE WORLD GAMEPLAY: NOT TESTED
SUSTAINED IN-GAME FPS: NOT TESTED
PRODUCTION RELEASE: BLOCKED
```

Rollback: stop using the **isolated** `E:\\NEPTUNE-R368-LARP-F5-RUNTIME` directory, restore the original E: Cargo-target EXE and local worktree parent commit; do not delete evidence, game, R50 or protected binaries. Public documentation rollback is ordinary Git revert. Next safe action: isolate post-WM_CLOSE shutdown stall and add a positive/negative native regression, then physically test F5 menu with key-origin telemetry without navigating account or legal prompts.
