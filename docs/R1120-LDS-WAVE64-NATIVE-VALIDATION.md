# R1110–R1121 Wave64/LDS GPU correction and native verification (2026-12-10)

Windows x86-64 / RTX 4060 / D3D12. This report publishes evidence metadata and hashes only. All game files, private source artifacts, save blobs, logs, PNGs, EXEs and GPU captures remain owner-local. PR #278 remains OPEN_DRAFT and unmerged.

## Change, scope and licensing

Reused isolated R1080 candidate containing R1050 `Host::tiles_send` copy-queue fence ordering and R966 opt-in wave trace. Audited upstream [iceboerg00/larp-amd PR #360](https://github.com/iceboerg00/larp-amd/pull/360), which repairs wave64 LanePairs programs using LDS/group memory and safe barriers; GPL-3.0 source license checked against local reference. Surgical R1110 experiment modifies **exactly two files** compared to R1080, with SHA-256 comparison of all 312 files:

- `crates/larp-shader/src/emit/bitcode/pairs.rs`: allow workgroup address-space 3 memory, forbid unsupported writes, reject divergent barriers. New SHA-256 `d74939b241a0e461b22714fe136a753785ce668fa1a385dd76d9ce1851014bc0`.
- `crates/larp-shader/src/emit/shader.rs`: accept LDS-using wave64 compute and allocate separate host wave-counter LDS when necessary. New SHA-256 `07453a24eefb963117aa75893511214fe2f1ece3e67085c0d4292dd2f060e40e`.

Existing R1050 `crates/larp-gpu/src/host.rs` SHA remains `cc93fe91c1c4d4c68f1f3d758c4b5da3376ca5e14f064d173d0ec50cde029ac7`. The existing R966 opt-in trace file SHA remains `1c12ea83d4a040a6cef396e6be56e96dc5a0aa96ecb0fc1479071fac487596fd`. No second shader preloader/governor, forced resource release, wholesale rebrand or dependency import.

## Windows native build

- `cargo test --offline --locked -p larp-shader --lib`: **2 passed, 0 failed**.
- `cargo test --offline --locked -p larp-gpu --lib --features mip-tap`: **51 passed, 0 failed, 1 ignored**.
- `cargo build --release --offline --locked -p larp --features mip-tap`: **exit 0**, 15,234,048-byte `NEPTUNE.exe`, SHA-256 `809fa61bb126d6026e0da79c4fb16743a2ed46ff9e762a438879009b321755a3`.
- Signed R1112 build receipt `f7d3b7bac905ec798b3472b0` independently verified Ed25519 valid, receipt SHA-256 `7589cd82fd441c741755439cd9f180b583b932aa9b4e9830f6da46141a7cd46f`.

## R1115 native D3D12 diagnostic soak (strictly separate verdicts)

Exact R1112 EXE executed the unchanged original game from `D:\Projects\NEPTUNE\GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe` (SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`). SARC0015 original files were imported to a separate isolated folder and did not change. Opt-in `LARP_D3D12_DEBUG=1`, `NEPTUNE_WAVE_TRACE=1`. Native **PID 1204**, **576.838 s wall time**, cooperative TIME_BOUND SC_CLOSE, **native exit 0**, 14 Win32 census checkpoints and 31 hash-verified PNGs.

The native shader trace reported for all three exact compute IDs `eae3498e6553afa8`, `67353810417f6c19`, `4e9b58cc637d9272`: `guest64=true host32=true rule=Some(LanePairs) original_wave=64 stuck=true paired_wave=32 paired_error=None accepted=true`. Physical run log had **0 PSO refusals, 0 D3D12 error ID 622**, compared with three physical refusals/ID622 in earlier R965. This establishes *in-run wave64-to-wave32 translation and absence of those original PSO errors*, not pixel-perfect render parity or universal compatibility.

Debug messages: 219 total, including ID645=1, ID989=180, ID1380=35, ID1356=1, ID1328=2; ID1047/538/1334 absent **only for a preloader/menu workload**. Existing `descriptor/host.rs::probe_view_limit` deliberately attempts a 2,097,152-descriptor shader-visible heap then selects the portable 1,000,000 fallback if rejected, so ID645 is from an intentional probe, not proof an in-use heap failed. The 1047/538/1334 GPU state correctness gates remain UNVERIFIED in world workloads.

**Important:** R1115 stayed at Account Picker with no scripted input. `MIP_TAP_REPORT_LINES=0`. Native timed soak/census PASS but **full runner post-run acceptance FAILED** at `R742_RELEASE_LIKE_MIP_TAP_LOG_ABSENT`; GAMEPLAY FAIL. 30 FPS on an idle menu is **not** game throughput.

Independent R1120 read-only verifier confirmed 31/31 original screenshot SHA-256s, 14/14 Win32 memory census hashes, native EXE, original GAME, original SARC0015 and stdout/stderr/state bytes. Signed receipt `0a3190ff16f8e89fd964f68e`, receipt SHA-256 `e72bcd16b5d3b637c584128a7bdd2cd8ec52355b8d69e243cc913531c53a8484`, independently verified valid.

## R1116 no-debug scripted GameInput validation

The same R1112 executable ran unmodified with R986 watchdog, warm cache, isolated SARC and pre-existing opt-in `LARP_INPUT_SCRIPT` GameInput (no OS input injection). Native PID16852, **576.838 s**, cooperative native exit0, 14 Win32 censuses, MIP reports2, blob reports9, frame reports113, 0 PSO refusals. Original save unchanged. Eight `NEPTUNE_TEST_INPUT_STEP_APPLIED` steps from input script verified, including A at90/140/210/300s and left/right stick345–381s.

Actual checkpoint240 PNG shows **UI TEXT SIZE**, checkpoint360 and450 show **SUBTITLES**, not in-world. Therefore scripted input path MENU progression OBSERVED, actor-motion causality and gameplay FAIL/NOT PROVEN; 30 FPS on menu not valid performance. Script SHA-256 `b57801cd30ffd2fe54317dc90e85b08c9e557e028d0b5f482feee0791e75e2f2`. R1116 state SHA-256 `cb9cf5fa5f99e5a7228ad7f9ac9fff5e49e5b29b0f3f5b7bbc56ea995245ca7f`, stderr SHA-256 `607165c3c29f1d8c8c6151e1237e5dc787d82b5bb028c458107fe59aedaeda77`. Launcher connector failed internally after spawn; completion was independently observed via Win32 state. This is not a signed launcher completion receipt.

## R1117 further UI gate

At the time of writing, separate hash-pinned R1117 GameInput/menu test was active, PID8428, same EXE, separate save. Checkpoint340/360 captured brightness calibration; checkpoint375 shows **FINISH SETUP?** with `press A to continue`. The tester intentionally stopped blind A presses at370 to avoid accidental New Game selection. NO new gameplay/P50/FPS improvement verdict is asserted yet. A further isolated, bounded R1118 test is prepared for one known remaining setup-confirmation button, but not yet run.

## Acceptance boundary

```text
R1112_NATIVE_SHADER_BUILD=PASS
R1112_SHADER_TESTS=2_PASS
R1112_GPU_TESTS=51_PASS_1_IGNORED
R1115_NATIVE_EXECUTION_575S=PASS
R1115_WAVE64_PSO_3_OF_3=PASS_ON_OBSERVED_DEVICE
R1115_FULL_RUNNER_POST_GATE=FAIL_NO_MIP
R1120_INDEPENDENT_SIGNED_EVIDENCE=PASS
R1116_NATIVE_EXECUTION_575S=PASS
R1116_GAMEINPUT_MENU_PROGRESSION=OBSERVED
R1116_IN_WORLD_GAMEPLAY=NOT_PROVEN
GPU_ID1047_CROSS_QUEUE_HAZARD=NOT_RETESTED_IN_WORLD
GPU_ID538_COPY_STATE=NOT_RETESTED_IN_WORLD
GPU_ID1334_BARRIER_STATE=NOT_RETESTED_IN_WORLD
SARC0015_GAME_LOAD=UNVERIFIED
PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED
STABLE_30FPS=FAIL_BASELINE_UNVERIFIED_NEW_SCENE
IMAGE_TEXTURE_PARITY=UNVERIFIED
PRODUCTION_RELEASE=BLOCKED
```

NEPTUNE optimization doctrine: reduce what must not exist, reuse what already exists, recycle what is no longer used; correctness before performance, evidence before claims. This PR remains docs-only draft. No proprietary bytes pushed.
