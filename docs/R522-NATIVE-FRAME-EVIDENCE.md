# R522 — Native frame pacing and screenshot audit

2026-12-07. Owner Windows x86-64 evidence. No game files, shaders, binaries, screenshots or private logs are attached to this repository.

## Exact observed inputs

- Title: `D:\Projects\NEPTUNE\GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe`, SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`
- R518 executable: `E:\NEPTUNE-R518-STATUS-CANDIDATE\NEPTUNE.exe`, SHA-256 `d8052496567b26f1b815ff6797111f3019ff242b87402857aef65bc81725db7c`
- R518 launch: Series S, native 1920x1080, 30 FPS cap, preload 12 workers, pipeline wait budget 8 ms, DRED enabled, card timings enabled, FastHeap opt-in, `-skipToIIS`, source HEAD `85036fc0e766f5608061cb437ff02b21189ef74d`
- Original R506 staged manifest is **not** valid provenance for the R518 executable (the hashes differ). No promotion allowed on that manifest.

## Native results

| Test | Runtime | Observed process wall | Status |
| --- | --- | ---: | --- |
| R520 | R518 | 186.842 s | PASS 185 s time-bound, native exit 0 |
| R521 | R518 | 494.895 s | FAIL strict 575 s, RESOURCE_GUARD, native exit 0 |

R521's last sampled private memory was 19,612,119,040 bytes at wall 491.009 s; Windows reported 8,370,516 KiB free physical memory, below the run's 8,388,608 KiB guard. The runner cooperatively closed the game. Exit 0 does not mean the long-soak goal passed. The binary and original title hashes were pinned; game hash unchanged was reported by the runner.

## R522 independently checked artifacts

The R522 auditor, `D:\Projects\NEPTUNE\private-evidence\R522-IMAGE-AUDIT.ps1`, SHA-256 `3060e74714d3238ecf844a719b06ec3888be828b70099b4189fb3cb256b3cb34`, verifies the closed R521 state, stderr and original PNG hashes before producing smaller private screenshots. It does not start the game.

- State SHA-256: `b331d3a0d5f6d4dc62ef14ab13534b4d06597011a072c1cd2b2c8f31046872e3`
- Stderr SHA-256: `c6b2d1e545e55b63160be1332fdaee4c8441c432d0a6ae0096c344a30755e0ba`
- Output manifest: `D:\Projects\NEPTUNE\private-evidence\R522-IMAGE-AUDIT-20261207\MANIFEST.TXT`
- Manifest SHA-256: `7f27ad794bc582de1f73fcf89c61b2ec4167c3091ea750a1da46776ecfc5ec7d`
- Auditor execution exit 0; signed command receipt `511c9904325afd2144e41bd2`; independent Ed25519 signature check PASS
- Final auditor selftest: 3/3 PASS, signed receipt `528c9a75a89f97f46a79b9c8`
- Captures verified at checkpoints 145, 240, 450; derived JPEGs kept private. Screenshots show Legal Terms, cinematic credits, and another cinematic cutscene with the NEPTUNE STATUS / PRELOADER overlay, respectively. **Player-controlled gameplay is UNVERIFIED.**

The 1,170,994-byte stderr contained 95 present/FPS/GPU queue report windows. The auditor counted 58 FPS windows reporting at least 1,000 draws per frame. Maximum reported individual Present gap: **2,505.2 ms**, not the high-draw median.

One cold-transition window reported 1.9 FPS, 3 draws/frame, 533 pipelines being made and 259 draws dropped for missing host pipelines. Subsequent heavy-workload windows had graphics queue times near 36 ms/frame (for example 36.87 ms with 3,112 draws/frame and 36.14 ms with 2,795 draws/frame). Those are **different bottlenecks**:

1. Cold pipeline demand and submission starvation produce extreme hitches.
2. Sustained graphics queue work above 33.33 ms prevents strict 30 FPS even with a warm cache.
3. Physical-memory guard prevents the strict long soak from finishing. The memory owner is not yet isolated.

Window averages overlap in pipeline and command-list accounting: do not add time categories as though they were disjoint stages. A rendered cutscene is not evidence of gamepad-controlled play.

## Source/reference findings

`gamingwithhomie/larp` and the two locally available Gimzzy source trees are research inputs, not a drop-in replacement. The inspected R506 pipeline-maker already prioritizes title-requested pipelines ahead of queued prewarm work and prioritizes queued compute before graphics. It also has an opt-in 8 ms per-frame wait budget. Do not reimplement those mechanisms.

Gimzzy 2.0.0's own CHANGES explicitly says its FPS claims have **not** been measured. Consider its used-pipeline tracking and one-time skip behavior only after independent correctness and workload-matched negative tests. Do not copy and enable by default.

## Narrow next experiment

- Preserve R506 and R518 hashes, shader cache and original title.
- Compare a *matched* heavy-world sequence with preload concurrency 12 vs 6; cap 30 FPS. Require the same graphics configuration, screenshot class, draw counts, cache state and scene entry. If they differ, reject FPS parity conclusions.
- Measure queue execution, CPU submission, copies, fence waits and pipeline in-flight counts on the same frame IDs. Count skipped pipelines and dropped draws: a shorter hitch is not a correctness PASS if rendering is missing.
- Only after reducing cold demand, optimize the sustained graphics queue or reduce unnecessary draw/submission work. No unsupported PSO fallback, no fake 30 FPS via frame generation.
- Repeat owner-native strict 575 s guarded soak after isolated, test-backed changes. Never weaken the 8 GiB free-memory safety guard to turn a FAIL into PASS.

## Protected scope and gates

No production source patch, new optimized EXE, GitHub main push, game modification, driver setting, scheduled task, or active release swap in this R522 evidence pass. R518's provenance mismatch remains. `STABLE_30_FPS=FAIL`, `PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED`, `STRICT_575S_SOAK=RESOURCE_GUARD`, `PRODUCTION_RELEASE=BLOCKED`. UI design baseline is `NEPTUNE STATUS`, not `NEPTUNE / MONITOR`.
