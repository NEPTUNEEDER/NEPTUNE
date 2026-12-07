# R513–R514 native frame pacing evidence

Date: 2026-12-07. Owner-local Windows x86-64 / NVIDIA RTX 4060. This is an **experiment report**, not a production release or player-controlled gameplay proof.

The earlier R510 report is at `docs/R510-RESOURCE-GUARD-AND-STUTTER.md`. R511 is the unchanged native control for these follow-ups.

## Exact invariant

- R506 executable SHA-256: `87a97057a5f06ed349cf7b6141854c5ee7b0d419773ce6d50222580daa4b3cde`
- Owner-held title executable SHA-256: `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`. Runner checks this before and after each run.
- Source HEAD recorded by runners: `85036fc0e766f5608061cb437ff02b21189ef74d`; existing experimental worktree remained dirty, with no source edit or rebuild in these two experiments.
- Preload threads 12; stream budget 2500 MB; precompiled DXIL manifest 154 pinned entries; cached pipeline and shader index hashes unchanged before and after; DRED requested; frame-rate cap 30.
- `LARP_PIPELINE_WAIT_MS=8` in R511, R513 and R514.
- Three individually guarded Windows native runs, each targeting 185 seconds, using the same R506 EXE. These are **not** 540-second heavy-world soaks.
- No original game modification, protected executable replacement, driver-profile update, Scheduled Tasks activation or production promotion.

## Important configuration defect

R511 used `LARP_RESOLUTION=1080p`. This is **invalid** for the existing runtime. The actual stderr reports that the option was not used. The source setting accepts precisely `3840x2160`, `2560x1440`, `1920x1080`, `1664x936` and `1280x720`. R511 stdout said output was the title's own saved setting.

R514 changed only this option to `LARP_RESOLUTION=1664x936`. Its stdout independently confirmed `resolution=1664x936 (LARP_RESOLUTION)`, an output size of `1664x936`, a 78 MiB UI pool and that the title previously selected `1920x1080`. The runner includes a fail-closed assertion for the accepted setting. The output-pixel reduction against 1920x1080 is 24.89%; render/GPU workload need not scale with this value.

## R513 upscaler availability probe

R513 removed `LARP_UPSCALER=off` from the R511 control to exercise the existing automatic upscaler path. It did **not** activate DLSS or FSR. Actual stdout:

```text
DLSS not there: SuperSampling.Available Some(0)
FSR not there: LARP_FSR_PATH unset
not used: neither DLSS nor FSR is there
```

Consequently an FPS comparison with R511 does **not** measure a successful DLSS/FSR implementation. No external upscaler was installed and no runtime code changed.

## Native result comparison

The tabulated FPS values are medians of telemetry windows, **not a paired per-frame trace**. `heavy` is merely an audit threshold of at least 2,000 draws/frame; it does not classify player-controlled gameplay.

| Signal | R511 baseline | R513 upscaler attempt | R514 valid resolution |
| --- | ---: | ---: | ---: |
| Script target duration | 185 s | 185 s | 185 s |
| Observed native wall | 188.159 s | 188.201 s | 187.934 s |
| Native exit code | 0 | 0 | 0 |
| Strict process verdict | PASS | PASS | PASS |
| All FPS windows | 35 | 35 | 35 |
| Median FPS, all windows | 27.7 | — | 26.8 |
| Heavy-draw windows | 14 | 19 | 16 |
| Heavy-draw median FPS | 24.7 | 20.0 | 21.4 |
| Heavy-draw median frame time | 40.6 ms | 50.0 ms | 47.0 ms |
| Peak sampled process private bytes | 18,352,369,664 | 18,419,871,744 | 18,011,553,792 |
| Heavy-draw median FPS with pipeline pending=0 | 25.4 | 20.6 | 21.4 |
| Accepted output resolution | title's saved setting | title's saved setting | 1664x936 |

For R513, one run has more high-draw windows and higher draw counts than R511. R514 also differs in draw counts and scene progression. Do **not** infer causal performance regression from these cross-run differences. The positive result is configuration admission and native process survival; **stable 30 FPS is not proved**.

At high draw counts pipeline `being made` sometimes reaches zero while FPS remains under 30. This is counterevidence against attributing all sustained frame-time cost to shader compilation. CPU submission, resource residency, GPU command execution, synchronization and streaming need frame-ID-correlated timings under repeatable gameplay.

R514 emitted four successful Win32 `PrintWindow` captures (checkpoints 30, 80, 105, 145 seconds). Capture checkpoints 125, 165 and 180 failed `WINDOW_SIZE_INVALID`. No screenshot from this probe establishes player input producing movement or camera response. R514 did not run late stick inputs scheduled beyond 390 seconds.

## Signed action receipts and audit digests

- R513 script SHA-256 `6b2f33e872fc9247e70b474bc8ed56e61cd75491a6a81ce86e4fba460aeda7cc`; signed file-write receipt `b79d5c94931f4078fe8ffbd9`; runner self-test 7/7; signed native command-run receipt `abc05a93f98e2935e4e63520`, receipt SHA-256 `012c15d429c2123da6f4c414456ab8142d3f74b52537005dc876f79f2e63dd9a`.
- R513 stdout SHA-256 `5fba30ab6ae36855456e80fbd2e727092713f7dc0074214b8af208c3f382096c`; stderr SHA-256 `5d0ad93e4a4bd287700a6053ea9c0e37bb9ba19b13f46ccfc64c25cb1fdcb281`; final state SHA-256 `462abc3269893ad5794497fab70a2d1c3fd1cc554fac40792ad629781e84c9e7`.
- R514 script SHA-256 `0ea756be10af748881698eedcc01a3275aac12f24eaae203ae4e80c3edbcc58e`; signed file-write receipt `41f0c10a07c4c6d4dfcd885c`; runner self-test 7/7; signed native command-run receipt `bb7898c4f9a87c387a5963b4`, receipt SHA-256 `90212f2fdf57bdf8a7b23510d80ccee0d9b5c10202e9f691ee217ad018fcf0cd`.
- R514 stdout SHA-256 `131aedbe12cc9dbbf34db5f9a5c80c305ab007a0b0fe7648b08a1a84b24dae08`; stderr SHA-256 `98df87eaabf5fefb549af81a709bc2c3ad81ca3b690d0d1f7fb2f7102035016d`; final state SHA-256 `87541cc28a2aaf936d1e8627306ccbe2205b93ddbb0227f12077680f21804576`.
- Both command receipts were checked through the DEADBYTE MCP Ed25519 verifier and returned `signature_valid=true`. Signature proves identity of the action receipt, **not** player-control or frame performance.
- Detailed native logs, scripts, screenshots and game content remain **owner-local private evidence**. They are intentionally not published in the repository.

## Next smallest changes

1. Fix the script/capture test harness to validate the Win32 window size after title resolution change; retain owner/creation-time binding and do not count an invalid capture as a passed screenshot.
2. Build a repeated, equivalent scene/route benchmark: per-frame identity, draw count, CPU record, pipeline wait, GPU queue and fence wait, texture residency and streaming byte counters; compare under identical resolution and cache warm state.
3. Find the first failing owner for R510 heavy-world memory growth; preserve the 8 GiB available-RAM guard. Do not turn off resource guards to make a soak pass.
4. Only when a genuinely enabled and logged upscaler is available, compare it against the same reproducible route. Keep frame generation out of native FPS claims.
5. Preserve the current compact `NEPTUNE STATUS` overlay and square-corner layout; redesign only after frame pacing instrumentation. Do not reintroduce `NEPTUNE / MONITOR`.

**Verdict:** `NATIVE_PROCESS=PASS`; `VALID_1664x936_CONFIG=PASS`; `DLSS_FSR_ENABLED=NO`; `STABLE_WORLD_30FPS=UNVERIFIED`; `HEAVY_WORLD_540S_SOAK=FAIL_OR_UNVERIFIED`; `PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED`; `PRODUCTION_RELEASE=BLOCKED`.
