# R361B — Bounded title run with diagnostics GameInput host-pad witness

Snapshot: 2026-12-06 Asia/Bangkok. INVESTIGATION. This report is original evidence only. No proprietary title bytes, shader payloads, screenshots, private raw logs, or GPL-derived source code are committed to public main.

## Source, artifacts and signatures

- Isolated GPL-derived Victory worktree: `D:\Projects\NEPTUNE\investigation\R361-GAMEINPUT-WITNESS-20261206`.
- Base HEAD `29adeb591b2d81efb91b888460cb4cc3ee39ab1d`; local, uncommitted diagnostics-only change limited to `crates/victory-hle/src/modules/gameinput.rs` SHA-256 `6C69E669DEF0E9730349EF09BA7A584A6888A95B482B4D1E0FAD6D367D2851FA`.
- A pure `scripted_pad_bits` mapping helper rejects unknown virtual keys and ORs known buttons; one-shot opt-in tracing witness reports when Xbox A was applied to host XInput slot 0. This is **not** a title-consumption callback.
- Original protected R356C EXE SHA-256 `4784F9001FF0568C1225AB1F811FA4158A187C1F9AE9CD58A2BDA447E2E82B16` unchanged.
- Bounded standalone R361B native `bin\R361B\victory.exe` SHA-256 `042629E902824E8BF0EAB661DBC6F750D6EAF2D96E0DC72EE7DBE6C49CBF57D8`.
- Owner-authorized `GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe` SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993` unchanged.
- R361B compile runner `tools/R361B-GAMEINPUT-COMPILE.ps1` SHA-256 `27DA987B884C3F9FCE53DA6EA07609EAE47A3548C61DF85DD81F8076CA19A50C`, signed create receipt `1d49cc52ee0c518d5fe0a8f8`.
- Compile receipt `5182f78133c2222646f8ac3a`, SHA-256 `cb359002b646d924cf19f59eafcbbf70015d9e03052a392f94e49b44550263c5`. Independent DEADBYTE signed-receipt verification returned `ok=true signature_valid=true`.
- R361B replaces the original build wrapper's `Start-Process -Wait` with an explicit direct-child `Process.WaitForExit(480000)` bounded call, preserving all original input/artifact hash guards and unique evidence destination. The original runner had logged a passing focused test but had not emitted a numeric child-step exit in its incomplete state; do not equate that earlier run with a completed build.

## Fresh acceptance, native hardware

- `focused`: exit0, test `r361_scripted_pad_mapping_rejects_unknown_keys_and_deduplicates` passed 1/1.
- `full-hle`: exit0, **113 passed / 0 failed / 1 ignored**.
- `cargo build --profile diag` native Win64 diagnostics EXE: exit0 in 105,815 ms, SHA-256 above. This proves compilation and selected test behavior, not title compatibility.
- Native title script `tools/R361B-OWNER-GAMEINPUT-WITNESS.ps1` SHA-256 `3BA2D4B6A8A07F87F009F106D7E08C5F119B5FA32382210FC42B1951E35CC797`; signed creation receipt `ccd85f056cb739db2a90e769`.
- Native execution signed receipt `f444385b81d847605aaf7d18`, SHA-256 `e8dffefd197e628d3dd9fd78cf5d6220be6ff5028a423cc2d6f665f541a7f641`; independent signature verification `ok=true signature_valid=true`.
- Native title PID `7996`, start `2026-12-06T09:30:25.8664163Z`, end `2026-12-06T09:32:12.6045210Z`; pinned input unchanged.
- Real diagnostics log on RTX4060: `R361 scripted A applied to XInput pad state slot=0 added=4` at `2026-12-06T09:31:01.337322Z`. Exactly **one** match in stderr; `HOST_PAD_WITNESS_COUNT=1` recorded in state. This proves the opt-in scripted button bit reached host XInput slot 0 and the log observer, **not** that game logic read the button, dismissed Legal Notices, entered world gameplay, or accepted player control.
- Real native window owner and foreground verified; capture `1834x1032`, `PRINT_WINDOW=1`, `WINDOW_WITNESS_SEEN=1`. GPU selected frame2048 and backbuffer captures were emitted. Full window parity, world-scene evidence and game title input consumption NOT TESTED/UNKNOWN.
- `CLOSE_REASON=RESOURCE_GUARD WM_CLOSE_ACCEPTED=1 EXIT_CODE=0`. The runner stopped early at nominal sample 85.125 with `PRIVATE_BYTES=15058419712` (above 12GiB guard), while the protected input remained unchanged. **Memory stability FAIL**, irrespective of exit0.
- At frame2499 `slot_and_list_count=0`; at frame2514 `slot_and_list_count=562 slot_and_list_bytes=2529165312`. The latest correlated log at UTC `09:32:03.966Z` reports 14,466 MB private and 4,031 MB graphics-card usage out of a reported 7,188 MB budget, with additional system shared memory. The first observed joint reference rise is repeatable against R358, but underlying **allocation owner and delayed release root cause remain UNKNOWN**. Reclaiming resources before GPU completion without proof may cause use-after-free.
- Shutdown reported `pipeline jobs cancelled at shutdown abandoned=1067`; neither this log nor creation/warm precompilation counters prove gameplay or sustained frame performance.

Raw owner-private evidence:
- `D:\Projects\NEPTUNE\private-evidence\R361B-GAMEINPUT-COMPILE-20261206`
- `D:\Projects\NEPTUNE\private-evidence\R361B-OWNER-GAMEINPUT-WITNESS-20261206`

## Separate shadow source tests and interpretation

A separate, isolated `R361-SHADOW-RECLAIM-INVARIANT-20261206` worktree contains diagnostics tests for `idle_window_release_allowed`; the focused test log shows **2 passed / 0 failed**. These tests check short-circuit Arc owner / age / host-ref gating with a synthetic Arc object; they do not exercise actual descriptor release, command-list fence retirement, physical GPU, or the R358/R359/R361B burst. **Memory regression fix not proven.**

## Status, rollback and next gate

- Host XInput scripted-button application: **PASS**.
- Native title start, bounded window witness, cooperative close: **PASS**.
- RAM guard and long soak: **FAIL**.
- Title consumed Xbox A, rendered world gameplay, player control, FPS, renderer parity: **UNKNOWN / NOT TESTED**.
- Production: **BLOCKED**.

No original GAME, protected R50, or preserved R356C executable was changed. R361B artifacts remain isolated. Rollback is to stop using the experimental R361B binary and retain the pinned R356C binary; public documentation can be reverted through a normal commit.

Next safe action: instrument the first descriptor-slot and command-list ownership transition at frame2499–2514, tracking fence completion and reference release using a synthetic boundary test before touching live GPU resource reclamation. Do not increase the RAM guard to hide this failure.
