# R330 — Owner-local D-workspace native soak and selected-source black

Date: 2026-12-04
Stage: INVESTIGATION
Public production compatibility: BLOCKED
Gameplay: NOT TESTED
Selected-source color: FAIL

## Workspace and immutable input

The active workspace was returned to `D:\Projects\NEPTUNE`. `E:\NEPTUNE` was removed after 83,508 matching per-file SHA-256 comparisons and Git worktree repair. Historical `dev` edits, Git histories, R50/R297 checkpoints and owner-only evidence remain on D:.

The existing **GPL-3.0-derived Victory research backend** was used locally. It is **not integrated or relicensed** into this repository's original `neptune-pe` executable.

- Owner-local source: `investigation/R325-PRESENT-WRITER-IDENTITY-20261204`
- Source SHA-1 commit: `7f8eee997d974dfaeae3ecf8e357df8524b04910`
- Executable: `bin/R325/victory.exe`, SHA-256 `657386C5829B9A4A9C097E3686293FB37A7503C77900C7BC0F8232AF2F2B256B`
- Launcher: `tools/R330-OWNER-D-GAME-SOAK.ps1`, SHA-256 `D02D14A1128FC7B8FF518DD7D1AA31FC3E1B2570F36ED7741F12E39A256660BC`
- User's authorized title and private data were **read locally only** and are **not published**.

## Exact execution and attestation

The owner-controlled machine executed:

```text
coding_command_run
root_id=projects
command_id=powershell_script
script_path=NEPTUNE/tools/R330-OWNER-D-GAME-SOAK.ps1
script_sha256=d02d14a1128fc7b8ff518dd7d1aa31fc3e1b2570f36ed7741f12e39a256660bc
cwd=NEPTUNE
timeout_ms=400000
```

Observed command exit `0`, timed_out=false, elapsed `249,664.951 ms`.
Owner-local state: `2026-12-04T11:31:54.1809625Z` through `2026-12-04T11:36:02.9504833Z`, process PID `20268`, `CLOSE_REASON=TIME_BOUND`, `WM_CLOSE_ACCEPTED=1`, input hashes unchanged.

Signed command receipt: `bb5e4c10292298157c1af6f7`, SHA-256 `f2c48f18675ab7c1929e6b385c7e878a1c277341f187e24cc200b182898958e0`. An independent coding-receipt verification returned `ok=true, signature_valid=true`.

Owner-private artifacts (not attached to public Git):
`D:\Projects\NEPTUNE\private-evidence\R330-OWNER-D-GAME-SOAK-20261204\`

- `state.private.txt` SHA-256 `A6185551978A59A168327EE5487899E59A3E5D846F7AC62515C9F54B422A6E3B`
- `stderr.private.log` SHA-256 `E6988AB012230A3FB4BEF6ED6853956F1A7E6E8022FCE10A03912B400D502495`
- `stdout.private.log` SHA-256 `BC9C2CE7ABDDE688A51ABC92CC194B75131D9028A0951D2D64234D9D18454531`

## Native observations

- 48 process private-memory samples. Peak `6,109,470,720` bytes; last `6,101,016,576` bytes at sampled second 236; minimum sampled free system RAM `15,206,316 KiB`. No memory guard fired. This is **not** a proof of no leak or unlimited stability.
- All **13** selected-source PNG captures, frames 1 through 4096 at powers of two, were byte-identical: SHA-256 `1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3`. A full decode of frame4096 found **0 nonblack RGB pixels / 518,400 pixels** at 960x540. This does **not** measure plane[1]'s raw pixels or the final front buffer.
- Native diagnostic Present reported **two distinct planes**, with first resource shape Texture2D 1920x1080 RGBA8 and second resource shape Texture2D 3840x2160 RGBA8. In `crates/victory-gpu/src/queue.rs` the actual `present_now` path explicitly extracts **only plane[0]** and sends its host resource to `host.present`.
- Captured D3D12 draw summaries contain 3840x2160 targets, but the recorded draw pointer and guest Present resource pointer are **different address domains**. The 4 sampled frames did **not** prove exact writer-resource identity. First-difference boundary remains **UNKNOWN** pending host-resource mapping, readback and a controlled two-plane experiment.
- At sampled frame 4096 the runtime reported 52,036 draws and 2,048 dispatches **since the preceding report**, not measured successful image content. Stderr contains 29 unimplemented pipeline-creation warnings. They are not yet causally tied to the black captures.
- Shader cache writes were observed. No FPS or presentation parity conclusion is supported.

## Divergence

```text
DIVERGENCE STATUS: FAIL
EVENT: selected-source capture frame 4096
SUBSYSTEM: GPU resource selection / Present
EXPECTED: nonblack game scene at a verified presentation output
ACTUAL: selected-source PNG all-black, 0/518400 nonblack RGB pixels
FIRST DIFFERENCE: UNKNOWN (draw-target mapping, second-plane bytes and final backbuffer not yet verified)
REPRO COMMAND: powershell_script NEPTUNE/tools/R330-OWNER-D-GAME-SOAK.ps1
ARTIFACT: owner-local private-evidence/R330-OWNER-D-GAME-SOAK-20261204
REGRESSION TEST: existing bounded PresentX 0x48 stride and resource-metadata tests; end-to-end color NOT TESTED
```

The launcher intentionally refuses to overwrite its existing evidence directory. A fresh run requires a new distinct launcher/output destination, not manual deletion of this receipt.

## Next experiment and rollback

Use an isolated GPL source worktree to test an **opt-in, fail-closed second-plane selection** at the same host presentation boundary, preserving default plane[0] behavior. Compare raw capture pixels, host Present outcome and memory guard. If both planes remain black, continue with shader/pipeline and resource-state probes instead of optimizing GPU memory speculatively.

Rollback: keep the exact original R325 source commit and binary; do not replace a protected artifact. Public Git history can revert this evidence document independently.

No gameplay, production or FPS claim. ETA **UNKNOWN**.
