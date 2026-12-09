# R1060 physical native 575-second title soak and R1050 sparse tile fence candidate

2026-12-10 Thailand. Windows x64, NVIDIA RTX 4060. Scope: public documentation and owner-local experimental source. No title binaries, saves, shaders, logs, or screenshots published. Draft PR #278 remains UNMERGED.

## R1010 exact native run

Executable: E:\NEPTUNE-R1009-PSO-FIRST-FRAME-RUNTIME\NEPTUNE.exe
EXE SHA-256 1db20c059b09e90638a962959a9f85c982cb4aaef2e834b486b58fed2d648cd2
Game executable SHA-256 e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993
Original SARC0015 Save Game Data SHA-256 67b259c7193159aeb0044a6b1ce918b878fa62918ece24cad369fc9d5511eb4e
Original SARC0015 Save Game Header SHA-256 e6123c837689dcfa49935e57a9d85911c03da970256a01bd125d12f024612f10
R1010 runner SHA-256 98ef42658784603939b60a3b2e74fa3a9ec7ea746d337db7659a1ccb4d86310b
Owner-local state SHA-256 0af29420ba693315d2bbdb0cd4f25fca7626eed0fc51543b822b6f933fa960e9
Owner-local stderr SHA-256 e12935d65a5cbf51a12ec73f3ea0a67942cc722b9d6ee41312ce7ea866ea8296
Owner-local stdout SHA-256 4ad0615b67c7c06caa6cca42e4d4460487ec94e3ab0688970dfd0cf99491d8a2

Actual Windows game PID 10052, native wall time **578.351 seconds**, close reason TIME_BOUND, cooperative SC_CLOSE accepted, native exit code **0**. The original title and save source hashes were unchanged. The owner-local isolated SARC0015 payload copy is 505712 bytes. This does not prove the game consumed that save successfully. The run disabled scripted input, so user-input-caused actor movement is UNVERIFIED.

Actual captured PNG checkpoints: 30s preloader/account picker; 80s photosensitivity warning; 105s dark loading screen with spinner; 145s and 180s real character in indoor 3D; 300s character in nighttime exterior standing by a bicycle on a road with lit ground, plants and fence. These show in-world native rendering, but no same-frame reference screenshot parity was proven. At 300s overlay reported approximately 19 fps, 53.5ms, low FPS 2/2, 656 accumulated >=50ms stutters, 16.8GB RAM commit, 5.6GB VRAM used.

The native runner produced 14 Win32 census files, 31 PNG screenshots, 109 frame summary lines, 430 MIP lines, 76 blob taps and 18 host-memory report lines. R1010 completed time-bound without the resource guard stopping it.

### End of run frame statistics

At the last actual frame summary (rolling 60 seconds):
- mean FPS: **18.4871**
- 1% low: **2.1712 FPS**
- 0.1% low: **0.8872 FPS**
- stutters >=50ms: **485 in rolling 60 seconds**
- stutters >=50ms over full observed timeline: **4,048 of 10,743 frame intervals**

Reporting window distributions (NOT raw per-frame distributions):
- Host FPS P50: **18.3**, 108 windows.
- CPU preparing P95: **24.9ms**, 108 windows.
- MIP missing/frame P50: **6.80**, P95: **35.69**, worst window **331**, 430 windows.
- Nonzero dropped-pipeline host reporting windows: **16**.
- Compute PSO refusals 0x80070057 for exactly three hashes: eae3498e6553afa8, 67353810417f6c19, 4e9b58cc637d9272.

Do not call 30fps displayed during loading gameplay performance; FPS counter can keep updating on dark or preloader frames. Stable 30FPS FAIL, texture parity UNVERIFIED, player-controlled gameplay UNVERIFIED.

### R1060 signed independent replay

Owner-local R1060 read-only auditor SHA-256 52b23bf6065816556c3ee0deeeeac8b2054c8dbd5e951cf9675338d8b90f5206. It checked **31/31 PNG hashes**, **14/14 census hashes**, game/runtime EXEs, original save files, all raw logs and state, actual 578.351s run and exit0. It parsed the three exact failed PSOs and full end-of-run frame summary. Exit 0, receipt ID 79296f77bd1c42f8674c3162; signed receipt SHA-256 9a6e52bf9c18d8dd447b588af580d7b2289afadb08500e164c55dab1b522bfe4, Ed25519 signature independently verified. This is **read-only evidence acceptance**, not a signed external runner completion receipt.

R1010_575_SECOND_NATIVE_SOAK=PASS
R1010_IN_WORLD_RENDERING=OBSERVED
R1010_FPS_STABILITY=FAIL
R1010_GAME_SAVE_CONSUMPTION=UNVERIFIED
R1010_PLAYER_INPUT_CAUSALITY=UNVERIFIED
R1010_RENDER_PARITY=UNVERIFIED

## R1050 minimal sparse GPU copy queue synchronization candidate

R965 separate physical D3D12 debug run observed message IDs 1047 (31 cross-queue tile mapping errors), 538 (34 wrong buffer states), 1334 (52 enhanced-barrier layout errors), 622 (3 wave64-on-wave32 shader errors). The R1010 run did not clear those known errors.

Code roots inspected: crates/larp-gpu/src/sparse.rs (sparse::send) and crates/larp-gpu/src/host.rs (Host::behind_copies, Host::tiles_send). The R1006 known source was missing a copy queue fence wait before UpdateTileMappings **for both maps and unmaps**. The existing Host::behind_copies primitive is already capable of signal/wait fence ordering. This matches a specific physical GPU error mechanism described by upstream LARP issue 2706 and PR 2378 (only unmaps):
https://github.com/larpcity/larp/issues/2706
https://github.com/larpcity/larp/pull/2378

Cloned 312 preimage-hash-matched files from R1006 to E:\NEPTUNE-R1050-TILE-QUEUE-FENCE-SOURCE without changing originals. The **only executable logic change**, inside Host::tiles_send immediately before dispatching the graphics queue UpdateTileMappings, is:

    self.behind_copies(crate::queues::GRAPHICS);

Both map and unmap now queue a wait for prior copy-queue operations. The original compute-flight unmap ordering and subsequent sends_signal path remain untouched. Nearby source comment corrected to describe copy-queue wait. No new scheduler, cache, worker pool, heap manager or second governor.

Baseline Host SHA-256 ef262cc67e7d36d2ea60c18985b319b0682878c2a915e9a3dae6ce276d12c42a
R1050 isolated patched Host SHA-256 cc93fe91c1c4d4c68f1f3d758c4b5da3376ca5e14f064d173d0ec50cde029ac7
R1006 first-frame pipeline make.rs unchanged SHA-256 9bf1ad4aaf7bfc65e68423225b33cc615278a3b3e4e7f90775fed1947fef2b57

R1050 static order gate source SHA-256 245b92985632dcdde01ad4814adeb4feb86ea732d24b231a44323b762adcd9ab:
- synthetic selftest: 3 PASS, including missing or misplaced wait mutants
- original preimage: intentional exit 1 (MISSING_COPY_WAIT_BEFORE_TILE_MAPPING)
- isolated patched source: exit 0, static order PASS, signed receipt 8e59d89a11a3577275a40b5e

Rust native Windows command: cargo test --locked --offline -p larp-gpu --lib --features mip-tap.
Output: **51 passed, 0 failed, 1 ignored**. Compiler used the exact R1050 isolated patched crate. Coding connector returned an internal error AFTER spawning the test, thus do **not** assert its signed completion receipt. Independently checked actual cargo stdout SHA-256 f617fdaa131188939e010979238db78611937552b93d5a51385b0125da519adc and stderr SHA-256 9690d1beeb1b368301d9f3d3541d6ecb046f6c1b58ddf7e91e800cb831598335. R1053 local independently signed read-only verifier SHA-256 3107a2b9966448bf95def6a57ded72c11ccac8e4f18f9b952ae5ab4009ee806e validated logs+source, receipt d5f134d3a4dfd6e2ac1abac3, receipt SHA-256 fe055fcef7ef1f0e42355863eccfa621963d4a6bd98f253507fb5876d5d22cf2, signature independently valid.

No R1050 release EXE built or launched: another externally owned R1001 native Windows game is running. Do not interrupt it or start another GPU workload. D3D12 physical ID1047 elimination, GPU frame-time regression, source save loading, all image parity and scene-matched A/B performance remain **UNVERIFIED**.

R1050_PATCHED_SOURCE=ISOLATED
R1050_STATIC_RED_GREEN=PASS
R1050_NATIVE_RUST_GPU_UNIT_TESTS=51_PASS
R1050_RELEASE_EXE=NOT_OBSERVED
R1050_HARDWARE_ID1047_CLEAR=UNVERIFIED
R1050_STABLE_FPS_IMPROVEMENT=UNVERIFIED
PRODUCTION_RELEASE=BLOCKED

## Required next gate

When R1001 ends naturally, compile R1050 in a separate Cargo target, inspect EXE SHA and launch one owned native D3D12 debug run. Compare exact validation counts 1047/538/1334/622 with R965, preserving scene and hardware state. Only then run separate non-debug matched-save, matched-scene frame-time tests, including 1% and 0.1% low, P50 FPS, MIP missing, pipeline drops, RAM/VRAM, GPU timestamps and side-by-side screen parity. Do not broadly rename working LARP interfaces, alter original save/game, merge or promote production release without verifying the dependencies.

NEPTUNE OPTIMIZATION DOCTRINE
01 REDUCE WHAT MUST NOT EXIST
02 REUSE WHAT ALREADY EXISTS
03 RECYCLE WHAT IS NO LONGER USED
EXECUTE ONLY WHAT MUST BE EXECUTED
CORRECTNESS BEFORE PERFORMANCE
EVIDENCE BEFORE CLAIMS


## R1001 completed native default-wait control and R1070 release-log boundary

R1001 baseline control executed original R960 NEPTUNE.exe (SHA-256 335750962143e731336434f0c92921433a1766268caf8726c169d9d7d5396764) and original game + isolated SARC0015 source on the same RTX 4060, with default pipeline wait (not the R1009 first-frame wait policy). PID 10712 ran 578.646s, cooperative TIME_BOUND close exit code 0, 14 Win32 memory census samples, source original files unchanged and diagnostic soak PASS.

End-of-run 60s frame summary from R1001 stderr (SHA-256 d27662e452fae550502509ba9d65d4b610bf88dfacafdb7c20c3c6bc2175e251):
- FPS 19.9652, 1% low 6.41995, 0.1% low 2.34920.
- 512 >=50ms rolling 60s stutters, 4,249 cumulative over 9,702 intervals.
- MIP missing/frame P95 across reporting windows 33.69.
- Host FPS reporting-window median 20.0.
- The exact same three compute PSO refusals as R1010.

Compare R1010: 578.351s, last rolling 60 FPS 18.4871, 1% low 2.1712, 0.1% low 0.8872, 485 rolling stutters, MIP report P95 35.69 and host reporting-window median 18.3. At the 300s capture R1001 actor was **riding** the bicycle while R1010 actor was **standing next to** it, with different camera and scene activity. This is **not a matched-scene A/B** and proves no performance regression or improvement. Both native title soaks PASS the timer, both FAIL stable FPS.

R1052 subsequent isolated patched R1050 release cargo build was started once after the external R1001 game naturally exited. The connector returned an internal tool error AFTER launch, so there is no signed runner completion receipt. Its owner-local Cargo stderr SHA-256 84eb7891cd63edb0fcfe7b735a53f9d4869bbbe6210d24a050f1932bf1f0b8a3 contains a completed **release** profile in 1m28s; stdout is empty SHA-256 e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855. Exact source hashes remained pinned.

Crucial boundary: requesting the release EXE's filesystem identity through the connected Coding plane returned **DENIED: coding multiple hard links denied**. No alternate tool or path was used to read/bypass that denial. The executable bytes/hash, reproducible release artifact and hardware test are therefore UNVERIFIED even though the compiler reports release completion.

R1070 owner-local independent read-only audit script SHA-256 4f8b4bf875c977822db3848b2e1d50c3cf444d38d3c6d03f249117efa145accd checks original R1050 host/make/lock sources and R1052 Cargo stdout/stderr plus completion and NEPTUNE binary naming in the log, without reading the denied EXE. Exit0, signed receipt f1080729d3f32773bca06928, SHA-256 4fdd58f6b456aeb9d35dd2ad57cb40492f23f767f32b46fa1712518b0f0b1f3b; Ed25519 independently verified valid. The two earlier R1070 verification attempts failed because of an erroneous expected hash and an overly strict logger substring; those were corrected against actual bytes and were **not** reported as PASS. Original runtime and game never mutated.

R1001_NATIVE_SOAK=PASS
R1001_SCENE_MATCH_WITH_R1010=FAIL
R1070_RELEASE_COMPILER_LOG=OBSERVED_FINISHED
R1070_COMPILER_LOG_SOURCE_PINS=PASS
R1070_RELEASE_EXE_IDENTITY=DENIED_UNVERIFIED
R1070_NATIVE_R1050_GPU_VALIDATION=NOT_RUN
R1070_PRODUCTION_RELEASE=BLOCKED


## R1071 independent control replay (added after both native runners exited)

The R1001 default-wait control was independently re-verified with the same frozen-hash read-only acceptance method as R1060, not inferred from the application's own PASS text. Owner-local script SHA-256 859ea86865c45975b610914efd68438685b7109425a45bf81336a6a6e83f208b checked **31 of 31 PNG captures** and **14 of 14 Win32 census files**, original R960 runtime/game/SARC0015 files, stdout/stderr/state, native PID 10712, wall 578.646s and cooperative exit code 0. It independently parsed 110 frame summaries, 490 MIP windows, three exact compute PSO refusals and the last 60s FPS/low/stutter fields.

R1071 independent audit exit0. Signed receipt ID 9aa4f19cc5efc1ba05332c6b, SHA-256 ceeecf3ecb7c1576840fea029efac1b3edde48ba052f728fe3c3368719d92564, Ed25519 signature independently verified valid. R1001 has no claim of input-caused player control, original game save read success, pixel parity or stable 30 FPS.

R1071_R1001_575S_READONLY_ACCEPTANCE=PASS
R1071_CAPTURE_HASH_PARITY=31/31
R1071_MEMCENSUS_HASH_PARITY=14/14
R1071_NATIVE_EXIT=0
R1071_FPS_STABILITY=FAIL
R1071_SCENE_MATCH_TO_R1010=UNVERIFIED
