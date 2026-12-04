# R318 — GPU readback Map failure must remain unknown

Date: 2026-12-04 Asia/Bangkok. Phase: INVESTIGATION. Public baseline
`NEPTUNEEDER/NEPTUNE main` at
`11ec1f754a1763e92a69808db4de023267cd4dfacc61a2ebd2fb158f09f2512a`.
This report publishes no game bytes, shader binaries, proprietary data or
legacy GPL runtime code.

## Root cause found in existing legacy source

After R316 fixed an absent probe `None` being turned into `Some(false)`,
the original `crates/victory-gpu/src/capture.rs:844-866` still returned
`false` on `ID3D12Resource::Map` failure. The next function
`probe_black(probe)` turned that `false` into `Some(false)` again.
This creates a false assertion that an unreadable GPU probe sampled a
nonblack pixel. Previous source did not guard a null readback pointer
following a nominally successful `Map`.

R318 local GPL-derived source fix:
```text
WORKSPACE: D:\Projects\NEPTUNE\investigation\R318-MAP-UNKNOWN-20261204
BASE: 8b6bb98f7b6cd6d71d948b506ec50860c574679b
BRANCH: investigation/r318-map-unknown-20261204
TEST COMMIT: 79b7bff1868db4c0e84acb80dd790ab2313c9abd
FIX COMMIT: c16a98a423e334fb49409088b5716dabaa95bcae
SOURCE SHA256: 7296F718AE8D511A8FCC30781E76B034E5E522CBA4E60F8D6290CE6DAE8D49D3
```
Only `crates/victory-gpu/src/capture.rs` changed. It now preserves
three-valued probe status end-to-end:
- Map failure or null mapped pointer => `None`, no brightness-history append
- Map success with max RGB channel <8 => `Some(true)`
- Map success with max RGB channel >=8 => `Some(false)`
- Absent probe => `None`

The production classifier and injected-test seam use the exact same
`classify_mapped_level(Result<u8, ()>) -> Option<bool>` function, not a
parallel implementation with different semantics. No shader, PSO,
descriptor, fence, guest execution or draw behavior was changed.

## Fresh Windows x64 verification

```powershell
$env:CARGO_TARGET_DIR = 'C:\Users\DEADBYTE\AppData\Local\NEPTUNE\r313-victory-target-20261204'
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 2 failed_gpu_map_is_unknown_not_nonblack -- --test-threads=1
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 2
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 warp_a_title_buffer_in_place_shows_its_bytes_at_its_offset -- --test-threads=1 --nocapture
```

Observed:
- Test-only RED: missing `classify_mapped_level` seam,
  `E0425` compilation error. This is evidence that the new seam
  did not exist, NOT a behavioral negative test of real D3D12 `Map`.
  Private RED stderr SHA256
  `75BFC7BF27DB738B5022B2AB3B1BB052398B10205ECC6B83C6D55A18F92CA23D`.
- Signed source-write receipts
  `a0d29409473c41d212e5e6b7`,
  `02b0375eedcb8c9b2a699113`,
  `ae13a712e1136f019eae78d5`:
  independently verified `ok=true, signature_valid=true`.
- Native focused Rust test: **1 passed / 0 failed**, exit0;
  stdout SHA256 `F64D851B54C530916C030D0AAB88B84880D9466735482202ECCB9FD329C5E4FF`.
- Full native GPU tests with default Rust test parallelism:
  **FAIL**, 295 passed / 1 failed / 34 ignored, exit101.
  The unrelated failing test was
  `inplace::tests::warp_a_title_buffer_in_place_shows_its_bytes_at_its_offset`,
  at `crates/victory-gpu/src/inplace.rs:1387`, where
  `VirtualFree(..., MEM_DECOMMIT)` returned zero.
  Full stdout SHA256
  `2F226956697BF99682A6A70E70195B7EDB2D357F64BB9002DC40E7399BA21965`.
- That exact failing WARP test was rerun alone on Windows:
  **1 passed / 0 failed**, exit0; stdout SHA256
  `6DE1A1C4221D9192464B208FF6F16ECD954F2E53A8113011C0E88A83B92A7236`.
  One isolated PASS does not erase the full-suite FAIL.
- A separate Win32 native P/Invoke test allocated 8*64 KiB
  `MEM_RESERVE|MEM_COMMIT|MEM_WRITE_WATCH`, decommitted a 64 KiB
  interior region, then released the full allocation:
  decommit success, release success. This excludes a blanket
  `MEM_WRITE_WATCH` API refusal, but does **not** test WARP heap
  ownership or command-list object lifetime.
- `rustfmt --edition 2024 --check` fails on existing old source
  layout differences (15 hunks for capture.rs). Earlier
  `--edition 2021` was a wrong check, as workspace declares Rust
  2024; the error was caused by unsupported let chains.
  No global formatting rewrite.
- `git diff --check` passed, tracked worktree clean after local
  test and source commits.

Current status: **R318 full regression FAIL**, WARP lifetime issue UNKNOWN.
Actual R318 title gameplay and new-binary physical GPU testing:
**NOT TESTED**. R316's prior owner-native 53-second title run remains
separate, with eleven black GPU present-source PNGs. No claim of scene
output, playable game, sustained FPS or performance improvement.

## Engineering gates and rollback

The legacy source has `GPL-3.0-or-later` inherited components.
Public `main` remains the original `neptune-pe` research tree;
the derived executable, inherited full backend and owner game assets
are NOT copied or relicensed. Before integrating, independently verify
license provenance and a passing real-system regression gate.

DIVERGENCE STATUS: UNKNOWN
EVENT: GPU probe Map and concurrent WARP decommit test
SUBSYSTEM: diagnostics / in-place GPU memory ownership
EXPECTED: failed Map produces no measured brightness; decommit succeeds
  after all GPU references and mapped views are released
ACTUAL: old Map returned false; local fix preserves None; full WARP test
  returned zero from VirtualFree under parallel test execution
FIRST DIFFERENCE: capture.rs Map failure branch for diagnostic semantics;
  first incorrect scene writer still UNKNOWN
REPRO COMMAND: exact Cargo commands above
ARTIFACT: owner-private SHA-pinned Rust test logs (not published)
REGRESSION TEST: capture::tests::failed_gpu_map_is_unknown_not_nonblack

Rollback: local legacy worktree only:
`git revert c16a98a423e334fb49409088b5716dabaa95bcae`,
then revert `79b7bff1868db4c0e84acb80dd790ab2313c9abd`
if removing the regression too. Do not reset or force-push public main;
do not delete GAME, R50, old dev worktrees or protected artifacts.

Next safe action: isolate the full-suite `inplace.rs:1387` WARP
decommit failure under `--test-threads=1`, capture the exact Win32
last error and GPU reference lifetime at the failing point, then
re-evaluate the R318 integration gate. Playable release ETA: UNKNOWN.
