# R325 — Correlate guest Present plane identities with GPU draw targets

Date: 2026-12-04 Asia/Bangkok. Classification: **INVESTIGATION**.
Repository: `NEPTUNEEDER/NEPTUNE`, default `main`, preimage
`b39af41999510cc37f86398127eae10fd9178a152ea16aa67235752f40ff61d8`.
This document is sanitized. Owner title, private logs, guest addresses, pixel
bytes, shaders and inherited GPL source are not uploaded.

## Exact owner-local source and scope

Existing GPL-derived Victory backend, not a fresh runtime:
`D:\Projects\NEPTUNE\investigation\R325-PRESENT-WRITER-IDENTITY-20261204`.
Parent: `68b04865e76d107dd398604ba246f52ea6d2e2c8` (R323).
Commit: `7f8eee997d974dfaeae3ecf8e357df8524b04910`.
Changed: `crates/victory-gpu/src/queue.rs` only, **21 added lines**.
Final source SHA256:
`4815B2FCA5014152EB1E9CFBD2D5581EB2DC9FC2A22D78258F63642E2AE62EB7`.

The `VICTORY_PLANE_WRITER=1` opt-in logs first/second guest
Present resource identities through existing **checked bounded**
`ReadProcessMemory` code and `capture::op`. It emits the witness
before `FRAMES.fetch_add`, because `capture::op` labels commands
`presented()+1`. It does not change the selected plane, copy
resources, perform GPU readback, alter barriers, write guest memory,
or change shader behavior. Guest addresses are present only in
owner-private files. This is an event correlation witness, not proof
that a GPU command wrote the sampled resource.

Existing `draw::State::op_text` records guest render-target
identities for **actually recorded** `DrawInstanced` commands,
alongside host pipeline metadata. Prior R323 evidence established
different resource identities for the 1920x1080 first plane and the
3840x2160 second plane, both DXGI format 28. Dimensions alone
cannot identify a valid scene or a final compositor input.

## Exact commands and native Windows verification

```powershell
$env:CARGO_TARGET_DIR = 'C:\Users\DEADBYTE\AppData\Local\NEPTUNE\r313-victory-target-20261204'
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 second_plane_copy_is_bounded_and_rejects_bad_guest_addresses -- --test-threads=1
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 -- --test-threads=1
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 -- --test-threads=4

$env:CARGO_TARGET_DIR = 'C:\Users\DEADBYTE\AppData\Local\NEPTUNE\r325-victory-target-20261204'
cargo build -p victory --features diagnostics --locked --offline --jobs 2
```

Observed:
- Focused Win64 bounded-access test: **1 passed**, exit 0.
- Native GPU full serial: **297 passed / 0 failed / 34 ignored**,
  Cargo exit 0, 18.72 seconds. Private stdout SHA256
  `C424BF63DADF0EAD8BD5DA1BE5AAABD93F6A92169791BCD4D1568248931D3679`.
- Native GPU full four-thread: **297 passed / 0 failed / 34 ignored**,
  Cargo exit 0, 9.52 seconds. Private stdout SHA256
  `B9507BE23185A30F2C56455A84A351FB1094ED11EC33E6A33D2D6061259A75C1`.
  The PowerShell wrapper then exited 1 because its final printing
  expression used invalid syntax; Cargo and the Rust test executable
  nevertheless finished exit 0. This does NOT resolve earlier
  intermittent `STATUS_ACCESS_VIOLATION` in R321.
- Offline native Victory executable built successfully, size
  **22,384,128 bytes**, SHA256
  `657386C5829B9A4A9C097E3686293FB37A7503C77900C7BC0F8232AF2F2B256B`.
  Local diagnostic build is experimental and not a public release.
- Exact source surgery receipt ID `66e3e3e6045ba669d67eda77`,
  receipt digest
  `a7a42c7318ff02d407363cb8ae435e8c94c0f6fb85924c49ddb4fef8018f2c4a`
  (signed receipt should be independently verified prior to a
  production claim).

## Owner-native actual title workload

Owner-only launcher:
`D:\Projects\NEPTUNE\investigation\R325-OWNER-WRITER-LAUNCH.ps1`
SHA256 `4A23F2CC66F17EC619A8C34D2D635E4E75E37CB136461130264526D44DB9EF34`.
Owner-private output:
`D:\Projects\NEPTUNE\investigation\R325-OWNER-WRITER-20261204`.

Title executable and original protected Victory artifact were SHA-pinned.
The launcher used `VICTORY_PLANE_PROBE=1`,
`VICTORY_PLANE_WRITER=1`, and selected
`VICTORY_CAPTURE_FRAMES=32,64,128,256`. All game execution was
owner-authorized via the existing process profile.

- Session ID:
  `605e62b415eaff7d5f1d139f35938d6a40c1b2034566191c856b52e5ee599e16`.
- PID 8544. Started 2026-12-04 09:25:09.4218375 UTC,
  ended 2026-12-04 09:27:13.8528962 UTC.
- **120-second bounded loop**; owner-verified `WM_CLOSE_ACCEPTED=1`,
  `EXIT_CODE=0`, and `verified_stop`, not forced termination.
- Original game SHA256:
  `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.
  Post-run unchanged. Protected reference artifacts also passed
  launcher readback.
- 24 samples of Win32 private bytes, peak
  **5,940,260,864 bytes**. This is not proof of leak freedom or
  full-session stability.
- Owner-private stdout SHA256:
  `116F59C10A9DFFF28F66C540C5B5AC90B5156B2D735A4E4AFFF56758E17DF301`.
- Owner-private stderr SHA256:
  `51850EF8461BC441EC23D2C06E54A2E8646A7E47711953E569DB3B683383C138`.
- 12 selected-source PNGs share SHA256
  `1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3`.
  Native System.Drawing decode of captured frame 128: 960x540,
  **0 nonblack RGB pixels of 518,400**. The PNGs depict the
  selected pre-Present source, **NOT** authenticated final
  swapchain pixels or the secondary plane.
- Private stderr text contained no `panicked at`, `device removed`,
  or black-after-nonblack transition warnings. Absence of strings
  does not prove GPU correctness.

## Same-frame resource correlation results

For each captured frame, exactly one `PRESENT_WRITER` event was
found with **both** bounded first/second plane resource identities.
Only the listed draw/dispatch operations were compared; no assumption
that a frame-specific listing is complete across earlier frames.

| Guest frame | Present witness | Recorded draws | Recorded dispatches | Draw target matching first plane | Matching second |
|---|---:|---:|---:|---:|---:|
| 32 | 1 | 1 | 0 | 0 | 0 |
| 64 | 1 | 1 | 0 | 0 | 0 |
| 128 | 1 | 1 | 1 | 0 | 0 |
| 256 | 1 | 1 | 1 | 0 | 0 |

The read-only correlation compared private guest resource pointer
values without exposing them publicly. No direct draw target matched
either selected Present identity. These four sparse capture
frames **cannot** falsify an earlier draw, compute UAV write,
resource copy or aliasing history. The last actual GPU writer
therefore remains **UNKNOWN**. Do not substitute closest texture
shape for exact resource identity.

```text
DIVERGENCE STATUS: UNKNOWN
EVENT: Present source correlation, frames 32/64/128/256
SUBSYSTEM: GPU write history / guest PresentX compositor
EXPECTED: actual last writer of each selected guest resource identified
ACTUAL: two bounded Present identities recovered per sampled frame;
        no matching draw target in sampled event lines;
        all observed selected source PNGs black
FIRST DIFFERENCE: unobserved first actual resource write, UNKNOWN
REPRO COMMAND: R325 launcher above with VICTORY_PLANE_WRITER=1
ARTIFACT: owner-private R325-OWNER-WRITER-20261204
REGRESSION TEST: second_plane_copy_is_bounded_and_rejects_bad_guest_addresses
```

## Status, limits and rollback

- Win64 bounded guest-pointer test: **PASS**
- Win64 native GPU full serial + four-thread: **PASS** (this run only)
- Owner-native process execution and cooperative shutdown: **PASS**
- Same-frame Present metadata provenance: **PASS**
- Actual last writer and secondary-plane pixels: **UNKNOWN**
- Selected pre-Present source black: **FAIL** for desired scene imagery
- Gameplay, production renderer and sustained FPS: **BLOCKED**
- Long soak beyond bounded 120 seconds: **NOT TESTED**
- Public NEPTUNE `main` remains the original bounded
  `neptune-pe` PE/ABI/D3D12 fixtures, not a playable console title.
- Inherited GPL provenance requires a separate compliant integration,
  not copying owner-private game artifacts or renaming inherited code.
- ETA remains **UNKNOWN**; there is no evidence-based completion date.

Rollback local source using `git revert
7f8eee997d974dfaeae3ecf8e357df8524b04910` only in isolated
R325 investigation worktree. Do not reset or overwrite dirty `dev`,
the untouched R50 checkpoint, GAME, or protected binaries. Revert
the documentation-only PR squash independently if required.

**One next safe action:** use a bounded per-frame, per-resource
actual-writer history (graphics, compute, copies, aliases), keyed by
the same guest identity, and cross-check submission/fence completion
before claiming any first divergence. Do not add visual features
or optimize ahead of root-cause evidence.
