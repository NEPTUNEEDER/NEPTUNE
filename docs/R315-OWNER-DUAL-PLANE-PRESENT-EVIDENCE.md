# R315 — owner-native dual-plane Present source evidence

Date: 2026-12-04 Asia/Bangkok. PHASE: INVESTIGATION.
Public repository: NEPTUNEEDER/NEPTUNE, default `main`.
Original Victory GPL-3.0-or-later backend: **owner-local**, not merged into the
smaller `neptune-pe` GitHub main. Unknown inherited BCPack table provenance and
earlier repository-history restrictions remain a release gate.

## Exact isolated source

Owner worktree:
`D:\Projects\NEPTUNE\investigation\R315-PRESENT-PLANE-20261204`

Base inherited source commit `8b6bb98f7b6cd6d71d948b506ec50860c574679b`
includes R316 fix to retain unknown GPU readback state. Original local commits:
- `ea0e32a28581a5b3b67f414332494f5d5775d4c7` — 11 RED scalar
  shape cases for absent/malformed/multiple plane counts
- `8629e341dc74a39748a98404221ebae5ea208310` — opt-in bounded
  owner-only logging in `crates/victory-gpu/src/queue.rs`.
  Source SHA256 `3CEBA2E118EDC9C2EDCE370A5DB7E167543898A19D2034E6B5EF25031AE29342`.

The opt-in `VICTORY_PLANE_PROBE=1` records first 32 frames and
power-of-two frames: `planes`, first-plane `count`, a scalar
`PlaneProbeShape`, process-keyed hash of the chosen first resource,
and the async-present flag. **No raw guest addresses or shader bytes
are emitted by the new logging path.** The instrumented source deliberately
does **not dereference plane[1] or beyond**, because guest address bounds
had not been independently validated. It cannot yet report plane[1]'s
resource count, format, content, or owner.

## Fresh Windows native verification

Owner Windows x64 / i5-12400F / RTX 4060, Rust/Cargo 1.100.0:
```powershell
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 present_plane_shape_rejects_missing_and_ambiguous_input -- --test-threads=1
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 -- --test-threads=1
cargo build --profile diag -p victory --features diagnostics --locked --offline --jobs 2
```

The first test passed **1/0**, stdout SHA256
`AF82158270CA73B5C0F64F40A9703E8BF2BADC85663E261BD6B7941F21EE0E2C`.
Full Windows native GPU suite passed **295 tests / 0 failures /
34 ignored**, stdout SHA256
`EAB915B6CF0D7F24E045FA1DA772E61400D317994C0F86DD317F00145C0D46E8`.
The new isolated `diag` binary is 10,967,040 bytes SHA256
`165820DD559B5FAB947108366E9FA66055F8DC3CA8EB73B610611C3114F32027`.
Owner-native `--version` smoke exit0 printed `neptune 0.1.0`.
Earlier RED Cargo runs were interrupted/overlapped by competing owner
builds: **no exact compiler RED outcome is claimed** for the legacy
Rust test. RED exists as a prior local git commit; positive/negative
regression evidence comes from fresh native GREEN.

## Actual authorized title execution

Owner-private launcher
`investigation/R315-OWNER-PLANE-PROBE-LAUNCH.ps1`, SHA256
`9F84DC9513E9BC67258D90306486D1BD021E8C968D237E6FD5029227ADDED898`,
checked the source commit, binary, game and protected release hashes,
idle-process ownership, memory and free disk before launching.
Signed launcher write receipt `01078c9b5b1f2ab4de163901` verified
`ok=true, signature_valid=true`.

Native `victory.exe --execute` PID **19156**, session
`167b3e28c3a98c629ec415c2b68cb81be58452ca4bef3de2649a6184059cbc46`,
start UTC 2026-12-04T06:39:24.3255489Z, cooperative owner-window
WM_CLOSE on TIME_BOUND after approximately 50 seconds, end
2026-12-04T06:40:17.5368245Z, exit0 and process-session
`verified_stop`. No forced process termination. Input SHA readback
`INPUT_SHA256_UNCHANGED=PASS`.

Private owner log:
`investigation/R315-OWNER-PLANE-PROBE-20261204/stderr.private.log`
SHA256
`7D5522C0F25D5236B13C2001ADCE5125A91A8F25EB3F71C3C19BDB456C2790F5`.

**All 37** opt-in Present source events were parsed without unrecognized
entries, duplicate frames, or malformed numeric metadata:

```text
R315_LOGGED_EVENTS=37
R315_GROUP=2|Some(1)|MultiplePlanes|false COUNT=37
R315_OPAQUE_IDS_DISTINCT=2
R315_NO_SELECTED_RESOURCE=0
R315_EXACT_READONLY_CLASSIFICATION_PASS
```

This is the first direct owner-title evidence that the game supplies
**TWO present planes**, with **one resource in the first plane**.
Existing legacy `queue.rs:1405–1418` reads only
`plane[0].resources[0]` and passes that resource to
`Host::present(texture)`. The async-present shortcut at
`queue.rs:138–169` also selects only that resource, but the
actual 37 sampled events report `async_present=false`.
The first resource identity changed between two opaque identifiers
in this single run, consistent with multiple buffers but NOT proof
of their scene semantics.

The 11 owner GPU source-readback PNGs from the same run were 960×540,
all 5,702,400 decoded pixels opaque RGB black, with a single shared
SHA256 among the 11 PNG files. This proves a black **selected
source-texture readback**, not a black DXGI backbuffer or absence of
scene color elsewhere. It is NOT a playable-gameplay, frame parity,
frame rate, or stability receipt. Maximum sampled private memory was
about 6.08 billion bytes, not a steady-state long-soak metric.

## Original parser and negative controls

`tools/r315-plane-log.ps1`: original SHA256
`F851501A086D102F52E42D50D5D35296CDE24BDAB2AD0579DD94C2B01A8BBC18`.
`tests/r315-plane-log-tests.ps1`: original SHA256
`E8908FE255AF74F00ED52970245378CA15ED6A33B60E5A2CBFABD7A569610F81`.

Strict UTF-8, 1 MiB input bound, no reparse points, file SHA
before and after, in-memory SHA, monotonic frame numbers, known field
and enum schema, and aggregate-only logging. It never prints the
selected resource identity. Test-first RED missing implementation
exit1 receipt `07352103c0adeb0f5d520844`; implementation's first
tests caught PowerShell 5.1 nullable unwrapping, case-insensitive
`$Count` variable collision and nested-array flattening. Corrected
**1 synthetic positive and 8 negative cases** exit0 receipt
`4ef35d8be4ae11cc705d375d`. Exact owner 37-event replay
exit0 receipt `32b851a06f6446b55f1a0021`.
These three signed receipts independently verified.

```powershell
powershell.exe -NoProfile -NonInteractive -File ./tests/r315-plane-log-tests.ps1
powershell.exe -NoProfile -NonInteractive -File ./tools/r315-plane-log.ps1 -LogPath 'D:\Projects\NEPTUNE\investigation\R315-OWNER-PLANE-PROBE-20261204\stderr.private.log' -ExpectedSha256 7D5522C0F25D5236B13C2001ADCE5125A91A8F25EB3F71C3C19BDB456C2790F5 -ExpectedCount 37
```

GitHub CI tests synthetic data only. Original gameplay executable,
textures, shader buffers, screenshots, logs, raw guest addresses,
per-process secret hashes and proprietary game contents stay owner-local.

## Exact divergence boundary

```text
DIVERGENCE STATUS: UNKNOWN
EVENT: first and subsequent 36 sampled Present calls
SUBSYSTEM: Xbox present plane array -> guest resource -> host D3D12 source
EXPECTED: output composition for the title's actual plane semantics (oracle absent)
ACTUAL: planes=2; plane[0].count=1; only plane[0].resources[0] selected
FIRST DIFFERENCE: queue.rs:1405–1418 ignores plane[1]; WRONG SCENE RESULT NOT PROVEN
REPRO COMMAND: SHA-pinned R315 parser invocation above
ARTIFACT: owner-private stderr SHA256 above
REGRESSION TEST: tests/r315-plane-log-tests.ps1
```

PASS: source-bound plane count, exact private log classification,
native Rust tests, original Windows synthetic negatives, owner title
process exit0, source-readback pixel classification.
UNKNOWN: second plane resource count, semantic role, compositor
contract and first actual scene-critical GPU error.
NOT TESTED: playable gameplay, sustained FPS, long soak, visual
parity, GPU memory performance.
BLOCKED: release and full Victory backend redistribution approval.
Completion ETA: UNKNOWN.

**Next safe action:** use already-present Win32 `ReadProcessMemory`
in an isolated diagnostics branch, with bounded array count, exact
byte-size checks and negative pointer tests, to inspect
`plane[1]` count and resource mapping WITHOUT changing which
plane is presented. Record whether it is actual scene color before
implementing a multi-plane compositor.

Rollback: revert only the R315 public evidence squash commit and
revert local `8629e341` and `ea0e32a2` as scoped commits if needed;
never reset main or delete protected R50, GAME, legacy code or
private owner evidence.
