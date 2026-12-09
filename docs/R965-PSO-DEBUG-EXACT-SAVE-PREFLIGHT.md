# R965 — D3D12 compute PSO debug-layer preflight and exact-save isolated runner

Date: 2026-12-10 Asia/Bangkok.
Status: **PREFLIGHT ONLY**. No R965 game process was launched. No R965 575-second soak, frame-time benchmark, image-parity proof, or new gameplay receipt exists.

## Source and runtime evidence

- The prior R961 native trial used the R960 EXE SHA-256 `335750962143e731336434f0c92921433a1766268caf8726c169d9d7d5396764` and physically ran the original title for 578.541 seconds, with time-bound cooperative exit code 0. Refer to [R961 native report](R961-WAVE32-FRAME-TRACE-NATIVE-SOAK.md). R961's 575s soak passed; stable 30 FPS did not.
- Re-read owner-local R961 stderr, SHA-256 `dca63ff610802a05975f08c0c27227c3875c068dfeecf43f0c173170d7d75015`. At 2026-12-09 17:07:31–17:07:32 UTC, exactly three compute PSO refusals remained with `0x80070057`: `67353810417f6c19`, `4e9b58cc637d9272`, `eae3498e6553afa8`. These are native failures, not proof of any one root cause.
- In private R957 source, `crates/larp-gpu/src/pipeline/host.rs:751-795` constructs a root signature and compute PSO descriptor, calls `CreateComputePipelineState`, emits a warning and calls `host.log_messages()` on refusal.
- `crates/larp-gpu/src/host.rs:1409-1472` already supports opt-in `LARP_D3D12_DEBUG` and a D3D12 info queue. `host.rs:9195-9224` reads and logs `ID3D12InfoQueue` messages and clears the queue. `LARP_D3D12_GBV` separately enables GPU-based validation.
- `crates/larp-gpu/src/pipeline/blobs.rs:456-550` retries a refused cached PSO without its cached blob. **Do not assume cached-blob invalidity explains a PSO that is still refused after this fallback.** Existing debug messages and an exact shader/root signature comparison are the next discriminating evidence.
- The source selects `Rule::LanePairs` by hash, but `crates/larp-shader/src/emit/mod.rs:575-584` only attempts the translation when the wave64/stuck conditions are met. A rule-selection unit test does not prove the resulting DXIL is created or accepted on a physical GPU.
- `crates/larp-gpu/src/cardmem.rs` already contains system GPU budget, class-aware trim/placement controls. No second governor is justified by the present evidence.

## R965 isolated runner — owner-local only

- Runner path: `E:\NEPTUNE-R965-R960-PSO-DEBUG-EXACT-SAVE-NATIVE-575S.ps1`.
- Final runner SHA-256: `b9345d5555932c775a3118492a1ae4b86e6f37f8e11193a0aa2ef22da0152f6f`.
- It is derived from the hash-pinned R961 runner; does **not** patch the original game or the R960 EXE. It sets `LARP_D3D12_DEBUG=1`, clears inherited `LARP_D3D12_GBV`, and keeps existing 575-second checkpoint/census/guard logic. It labels the resulting diagnostic run as **not a matched-scene performance comparison**.
- Intended isolated output directory: `E:\NEPTUNE-R965-R960-PSO-DEBUG-EXACT-SAVE-575S-20261210`. It did not exist at the last preflight.
- The runner prechecks SHA-256 and copies the owner-provided `SARC0015` files to its private data directory, using the existing R961 save-container manifest solely as a layout template. Original save data: 505,712 bytes, SHA-256 `67b259c7193159aeb0044a6b1ce918b878fa62918ece24cad369fc9d5511eb4e`; original header: 296 bytes, SHA-256 `e6123c837689dcfa49935e57a9d85911c03da970256a01bd125d12f024612f10`. These are pins, **not proof the title consumed the requested save**. The actual save-seed/copy stage is not executed by `-SelfTest`.
- Fresh `-SelfTest`: `10/10 PASS`, `exit 0`, signed execution receipt `c89ba9a5a59a04bfd6f18b14`, SHA-256 `b593e145642cc84037e54a8e063a39dfcd459ea09dd25ed8d6fd88a1fb52e820`, independently verified `signature_valid=true`. Final edit signed receipt `79ad3a66ffed81e72819ea15`, signature verified.

## Why native R965 did not run

A fresh read-only Win32 process list found an externally owned `NEPTUNE.exe` process (PID 5340, created 2026-12-09T17:47:55.205Z). Its executable path and SHA-256 matched the original R960 candidate, and its command-line arguments pointed to the original game directory. It remained live on recheck. The R965 runner was **not** started, and the external process was neither stopped nor modified. A desktop observation attempt returned `terminal publication failed; outcome unknown`; no image from that attempt is claimed.

## Next objective and gates

Once there is no concurrently running game/compiler process, run this exact hash-pinned R965 candidate and independently inspect the resulting native stderr for debug info-queue messages tied to the three shader IDs. Confirm game/EXE/save source pins, process creation identity, private save copy integrity, screenshot hashes, Win32 census, guard reason and final exit. If a debug layer cannot be activated, record that failure rather than infer a DXIL defect. Never claim a PSO fix from an error disappearing under a different workload. Test a minimal shader+root-signature PSO on the same GPU before changing shader lowering. For performance, use same-scene inputs and direct per-frame timestamp evidence before claiming pacing improvement.

## Acceptance at this checkpoint

```text
R965_RUNNER_CREATED=PASS
R965_SELFTEST=PASS_10_OF_10
R965_SIGNED_SELFTEST_RECEIPT=VERIFIED
R965_NATIVE_LAUNCH=NOT_RUN_CONCURRENT_EXTERNAL_PROCESS
R965_575_SECOND_SOAK=NOT_RUN
R965_EXACT_SAVE_CONSUMPTION=UNVERIFIED
R965_COMPUTE_PSO_ROOT_CAUSE=UNVERIFIED
R965_GAMEPLAY_RECEIPT=NOT_CREATED
R965_STABLE_30_FPS=UNVERIFIED_NO_NEW_NATIVE_TRIAL
R961_STABLE_30_FPS=FAIL
R965_RENDER_PARITY=UNVERIFIED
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

Public scope: documentation only. No source code, compiled runtime, copyrighted game files, proprietary shader bytes, save contents, private logs, or gameplay screenshots uploaded. No merge or release.