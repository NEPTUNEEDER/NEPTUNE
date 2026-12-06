# R357 — Warm PSO title soak and larp source boundary

Date: 2026-12-06 (Asia/Bangkok). Stage: INVESTIGATION. This is original evidence documentation, not a release of game assets or inherited GPL source.

## Verdict

| Boundary | Status | Exact meaning |
| --- | --- | --- |
| Owner-native bounded no-input title execution | PASS | Time-bound close, WM_CLOSE accepted, process exit 0 |
| Physical Windows D3D12 pipeline-library load | PASS | 95 successful host PSO loads observed in the title process |
| GPU pipeline creation | PASS | 541 host PSOs created in that same process |
| GPU first-plane sample visibility | FAIL | Six sampled first-plane PNGs show only black pixels |
| World gameplay / player input | NOT TESTED | No control input and no demonstrated world frame |
| Performance A/B, FPS, or renderer parity | NOT TESTED | No matched baseline workload or output parity |
| Production compatibility | BLOCKED | World rendering and gameplay are unproven |
| Larp source inspection | PASS | Pinned GPL-3.0-or-later source, semantic paths inspected |
| Claimed larp performance improvements on NEPTUNE hardware | UNKNOWN | Neither CPU/GPU correctness nor A/B latency measured |

## Pinned baseline

- Owner-only GPL-derived VIctory investigation branch: investigation/r335-window-frame-hold-20261204
- Code commit: 6cb9e772f7054919945659a1b28ebfdb7746396c
- Owner-only R357 ledger receipt commit: 29f19ec4fe75ef0af051a6f72cb440e624705d5d
- Binary: D:/Projects/NEPTUNE/bin/R356C/victory.exe
- Binary size: 11,510,784 bytes; SHA-256: 4784F9001FF0568C1225AB1F811FA4158A187C1F9AE9CD58A2BDA447E2E82B16
- Launcher: D:/Projects/NEPTUNE/tools/R357-OWNER-WARM91-FRAMELOG.ps1
- Launcher SHA-256: D10B5F48FC15FA0A8D4DE86755BD65233B62EC30F3531EFCA2E1549B83714AAF
- Offline warm cache seed: 286 files, 260,171,373 bytes total.
- Seed host-pipelines.bin: 3,737,430 bytes, SHA-256 98F8B84640A9D771CE5382EC1628E883DB5B2FE70337E925AEA4D2B6BB9256EE.
- The source, executable, seed cache and game were not modified during this run.

## Native reproduction

Owner-authorized physical Windows 11 x86-64 title run, console series-s, no input, diagnostic plane zero.

    DEADBYTE MCP coding_command_run
    root_id=projects
    command_id=powershell_script
    cwd=NEPTUNE
    script_path=NEPTUNE/tools/R357-OWNER-WARM91-FRAMELOG.ps1
    script_sha256=d10b5f48fc15fa0a8d4de86755bd65233b62ec30f3531efca2e1549b83714aaf
    timeout_ms=300000
    execution_nonce=35735735735735735735735735735735

- Native title PID 14372
- Start UTC: 2026-12-06T08:41:45.7386780Z
- End UTC: 2026-12-06T08:45:09.6573880Z
- Elapsed measured by command host: 205,962.804 ms
- CLOSE_REASON=TIME_BOUND; WM_CLOSE_ACCEPTED=1; EXIT_CODE=0
- Command receipt: 8e5b93572c5e517e18612acd
- Signed receipt SHA-256: 86efeae2d604ba7177e87a15a09de11915ad501daf5c26979b13c31017f70aea
- Receipt verification: signature_valid=true
- Full game executable SHA-256 before/after unchanged: E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993

The runner requested 1,440 polls with a nominal 125 ms interval, hence a nominal 180-second title soak. The SAMPLE_SECOND labels are poll counts multiplied by 0.125, not exact wall-clock timestamps; script and cooperative shutdown added overhead. No resource guard fired.

Owner-private raw evidence, never published in this repository:

    D:/Projects/NEPTUNE/private-evidence/R357-OWNER-WARM91-FRAMELOG-20261206/

- state.private.txt SHA-256 DBD9DAB66FEC527C1299441C2C41B7F569871C97FB8D2B069EC8B972E2317F40
- stdout.private.log SHA-256 E4F2297FD15A9E40735FDB56D0D33A4CB5F3704E3A6CF6A2DB7C7AD2120B7387
- stderr.private.log SHA-256 A5CA5819955A16F71B8E0F46AF835EB95247C8F80ACFB398FFCA16FBB9755454

## Pipeline first observable boundary

Host pipeline library loaded 3,737,430 bytes, mapped=true, from the copied seed.

Native title process counters at cooperative shutdown:

    host pipelines all made made=541 loaded=95 started_early=1202

The early list contained 1,504 keys. The R356 library implementation increments LOADED only after the host D3D12 library returns a pipeline successfully. Thus this is direct evidence that 95 host PSO load calls succeeded during the title process. The counter includes speculative early work; it does not identify whether the game actually drew using each loaded PSO.

The library was saved at 83,419,658 bytes at shutdown. This is a disk-serialization size, not a measured allocation leak. The higher created count is evidence that offline preloading the earlier 91-item fixture did not eliminate later runtime PSO creation. Startup cache validation and shader/state recipe identity still matter.

The private memory poll recorder captured 36 samples. Within the 24 samples after nominal tick 60.125: minimum 6,966,816,768 bytes; maximum 7,783,976,960 bytes; mean 7,335,500,288 bytes; final 7,659,339,776 bytes. A guard enforced max private 12,884,901,888 bytes, min physical free 6,291,456 KiB and C/D disk free 8,000,000,000 bytes. The process stayed below these guards for the bounded no-input run. It is not proof of a free-roaming world or arbitrary-duration stability.

## GPU source evidence and limits

Frame 1, 256, 512, 1024, 2048 and 4096 captures were 960 × 540, each 1,586 bytes, all sharing PNG SHA-256:

    1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3

At each frame, 1,200 sampled pixels were RGBA(0,0,0,255), all black. This run explicitly selected first Present plane (VICTORY_PRESENT_PLANE=0). R340 separately sampled a nonblack second-plane native window. Their differing plane, frame, session and diagnostic mode do not establish the cause of intermittent black frames or full two-plane composition. We must not mark world rendering or gameplay PASS.

VICTORY_FRAME_LOG=1 was requested but produced no victory_gpu::framelog INFO records; FPS and frame-time distributions remain NOT TESTED. This logging gap is separate from D3D12 library reuse.

## Negative controls

A distinct signed command request deliberately reused the R357 launcher after the successful run. At that moment another owner's victory.exe title process was active. R357 preflight returned exit 110 with R357_PRESTART_DENIED=CONCURRENT_RUN without starting a second game process. Signed negative receipt: b9250d92f552afbdebdb8bc8, verified signature_valid=true. The intended OUTPUT_COLLISION branch was not reached and remains NOT TESTED.

## Donor larp source: architecture and license

- Local snapshot: gamingwithhomie/larp at 0f03265ae8737cad7e2825d9c4ca9c166af70a11.
- Current pinned public revision from 2026-12-06: 459db1396fe1703265add4bccf81753bbd016c0c (183 commits ahead of local).
- Detached source checkout: D:/Projects/NEPTUNE/investigation/R357-LARP-SOURCE-20261206.
- Original local snapshot preserved unchanged.
- The donor LICENSE is GPL-3.0-or-later, SHA-256 230184F60BAE2FEAF244F10A8BAC053C8FF33A183BCC365B4D8B876D2B7F4809.
- [larp pinned source tree](https://github.com/gamingwithhomie/larp/tree/459db1396fe1703265add4bccf81753bbd016c0c).

Inspected source boundaries:

- crates/larp-gpu/src/pipeline/blobs.rs: one hashed, driver-context-scoped disk blob per host PSO; validates length and hash and uses a bounded serialized file-write protocol instead of rewriting the entire library.
- crates/larp-gpu/src/pipeline/make.rs: releases speculative graphics PSOs that have not been requested by draws, preserving driver-cached blobs for later demand; compute PSOs have a different lifetime.
- crates/larp-gpu/src/shadow.rs: GPU shadow copy ownership, host references and idle-based reclamation.
- crates/larp-gpu/src/texheap.rs and pager.rs: allocator and resource-budget paths.
- apps/larp/src/heap_events.rs: title graphics heap event hooks with revision-specific provenance and safety boundaries.
- apps/larp/src/hud_virtual.rs: explicit opt-in, build-verified virtual interface redirection.

These are source-inspected implementation choices, not independently tested on this NEPTUNE baseline. Replacing Victory's current entire D3D12 Pipeline Library with larp's per-PSO blobs without differential tests could alter driver-specific binary cache acceptance, PSO ownership, memory residency and save crash behavior. Preserve GPL attribution and notices for any derivative implementation; do not copy it into separately licensed original main without meeting those obligations.

## DIVERGENCE

    DIVERGENCE STATUS: UNKNOWN for world gameplay and performance
    EVENT: sampled frame 1024; native pipeline load count 95 at shutdown
    SUBSYSTEM: GPU pipeline library and Present source plane
    EXPECTED: cached host PSOs can be loaded by the title runtime
    ACTUAL: 95 host PSOs loaded, 541 created, selected first plane black
    FIRST DIFFERENCE: no same-frame cross-plane and draw-use oracle yet
    REPRO COMMAND: signed R357-OWNER-WARM91-FRAMELOG.ps1
    ARTIFACT: owner-private private-evidence/R357-OWNER-WARM91-FRAMELOG-20261206
    REGRESSION TEST: no new source tests; signed native soak and concurrent-run negative preflight

## Rollback and next safe action

The R357 launcher and owner evidence are additive. The known source commit 6cb9e772 remains intact; executable and title input SHA-256 unchanged. Disable diagnostic environment variables or run the preserved R356C launcher for the previous behavior. Revert this documentation through a separate GitHub PR if any evidence is later shown wrong.

Next safe action: isolate a bounded synthetic per-PSO blob cache lifecycle differential with damaged-file, wrong-driver and speculative-release negative cases, then perform matched physical-GPU A/B runs. Do not substitute alleged external FPS numbers for a measured baseline.

Production/gameplay ETA: UNKNOWN.
