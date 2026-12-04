# R335–R336 — GPU memory ownership investigation on native hardware

Date: 2026-12-04
Stage: INVESTIGATION
Native execution: PASS
Host telemetry: PASS
Dynamic selected-source color: PASS in R336
240-second stable plane[1] soak: FAIL
Full gameplay and graphics parity: NOT TESTED
Production: BLOCKED

## Scope and source identity

The exact same owner-local GPL-derived Victory diagnostic executable was used in R333, R334, R335 and R336: SHA256 00C53D2D6C2DAC4526AA34CA4E7557781056114330F4575D4031D8971610117D. Exact source commit 0908f6d09a4b9fdb870d3d032602ad8e244341a6. Game input remained protected and identical. All raw images, shaders, log addresses, title assets and binaries remain owner-private at D:\Projects\NEPTUNE and are not committed to public neptune-pe main.

R335 and R336 both select plane[1] with VICTORY_PRESENT_SECOND_PLANE=1 and enable the existing informational telemetry target victory_gpu::host=info. R335 was time-limited to 100 seconds. R336 was limited to 240 seconds but its memory guard stopped the process at approximately 91 seconds. Both preserved existing cooperative WM_CLOSE behavior.

## Reproducible signed commands

R335:
coding_command_run root_id=projects command_id=powershell_script
script_path=NEPTUNE/tools/R335-OWNER-D-GPU-MEMORY.ps1
script_sha256=0e01f32922df9b4c8429ecc7fe840976a6e03e3cbc59b29a8c225c5f29e498bc
cwd=NEPTUNE timeout_ms=240000
Result: exit0, timed_out=false, elapsed 105,023.901 ms.
Receipt ID 193a0da7e1f9292792cb7b51, SHA256 fb3cd87fc3ab5e983ff913005da9c797a5e29a0d389482d7661c66917d7f18de, signature independently verified.

R336:
coding_command_run root_id=projects command_id=powershell_script
script_path=NEPTUNE/tools/R336-OWNER-D-LONG-VIDEO-MEMORY.ps1
script_sha256=509f7b7dd120b08f508d6fd00282442c16abe4515226f751bed7c5b9326ddf77
cwd=NEPTUNE timeout_ms=400000
Result: exit0, timed_out=false, elapsed 103,610.532 ms.
Receipt ID 4fdc19623afc6b4fbffde574, SHA256 6bd53df754203a00c02dcd28fb5c5bc2df3310358b98e89f12420b447fe3b9ed, signature independently verified.
Native state: 2026-12-04T12:07:00.6329929Z to 2026-12-04T12:08:43.5112731Z, process PID14572, CLOSE_REASON=MEMORY_GUARD, WM_CLOSE_ACCEPTED=1, native EXIT_CODE=0. This is a **soak FAIL**, not a passed 240-second run.

## Private evidence receipts

D:\Projects\NEPTUNE\private-evidence\R335-OWNER-D-GPU-MEMORY-20261204
- state.private.txt SHA256 0F883224494B7BA70613D294BDDF08DC6D110F65D77FE608BB986E16F362DA70
- stderr.private.log SHA256 4B3681527618B73360AC0A48AF4968A634739AAE28E0100C9C234CF4E246C791
- stdout.private.log SHA256 168E76EBA02D0A19692F4E038F558B237378BA38517CF4BEE691B75F080EAD1A

D:\Projects\NEPTUNE\private-evidence\R336-OWNER-D-LONG-VIDEO-MEMORY-20261204
- state.private.txt SHA256 9C3B4B4288BED2ACC1DBEB8DAEE3EBCA2C02685C835F747C663DA6C3714D39F9
- stderr.private.log SHA256 7FE76F09A1F19E5EC3A4BB09E990614CD9D52D6D5C6CF090D0FEFE2D6AF988DF
- stdout.private.log SHA256 983DEB9C2936236435C176475B8EBAC05D1BB2A19B0B92090B01D27A5692C586

## First divergence between same-binary plane[1] runs

R335 reached its 100-second time-bound close without tripping the private-memory guard. Private bytes peaked at 5,976,952,832 and ended at 5,901,541,376. DXGI local GPU usage peaked at 889 MiB, nonlocal shared usage about 511 MiB, host textures alive about 523 MiB, and 19 host memory lines were observed. Captures remained mainly flat blue RGB (32,32,44) after frame256; frame1024 was byte-identical to R333 flat frame256, not a rich varied-color frame.

R336 used the same executable and plane[1] toggle, and did reproduce an advanced colorful workload with host-memory growth. Owner-local full native RGB decode:

| Frame | Nonblack pixels / 2,073,600 | Distinct grid RGB values |
| --- | ---: | ---: |
| 128 | 0 | 1 |
| 256 | 2,073,600 | 189 |
| 512 | 2,073,600 | 192 |
| 1024 | 2,073,600 | 151 |
| 2048 | 2,073,600 | 1 |

R336 frame1024 SHA256 1C1825C398AF4767BC68A6E1F16A426A7F600DA012F4F18F956DBE7643F51BBA, mean RGB (101.13,65.29,104.32). The snapshots are not visually validated gameplay: do not use the word gameplay PASS.

R336 process private bytes: second56 6,331,469,824; second61 7,156,023,296; second66 8,921,497,600; second86 8,873,836,544; second91 **13,708,394,496** (guard). The function or worker that retained each allocation is still UNKNOWN.

## DXGI and host allocation telemetry

The existing Victory host code samples DXGI_QUERY_VIDEO_MEMORY_INFO and its own atomic counters. A fresh native parse found exactly 18 five-second video-memory rows in R336. Values below are MiB. t is seconds after START_UTC, rounded.

| t (s) | GPU local use max | GPU local budget min | GPU nonlocal use max | Shared buffers created in interval | Host textures alive |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 57.4 | 1,077 | 7,188 | 530 | 0 | 710 |
| 62.5 | 1,735 | 7,188 | 579 | 12 | 1,336 |
| 67.8 | 2,943 | 7,188 | 1,923 | 8 | 2,538 |
| 73.2 | 2,974 | 7,188 | 691 | 0 | 2,537 |
| 83.6 | 2,967 | 7,188 | 682 | 0 | 2,531 |
| 90.6 | 3,503 | 7,188 | 1,197 | 506 | 2,907 |
| 96.4 | 3,956 | 7,188 | 4,076 | 2,827 | 2,999 |

The 96.4-second row is around/after the memory-guard stop, so its 2,827 MiB newly created shared buffers must NOT be asserted as the cause of the earlier guard. The reported local GPU usage remained below the measured 7,188 MiB budget; the observed failure is **not proven to be local VRAM budget exhaustion**. GPU local, nonlocal and Windows process-private memory are different accounting domains; do not sum them into one physical-memory total.

Source-level inspection of the exact inherited Victory source shows:
- crates/victory-gpu/src/host.rs shared_buffer() at approximately lines 10989–11037 creates a D3D12 committed buffer with D3D12_HEAP_TYPE_CUSTOM, CPU_PAGE_PROPERTY_WRITE_BACK, MEMORY_POOL_L0 and Map.
- The MADE[3] counter increments the requested size **before** CreateCommittedResource succeeds, so “shared buffers created” is a cumulative attempt total, not live retained bytes or guaranteed successful allocations.
- crates/victory-gpu/src/resource.rs HOST_TEXTURES[1] uses HostTexture::new() and Drop to track allocated host textures that are still alive.
- Candidate shared-buffer callers include the host GPU fetch/replay paths (host.rs around 6289, 6708), shadow backing and exact views (shadow.rs around 4499, 4739, 4828), and other smaller descriptors/compute usages.
- The host.rs file is 524,237 bytes, only 51 bytes under its 512 KiB source policy; do not expand it casually.

## Falsifiable hypotheses

1. Shared write-back buffers are retained by an in-flight fetch or shadow lifetime. Trace callsite plus requested size, successful allocation and explicit release, and compare R335 with R336.
2. Resident host textures expand as new scene resources appear, holding substantial GPU memory. Trace texture count/bytes, reference ownership, fence completion and eviction, and verify whether lifetime releases match creations.
3. The title reaches different renderer workloads even with the same executable and plane[1] option; R335 flat captures versus R336 diverse colors demonstrate variance. Compare first frame of differing shader/pipeline and resource events before assuming deterministic reproduction.
4. Pipeline refusal, missed bindings and redundant texture uploads may amplify memory use. Track specific failures and resource owner around their first occurrence. Reordering or batching without a correctness oracle is not a fix.

The tests did **not** prove a memory leak, that plane selection alone causes the spike, gameplay, reliable 240-second stability, sustained FPS or a production release date.

## Next action and rollback

Next safe action: add bounded owner-private allocation-origin tracing for large shared_buffer callsites, then reproduce the native guard with exact same binary inputs and compare live ownership against the memory sample timeline. Keep original R332 source commit and executable unchanged; use a separate worktree for source instrumentation. Preserve R50/R297 and GAME. Do not publish inherited GPL source, private images or game artifacts on public original neptune-pe main.
