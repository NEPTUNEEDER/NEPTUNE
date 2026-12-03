# R309 — owner-native GPU readback PNG exact pixel evidence

Date: 2026-12-04 Asia/Bangkok
Phase: INVESTIGATION
Main baseline: `dfecd94449b044d3288990ecf1dd84c0affd5de06846f395513c87c871c44f12`
Owner workstation: Win11 x64 i5-12400F RTX 4060
Legacy Victory source: `a4d6749a553b1213c7818ca84860781833122ae7`
No source, GAME, R50 or the dirty `dev` workspace was modified.

## Direct observation — actual owner title, not a synthetic benchmark

The prior R307 process (PID 3252) generated 357 DXGI Present intervals, mean 33.332 ms / 30.001 Hz, 120 process-soak samples, but only nonforeground black PrintWindow captures. This did not prove the real GPU render target.

R308 then compiled the preserved legacy source with `diagnostics` into a separate artifact, launched the authorized game with `--execute`, and wrote native D3D12 GPU readback captures. Source `crates/victory-gpu/src/capture.rs` declares each captured frame as the presented frame, saves it at half resolution, and performs `ID3D12GraphicsCommandList::CopyTextureRegion` into a READBACK heap buffer before encoding a PNG. This is stronger evidence about this specific capture path than nonforeground Win32 `PrintWindow`, but it is still not an independently verified HDMI scanout or a draw-pass semantic oracle.

Owner-private first diagnostics execution:
```text
INPUT_SOURCE=a4d6749a553b1213c7818ca84860781833122ae7
RUNNER_SHA256=F3FC34D6794236BD13BD84DEB58BBEA2056CF6ECA34207D583039993372810C8
GAME_SHA256=E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993
STARTED_UTC=2026-12-03T18:33:34.4357259Z
FINISHED_UTC=2026-12-03T18:40:16.9346181Z
PID=21280
EXIT_CODE=0
STDERR_SHA256=3BCCF0FF35B235EEFC45C250AB3ABC48084DF30AF9C9CCA43FE2C62E2D236E44
```

A later owner-only R308 diagnostics state recorded PID 2292, launch 18:48:43 UTC, natural exit 0 at 18:49:11 UTC; this R309 classifier **does not** make claims about the output of that second capture. It only reads the exact first R308 capture folder below.

Private capture path: `D:\Projects\NEPTUNE\investigation\R308-GPU-CAPTURE.private`.

## Exact input bytes and decoded pixels

The private directory has 14 `frame-<n>.png` files. Each has exactly the same 1,586-byte PNG file SHA-256:

```text
1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3
```

Captured frame numbers: 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192. Each decoded bitmap is 960×540 (518,400 pixels), every pixel has alpha=255 and RGB=(0,0,0). Across all 14 files:

```text
R309_CAPTURE_COUNT=14
R309_SIZE=960x540
R309_TOTAL_PIXELS=7257600
R309_BLACK_PIXELS=7257600
R309_NONBLACK_PIXELS=0
R309_VERDICT=BLACK
R309_EXACT_BYTES_AND_PIXELS_PASS
```

These are actual owner-native GPU capture files, **not** a synthetic gameplay scene. Their zero RGB count establishes a black image in the existing capture path. It does not by itself isolate whether the render pass wrote black, a wrong resource was copied, a transition/fence was wrong, an earlier shader pass failed, or readback returned stale/cleared bytes.

The auxiliary `frame-128-ops.txt` is owner-private, 13,375 bytes, 93 lines. Its metadata includes a draw, dispatch, copy/alias/texture transition descriptions. A source-bound frame event correlation has not been established; this file is NOT published.

## R309 original verifier

`tools/r309-capture-pixels.ps1`: original WinPS5.1/.NET/GDI+ code, SHA256 `5821C9B0B4D83B557ACE0ED73B7B27EB3990764E43D1762EAE43B49FF568C951`.
`tests/r309-capture-tests.ps1`: original synthetic test suite, SHA256 `7EB895922DE423BCD3E8BD2D0CBE85600725E8A75E17858891B01DC0251B37E8`.

The verifier enumerates PNG names under one explicit folder, compares each file SHA before and after decoding, rejects inconsistent dimensions, excessive dimensions/size, reparse points, transparent pixels, unexpected filenames, and count drift, and examines all 24-bit RGB values. It does not change owner captures. A hash match only proves exact input identity; GDI+ decoding is not an independent GPU readback witness.

Test-first owner-native commands:
```powershell
powershell.exe -NoProfile -NonInteractive -File .\tests\r309-capture-tests.ps1
powershell.exe -NoProfile -NonInteractive -File .\tools\r309-capture-pixels.ps1 -CaptureDir 'D:\Projects\NEPTUNE\investigation\R308-GPU-CAPTURE.private' -ExpectedSha256 1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3 -ExpectedCount 14
```

Observed owner machine signed receipts:
- RED failed as intended `R309_RED_IMPLEMENTATION_MISSING` exit1: `67f6bcbb30f03379642e65f9`.
- GREEN 2 synthetic positive, 5 synthetic negative tests, scratch removed, exit0: `0fcf492f5369b3d797837952`.
- Exact 14 private owner captures replay exit0 `R309_VERDICT=BLACK`: `70b55adcd1c271fd5d3b30e3`.
- All three coding receipts independently returned `ok=true`, `signature_valid=true`.

CI runs synthetic tests only; no proprietary PNG bytes, executable, shaders, assets, game logs, or private path contents are published.

## Divergence

```text
DIVERGENCE STATUS: UNKNOWN
EVENT: first render target transitioning to the presented black GPU image
SUBSYSTEM: GPU shader/PSO pass -> texture resource -> copy/barrier -> backbuffer
EXPECTED: valid non-black authored scene only where reference confirms one
ACTUAL: actual R308 GPU readback PNG at sampled frames is opaque black
FIRST DIFFERENCE: UNKNOWN
REPRO COMMAND: tools/r309-capture-pixels.ps1 with pinned owner input above
ARTIFACT: owner-private R308-GPU-CAPTURE.private and its SHA
REGRESSION TEST: tests/r309-capture-tests.ps1
```

This is **FAIL** for producing a non-black frame in the captured output, **PASS** for exact readback classification, **UNKNOWN** for the first incorrect draw/pass and title gameplay.

Next safe action: use the existing, feature-gated `VICTORY_SHOT` implementation from legacy `crates/victory-gpu/src/shot.rs` to capture a bounded representative frame's `events.txt` and per-render-target `snap-*.png` with explicit memory/disk guard. Compare the first nonblack render-target snapshot (if one exists) to the final black presented backbuffer to identify the first divergent transition or missing pipeline. Do NOT copy proprietary artifacts to GitHub.

No gameplay receipt, fpsbox F1 menu, 60FPS claim, or production release proof.
Completion ETA: UNKNOWN. R50 and owner workspaces preserved.
Rollback: revert only R309 squash commit from main, after verifying exact SHA; do not force-push or delete owner evidence.
