# R1050–R1083 exact GPU queue fence and wave64 diagnostic implementation

Owner-local Windows x64, D3D12, NVIDIA RTX 4060. Public evidence report only. Proprietary game/shader/save files, private binaries, screenshots, and raw logs remain on the owner's machine.

## Reused baseline and failure contract

- Real R1010 R1009 title process PID 10052: 578.351 s cooperative TIME_BOUND native exit 0, 14 Win32 memory censuses and 31 captured checkpoints independently hash-pinned by signed R1060 read-only verifier. Its last rolling 60 s: 18.49 FPS, 1% low 2.17 FPS, 0.1% low 0.89 FPS, 485 stutters >=50 ms; 4,048 stutters total over 10,743 intervals. Native 575 s timed soak PASS; stable 30 FPS FAIL.
- Original game SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`; original SARC0015 two file pins preserved and independent original-hash checks PASS. The run showed in-world native graphics but not causally player-controlled movement or reference-matched render parity.
- D3D12 debug validation earlier showed ID 1047 cross-queue UpdateTileMappings hazard and ID 622 wave64 demands on a max-wave32 GPU for three compute IDs: `eae3498e6553afa8`, `67353810417f6c19`, `4e9b58cc637d9272`. Other known GPU validation errors (538, 1334, 645) remain unsolved.
- Context and upstream cross-queue reasoning: [larpcity/larp issue #2706](https://github.com/larpcity/larp/issues/2706), [PR #2378](https://github.com/larpcity/larp/pull/2378), and [Microsoft multi-queue fence documentation](https://learn.microsoft.com/en-us/windows/win32/direct3d12/user-mode-heap-synchronization). The upstream issue's proposed ordering is an investigation lead, not hardware proof.

## R1050 GPU sparse tile queue intervention

Exact clone of R1006 candidate (312 files, source hashes checked), isolated in `E:\NEPTUNE-R1050-TILE-QUEUE-FENCE-SOURCE`. Surgical patch only in `crates/larp-gpu/src/host.rs` `Host::tiles_send`: use existing `behind_copies(GRAPHICS)` before `UpdateTileMappings` dispatch for **both map and unmap** cases; retain existing compute/unmap ordering and tile fence signal path. No new queue scheduler or resource governor.

- Unpatched code failed the intentionally red-capable static gate with `MISSING_COPY_WAIT_BEFORE_TILE_MAPPING` exit 1.
- Patched source static gate PASS. Its source hash: `cc93fe91c1c4d4c68f1f3d758c4b5da3376ca5e14f064d173d0ec50cde029ac7`.
- Rust GPU lib test with `--offline --locked -p larp-gpu --lib --features mip-tap`: **51 passed, 0 failed, 1 ignored**, stdout SHA-256 `f617fdaa131188939e010979238db78611937552b93d5a51385b0125da519adc`.
- R1052 release cargo stderr reports `Finished release` and produced `NEPTUNE.exe` SHA-256 `43fd75fe5f29c3a35bdd792bc4e8385fe92f330bc24bcbd8bbb95abede381dc30`; **its PowerShell wrapper was terminated at 600 s** and therefore does not have a successful wrapper receipt. Build artifact observation is not a completed end-to-end build-script PASS.

## R1080/R1083 wave trace integrated without shader behavior changes

Cloned all 312 R1050 files to `E:\NEPTUNE-R1080-WAVE-TRACE-CANDIDATE`. Reused the four opt-in exact-shader logging blocks from the previously proven R966 wave-trace candidate, in `crates/larp-shader/src/emit/mod.rs`; no new translator mode or cache. Wave tracer source hash `1c12ea83d4a040a6cef396e6be56e96dc5a0aa96ecb0fc1479071fac487596fd`. The existing R1050 GPU fence patch hash is unchanged.

- Rust shader tests: **2 passed, 0 failed** (rule selection/negative unrelated shader decision).
- Cargo direct invocation `cargo build --release --offline --locked -p larp --features mip-tap` succeeded, exit 0, after 89.307 s in an isolated release target.
- Experimental R1083 executable: `NEPTUNE.exe`, 15,233,024 bytes, SHA-256 `81501fba511c29ef5a3a1cb2bb86db1245489f5cdc0948b7aaea9b5adc0ebceb`.
- Signed Ed25519 build receipt `c2e3dca0d7daeb6d5ccb7465` independently verified valid; receipt SHA-256 `55ec74f47147c3ec04defdf5cb546cfe2ed3c6f448908f5d6f0df204a55e9af5`.
- Verified identity invariant: `pipeline::Shader::hash` and `emit::by_hash::hash` both use the first 8 bytes of BLAKE3 over the original shader container. The static `Rule::LanePairs` map alone cannot prove that the three physical PSOs translate or create.
- Prepared R1085 full 575-second native runner based on R1010 (same checkpoints, memcensus, original game and isolated SARC0015), with opt-in `NEPTUNE_WAVE_TRACE=1`, `LARP_D3D12_DEBUG=1`, and the existing R986 chunked-log watchdog. The runner verdict selftest passed 10/10. The new runtime/save staging and native trial were **not yet launched** because another owner-local native R1100 game session was active; R1085 preflight placeholders are intentionally not yet filled.

## Acceptance

```text
R1050_NATIVE_GPU_UNIT=PASS 51 passed / 1 ignored
R1050_STATIC_FENCE_ORDERING=PASS
R1083_SHADER_RULE_TEST=PASS 2 passed
R1083_NATIVE_RELEASE_BUILD=PASS
R1083_PHYSICAL_SHADER_PSO_ACCEPTANCE=UNVERIFIED
R1050_D3D12_ERROR_1047_ELIMINATION=UNVERIFIED
R1085_NATIVE_575S=NOT_RUN
REFERENCE_MATCHED_IMAGE_PARITY=UNVERIFIED
PLAYER_CONTROLLED_MOVEMENT=UNVERIFIED
STABLE_30FPS=FAIL_BASELINE
PRODUCTION_RELEASE=BLOCKED
```

No generalized LARP namespace rename, external package import, second adaptive governor, original game/save rewrite, forced GPU resource freeing, or production activation. The requested correctness-first optimization doctrine remains in force.
