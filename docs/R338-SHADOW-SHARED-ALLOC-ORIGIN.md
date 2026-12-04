# R337/R338 — Shadow shared allocation origin, native memory guard

Date: 2026-12-04
Status: INVESTIGATION
Windows x86-64 native compilation and focused/full serial GPU tests: PASS
Bounded owner-game execution and signed receipt: PASS
Target 240-second memory soak: FAIL
Scene-rendering correctness and gameplay: NOT TESTED
Resource lifetime root cause: UNKNOWN
Production: BLOCKED

## Source and license boundary

All GPU source mutations and executable tests were performed in an **owner-only GPL-3.0-derived Victory** worktree. This public NEPTUNE repository contains only independently authored test documentation and its original `neptune-pe` substrate. Do **not** read this as a source integration or license transfer. The game, shaders, private logs, texture captures and runtime binaries remain exclusively local at `D:\Projects\NEPTUNE`.

Local worktree: `investigation/R337-SHARED-ALLOC-ORIGIN-20261204`, branch `investigation/r337-shared-alloc-origin-20261204`, originating from the known R332 revision `0908f6d09a4b9fdb870d3d032602ad8e244341a6`.

- RED test-only source commit: `acf6701678052a0400a114f3dc73f00968a02f45`. The focused Rust test failed to compile (exit101 / E0432 missing `shared_trace_large`), evidence stderr SHA-256 `D35D41275F17D4C1EADEEB1C64C72626E42DDB4F97D45124C555A688DD917EB7`.
- GREEN source commit: `a700393b7fd94497d72d01ae6e2ce0fe0a3a67fa`.
- Only changed `crates/victory-gpu/src/shadow.rs` (post-GREEN SHA-256 `F1BC8199FCE79F5DB45E9A575CFDB9E5988E5C55A8417B9A93F3AE26503CB438`). The preexisting `host.rs` near the 512-KiB source limit was not changed.
- Existing opt-in source still uses `VICTORY_PRESENT_SECOND_PLANE=1`; the new `VICTORY_ALLOC_ORIGIN=1` diagnostic logs a static allocation-origin kind, size and frame only **after successful host shared-buffer creation** at three `shadow.rs` callsites, with a threshold >=1 MiB. Default behavior, allocator policies and resource ownership were not changed.
- Threshold regression `shadow::window_tests::r337_shared_allocation_trace_threshold`: 1 passed / 0 failed; stdout SHA-256 `F3F0B9E9AAB064746EF9E8958BE8AAF9085D11292B77D67963B2C77723A00089`.
- Full serial GPU diagnostics: **299 passed, 0 failed, 34 ignored**; stdout SHA-256 `5596E9B8B545516167583BD6937EBF08D58C9BC5D858665258F7D1B8D433AE3B`. This does not verify the earlier parallel WARP lifetime failure.
- Native build `cargo build --profile diag -p victory --features diagnostics --locked --offline --jobs 2 --target-dir D:\Projects\NEPTUNE\investigation\R337-TARGET` completed. Fresh separate incremental rerun exit0 and verified identical executable: SHA-256 `D8DAD70A0B9247C451306B07CB5B5D1FE01E233DAAB9F9856CE8A060CF64C9F3`, 10,982,400 bytes. Rebuild stderr SHA-256 `2970EE5C9C9324922BE65882E6CDCF84831D4E6DAFC6C5A43C1975D7845E14B1`.

## Owner-local authorized native run

```text
DEADBYTE MCP coding_command_run
root_id=projects
command_id=powershell_script
script_path=NEPTUNE/tools/R338-OWNER-D-SHARED-ALLOC.ps1
script_sha256=86b54e897696f958f0db6c282e685b2601b1d8fff0d774cfe675955508331d1a
cwd=NEPTUNE
timeout_ms=400000
```

The launcher uses the original authorized GAME and the new SHA-pinned R337 native executable with `VICTORY_ALLOC_ORIGIN=1`, `VICTORY_PRESENT_SECOND_PLANE=1` and existing `victory_gpu::host=info,victory_gpu::shadow=info` diagnostics. It owns only the game process it starts, checks protected SHA256 inputs, preserves private artifacts, and cooperatively closes with WM_CLOSE. No forced termination.

Tool exit0, timed_out=false, elapsed 211,404.328 ms. Signed coding receipt ID `d2ecd6a48cf6542461cd091c`, receipt SHA-256 `e8588778fc4072e5084ce70cba13d4495abbe796136eba2a6257db12a54c38fb`; independently verified `signature_valid=true`.

Owner-only receipts (never uploaded):
`D:\Projects\NEPTUNE\private-evidence\R338-OWNER-D-SHARED-ALLOC-20261204`

- `state.private.txt` SHA-256 `5E75EFE11A09482AFE894464EA6FD2774E2BA8C2718E1670B1F2098C8440F4E2`
- `stdout.private.log` SHA-256 `A7693FA6B01944F2C5631C3FEDC66CC0124EBF8856C12F33D93E84F8AE628017`
- `stderr.private.log` SHA-256 `F6D027DADFE8D8E871B7015EDA418DB390E8D90259A33E7391A191F410236AFD`

Process PID19396, START_UTC `2026-12-04T12:30:00.3231606Z`, END_UTC `2026-12-04T12:33:29.6416838Z`. The native state records `CLOSE_REASON=MEMORY_GUARD WM_CLOSE_ACCEPTED=1 EXIT_CODE=0`. A guard-triggered cooperative exit0 is **NOT a successful long soak**. Native Win32 process-private memory peaked at sample second181: **13,771,722,752 bytes**; measured free physical memory at that sample **4,425,444 KiB**. This compares with the previous R336 guard at sample second91, so timing of the workload varied.

## Measured allocation origin

Native stderr contained 783 bounded owner-private trace events. These events were emitted *after* successful `host()?.shared_buffer` calls. No raw addresses or game data were logged by the new tracer. Exact trace counts and requested-byte sums:

| Shadow callsite class | Count | Sum of successful requests |
| --- | ---: | ---: |
| `title_memory` | 701 | 3,040 MiB |
| `title_buffer` | 82 | 667.88 MiB |
| `title_view` | 0 | 0 MiB |
| **Total** | **783** | **3,707.88 MiB** |

A burst of **675** events occurred in native log wall-time bucket 180–190 seconds after the run start; those logged successful requests totaled approximately **3,043.6 MiB** and corresponded to frames 4720–4731. A further **97** events totaled about **438.2 MiB** in the 190–200-second bucket. The native memory-guard *sample label* is 181 seconds, but the sample has no absolute timestamp; some logs after the guard are generated during cooperative shutdown. **Do not claim the entire 3.7 GiB preceded or caused the guard.**

The source-level owner is `shadow.rs::loose()`, approximately lines 4707–4801. `LOOSE: Mutex<BTreeMap<(u64,u64),Arc<Shadow>>>` retains windows by (start,length). When an otherwise uncovered title-memory window is needed, `host()?.shared_buffer(len)?` creates its CPU-visible host buffer; it may also acquire a card-side resource, and inserts an `Arc<Shadow>` into the table. The new trace marks the successful host shared-buffer call but does **not** establish which objects retain the subsequent `Arc`, mapped pointers, or GPU references.

Existing `shadow.rs::let_go_idle()` already checks `Arc::strong_count==1`, host-buffer `references()==1`, and idle time/frame conditions, then retires eligible entries. R338 logged 10 sweep messages totaling 49 retired window copies and **244 MiB**, including a 31-window/152-MiB sweep in the late burst. Other paths may free resources; new requests and retired bytes cannot simply be subtracted to compute true live memory. **A leak and its ownership remain UNKNOWN.**

## Existing DXGI and host counters

From 36 informational host DXGI rows sampled during R338:

| Metric | Observed max/min |
| --- | ---: |
| GPU local usage maximum | 4,143 MiB |
| GPU local budget minimum | 7,188 MiB |
| GPU nonlocal usage maximum | 4,211 MiB |
| Host texture bytes alive maximum | 3,126 MiB |

At the last large five-second reporting intervals: near t184.6, local use 3,304 MiB, host textures alive 2,753 MiB, shared-buffer requests 83 MiB in interval; near t190.6 local 3,961 MiB, nonlocal 4,076 MiB, host textures alive 3,018 MiB, shared-buffer requests 3,222 MiB; near t195.6 local 4,143 MiB, nonlocal 4,211 MiB, host textures alive 3,126 MiB, new shared-buffer requests 186 MiB. The *last two rows may be after the memory guard*. The process-private, GPU-local/nonlocal and host texture counters measure different spaces and must not be summed as independent physical bytes. No sampled local VRAM budget breach was observed.

## Selected-source image limitations

R338 owner-local selected-source PNG frames128,256,1024,2048 and4096 were decoded on the owner Windows host. Frame128 is RGB all-black. Frames256,1024,2048 are byte-identical mainly flat dark blue RGB (mean 32.59,32.59,44.53). Frame4096 is near-uniform blue-gray (mean 32.01,32.01,44.01); all five tested sampling grids had one distinct color. R338 did **not** replicate the dynamic multi-color native captures observed during R336 despite its later large memory burst. **Nonblack and successful Present do not establish recognizable gameplay, correct composition or visual parity.** The prior private image read permission denial was not bypassed.

## Differential finding and next verification

```text
DIVERGENCE STATUS: FAIL
EVENT: R338 memory-guard sample second181, near frame ~4720 allocation burst
SUBSYSTEM: CPU-visible GPU shared-buffer ownership, title-memory shadows
EXPECTED: bounded allocation and timely release while workload advances
ACTUAL: >13.77 GB process-private bytes, 783 large successful shadow allocations in native log
FIRST DIFFERENCE: title_memory callsite observed; exact unreleased owner/reference NOT PROVEN
REPRO COMMAND: powershell_script NEPTUNE/tools/R338-OWNER-D-SHARED-ALLOC.ps1
ARTIFACT: owner-local private-evidence/R338-OWNER-D-SHARED-ALLOC-20261204
REGRESSION TEST: shadow::window_tests::r337_shared_allocation_trace_threshold
```

**Next safe action:** inspect/read existing shadow `memory()/window_use()` counters and host fence reference ownership; if needed add a read-only, rate-limited live-window occupancy diagnostic in another isolated GPL worktree. Do not simply evict in-use resources, enlarge residency, prewarm shaders, fake FPS, or ship a production compositor before reference lifetime is proven. Preserve R50/R297, R332/R337 pinned binaries, owner GAME and every private receipt.

Rollback: R337 diagnostic tracer is opt-in and does not alter default allocation behavior; revert source worktree to its tested parent `0908f6d...` using a **new** checkout if necessary, not overwriting existing work. Public evidence-only change may be reverted with a GitHub PR. Release ETA UNKNOWN.
