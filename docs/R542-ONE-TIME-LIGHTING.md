# R542 One-time lighting shader guard

Date: 2026-12-07 UTC. Native Windows x86-64 LARP-derived source patch only. This repository hosts a reviewable patch, NOT a direct source-tree modification or a new production release.

## Root cause reproduced

Upstream [LARP issue #335](https://github.com/larpcity/larp/issues/335) documents `LARP_PIPELINE_WAIT_MS=8` dropping one-time PS_DecorationBlend and environment BRDF/lighting LUT pixel passes. Pixels stay unlit when the title never repeats these draws. Maintainer merged the 8 exact hashes in v1.1.6 and separately implemented a dropped_once retry safeguard. The submitted R542 patch intentionally changes only the hash allowlist and regression tests. No wholesale code merge.

Owner-native R540, original R529 EXE at 1664x936 with wait8: 14.2 FPS and 757 host-pipeline draws/frame dropped in one heavy-world timing window, then 256 and 179 per-frame in adjacent windows. Source timings are rolling-window averages, not total dropped draws. R540 terminated after 290.824s, exit0, SOAK_VERDICT=PREMATURE_EXIT.

Owner-native R541, same R529 binary with wait0: heavy windows at 3029–4818 draws/frame showed 0 host-pipeline drops/frame, but FPS remained 14.8–25 and memory guard terminated after 414.699s, exit0, SOAK_VERDICT=RESOURCE_GUARD; game unchanged hash PASS. Different cache warmth means these are diagnostic control results, not a fully comparable FPS benchmark.

## Isolated source and patch

- Source base git HEAD `85036fc0e766f5608061cb437ff02b21189ef74d` from `D:\Projects\NEPTUNE\ref\larp`. Worktree `E:\NEPTUNE-R541-LIGHTING-CANDIDATE` created from frozen R531 source with hashes for 11 modified files checked (receipt `42d9f06f4c6106d9f6cd0d93`).
- Patch `patches/R542-ONE-TIME-LIGHTING.patch`, 3619 bytes, SHA-256 `22799bb9b4949da487284480da56891647f117eaf4e1e0a4ac3f4e3137d0d9cb`. Verified `git apply --check --whitespace=error` against original R531 and `git apply --reverse --check` against patched R542. Signed receipt `43305d5e6899fde5825724ba`.
- `crates/larp-gpu/src/draw.rs`: `BAKE_PIXEL_SHADERS` 4->12. New source SHA-256 `7ec22bf0c00440d5d7ed7078d5039b7538fb10d794db1627a3a5034c51a60625`.
- `crates/larp-gpu/src/pipeline/make.rs`: focused positive and negative GPU-free regression tests. New SHA-256 `47db54c534fb3b0cd589f628b18397a37aa58c8626f39e9db916dd02e3915c7e`. Core pipeline wait logic unchanged.

## RED -> GREEN evidence on Windows

- Before fix, test `r542_one_time_lighting_lut_and_decoration_shaders_must_be_lasting` FAILED on all eight missing hashes. Negative control passed. Rust exit101; RED log SHA-256 `9b58680ef6e7f5794e577aaa2bbb5ae611378a7af917734cbffca41005258d61`. Signed receipt `9b877d51ef8e3585660e35fe`.
- After fix, target tests 2/2 PASS, full `cargo test --locked --offline -p larp-gpu --lib -- --test-threads=1` 21 PASS, 0 FAIL, 1 IGNORED. Full log SHA-256 `f61ffc107ed4d7f4ddcbc856ce4d1ff08ea72a1b055711da236c739c6a2e17eb`. Signed receipt `63c69f3ba224ff4b38a05907`.
- Windows release `cargo build --release --locked --offline -p larp` exit0. New PE AMD64 `NEPTUNE.exe`, 15191552 bytes, SHA-256 `b31a05cf9f060ebc822c9eaa194f279f85b0963aecbe91023f551cb393656947`. Build log SHA `a311cfa565b83992fed474aff48efd91bbe538ae68044d2ad9a0b54dc12c9e39`; signed receipt `46c3826080ef8b6bb007a633`.
- Isolated runtime `E:\NEPTUNE-R542-LIGHTING-RUNTIME` contains SHA-pinned Agility SDK and GPL LICENSE with newly written provenance file SHA-256 `aa0e9b4e29eba9f8227ebeccf0655eecbcaf73472c0c09b2d4cab63a25645f6f`; signed staging receipt `19021775aef7da8ae037868e`.

## Native gating and rollback

`D:\Projects\NEPTUNE\private-evidence\R545-R542-LIGHTING-WAIT8-575S.ps1` self-test PASS 7/7, signed receipt `40f307b6fa61fd61bbb9ae0a`. It pins original game SHA, new executable/provenance/source/D3D12 DLLs/shader replacements and input script. Runs Series S 1664x936, 8 subrender workers, preload12, pipeline wait8, exactquad OFF, DRED, GPU timing; strict 575s and cooperative-close policy, 20 GiB private memory / 8 GiB free RAM guards. Started as PID3208 at 2026-12-07 14:56:01 UTC. **Native terminal verdict pending while this document was written**. Earlier remote call reported internal tool error but subsequent read-back confirmed ongoing process and SHA-pinned state; no duplicate launch.

Native pass criteria: user-visible lighting/shadow/skin correctness versus same-scene control, all source/game integrity SHA checks, no lost critical draw, no device removal, no memory guard, strict 575s and actual input-to-player-motion receipt. Native FPS gain and 30fps stable are NOT VERIFIED. A cosmetic screenshot or cutscene is NOT player-controlled gameplay proof.

Keep current production and R506/R518/R529/R531 binaries untouched. Rollback: run pinned R518/R529 executable, or back out the patch in isolated worktree. No scheduled tasks, driver changes or merge into main. See [NEPTUNE issue #249](https://github.com/NEPTUNEEDER/NEPTUNE/issues/249).

## R545 final native result (terminal, not pending)

R545 launched the exact staged binary `b31a05cf9f060ebc822c9eaa194f279f85b0963aecbe91023f551cb393656947` against the original game at 1664x936 with `LARP_PIPELINE_WAIT_MS=8`, eight subrender workers, twelve preloader threads, DRED and card times. `LARP_PRELOAD_EXACT_QUADS` was unset to isolate the lighting change. Tool invocation returned `tool failed internally` while the process remained alive. **No retry/double launch:** process PID3208 and its state were observed separately until the native process exited.

- `OBSERVED_WALL_S=425.312`; `NATIVE_EXIT_CODE=0`; `CLOSE_REASON=RESOURCE_GUARD` with cooperative shutdown; `SOAK_VERDICT=RESOURCE_GUARD` **FAIL** (575s required).
- Minimum observed free RAM 8,381,688 KiB, below the 8 GiB guard. Peak process private memory 18,891,628,544 bytes. The 20 GiB process threshold was not hit.
- `GAME_INPUT_SHA256_UNCHANGED=PASS`. Original game was not modified. 
- R545 stderr SHA-256 `56c3e35176a29c2b9ca010fe0302ac658bc5939be99a138fffdbf2254682ab17` (1,015,522 bytes). State SHA-256 `6522f67fc5e221e1241993b66cd483c28d60395eb10aa1abd3f5ca0840c53b0d`.
- R548 native-log audit used an executable regex negative/zero control, checked all three original log hashes and state terminal gates before and after reading. Audit script command receipt `780574fc1adfca29a876e0f0`. Local manifest `D:\Projects\NEPTUNE\private-evidence\R548-LIGHTING-AUDIT-20261207\MANIFEST.TXT` SHA-256 `05ef74af0b8729a8632aac4fe50f8b83d9e353fcdd0919743c9ad4eb1545e877`.
- R548 heavy-world classification: rolling windows with at least 500 draws/frame. These are **unpaired frames and scenes**, so the medians cannot establish regression or improvement in FPS.

| Run | Heavy windows | Median window FPS | Heavy windows with dropped PSO draws | Maximum dropped draws/frame in one window | Termination |
| --- | ---: | ---: | ---: | ---: | --- |
| R540, old wait8 | 26 | 20.55 | 8 | 757 | PREMATURE_EXIT at 290.824s |
| R541, old wait0 | 54 | 24.15 | 11 | 1 | RESOURCE_GUARD at 414.699s |
| R545, fixed wait8 | 52 | 21.80 | 19 | 750 | RESOURCE_GUARD at 425.312s |

The local lighting patch protects eight known one-time shader passes but **does not eliminate generic pipeline draw drops or establish 30 stable FPS**. Every run emitted 29 malformed `shader.dxil` missing-DXIL-part warning lines; those remain an independent shader-translation/rendering defect.

R547 diagnostic compared SHA-pinned PNG captures at 240s and 270s from all three runs. Original PNG hashes were unchanged, and JPEG previews were generated for visual review. The images show **different scenes and timeline positions** (e.g. credits in R541 vs interior cutscene in R545), so changes in median luminance cannot be interpreted as proof of a lighting fix. At R545 270s, face details and lighting are visible in the inspected preview, but same-frame baseline parity is **UNVERIFIED**. R547 script receipt `370285998e08ecb18794c4c0`.

This is a real compiled source fix with RED/GREEN regression and a real native launch, but the final correctness/FPS/575s/gameplay gates remain open. Do not merge or promote on source tests alone. Next issue: narrow per-hash draw evidence, avoid one-time drops, diagnose the 29 malformed DXIL cases, and solve memory growth without increasing preload pressure.
