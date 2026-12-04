# R319 — owner-native 120-second execution and WARP heap lifetime

Date: 2026-12-04 (Asia/Bangkok). Phase: INVESTIGATION.
Public repository: NEPTUNEEDER/NEPTUNE.
Public baseline main: 322907b86d5527b76e7408285be2c9f6905e0a5fc822aeff7ea9fa7d5472e9d3.
Owner Windows 11 x64 machine with NVIDIA GeForce RTX 4060.
No title content, shader bytes, private logs or GPL-derived source is published here.

## Source, executable and provenance

The actual title workload ran with the isolated legacy Victory source
commit c16a98a423e334fb49409088b5716dabaa95bcae
(branch investigation/r318-map-unknown-20261204).
That source includes the R316 missing-probe state fix and R318
Map-failure-is-unknown fix. It remains local inherited GPL-3.0-or-later
source, not the public neptune-pe executable.

Native owner build command, Rust 1.100 / Windows x64:
```powershell
cargo build --profile diag -p victory --features diagnostics --locked --offline --jobs 2
```
Working directory: owner-private isolated R318 worktree.
CARGO_TARGET_DIR: owner-local C: diagnostic target already used by R313.
Build exit 0, 108150 ms. Exact new executable SHA-256:
DABE1C26846F455D1D2411BCF89E3D8EB1193DF2E221C81A63982235FB1E63CA.
Binary size 10,979,328 bytes. PE machine 0x8664, PE32+ 0x020b.
Native smoke `--version` exit 0: `neptune 0.1.0`.
Prior diagnostic exe SHA B6F5A4D86E332E15606D2D5C37FA4FB13852704BDC61E0F2839E6CF8D2B0AECA
was copied to a separate owner-local backup and hash verified before rebuild.

## Authorized physical title run

Locally signed launcher file: investigation/R319-OWNER-NATIVE-LAUNCH.ps1.
Final script SHA-256:
D83158204629E53A8E7D1FA323CB8ADB12D4BC117D1B75A74FA6C21C11E7A50B.
Source write receipts 21d75383a8ab84f6776220bb and
e2122ec0cb92833c7c7ded1a. Final receipt signature independently verified.
Preflight bound source SHA, executable SHA, protected baseline SHA,
owner-private game executable SHA, working disk/memory, and no conflicting
title/build processes. First launch attempt failed closed before any game
process: R319_CONCURRENT_EXECUTION. The second attempt passed preflight.

First R319 owner process-session:
ef955a53d9ae8d7a26c52bc03b7f1c58a9cdb1d0efa77bab163180fc8cdab108
was verified stopped after a prestart R319_CONCURRENT_EXECUTION denial;
no game process or output directory was created by that attempt.
Actual successful R319 owner process-session:
5cc71a67f0630fdcdc05d3caa36095565f05d10a22fe8766dd99ca2fa4f9d9fc.
Owner launcher PID 16968; native victory.exe PID 13356. `--execute`
was observed in Win32 process command line; executable SHA matched the
new build. Owner-private input artifacts remained hash-identical afterward.

START UTC: 2026-12-04T07:04:35.1133914Z
END UTC: 2026-12-04T07:06:39.4025380Z
WALL: 124.289 seconds
CLOSE_REASON: TIME_BOUND
WM_CLOSE_ACCEPTED: 1
EXIT_CODE: 0
DEADBYTE process_session TERMINATION: verified_stop
PHYSICAL_TERMINATION: false
No force termination and no title asset modification.
This proves bounded native title execution and cooperative shutdown,
NOT gameplay, rendering parity, long-term stability or FPS.

Owner-only state metadata SHA-256:
24A3CABA00724638F6B3EA4AFCEF42359A953A78DFB64D6C2F2E24D9185C284F.
Owner-only stdout SHA-256:
D699D1E245C76E1693F7AD83B70E6C5EC5FAF5F356E2608940687C8C4692E721.
Owner-only stderr SHA-256:
17E00B5711FDC31D43C6951ADE77B001F342933BA0C1CC354D84430B0FBF9DED.
None of these private logs is in the public repository.

## GPU image proof

Twelve D3D12 pre-Present source captures in the exact owner run:
frames 1,2,4,8,16,32,64,128,256,512,1024,2048.
All twelve PNG files had the **same entire-byte SHA-256**:
1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3.
An existing independent bounded full-pixel oracle
`tools/r308-full-frame-pixels.ps1` (SHA
1B212F8E1996DB35E2F36F9A1621FB6462569E0AA1429EC89967FBD29BE56873)
decoded frame 512 and verified 960x540 = 518400 black pixels,
zero nonblack and zero bright pixels. The oracle checks its input hash
before and after decode. Owner-private oracle output SHA-256:
72665E752182CF1F44B8495578E66AC51E57EEEA6379B9A2A4A85C2A43867ECF.
Because every PNG has the identical complete-byte hash, every captured
image has the exact same all-black decoded pixels.
This is a GPU source-texture readback, not Win32 PrintWindow evidence.

The public R315 independent owner evidence reported 37/37 Xbox
Present calls with two planes, but the legacy present path chooses only
plane[0].resources[0]. R319 did **not** sample plane[1], change resource
selection or prove any alternative texture contains a scene.
First incorrect scene writer / first different plane: UNKNOWN.
Visible gameplay: FAIL. Performance FPS: NOT TESTED.

## Owner memory sampling

24 physical Win32 private-byte samples at seconds 1..116
(5-second spacing). 20 samples from seconds 21..116:
first 6046695424, last 6055034880, delta +8339456 bytes.
Min 6046695424; max 6062219264 bytes.
Minimum observed free system RAM over this steady window:
17144152 KiB. No observed unbounded growth in these samples.
This does NOT prove a memory-leak-free runtime, VRAM residency
correctness, stable frame-time distribution or multi-hour soak.

## WARP lifetime regression

R318 full GPU suite with default Rust parallelism:
295 passed / 1 failed / 34 ignored, WARP title-buffer test failed on
`VirtualFree(..., MEM_DECOMMIT)` in
`crates/victory-gpu/src/inplace.rs:1387`. That test alone passed.
On unchanged R318 source and owner's Windows x64:
- full serial `--test-threads=1`: 296/0/34 ignored, stdout
  SHA 74383390B242AD12AE97237ADC3368BF9715C2B064A6B5BCCC9C9B6BFF68E6D2.
- full parallel `--test-threads=4`: 296/0/34 ignored, stdout
  SHA 15CD4B6EA637BBBFB9C385CE277596450507744794E09BDBDCDFF38B955459FF.

Thus the failure is intermittent, NOT proven fixed.
Test-first isolated R319 legacy worktree:
`investigation/r319-warp-rig-lifetime-20261204`,
base c16a98a4. Commit a871d8d6726c3ff418871c082182649f026702f4
added a negative control that decommit while a live D3D12
address-backed heap exists must fail with Win32 error 87, plus exact
Win32 last-error diagnostic after release. Commit
3a17fd395c91ccfcd76fe8e323cc1a388a271983 released the
completed WARP command rig before dropping the placed buffer,
on the hypothesis that its command list retained a COM reference.
This is a **test-only change** in inherited GPL source.
The changed R319 WARP test/full suite has NOT YET been executed:
concurrent build/test sessions triggered safety preflight denial.
Therefore the root cause and fix are UNKNOWN, and these commits
are NOT declared verified or copied to public main.

## Verification and rollback

Status:
- Native build/PE32+ smoke: PASS
- Bound owner 124.289-second title process: PASS
- Cooperative exit and original hashes: PASS
- Full frame GPU source all-black witness: PASS
- Visible gameplay: FAIL
- Multi-hour soak, FPS, VRAM budget and cross-GPU parity: NOT TESTED
- WARP lifetime proposed fix: NOT TESTED
- Release readiness: BLOCKED

Rollback: do not touch GAME, R50, protected binaries, dirty dev or
other owner worktrees. For the local R319 test-only commits, targeted
`git revert 3a17fd395c91ccfcd76fe8e323cc1a388a271983`,
then `git revert a871d8d6726c3ff418871c082182649f026702f4`.
Public documentation change must be reverted only by its own exact
squash commit after merge; no force-push.

Next safe action: run the exact modified R319 WARP focused/full
native tests in an isolated Cargo target when no competing
title/compiler process is active, and preserve any Win32 error 87
failure receipt. Separately the first scene-divergence target remains
a bounded read-only plane[1] resource probe before changing compositor
semantics. Playable release ETA: UNKNOWN.
