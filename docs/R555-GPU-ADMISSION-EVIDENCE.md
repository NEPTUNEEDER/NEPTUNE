# R555 GPU memory admission

2026-12-07 Windows x86-64. Experimental LARP-derived source patch. NOT PRODUCTION.

## What was actually in the source

`crates/larp-gpu/src/cardmem.rs` already owns hardware-adaptive video memory budget decisions. It queries DXGI figures through Host, clamps optional --card-budget against the system budget, sets target below budget by max(budget/16,256 MiB), reserves a texture cushion, controls copy placement/texture detail, and classifies the pools kept by `hostmem.rs`. No separate Adaptive Runtime Governor was created. Windows hardware query on this machine reported NVIDIA GeForce RTX 4060 and 32 GiB installed RAM. Direct GPU usage and process private RAM are NOT the same counter.

`may_place()` did a load + check + fetch_add on `PLACED_SINCE`. Concurrent copy-placement threads may both observe the same old usage and each admit a placement beyond their shared 80%-of-budget limit. `may_grow()` added three u64 quantities without overflow checking. This is a source-level race risk; the RED concurrent test did not reproduce oversubscription in the one tested run, so it is not claimed as a native observed race.

## Narrow change

Detached worktree `E:\NEPTUNE-R553-GOVERNOR-CANDIDATE`, base Git HEAD `85036fc0e766f5608061cb437ff02b21189ef74d`, copied exactly 11 source edits from the separate R542 lighting candidate. Frozen original `cardmem.rs` SHA-256 `8522aadc5a3d6b59c22344728bb5583780a372bc8c979ebe56efb639b6e9af3f`. Modified `cardmem.rs` SHA-256 `f6e8f83eae46b57d357b56cb35182d525c81bb76ecd0304cf6950d925640f99e`.

`patches/R555-ATOMIC-GPU-ADMISSION.patch` changes ONE Rust file, +63/-6 lines including 3 targeted tests. SHA-256 `28b723400c48056b325d7a580619f5e60b089f61c66df16d7912ac8dc8047f96`, 4146 bytes. Verified `git apply --check --whitespace=error` against R541 (original) and `git apply --reverse --check` against modified R553, signed receipt `103552af4b58ec5e20697f41`.

`growth_permitted()` now refuses overflow using checked_sub. `reserve_placed()` now claims space using atomic `fetch_update(Relaxed,Relaxed)`: a single successful compare-exchange reserves within current headroom; rejected submissions do not mutate the ledger. All other memory policy, retention limits and stream budget are unchanged. The frame-snapshot reset of `PLACED_SINCE` and the later Shadow GPU allocation remain as before; do not infer complete residency correctness from this patch.

## Actual Windows tests

RED, before fix: 3 selected GPU unit tests, 1 PASS, 2 FAILED with `attempt to add with overflow`, process cargo exit 101, log SHA-256 `8f93618049a89bf77898c801a9368f1e74b9a1d371ad145b013c5c9b4dfbe207`, signed execution receipt `b3d3e2b818de5efdc7304b9e`. The concurrent test PASSED in RED, so that specific runtime interleaving was not observed.

GREEN: `cargo test --locked --offline -p larp-gpu --lib r554_ -- --test-threads=1` -> 3 PASS, 0 FAIL, log SHA-256 `7b1c9fb6db1131cf9dc520820ac75a451c6d27923364427de8660574cc201885`. Full `cargo test --locked --offline -p larp-gpu --lib -- --test-threads=1` -> 24 PASS, 0 FAIL, 1 IGNORED, full log SHA-256 `dd9bfffce9f3187b30aa2189bb1d611ce36e7f5e7a237464da80f8c06bb9def2`, signed receipt `6172cf1fb18218a5593285ac`. `git diff --check` PASS.

`cargo fmt --all -- --check` exited 1 and generated a log with formatting differences in unrelated pre-existing files, including `crates/larp-tracy/src/lib.rs`. No auto-formatting mutation was made. Format gate is NOT PASS; do not widen the diff to unrelated style changes. Log SHA-256 `2dd7a24d7350ac72972f8106ca096271c6554dbe40877943bfd640b63534cca0`.

## Live GPU and native execution gates

Separate external `cargo/rustc` and `NEPTUNE.exe` processes appeared during this development round, so the R555 test was gated and retried only after compiler processes disappeared. At 16:08:43 UTC an external `NEPTUNE.exe` PID16052 (started 16:07:09 UTC) remained live. Do not start another runtime, compile release against a shared target during a live run, terminate it, or claim the other session's run as this patch's receipt.

At draft-PR creation the release executable and native soak were not yet tested. R563–R566 below now supersede that preliminary status. The older R545 425-second native run terminated at an 8 GiB free RAM guard and is NOT proof that GPU budget alone caused system RAM pressure.

R556 inspected hash-bound R545 raw log and found ZERO DEBUG-class memory accounting lines `the layer's memory on the host device` / `the card's budget`; current source `hostmem::second()` emits them only at DEBUG. A fresh GPU accounting receipt needs deliberate diagnostic logging plus byte-level separation of DXGI_LOCAL, DXGI_NON_LOCAL, 13 named pools, heap free, driver/runtime unaccounted, and private process memory.

Known further risks NOT FIXED: Shadow callers may reserve PLACED_SINCE before applying their own buffer cap and before D3D12 allocation; failed GPU resource creation may leave a transient reservation until the next figures refresh. A complete repair needs an epoch-bound release contract and negative tests, not an unchecked subtract. This narrow patch does not solve memory growth, malformed compute shaders #251, FPS stalls or player-input-to-motion gameplay proof.

NO Scheduled Tasks, driver profile, production activation, or game-file mutations. Keep this PR DRAFT. Rollback: in an isolated worktree, `git apply --reverse patches/R555-ATOMIC-GPU-ADMISSION.patch`, or use pinned R542/R518 runtime. Do not merge until the native binary is built, 575s run matches a workload, GPU allocation counters show admitted bytes, and the image/input/performance gates pass.
## R563–R566 actual Windows release and native game results

Native Windows release built with `cargo build --release --locked --offline -p larp`, exit 0. R563 PE AMD64 15,192,576 bytes, EXE SHA-256 `512296800cc3af504f836b86fdb68b2e40c76061aecc8310fc8cfe9cb6208cfe`. Build log SHA-256 `3118a79edea63381a9493e39f3fdf6ae02900ca3b82eb67a7ced3b6db2d94904`, signed receipt `826ac479890ab4347a24e00d`. Build has 5 preexisting warnings in unrelated input/UI modules, NOT a warning-free build. R542 known-good EXE hash unchanged.

R564 staged an isolated executable under `E:\NEPTUNE-R555-ATOMIC-GPU-RUNTIME` with hash-pinned D3D12 Agility DLLs and a new provenance SHA-256 `476aa7d3195efa822c0766c683c9461394de457798ef39342a077ef8b1c176a6`, signed receipt `01ef8a1594e6e9d3aef621fb`. Original game unchanged. R565 575s native runner `D:\Projects\NEPTUNE\private-evidence\R565-R555-ATOMIC-GPU-WAIT8-575S.ps1` SHA-256 `a9335ce2ba3dbdc45f20e06c211c0ae4b7f747547524fe108bdf6b8ec7305930`; strict verdict selftest 7/7 PASS, receipt `db55e58a8dcf8e4c4978266b`. Runner uses the same 1664x936 series-s/wait8/preload12/subrender8 settings, original game+input SHA pins, and resource guards as R545.

Native R565 actually launched NEPTUNE.exe PID1800 at 2026-12-07 16:15:20 UTC. The remote tool call failed internally after process start; state and process were observed independently throughout, WITHOUT another launch. It reached checkpoint 400s with 1664x936 window and multiple SHA-pinned captures; cooperative SC_CLOSE succeeded. Observed wall time **404.470 seconds**, native EXIT0, `CLOSE_REASON=RESOURCE_GUARD`, strict `SOAK_VERDICT=RESOURCE_GUARD` **FAIL**. The last free system RAM sample was **8,313,020 KiB**, below the 8-GiB guard (8,388,608 KiB); process private bytes last 19,251,085,312, peak 19,288,698,880. Game input SHA unchanged PASS; state file SHA-256 `0c58eb89e3847555010bd6f39e5bc4cc8a406af49e83c1c8e22f5497deea6dcf`, STDERR SHA-256 `2e17a040ea429b345604eea488daab2a48ce77a421437354f26066f11bfa88e3`.

R566 executed a hash-pinned parser against full R545 and R565 raw native logs and states, with parser selftest and source hash rechecks, signed receipt `7480dab84fb447cbab2fe494`. Canonical local manifest `D:\Projects\NEPTUNE\private-evidence\R566-ATOMIC-GPU-NATIVE-AUDIT-20261207\MANIFEST.TXT` SHA-256 `69185594527617766a7323e2a3ffd3183e0b44a6270296887dd5e4d047a53376`. Definition: heavy-draw timing window has >=500 draws/frame, NOT a matched scene/sequence.

| Metric | R545 lighting baseline | R565 atomic GPU candidate |
| --- | ---: | ---: |
| Recorded FPS windows | 81 | 77 |
| Heavy-draw windows | 52 | 55 |
| Heavy-window FPS median | 21.80 | 21.80 |
| Heavy windows with generic pipeline drops | 19 | 20 |
| Max reported dropped draws/frame in a window | 750 | 665 |
| Missing DXIL compute shader warning lines | 29 | 29 |
| Peak process private bytes | 18,891,628,544 | 19,288,698,880 |
| Minimum free system RAM KiB | 8,381,688 | 8,313,020 |
| Observed wall seconds | 425.312 | 404.470 |
| Strict 575s soak | RESOURCE_GUARD FAIL | RESOURCE_GUARD FAIL |

R565 window-level log example around 16:20:45 UTC showed 26.6fps, 37.6ms/frame, 1184 draws/frame, zero dropped PSO draws in that single window, graphics queue 21.78ms/frame, `ExecuteCommandLists` 5.41ms/frame, blocking frame-event wait 14.78ms/frame, and time awaiting submission between graphics lists 9.270ms/frame. These are overlapping timing scopes; do NOT add them as a single frame budget. FPS is not stable 30. R545/R565 use shared caches and different progress timing, so the same median FPS is NOT a causal matched A/B performance proof.

Bottom line: R555 is a tested atomic reservation/overflow correction, NOT a solved VRAM residency or process memory leak. Runtime reached world rendering and retained original game hash, but never produced player-input→observable response gameplay proof. Native long soak FAIL; visual same-scene lighting parity UNVERIFIED; stable30 FAIL; 29 missing DXIL warnings unchanged; release promotion BLOCKED.

Do not merge draft PR #252 into NEPTUNE main or activate this EXE as production. A complete system RAM defect fix requires owner/lifetime evidence for the process private allocations, source memory breakdown (DXGI_LOCAL vs NON_LOCAL vs host pools vs driver) and controlled matched benchmark. This patch alone cannot certify those results.