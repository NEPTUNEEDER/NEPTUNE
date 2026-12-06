# R366 1 MiB window control and R367 joint shadow/fence correlation

Snapshot: 2026-12-06 Asia/Bangkok. **INVESTIGATION — not a production/gameplay release.** All game-derived raw files remain on the authorized owner's local machine. This public document contains original observations only, not game bytes, shaders, frame captures, caches, keys, or inherited GPLv3 code.

## R366 bounded real-title control: 1 MiB window grid — FAIL

Purpose: falsify the hypothesis that reducing the shadow-window grid from the existing 4 MiB default to 1 MiB prevents the native process memory burst. The locally pinned R365 Win64 executable was **unchanged**.

- Script: `D:\Projects\NEPTUNE\tools\R366-OWNER-1MIB-GRID-240S.ps1` SHA-256 `BD6F1D0BC4B562AD3503CC355C3CFD7F520A355E377CD6754574DFE7480CD51D`.
- Executable: `D:\Projects\NEPTUNE\bin\R365\victory.exe` SHA-256 `DFC80370060772A8AFA39A5F92925D86006A36F06D9A141F9BFD82B9BDEE283F`.
- Title and game assets: owner-local only. The pinned executable input SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993` was unchanged after the run; no title data is published.
- Mode: Win64 D3D12, Series S, no scripted keys, `VICTORY_WINDOW_KB=1024`, window capture, guarded up-to-240s test with unchanged 12 GiB private memory limit.
- Native process PID 12148, nominal sample90.125 private bytes **11,344,293,888**, nominal sample95.125 **15,259,467,776**. The memory guard triggered before the 240-second bound. `WM_CLOSE_ACCEPTED=1`; native child exited 0. **Soak FAIL**, despite cooperative shutdown.
- Window census near the failure: frame2197 `slot_and_list_count=1671`, `slot_and_list_bytes=2,199,912,448`. Host window screenshot 1834×1032 and foreground ownership verification PASS. Raw stderr SHA-256 `04B37A02C882E2094BE90B4B8BA9FB06999D99B26CC06A56E0CB785C1875143F`.
- Screen inspection (owner-local screenshot hash `6B2A1A46B8027E5FAD8575967BBA722408B6874EC3D34BF854A5D2FD04AE7B56`) showed dark loading background, spinner and an overlay roughly **23 FPS / 43.5 ms per frame / 3 draws per frame** at one instant. **No world scene, menu interaction or gameplay receipt**. Overlay sample is **not** a verified sustained game-frame benchmark.
- Signed DEADBYTE coding command receipt `9fc6736ac1dd265ec46a72ae`, SHA-256 `0a3109790cca008a31919445b67186cbcd7ff0d2b7898b6c6eae64b5e81d6afe`, verified with `signature_valid=true`. The first identical command was idempotently deduplicated following a concurrent native owner-run denial; a new authorized execution nonce was used for the actual isolated run.

Interpretation: the 1 MiB grid **did not eliminate** the memory explosion. The 4 MiB R366 GPU fence-correlation run independently failed the same private-memory guard, documented in `docs/R366-NATIVE-GPU-FENCE-CORRELATION.md`. Neither run proves an underlying leak owner or the legality of releasing a GPU resource.

## R367 — original diagnostics extension — source and tests PASS

Source isolation, **not copied into public main**:

`D:\Projects\NEPTUNE\investigation\R367-JOINT-FENCE-CORRELATION-20261206`

Branch `investigation/r367-joint-fence-correlation-20261206`; local commit `d7f83458652bbab102d6e02ee1afbe2023665a8d`; one changed inherited file `crates/victory-gpu/src/memtrace.rs`, source SHA-256 `378916AAA80158273A7252D23567BD84891194E1C590E3C7C93B65E0578366F8`, 43 additions and 4 deletions. Inherited runtime source remains separate under its original license; this original report does not relicense it.

The `NEPTUNE_MEMORY_CORRELATION_V1` opt-in diagnostic record now includes `slot_and_list_count` and `slot_and_list_bytes` beside `completed_fence`. The two values derive from the existing deduplicated shadow window census `window_use()[14]` and `window_use()[15]` only when diagnostics are enabled. Without diagnostics, both are `unknown`, not zero. The host allocations, GPU ownership, lifetime gates, cache and resource submission code are unchanged. **The combined fields are sequential measurements, not an atomic snapshot**. One global fence does not prove ownership retirement of every GPU queue or descriptor.

Evidence:
- RED: focused test `r367_shadow_joint_holders_are_visible_in_memory_row` **failed as intended** with direct Cargo process exit 101, missing expected fields. The first PowerShell process wrapper incorrectly reported 0 despite test assertion failure, so this was reproduced with direct `& cargo` and `$LASTEXITCODE=101` before code changes.
- GREEN after implementation: focused positive and unknown/None negative tests each passed.
- Full diagnostics tests (after file-specific rustfmt): **372 passed; 0 failed; 37 ignored**. Stdout SHA-256 `DA9CB71CF22D658D3D1384570DBC91B39061A6D0E7966C76D22EEAC2D7FFD84A`.
- Non-diagnostics tests: **318 passed; 0 failed; 36 ignored**. Stdout SHA-256 `F2EC5674D6BFD7D8FE1BED645F8E96A74FC75A559795A1398441B34DDAF84CFD`. One pre-existing non-diagnostics dead-code warning in `shadow.rs` (unused `retention_bucket`); not a zero-warning claim.
- `rustfmt --edition 2021 --check crates/victory-gpu/src/memtrace.rs` PASS; `git diff --check` PASS; R367 source branch committed and clean. The entire inherited repository's formatting status is **not** implicitly PASS.

## R367 native executable — BUILD PASS; title run BLOCKED

Pinned build: `cargo build --profile diag -p victory --features diagnostics --locked --offline --jobs 2`; isolated cargo target and destination. The signed command returned exit 0; native PE32+ AMD64 and `--version` (`neptune 0.1.0`) checked. Executable `D:\Projects\NEPTUNE\bin\R367\victory.exe` SHA-256 `6E4C330F867ACCA465E850AEE68C00E6966CED8355E4F181FCED7A404C750D31`. Signed build execution receipt `88b57a1767b3bac458bec652`, SHA-256 `e436c8b49c22d1f5135cab5b854a65657e75d3bc5e5426575bedb2628d73de20`; prior EXE and original GAME unchanged.

Attempt to create a *new R367 owner-only game launcher* was rejected **before dispatch** by the execution host's safety check. Read-only observation verified the requested new launcher did not exist. This denial has **not** been bypassed by alternate tools; no claim of R367 title launch or gameplay is made. The last completed physical title experiment is **R366 1 MiB**, and it **failed** memory soak.

## Engineering verdict and next gate

- **PASS:** preserved original title SHA, R366 owner-bound input/window capture, R367 RED→GREEN regression, full diagnostics and default suites, isolated committed source, R367 native build and PE/version identity.
- **FAIL:** R366 1 MiB and 4 MiB guarded memory-soak attempts.
- **BLOCKED:** R367 title run under denied runner-creation operation, sustained native-game gameplay receipt, production compatibility.
- **UNKNOWN:** per-resource fence retirement, first unreleased descriptor/list owner, full graphics parity and sustainable game FPS.
- **NOT TESTED:** R367 merged into live runtime during a game run, title scene transition, long-running performance.

Existing offline shader/preload seed `D:\Projects\NEPTUNE\private-evidence\R357-OFFLINE-PRELOAD-512-20261206\cache` was read-only inspected: **365 files, 272,867,326 bytes**. Do not report a newly shipped preloader; do not add more producer threads or reimplement LARP's shader prewarming before the reference lifetime defect is isolated. Local reference `D:\Projects\NEPTUNE\ref\larp` is GPLv3; reuse requires license/provenance review and no unauthorized title material in public main.

Rollback: the original public `main` implementation remains unchanged by this source experiment. To revert R367 diagnostic source in its isolated GPL branch, use a normal `git revert d7f83458652bbab102d6e02ee1afbe2023665a8d` there. Preserve all protected binaries and raw receipts. This original public document can be reverted by Git commit.

**Next single safe action:** use an authorized diagnostic path to associate a particular still-held shadow/descriptor with its last-use queue fence and inspect ownership after actual completion; first reproduce in a synthetic GPU fixture. Never decrement Arc counts, drop resource references or increase the RAM guard solely to improve telemetry.
