# R504 - Native R501 and R502 failure comparison

2026-12-07. Owner-local Windows x86-64, RTX 4060. This document records a private GPL-derived native compatibility runtime. The public repository does not ship that runtime, the game, images or proprietary caches.

## Exact inputs

| Input | SHA-256 |
| --- | --- |
| R488 `NEPTUNE.exe` | `1c33b30f48ec1f8c65ed7648981839ca83d0652031e0e122b12d06cf31fb4f9e` |
| Original title EXE | `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993` |
| R458 preserved known-good EXE | `cbb5b74bebbb0b8b8c83386254f18e6cb3d635ea30c3f9afb23d86470adf1466` |
| In-process GameInput script | `2185310db0ee571ab4689adcf4dfe3f0c04d6b4045a8eabb4a9840a927fdb65b` |
| R501 final state | `19f2518926c3e32252fa5b1a18186062ac50a1dd00bd02e09f9db87788919150` |
| R502 final state | `da959f2ad2bd7ac1e7f3f1ef1ae950cf0dd87dc9fb4a742ac013eb98f1ea06ee` |
| R501 native stderr | `61a66095e9ff5f101b616155918b8058f2f6d275b5fe046981668ebe85650286` |
| R502 native stderr | `2a1757981e5be0cf3ff609d7aaec4a88ab4cf9e85d80295854647e3655c3f958` |
| R501 crash log | `6c50b8c30b8a5c0ccb929d67729a1a319a8ddaf00096a2f6df0d9e85c33864a6` |

The executable, game, known-good and final native stderr files were **rehashed after both tests**, matching the recorded SHA-256 values. The script and all raw artifacts remain private.

## Native test conditions

Both test scripts were based on R488 source HEAD `85036fc0e766f5608061cb437ff02b21189ef74d`, 1080p Series S, 2500 MB stream budget, 8 pipeline-preload workers, no upscaler, 30 FPS cap, shared pipeline cache and the same GameInput file. The pipeline/shader cache index hashes recorded before and after each run were unchanged. R502 additionally set `LARP_D3D12_DRED=1` before native process creation, and used its own data and output directory.

| Outcome | R501, eight workers | R502, eight workers and DRED requested |
| --- | ---: | ---: |
| Native process PID | 15740 | 6240 |
| Process lifetime | 451.294 s | 449.362 s |
| Native exit | `0x887A0005` | `0` |
| Final verdict | `NATIVE_EXIT_NONZERO` | `RESOURCE_GUARD` |
| Peak private bytes sampled | 19,554,279,424 | 19,899,346,944 |
| Final memory-guard triggering value | not observed | 8,008,892 KiB free RAM |
| Captures recorded successfully | 17 | 11 |
| Capture failures recorded | 6 | 11 |
| 540-second soak | **FAIL** | **FAIL** |

R501 terminated by host GPU device removal (`DXGI_ERROR_DEVICE_REMOVED`) after 1 submission containing 1 list; the crash log reported no DRED breadcrumbs and `0x887A0004` on the breadcrumb interface query. R502 did not record that termination; it cooperatively closed because free physical RAM fell below the runner's **8,388,608 KiB** threshold. Its exit code 0 does not certify the 540-second soak.

Both observations came from native Windows process list and durable state readback. The R502 `coding_command_run` tool response failed internally while the child process demonstrably continued to run. **There is no verified signed completion receipt for the R502 command invocation**; native process identity, exact final logs, screenshot hashes and closed state were independently observed. Do not turn the connector failure into a claimed successful command receipt.

## Image and performance witnesses

R501 checkpoint 210 was rehashed to `095b7b5ca9742c3fa929ab97c3ad9f180a328746f397e4e70b8ca444b5b6fe02`. Its `NEPTUNE STATUS` overlay displayed a cutscene at 15 FPS, 68.6 ms/frame, GPU busy 58%, and 533 reported stutters exceeding 50 ms.

R502 checkpoint 300 was rehashed to `3a2fae5f08e011e6fc618815a8898f1d434fdea1f7974d7ce1b49718eada1fe9`. Its overlay showed a cinematic close-up, 5 FPS, 187.9 ms/frame, GPU busy 24%, and VRAM used 6.2 GB against a 6.9 GB reported budget.

Both are HUD snapshots from cinematics, not end-to-end benchmarks or verified player-controlled gameplay. Under R502, `PrintWindow` capture was rejected with `WINDOW_SIZE_INVALID` from checkpoint 320 onward, despite the process remaining alive. Window sizing failure is not GPU device-removal evidence.

`STABLE_30_FPS=FAIL` and `PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED` remain unchanged.

## Causality and next experiment

The source already implements an opt-in `LARP_D3D12_DRED` branch before native D3D12 device creation. R502 confirms the flag was set in the launcher and final state but, **without a device-removal event, does not prove the DRED breadcrumb query would succeed**. The two runs were not controlled same-scene replications: wall time, camera/cutscene phase, driver state and host memory pressure were not aligned. Do not claim that DRED cured the GPU crash, increased memory usage or changed FPS.

Earlier R489 high-draw windows with pending pipeline count zero still reported FPS P50 16.2 and GPU-idle P95 176.7 ms. This suggests multiple stall classes; shader precompilation alone does not explain steady sub-30 FPS. Recommended verification is per-frame ID aligned CPU prep, queue-submit/fence waits, GPU timestamps, streaming refusal/resource ownership and exact scene input. Diagnose memory pressure separately from device removal, then change one owner or hot-path allocation at a time.

A proposed local R503 read-only performance analyzer was **not executed**. Its atomic file creation returned `CREATE_RENAME_NTSTATUS=c0000043`; target and temporary files were absent on readback. No alternate write method was used. This is an explicit blocked instrumentation step, not a pass.

No game bytes, decryption data, private images, local runtime source, compiled shader caches or activation changes are published here. Original game, known-good and R488 hashes match fresh readback.
