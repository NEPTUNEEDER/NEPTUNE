# R320 — WARP GPU heap lifetime checks on Windows

Date: 2026-12-04 Asia/Bangkok. Phase: INVESTIGATION.
Public main baseline: 098f9ba351d0919517e83c700de5f4df65d1182830e8603971d9077fac73b436.
This is a verification addendum to
[the R319 owner native title evidence](R319-OWNER-NATIVE-120S-AND-WARP-RIG.md).
It does not supersede the original failed R318 parallel test result.

## Exactly what changed locally

Derived GPL-3.0-or-later Victory source remains owner-local at
`D:\Projects\NEPTUNE\investigation\R319-WARP-RIG-LIFETIME-20261204`.
Exact branch: `investigation/r319-warp-rig-lifetime-20261204`.
Original baseline: `c16a98a423e334fb49409088b5716dabaa95bcae`.
Test commit `a871d8d6726c3ff418871c082182649f026702f4`.
Follow-on commit `3a17fd395c91ccfcd76fe8e323cc1a388a271983`.

Only `crates/victory-gpu/src/inplace.rs` changed in the legacy branch,
source SHA-256:
`60D000434F849A21FA5A7D6836F7BA3A3BC48577BD136DED78227BA5FB592568`.
Existing WARP fixture now checks two ownership states.
While the D3D12 address-backed heap is live,
`VirtualFree(..., MEM_DECOMMIT)` must fail with Win32
`ERROR_INVALID_PARAMETER = 87`.
After a GPU command list/queue/fence wait, the fixture explicitly drops
the `Rig` and then the placed heap/resource; decommit must succeed,
or print the actual `GetLastError`.
This validates the intended resource-lifetime boundary in the test,
not the production renderer's asynchronous teardown.

The earlier R318 failing outcome remains:
`cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 2`
default-parallel suite: 295 PASS / 1 FAIL / 34 ignored.
The failure was an intermittent Win32 `VirtualFree(MEM_DECOMMIT)`
assertion in the original fixture. Re-running it in isolation already
succeeded, so deterministic failure reproduction was **not achieved**.
The current R320 tests are positive regression evidence, not proof that
all races and driver conditions have been eliminated.

## Fresh owner Windows x64 commands and results

Set `CARGO_TARGET_DIR` to owner-local
`C:\Users\DEADBYTE\AppData\Local\NEPTUNE\r313-victory-target-20261204`
to avoid filling D: with build outputs. Work in the exact R319
legacy source branch at `3a17fd395c91ccfcd76fe8e323cc1a388a271983`.

```powershell
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 warp_a_title_buffer_in_place_shows_its_bytes_at_its_offset -- --test-threads=1 --nocapture
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 -- --test-threads=1
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 -- --test-threads=4
```

Observed:
- Focused WARP check: exit 0, 1 passed / 0 failed,
  wall 49,378 ms including compilation,
  stdout SHA256
  `6DE1A1C4221D9192464B208FF6F16ECD954F2E53A8113011C0E88A83B92A7236`.
- Full GPU suite with one libtest thread: exit 0,
  296 passed / 0 failed / 34 ignored,
  wall 50,306 ms including compilation,
  stdout SHA256
  `6BC86161A64D4404D76D24686BA39756EEB77F6B39ED9E0694E2CF847F765B21`.
- Full GPU suite with four libtest threads: exit 0,
  296 passed / 0 failed / 34 ignored,
  wall 12,074 ms,
  stdout SHA256
  `ED5FE6F3BF6CFFB786F52AA48C7E5E2B73C8786C458FC48801F18A01246B7D00`.

All raw test logs reside **only on the owner machine** alongside the
R319 GPL legacy worktree. These were real Rust Windows x64 native
executions, not Linux emulation and not the public GitHub `neptune-pe`
CI suite. The changed source test does not exercise the game's D3D12
Present selection. The user-authorized R319 124.289-second actual
title run used the earlier executable/source `c16a98a4`, not this
R319 WARP test-only commit; do not reattribute its gameplay result.

## Verdict and rollback

- Focused WARP fixture: PASS.
- Full GPU suite with libtest serial and four-thread: PASS.
- Intermittent original R318 failure permanently eliminated: UNKNOWN.
- Actual game visible scene: FAIL (R319 12 identical all-black captures).
- Shader prewarming, VRAM residency correctness, game FPS and
  full gameplay: NOT TESTED.
- Public `main` production title runtime: BLOCKED.

Rollback test-only local commits by reverting
`3a17fd395c91ccfcd76fe8e323cc1a388a271983` then
`a871d8d6726c3ff418871c082182649f026702f4`
on the isolated owner branch. No public runtime code was copied.
Revert this addendum only with a targeted public commit; never reset
main or delete game/protected artifacts.

Next safe action: repeat bounded WARP stress under exact source SHA and
check the original failing condition, then separately probe the
guest's second present plane read-only to isolate the first wrong
visible scene boundary. Playable release ETA: UNKNOWN.
