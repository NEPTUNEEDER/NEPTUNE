# R980 — Physical D3D12 validation failures (native R965 evidence)

Date: 2026-12-09 UTC / 2026-12-10 Asia/Bangkok. Windows x64, RTX 4060. Status: diagnostic evidence only. No PSO fix, queue/barrier fix or FPS optimization implemented.

## Exact physical run and baseline pins

R965 isolated runner: E:\NEPTUNE-R965-R960-PSO-DEBUG-EXACT-SAVE-NATIVE-575S.ps1
Runner SHA-256: b9345d5555932c775a3118492a1ae4b86e6f37f8e11193a0aa2ef22da0152f6f
R960 NEPTUNE.exe SHA-256: 335750962143e731336434f0c92921433a1766268caf8726c169d9d7d5396764
Original title executable SHA-256: e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993
Original SARC0015 Save Game Data SHA-256: 67b259c7193159aeb0044a6b1ce918b878fa62918ece24cad369fc9d5511eb4e
Output: E:\NEPTUNE-R965-R960-PSO-DEBUG-EXACT-SAVE-575S-20261210

Actual native process PID 10448 executed title imports on physical Windows. The application ran for 69.158 wall seconds, not 575. The existing runner detected FPS_TELEMETRY_FAULT (R613_FPS_LOG_BACKLOG_EXCEEDS_4MIB), requested cooperative SC_CLOSE (accepted), and observed native exit code 0. Only two memory census samples succeeded. Subsequently the runner rejected the missing late census with R961_MEMCENSUS_LATE_COVERAGE_FAIL and returned exit code 1. This is a **failed** 575-second soak, not a crash or an accepted benchmark. The signed runner execution receipt (8d3ce1e01cd7b8888dba68b9) has a valid Ed25519 signature; its result is failure.

Source stdout hash: b1acae256da2a8f0b993555760df2413a1d6b79c65d6ee62887df1ebeb35bb50
Source stderr hash: 674f2aba97a3c425270eb235b1ead4c7bb57dca0b3af4f5f9e96c9053f61b78a (7,241,534 bytes)
State hash: 9655fbb3b883a24127b2b9f0eb09ec96f7499a8144df94d388ba8a0079da21dd
30-second PNG hash: df9fe06901f8fef7e4b409e44a90378e629b46c3dedf87bb80967a2083408df8
Memory census WC committed at 20s: 1,877,606,400 bytes; at 45s: 2,030,305,280 bytes. GPU allocation ownership and later lifetime are unverified. Screenshot was hash-verified but visual/pixel parity was not verified. Exact save was seeded into isolated data but confirmed consumption by the game is unverified.

## Physical D3D12 debug-layer errors

The existing runtime was run with LARP_D3D12_DEBUG=1, and inherited GPU-based validation was disabled. Counts below are parsed from the original stderr, not produced by a simulated D3D12 backend.

| Message ID | Severity | Number | Observed issue |
| --- | --- | ---: | --- |
| 622 | ERROR (1) | 3 | CreateComputeShader requires 64 wave lanes, but this device supports at most 32 |
| 1047 | ERROR (1) | 31 | UpdateTileMappings touches resource with GPU writes in flight on a different queue |
| 538 | ERROR (1) | 34 | CopyBufferRegion reads COPY_DEST resource while COPY_SOURCE state is expected |
| 1334 | ERROR (1) | 52 | Enhanced barrier has GENERIC_READ layout but direct queue expects DIRECT_QUEUE_GENERIC_READ |
| 645 | ERROR (1) | 1 | CreateDescriptorHeap requests 2,097,152 visible descriptors, device limit reported as 1,000,000 |
| 926 | WARNING (2) | 10,131 | GPU virtual address has multiple resource aliases; potential ambiguity, not proof of corrupt rendering |
| 989 | WARNING (2) | 868 | CheckFeatureSupport1 advisory |
| 1328 | WARNING (2) | 321 | Buffer initial unordered-access state ignored |
| 1380 | WARNING (2) | 45 | Resource 4 KiB placement alignment incompatible with some resource sizes |

Each of the exact compute PSO refusals with HRESULT 0x80070057 was immediately followed by a D3D12 debug message ID 622:

- eae3498e6553afa8
- 4e9b58cc637d9272
- 67353810417f6c19

This identifies the immediate *physical PSO rejection cause*: a wave64 requirement on a wave32 device. It does **not** establish where the unsupported width was retained (shader replacement, original emission, rule-selection, failed LanePairs fallback, or another translation path). R958 static selection tests and the separate R966/R970 offline work do not prove physical PSO acceptance.

The D3D12 ID1047 errors name different command queues and GPU-written resources still in flight. Code location: crates/larp-gpu/src/sparse.rs:430–545 (sparse::send -> host.tiles_send -> UpdateTileMappings). A CPU submission mutex cannot, by itself, prove all previously submitted GPU work across queues is complete. Inspect fence signal/wait ownership and map/unmap lifetime before changing any mapping or freeing anything.

The ID538/1334 errors are state/layout correctness failures and require independent resource/subresource/queue timeline diagnosis. Do not simply delete barriers or turn off validation. For ID645 inspect the existing descriptor-heap fallback before treating it as a fatal unrecovered defect.

## Independently signed R980 read-only audit

Owner-local script: E:\NEPTUNE-R980-R965-DRIVER-ERROR-READONLY-AUDIT.ps1
Final SHA-256: 5542a7618595b9964a6c870d64ffb095e080a0e6071cd5a0a74332b9218e4896

This tool checks hashes of original stderr, state, runner, native EXE, original game, original save, 30s PNG and 2 Win32 memory census reports. It rejects swapped shader IDs, mismatched HRESULT, wave-lane width, debug ID and severity. It validates three exact shader-refusal/debug-error pairs and observed D3D12 error counts. No title data or source changes.

- R980 SelfTest: 8/8 PASS, exit 0. Signed receipt dbd00a4118c633190d68f1ea, signature independently valid.
- R980 physical-log audit: PASS, exit 0. Signed receipt 38f2b5ad2d2ead49f17f91d0, receipt SHA-256 bcc10e92fc3f8d5e42589caaedf412f5dd506548aecbaa19b17ce663d7824534, Ed25519 signature independently valid.
- R965 native run: signed execution receipt 8d3ce1e01cd7b8888dba68b9, independently verified, observed_failure / exit 1.

## Engineering priority and next falsification gates

1. Reproduce the three shader hashes with exact original source, translated DXIL and native D3D12 PSO, recording the LanePairs fallback decision and wave requirement. Stop at the first proven incorrect translator/binding branch. No blanket wave substitution.
2. Instrument the **existing** sparse mapping / queue fence boundary for ID1047: resource identity, writer queue, fence signaled value, mapping queue, waited value, and retirement epoch. Repair only a demonstrated missing wait/transition; no resource release before fence completion.
3. Isolate D3D12 ID538 COPY_SOURCE/COPY_DEST and ID1334 enhanced barrier wrong layout by frame/subresource; test the invariant with negative controls and native validation. Pixel correctness and streamed MIP residency are required.
4. Fix the existing R613 log parser's 4 MiB burst limit using bounded incremental reads with a negative truncation test. Preserve FPS low guard; do not silence real errors as the repair. The R965 debug-layer result cannot be used as a comparable FPS benchmark.
5. Run a **separate** non-debug title soak using the exact SARC0015 save and matched scenes. Record FPS P50, 1% / 0.1% low, >=50ms stutters, prep P95, MIP missing/frame P50/P95, pipeline drops, RAM/VRAM, GPU critical-path timestamps where valid, visual screenshots and resource guard. Native run identity, source/game hashes, elapsed time, native exit and complete evidence must precede PASS.

Do not create a second Adaptive Runtime Governor. Existing cardmem.rs already accounts for DXGI budgets and pool classes. Do not mass-rename live LARP interfaces without proving every caller. Do not merge or publish runtime while shader and GPU synchronization errors remain.

ACCEPTANCE:
R965_NATIVE_TITLE=OBSERVED
R965_575_SECOND_SOAK=FAIL
R965_NATIVE_EXIT=0_COOPERATIVE_CLOSE
R980_ERROR_AUDIT=PASS
R980_EXACT_SHADER_WAVE64_FAILURE=OBSERVED
R980_GPU_QUEUE_AND_STATE_ERRORS=OBSERVED
R980_GPU_FIX=NOT_DONE
R980_RENDER_PARITY=UNVERIFIED
R980_STABLE_30FPS=UNVERIFIED_NEW_RUN; R961_BASELINE=FAIL
R980_GAMEPLAY_INPUT_TO_ACTOR=UNVERIFIED
PRODUCTION_RELEASE=BLOCKED

NEPTUNE OPTIMIZATION DOCTRINE
01 REDUCE WHAT MUST NOT EXIST
02 REUSE WHAT ALREADY EXISTS
03 RECYCLE WHAT IS NO LONGER USED
EXECUTE ONLY WHAT MUST BE EXECUTED
CORRECTNESS BEFORE PERFORMANCE
EVIDENCE BEFORE CLAIMS

Publication scope: README/documents and hashes only. No owner-local binaries, game, shader, save, logs, or captures pushed.