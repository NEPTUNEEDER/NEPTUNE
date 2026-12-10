# R1122 R1118 in-world rendering and signed verification

Native Windows x86-64 D3D12 on RTX 4060. Private game, original save files, logs, screenshots, executable and compiled shaders remain on the owner machine. This document is evidence only, not a release claim.

## Original-game native run

R1118 reused experimental NEPTUNE.exe SHA-256 809fa61bb126d6026e0da79c4fb16743a2ed46ff9e762a438879009b321755a3.

Original game executable SHA-256 e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993.

Original SARC0015 Data SHA-256 67b259c7193159aeb0044a6b1ce918b878fa62918ece24cad369fc9d5511eb4e; Header SHA-256 e6123c837689dcfa49935e57a9d85911c03da970256a01bd125d12f024612f10. Isolated import only; original hashes preserved.

Win32 PID 7608, 577.973 seconds elapsed, cooperative TIME_BOUND close, native exit 0. Fourteen Win32 memory census samples, 31 screenshots, 74 MIP report lines, 111 frame summary lines. R1118 state SHA-256 f88d8d31648882563baf32c33dd5f69d130840ca5750ef6a9ad9a3a8aea68a8d. Stderr SHA-256 2be34be3a2c16186b1323435a0c80bda2ecf62d1cace2b0ad4f6063b9aa94631.

## Actual in-world screenshots

Checkpoint 450 and 465 still show copyright/setup. Checkpoint 475/480/510 are transition screens. Checkpoint 535 shows an actual rendered player-character and bathroom with a Y USE prompt; checkpoint 548 shows the character and lit interior wall; checkpoint 564 shows the character facing a furnished room and balcony. In-world 3D rendering is OBSERVED. Reference-platform pixel parity remains UNVERIFIED.

Original screenshot SHA-256:

- checkpoint-535.png  aed9f1fbae694ea21f26ed0f3267f9cee6ca492d44add4bca0c7307f53577f96
- checkpoint-548.png  2b327595ddbb8d85a669e2941cef63ac7236e1484f8f6310e48bd5197bba85c03
- checkpoint-564.png  62591e50daaeb24b183ba613d9c3b63d4800edd3e3672134274a082710043cde

Instantaneous F9 overlay shows 25, 7 and 16 FPS at those checkpoints. Last scripted analog input finished at 486 s, before the first demonstrated world image at 535 s. View changes do not prove that scripted input directly caused actor movement.

## Real world-window performance

First observed world screenshot was captured 536.802 s after launch. Using 2026-12-09T19:52:11.408257Z as a conservative window cutoff yields 8 host FPS reports, 8 D3D12 GPU timing reports and 38 MIP reports.

| Report-window metric | P50 | P95 |
| --- | ---: | ---: |
| FPS (mean of each host report) | 17.9 | not calculated |
| CPU prep ms (report means) | 12.9 | 17.1 |
| Graphics queue GPU ms (report means) | 24.68 | 34.74 |
| Compute queue GPU ms (report means) | 4.16 | not calculated |
| MIP missing/frame (report means) | 0.40 | 39.94 |

These are percentiles of sampled-window averages, NOT percentiles over raw per-frame data.

Eight host report-window FPS values are 24.2, 24.6, 16.6, 4.8, 17.7, 17.9, 21.5 and 19.9.

Two report windows have dropped draws without a ready host pipeline. At 19:52:23 UTC, 16.6 FPS, 1 draw/frame dropped and 22 PSOs in progress. At 19:52:28 UTC, 4.8 FPS, 2 draws/frame dropped and no PSOs in progress at report time. This is a render correctness defect.

The final rolling-60 summary (which includes a scene-loading transition) is FPS 14.672469, 1% low 0.646129, 0.1% low 0.159703, stutters >=50 ms 405 and longest frame 9810.029 ms. It is NOT a clean world-only FPS/low measurement.

No host pipeline refusal string was observed. D3D12 debug-layer validation was disabled in R1118. Errors ID1047, ID538 and ID1334 cannot be declared fixed from this run.

## Minimal source-backed candidate

crates/larp-gpu/src/pipeline/make.rs SHA-256 9bf1ad4aaf7bfc65e68423225b33cc615278a3b3e4e7f90775fed1947fef2b57 calls first_frame_budget before waits_for_all. R1118 set LARP_PIPELINE_WAIT_MS=8; the native log confirmed waits_for_all on=true with title watchdog heartbeat. A first-frame 8-ms timeout can return without a ready PSO and skip a draw. Next isolated A/B test should remove this override and reuse the existing watchdog-fed wait path. The candidate is NOT YET VERIFIED and may trade missing draws for longer stalls.

No new PSO compiler, Wave64 translator, resource governor or framework is needed for this test.

## R1122 independent verification and provenance defect

R1122 read-only audit script SHA-256 41a5781530ef89bfc4a67772f642fff37aee839a46c3cfee03adb642b1680513. Negative/parser selftest 8/8 PASS; live audit exit 0. Verified 10 pinned evidence files, 31/31 original PNG hashes, 14/14 Win32 census hashes, original game/save and native executable identity, telemetry and input script.

Ed25519 signed receipt ID b8beac418eb24f2e77d1f236, receipt SHA-256 fdccd40201d20a353e7cd869f93f424546b82eeb01336a0c5cc4eebefc515375. Signature independently verified valid.

R1118 runner really preflight-checked and executed input script SHA-256 69ec128263b691fd34b92d069f378322b3ef8034a6cd1bc8235477045d13694b. But state header incorrectly copied the older R1116 input script SHA-256 b57801cd30ffd2fe54317dc90e85b08c9e557e028d0b5f482feee0791e75e2f2. R1122 detects this metadata defect; the original receipt/state files were not overwritten. Fix future runner metadata by writing the exact verified input SHA.

## Acceptance

- NATIVE_575_SECOND_SOAK PASS
- EVIDENCE_HASHES_AND_SIGNED_AUDIT PASS
- IN_WORLD_RENDERING OBSERVED
- INPUT_TO_ACTOR_CAUSALITY UNVERIFIED
- RENDER_PIXEL_PARITY UNVERIFIED
- WORLD_PIPELINE_DROPS FAIL
- STABLE_30FPS FAIL
- D3D12_STATE_VALIDATION NOT_RUN
- ORIGINAL_SARC0015_INTEGRITY PASS
- INPUT_HEADER_PROVENANCE DEFECT
- PRODUCTION_RELEASE BLOCKED

Keep PR #278 draft and docs-only. No original game/save writes, release promotion or destructive cleanup.
