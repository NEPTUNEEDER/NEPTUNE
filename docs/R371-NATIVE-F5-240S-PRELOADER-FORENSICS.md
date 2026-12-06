# R371 — Native F5 settings, guarded 240-second run, preloader bottleneck

Date: 2026-12-06 (Asia/Bangkok). Classification: **INVESTIGATION**. Evidence-only original report. Public main is the original `neptune-pe` PE32+ reader and synthetic fixture runner; it is **not** this GPL-derived title runtime. Do not copy inherited LARP GPL code, owner game, game hashes into publishable executables, game assets, screenshots, pipeline blobs, shader binaries or caches into public main.

## Source/change provenance

Existing LARP-derived Windows worktree `D:\Projects\NEPTUNE\investigation\R368-LARP-F5-20261206`, source commit `b892cbfd60a10c037b3f9ba633c2f136db2e0423`, was clean before mutation.

An isolated GPL-derived worktree at `investigation/R371-F5-SETTINGS-20261206` branched at the exact source commit. **Local-only** commit `eaba87f781a24b918b3cb7b63c35bd4454fe386c` changed 10 files (62 additions, 21 deletions): F5 is the sole settings function key instead of aliasing F10; F5 releases mouse capture; menu values are clipped on Unicode display-width boundaries before the separate `when` column; menu footer text in 7 locales uses F5. No title service/graphics implementation was rewritten.

RED: `cargo test -p larp-hle --lib --locked --offline f5_is_the_only_settings_function_key -- --nocapture` failed a **behavioral** assertion: F10 yielded toggle=256 instead of 0. Signed RED coding command receipt `fab4dbada9e89776f2325300`, exit code 101.

GREEN: with implementation applied, same focused test passed. Complete `cargo test -p larp-hle --lib --locked --offline`: **50 passed, 0 failed, 3 ignored**, including the F5-only and two menu-value clipping tests. Seven locale JSON files parsed with F5 footer and no F10 footer, and `git diff --check` passed. GREEN script `tools/R371-VERIFY-F5-UI.ps1` SHA-256 `cf9c0280b5539f4b847cd25ab1c237c3906b663e5925f27ecde81f71d7e36c35`; Ed25519 signed command receipt `f00605bfe98a920b809fa452`, verified `signature_valid=true`. Local Git commit signed coding command receipt `315f6f48958b12d322acc406`, separately verified `signature_valid=true`. These are static/CPU regression results, not actual physical F5-press proof.

## Windows x64 native build and warm-cache staging

An isolated `cargo build --profile diag -p larp --features diagnostics --locked --offline --jobs 2` with `CARGO_TARGET_DIR=E:\NEPTUNE-R371-CARGO-TARGET` created `diag/larp.exe`. The invoking coding tool returned an internal error and **no signed build-completion receipt**; process inspection subsequently observed `cargo.exe` / `rustc.exe` complete and inspected actual disk bytes. PE header: MZ `4D5A`, NT `00004550`, machine `8664` (AMD64), optional header `020B` (PE32+). Size 20,685,824 bytes; SHA-256 `D07B17A6C149ACD93E6C03BE8B610CD6C7EC354313FEC052B7E630F17993ACCB`. Therefore a valid-looking PE32+ artifact existed, but compilation alone is not runtime proof.

Staged exact EXE into independent `E:\NEPTUNE-R371-F5-RUNTIME` with previously pinned Microsoft-signed D3D12 Agility DLLs and license and hash-matched warm cache. The original `E:\NEPTUNE-R368-LARP-F5-RUNTIME` binary was preserved. Warm cache source inventory 63,980 files / 1,560,953,793 bytes; two critical index hashes matched after copy. Signed staging receipt `e4c299a9b86c821e2d839b29`, signature independently verified.

## Actual title on the owner's Windows / RTX 4060

Exact script `D:\Projects\NEPTUNE\tools\R371-OWNER-F5-UI-240S.ps1`, SHA-256 `d030bb7c0916c833a0a0b2c0a5af05e9c5c1d62f7acf57bd6f9bc6b15a709a08`.

- Pinned EXE SHA-256 `D07B17A6C149ACD93E6C03BE8B610CD6C7EC354313FEC052B7E630F17993ACCB`; authorized owner-local title `D:\Projects\NEPTUNE\GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe` SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.
- Series S profile, stream budget 2,000 MB, isolated owner data/output, copy of warm cache. No scripted input; no Terms & Policies acceptance automated.
- Native process PID17636 started UTC `2026-12-06T12:20:40.0218449Z`. `OBSERVED_WALL_S=240.093`; 48 process-memory samples; sampled peak private bytes **8,707,313,664** (~8.11 GiB), under unchanged 12 GiB process-private guard. No guard hit recorded.
- `CLOSE_REASON=TIME_BOUND SC_CLOSE_ACCEPTED=1 WIN32_EXIT_QUERY=1 HAS_EXITED=1 NATIVE_EXIT_CODE=0 INPUT_SHA256_UNCHANGED=PASS`. Post-run process inspection found no remaining LARP/cargo/rustc/victory process at that time.
- At 188.164 seconds the window witness returned `WINDOW_CAPTURE_ERROR=WINDOW_DIMENSIONS_OUT_OF_RANGE`; no valid R371 late-frame screenshot or actual F5 interaction causality. Cannot assert menu visuals, controller interaction, scene entry, actual world gameplay, GPU correctness, benchmark FPS, or production compatibility.
- Exact signed native coding command receipt `cfca84bc18e7b72955eb263c`, SHA-256 `2193dad277f9672f836d30907f4bb8641f547e0ffb3591f07b342ef4bc58b45b`; independently `signature_valid=true`, script exit 0, timed_out false.
- Owner-private logs `D:\Projects\NEPTUNE\private-evidence\R371-OWNER-F5-UI-240S-20261206`. State SHA-256 `4ca072cb6df5350473303608c92f8fac531c6ca12def0bf6f41a18d3d79ee50b`; stderr SHA-256 `135D164D1D0BAE8F11745E91176F7731C64F34EB456A13EE5D7032B7758AFCAD`. No raw proprietary evidence uploaded.

**Verdict**: Native title process survived 240 seconds, cooperatively exited with Win32 exit code 0 and preserved its input binary: **PASS** for this bounded stability/shutdown assertion only. Gameplay: **UNKNOWN**. Rendering parity: **NOT TESTED**. License/release of derived runtime: **BLOCKED** pending documented inherited GPL obligations and project boundary.

## Evidence of actual preloader bottleneck

The underlying LARP pipeline implementation `crates/larp-gpu/src/pipeline/make.rs` calls `listed()`, sets `HOLD=true`, queues previously recorded shaders/pipelines, and intentionally suppresses guest input while `holding_input()` is true. `progress()` only clears HOLD once queued work is zero for at least 3 seconds and the listed batch was fully queued. The sample from an earlier 540.069-second native owner run (prior R368 executable) still displayed `Compiling pipelines 52,453 / 60,621` and an Account Picker/Settings overlay. No world frames were proven.

From R371 240s native `larp_gpu::pipeline::blobs` ending diagnostic:
```text
initial listed pipeline count  60619
loaded_with_blob              2675
made_without                   827
no_entry                       832
damaged                          0
written                        799
written_mb                    35.8
create_with_blob (compute)    2672
create_without graphics        426
create_without mesh            401
```
Four compute PSO calls returned HRESULT `0x80070057` (`E_INVALIDARG`) for shader hash keys `eae3498e6553afa8`, `4e9b58cc637d9272`, `67353810417f6c19`, and `b8f3f7979d6bbc50`. The hashes are diagnostic identifiers; this report does not publish shader payloads. Neither four refusals nor missing blobs alone prove the root cause of non-drain; input hold is an intentional code behavior until the queue completes.

Compare separately observed owner R372 F5-only 150.062s run: diagnostic 12 workers, loaded_with_blob 2675, made_without 842, no_entry 847, written799; clean SC_CLOSE exit0, sampled private peak 8,888,307,712. R371 used default 9 workers. Different duration, cache mutation, workload and timing invalidate a direct speedup claim. **No 9-vs-12 controlled performance result**.

## Invariants, rollback and next test

Preserve all old signed artifacts, R50, R368 and proprietary owner-only files. GPL-derived R371 source remains solely in the isolated local investigation worktree (commit `eaba87f781a24b918b3cb7b63c35bd4454fe386c`), not NEPTUNE public main. Public documentation is original evidence text only; revert its publication commits to roll back.

Next safe experiment: profile bounded preloader `WAITING`, `FINISHED`, per-worker busy time and PSO cache hit/miss at fixed 5-second intervals during one **single-process** physical run. Show first pipeline queue blockage and exact guard/latency effects before changing the 3-second input gate or adding worker concurrency. Include an explicit captured F5 key event and a before/after settings screenshot in a separate run, only when the active window identity and ownership are verified.

Production: BLOCKED. World gameplay: UNKNOWN. ETA: UNKNOWN.
