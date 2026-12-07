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

R555 release executable: NOT BUILT. R555 native gameplay/soak: NOT RUN. Stable 30 FPS: UNVERIFIED. Other source artifacts and the game remained untouched by this patch. The older R545 425-second native run terminated at an 8 GiB free RAM guard and is NOT proof that GPU budget alone caused system RAM pressure.

R556 inspected hash-bound R545 raw log and found ZERO DEBUG-class memory accounting lines `the layer's memory on the host device` / `the card's budget`; current source `hostmem::second()` emits them only at DEBUG. A fresh GPU accounting receipt needs deliberate diagnostic logging plus byte-level separation of DXGI_LOCAL, DXGI_NON_LOCAL, 13 named pools, heap free, driver/runtime unaccounted, and private process memory.

Known further risks NOT FIXED: Shadow callers may reserve PLACED_SINCE before applying their own buffer cap and before D3D12 allocation; failed GPU resource creation may leave a transient reservation until the next figures refresh. A complete repair needs an epoch-bound release contract and negative tests, not an unchecked subtract. This narrow patch does not solve memory growth, malformed compute shaders #251, FPS stalls or player-input-to-motion gameplay proof.

NO Scheduled Tasks, driver profile, production activation, or game-file mutations. Keep this PR DRAFT. Rollback: in an isolated worktree, `git apply --reverse patches/R555-ATOMIC-GPU-ADMISSION.patch`, or use pinned R542/R518 runtime. Do not merge until the native binary is built, 575s run matches a workload, GPU allocation counters show admitted bytes, and the image/input/performance gates pass.