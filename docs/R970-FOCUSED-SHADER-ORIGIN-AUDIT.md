# R965–R970 exact shader origin and focused offline PSO reproduction

Owner-local Windows x64 / NVIDIA RTX 4060, 2026-12-09 UTC / 2026-12-10 Thailand. **Read-only scans and a scoped offline-source edit. No production fix or GPU shader PSO success is claimed.** This report contains only diagnostic results and hashes. Proprietary title, shader containers, raw logs, game captures and private runtime binaries stay on the owner machine.

## Baseline and exact evidence

The prior R961 candidate (separate report) ran 578.541 s natively, but had failed stable-frame pacing, 1%/0.1% lows and 3 compute PSOs still refused on D3D12 RTX 4060. They were:
```text
eae3498e6553afa8
67353810417f6c19
4e9b58cc637d9272
```
Previous R958 `Rule::LanePairs` static unit tests did **not** repair those 3 native PSOs. Full game executable SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`. Owner-local R960 diagnostic NEPTUNE.exe SHA-256 `335750962143e731336434f0c92921433a1766268caf8726c169d9d7d5396764`.

### R965 — real source files, native offline survey

With original file hashes pre- and post-checked, R965 executed R960's `shader-info` command against the actual title's `shaders.rpf` and title executable, without running the game:

| Exact original source | Bytes | Containers found | Native compute programs |
|---|---:|---:|---:|
| `shaders.rpf` | 411,695,600 | **26,503** | **2,689** |
| `game_scarlett_master.exe` | 120,181,760 | **15** | **0** in this survey |

`shaders.rpf` had DXIL parts in all 26,503 reported containers and native code in all 26,503. Its survey took 12,098 ms with exit0; original title EXE 1,009ms exit0. **This count does NOT establish that the three particular refused hashes were found**, and it does not prove translated DXIL validation or PSO creation.

R965 survey launcher PowerShell script SHA-256 `c2b198dd6db063d352cfcaa4debf7a3d9a7b50955c78c175081074082ba2d606`; signed native survey receipt `8de627c6d4bae8adc5ad94af`, receipt SHA-256 `421914021166979da27aba6787dd36ae57705980a494276f4968458ed088b615`.

Private stdout hashes: title shader archive `9a0f0de2dc28391448a4d089d372e652aaf07eaaa559fe2b5f64a8818a581f18`; title executable `3a309e7b69eded77284b4182f7cdbeababb5bac28f61036589247be015378d75`.

### R966 — isolated source and surgical filter

Original `E:\NEPTUNE-R957-REAL-FRAME-DIAGNOSTIC-SOURCE` remains unchanged; cloned to isolated owner-local `E:\NEPTUNE-R966-FOCUSED-PSO-SOURCE`, excluding `.git` and `target`. Copy preimage checks matched `Cargo.lock`, `apps/larp/src/translate.rs`, and the local 3-shader `Rule::LanePairs` table. The original translator file SHA-256 is `033a4b0dcfff3be73c5077fcc743734e29f962cd7e9d3d8864e6ff21a51`.

Changed **only** the clone's `apps/larp/src/translate.rs`. New file SHA-256 `77ba7a2c6d03f607c020118725d8bbca9135939e0f017f1714bdc5110d3cf489`.

The offline-only environment variable `NEPTUNE_DIAG_HASHES` takes a bounded comma-separated list of 1–8 exact 16-hex character shader-container hashes. Unlisted shader sources are not translated or compiled by the offline diagnostic command. It reports how many requested hashes were seen and fails if any requested hash is absent. This is an **offline translation filter**, not a title execution path or second runtime cache/governor.

Code edit signed receipt `5c937a6a5b136cd76120e864`, signature independently valid.

### R967 — verified Rust unit-test output, incomplete release build

Hash-pinned `cargo test --release --offline --locked -p larp --bin NEPTUNE r966_filter_tests --features mip-tap` produced **2 passed, 0 failed**: accepted/normalized the three target hashes; rejected empty, malformed and over-limit filters. The captured test stdout file SHA-256 `9a10b4a4685c104b6fdc0908d7b6acb15f56720ab633a9e85b9abace7dd4507e`, stderr SHA-256 `0373d0bd81f300771cb230e91e0271befe73626dcec223c5a96c391a1bba9ca0`.

The connector returned an internal error **after** starting the build script, and the PowerShell script remained active when independently inspected. There was **no** `release-build.stdout.txt`, `release-build.stderr.txt` or release `NEPTUNE.exe` in R967's target at the read-only checkpoint. Thus **R967_RELEASE_EXE=NOT_BUILT_OBSERVED**, no signed successful build-script receipt, no offline matching/validation/PSO outcomes, and **no improved-game claim**.

### R968/R969 — external process and concurrency fence

Read-only Win32 `Win32_Process` query identified owner-local process PID 5340 `E:\NEPTUNE-R960-WAVE32-FRAME-RUNTIME\NEPTUNE.exe` launched by a **different** runner `E:\NEPTUNE-R1000-R960-SARC0015-NATIVE-575S.ps1`, PID 1716. It used the title executable under the original `D:\Projects\NEPTUNE\GAME` root.

The still-live PowerShell PID17312 belonged instead to the R967 build script. **Neither process was terminated or rerun.** This R965–R970 task deliberately did not start another game, compile additional heavy GPU work or mutate R967 source while the existing R1000 native game remained active. R969 was a signed, read-only owner check (receipt `e3208e35e1bb72814e34fff4`).

### R970 — fresh independent read-only acceptance

Independent hash-pinned PowerShell script `NEPTUNE-R970-FOCUSED-SHADER-READONLY-ACCEPTANCE.ps1`, SHA-256 `e53c126ffa58293a963e4dc3cf66db16ae150af9e271bfb585fa88640ea7432c`, exit0. Verified all six current artifact SHA-256 values including both survey logs, both unit-test logs and source/original preimage; parsed **26,503 shaders.rpf containers**, **2,689 compute programs**, **15 EXE containers**, **2/2 unit tests**, and independently confirmed **zero release EXE** present.

Signed R970 execution receipt `c94f3364f7ae097f36aafcfb`, SHA-256 `28e9913bf611c389d39da42e3c9c23a0c0d8496f36fc607be412f0ed9c3b559a`, independently verified Ed25519 `signature_valid=true`.

### Causality / remaining work

The actual host PSO call in `crates/larp-gpu/src/pipeline/host.rs` builds `D3D12_COMPUTE_PIPELINE_STATE_DESC`; its wrapper `blobs::pipeline` already **retries a refused cached blob with `create(None)`** before surfacing an error. Therefore stale cache alone is **not** a demonstrated cause of the same three `E_INVALIDARG` PSO failures.

The existing offline `translate --list --validate --pipelines --jobs 2` path supports both DXIL validation and physical host D3D12 pipeline creation. Its offline Host supports opt-in `LARP_D3D12_DEBUG=1` for D3D12 debug-layer diagnostics and `LARP_HOST_MAX_WAVE=32` for the target device policy. These steps still need a **fresh built candidate** and a run only after the other owner-local game process has ended.

Exact triage order: (1) prove the three target container hashes exist within the scanned original archive; (2) test native translation and DXIL validator separately for each; (3) reproduce compute PSO creation with D3D12 debug messages; (4) fix only the proven shader/root-signature/interface defect; (5) on a later single-owner native test compare render correctness first, then actual inter-present stutters and 1%/0.1% lows, then scene-matched FPS. Do not skip mandatory compute shaders, force-free fence-owned textures or conflate stable intro FPS with gameplay.

```text
R965_NATIVE_SHADER_ARCHIVE_SURVEY=PASS
R966_ISOLATED_TRANSLATOR_FILTER=IMPLEMENTED
R967_FILTER_UNIT_TESTS=2_PASS
R967_RELEASE_EXE=NOT_OBSERVED
R968_R969_NATIVE_PROCESS_OWNERSHIP=READ_ONLY_OBSERVED
R970_INDEPENDENT_AUDIT=PASS
EXACT_3_SHADER_ORIGINS=UNVERIFIED
DXIL_VALIDATION=UNVERIFIED
COMPUTE_PSO_REPRODUCTION=UNVERIFIED
NO_ADDITIONAL_GAME_SOAK_PERFORMED=TRUE
STABLE_30_FPS=FAIL_BASELINE
PRODUCTION_RELEASE=BLOCKED
```

```text
NEPTUNE OPTIMIZATION DOCTRINE
01 REDUCE WHAT MUST NOT EXIST
02 REUSE WHAT ALREADY EXISTS
03 RECYCLE WHAT IS NO LONGER USED
EXECUTE ONLY WHAT MUST BE EXECUTED
CORRECTNESS BEFORE PERFORMANCE
EVIDENCE BEFORE CLAIMS
```
