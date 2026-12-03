# R308 — first real pre-Present GPU source texture witness

Snapshot: 2026-12-04 Asia/Bangkok. Phase: INVESTIGATION.
Repository: NEPTUNEEDER/NEPTUNE. Base main: `dfecd94449b044d3288990ecf1dd84c0affd5de06846f395513c87c871c44f12`.
Owner hardware: Windows 11 x64, Intel i5-12400F, NVIDIA RTX 4060.
Owner legacy Victory source commit: `a4d6749a553b1213c7818ca84860781833122ae7`, GPL-3.0-or-later; not integrated or relicensed here.
The current public main executable is original synthetic `neptune-pe`, not this title runner.

## Native diagnostics build

The original legacy Victory source already implements the diagnostic capture path:
`crates/victory-gpu/src/capture.rs`, `host.rs` (copy source texture
to a readback buffer before `IDXGISwapChain::Present`) and `queue.rs`.
Do not duplicate the renderer/capture or integrate third-party executable bytes.

Owner local Win64 Rust 1.100.0:
```powershell
cargo build --profile diag -p victory --features diagnostics --locked --offline --jobs 2 --target-dir 'C:\Users\DEADBYTE\AppData\Local\NEPTUNE\r308-victory-diag-target-20261204'
```
The requested output path already existed, created by another concurrent
build. A separate attempted build stopped on `R308_TARGET_COLLISION`
without modifying it. Once other cargo/rustc processes exited,
an independent same-input offline build replay finished successfully in
0.13s, yielded `neptune 0.1.0` on the `--version` smoke, and preserved
the exact executable SHA-256:
`125E5129647BA868578DBC5650991F3FD3658FF5EE58F7A38634F9C3A6F35AB1`.
The previous protected Victory release executable SHA-256
`DE460C1F561D644FC45B01C5AE356B641CC1A2A3E01332A27589B588AC2709C3`
was not overwritten.
Build cache/intermediates were put on C: rather than further filling D:.

## Owner-authorized native title test

An original owner-private launcher was written to
`D:\Projects\NEPTUNE\investigation\R308-OWNER-DIAG-LAUNCH.ps1`,
SHA-256 `4fbcda69ad9703518a67075088d6bcc016a770850be41856ce29125aceae9434`.
It verifies exact source, runner and owner-local executable hashes,
no other running Victory, free-space bounds and no output collisions.
It invokes the already-owned title locally using a new isolated diagnostics
binary, separate cache and data roots on C:, and writes new private logs
and capture files. No protected `GAME`, R50, historical release,
legacy source or dirty `dev` working-tree files are changed.
No game executable, proprietary files, shader caches or source-derived
game assets are sent to public GitHub.

DEADBYTE owned process session:
`d66f050f0b0372f907a9a8f39b3ed5518214165f8d3cd02cdc8fc4291faa8784`.
Windows child PID 2292; `--execute` flag and runner executable path
observed from `Win32_Process`. Run window:
2026-12-03T18:48:43.1807691Z to 18:49:11.3815026Z.
Native child exit code 0; the process-session returned verified terminal
exit 0 with no forced termination. **Duration 28.201 seconds**;
NOT a long-soak pass, playable scene or gameplay evidence.
Owner private state: `investigation/R308-OWNER-DIAG-20261204/state.private.txt`.
Private stderr SHA-256:
`C97014305C618805C6D9FBAF130B22505D5A4978D8EDCF20B84953FDFACB5423`.
Private stdout SHA-256:
`D5807F6C5338EC1537FB3AFA263A3A185F310EF8ADAE69D61805B3B33C9E9DB0`.

## First physical pixel observation

This run set `VICTORY_CAPTURE` with a new private output directory and
`VICTORY_CAPTURE_FRAMES=16,64,256,1024,4096,8192`;
`VICTORY_CAPTURE_WORLD`, `VICTORY_SHOT` and `VICTORY_DUMP_TARGETS`
were left unset to avoid unbounded GPU work or captured file growth.
Only 10 PNGs were produced: frames 1,2,4,8,16,32,64,128,256,512.
All are 960x540, 1,586 bytes and have identical SHA-256:
`1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3`.
This equality establishes byte-for-byte identical PNGs; no proprietary
image bytes have been published.

`tools/r308-full-frame-pixels.ps1` is original public-safe code using
Windows PowerShell 5.1 and System.Drawing's native 24-bpp decoded pixels.
It requires expected SHA-256, validates dimensions, format and file
bounds, and rechecks the file hash after analysis. The exact owner
PNG `frame-256.png` was revalidated and decoded:
```text
R308_RESOLUTION=960x540
R308_TOTAL_PIXELS=518400
R308_BLACK_PIXELS=518400
R308_NONBLACK_PIXELS=0
R308_BRIGHT_PIXELS=0
R308_FIRST_NONBLACK_XY=-1,-1
```
This establishes **a wholly black captured GPU source texture at frame
256 before Present**, not merely a black offscreen PrintWindow capture.
All the other listed PNGs have identical file bytes and therefore the
same decoded pixel content, without being independently pixel-scanned.
It does **not** demonstrate that every internal render target was black,
or where the first wrongly missing output began.

Private stderr at frame 512 records 3,256 draws since last emitted frame
counter line, with a host execution path running. It also reported
around 500 indexed texture slots waiting for their memory and 0 then
due for upload; these are diagnostic observations, not root-cause proof.
The diagnostics logger warns about a black frame after a nonblack one.
The per-frame probe's bookkeeping requires source-bound analysis before
asserting a true nonblack→black transition.

## Reproducible verification and negative controls

```powershell
powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\r308-full-frame-pixels.ps1 -SelfTest
powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\r308-full-frame-pixels.ps1 -InputPath '<OWNER_PRIVATE_CAPTURE_PATH>' -ExpectedSha256 '<ACTUAL_SHA256>'
```

Selftest: two synthetic positive oracles and two invalid image cases
(32-bpp input, dimensions beyond bounds) passed, exit 0. Exact
private frame-256 replay passed, exit 0. Wrong SHA-256 was deliberately
provided; the original parser rejected it with
`R308_IMAGE_SHA_MISMATCH`, exit 1. Signed coding receipts:
selftest `8a747fcc47326eeb1639d04d`;
actual frame replay `0a044dce733e69c372a9435b`;
forged hash negative `a6dcd3e98dae10eded88bcfc`.
GitHub CI runs synthetic selftests only, never actual owner GPU
captures or game files.

## Classification and next proof

DIVERGENCE STATUS: UNKNOWN
EVENT: 256 (one captured GPU source texture)
SUBSYSTEM: texture before DXGI Present
EXPECTED: independently authorized reference frame is unavailable
ACTUAL: 518400/518400 decoded black pixels, while host draws were reported
FIRST DIFFERENCE: UNKNOWN (first draw/PSO/resource residency defect not isolated)
REPRO COMMAND: exact owner SHA-pinned verifier above
ARTIFACT: private R308 capture and stderr hashes above
REGRESSION TEST: `r308-full-frame-pixels.ps1 -SelfTest`

Current hypotheses requiring falsification:
- drawing targeted another render target or frame buffer not copied to Present
- PSO/shader/binding path produced no visible color
- texture memory not resident or resource contents not made visible
- synchronization/lifetime or GPU copy timing defect
- expected frame was legitimately black at this scene phase

Status: physical native execution PASS; pre-Present captured pixels
classified PASS; scene correctness UNKNOWN; gameplay NOT TESTED;
long soak NOT TESTED; optimization benefit NOT TESTED;
production compatibility BLOCKED. ETA UNKNOWN.

Rollback: revert R308 commits only. No destructive cleanup, force-push,
relicense, protected artifact overwrite or old worktree deletion.
Next safe action: capture a *bounded first pass that writes the chosen
source texture* and correlate the PSO, descriptor, residency and fence
event with the first pre-Present black frame on an authorized workload.
