# R340 — Native window witness at held GPU Present frame 1024

Date: 2026-12-04 (Asia/Bangkok)  
Stage: INVESTIGATION  
Native selected-source → back-buffer equality: **PASS at frame 1024**  
Window-visible nonblack temporal witness: **PASS at held frame 1024**  
Full pixel equality between window and back buffer: **NOT TESTED**  
Long-session stability: **FAIL (memory guard)**  
World gameplay / native FPS / production release: **NOT TESTED / UNKNOWN / BLOCKED**

## Provenance and source boundaries

R340 continues the existing **GPL-derived VIctory owner-local research runtime** rather than writing a new backend. The user's authorized title, game assets, private captures, shader outputs and inherited source code were **not published** to this original public NEPTUNE repository.

- Owner-only workspace: `D:\Projects\NEPTUNE\investigation\R335-WINDOW-FRAME-HOLD-20261204`
- Original source baseline: `b133fef5e9c96fd00efc8737d013560a6008fdfb`
- Source change commit: `b07d0b2d4c2d11c4adcc4ce92612774315aef6d7`
- Local owner-private TASK-LEDGER evidence commit: `1267db9f9a7d621190a406a316a49c3867b1aba9`
- Source modifications: `crates/victory-gpu/src/queue.rs`, `capture.rs`
- Build toolchain: native Windows x86-64 locked/offline Cargo, feature `diagnostics`, profile `diag`
- Full native GPU serial regression: **350 passed / 0 failed / 37 ignored**; stdout SHA-256 `A5D17C55658FB363F5F1D1B33CE9BEEDB866A6F0778ABACD344BBE486C11D143`
- Native executable: 11,303,936 bytes, SHA-256 `07EFEBE3121EF96565989E5FFD55AC09E68EAAF1134B45A51A4AD6B5F3C696EA`
- R334 prior executable hash verified and preserved separately before compilation

The diagnostic hold is **off by default**. With `VICTORY_WINDOW_WITNESS_FRAME=1024`, the code creates a private marker **after** the host swap-chain `Present`, then parks the Present thread for 1,500 ms. At wake it compares frame counters; a different counter would invalidate the correlation. `VICTORY_BACKBUFFER_WITNESS=1` separately enables synchronous source/back-buffer readback; both switches perturb timing and must not be used for FPS benchmarks.

## Reproduction

Executed on the owner's physical Windows machine with no gameplay input:

```text
DEADBYTE MCP coding_command_run
root_id=projects
command_id=powershell_script
script_path=NEPTUNE/tools/R340-OWNER-SAMEFRAME-WINDOW.ps1
script_sha256=f5ef32880b48be694a1a1a7956787e903239570f919973eb08afa173e6dbd61f
cwd=NEPTUNE
timeout_ms=250000
```

Tool exit code **0**, timed_out=false, elapsed **74,792.893 ms**. Ed25519 signed receipt ID `7a83a30da8815b0833fdee97`, SHA-256 `642e54e981386afa5964d75636c067b25346a6bbf8a74512a2c7a894098ef186`, separately verified `signature_valid=true`.

Owner native process PID **15544**, start UTC `2026-12-04T12:53:32.7617911Z`, same title input SHA-256 before and after `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.

Private raw evidence directory:
`D:\Projects\NEPTUNE\private-evidence\R340-OWNER-SAMEFRAME-WINDOW-20261204`

- `state.private.txt` SHA-256 `0CADE8B54D78D8A0403CE6B3BF124491487F6254916E881B6C6A3F245B68DB76`
- `stderr.private.log` SHA-256 `18E6A6837E4D2FBC2E72FA8F9378252DC1DB776B74A990B9420CD0C8ECB58E3F`
- `stdout.private.log` SHA-256 `FB9A370816DC12FA9E1A0D38D4C01C923059213C698FD7536BEFF94A017E2324`

## Physical GPU and native-window evidence

Native readback PNGs at frame **1024**:

| Surface | Dimensions | SHA-256 |
| --- | --- | --- |
| Selected GPU source | 1920×1080 | `8CEEECB8ABE8DE5C35E171FD27B4B85D547C8ABA98F216C6040629A23229BB20` |
| Swap-chain back buffer | 1920×1080 | `8CEEECB8ABE8DE5C35E171FD27B4B85D547C8ABA98F216C6040629A23229BB20` |

The PNG files are **byte-identical**. GPU readback drained on the following submission at `next_frame=1025`. This proves the selected copy did not lose those sampled bytes before the swap-chain readback. It does not prove every frame or actual window parity.

Present hold and on-screen capture timeline (UTC):

```text
12:54:10.279789  frame-1024-window-ready marker created
12:54:10.291712  external runner detected marker
12:54:10.622119  window capture procedure began
12:54:10.749999  on-screen PNG saved
12:54:11.781266  Present hold completed
12:54:11.892483  PrintWindow PNG saved (AFTER hold)
```

Host log: `frame=1024 before=1024 after=1024 held_ms=1500 concurrent_present=false`.

The runner independently checked the title window PID, requested foreground, verified that it was foreground, and captured **1834×1032** on-screen pixels. A fixed ROI (x500–1699, y200–899, stride24) contained **1,500/1,500 nonblack** and **1,500/1,500 bright** samples with **99 distinct colors**. Screen PNG SHA-256: `DD6ECC2571CEEB8EC11C8A4C7E9F562262434E5F66FB10B9F623C2151A93F132`.

`PrintWindow` returned success, with 1,500/1,500 sampled nonblack pixels; PNG SHA-256 `786B623A47E505E08ABC22CBB2515FAEAB979DE57C233811CC83361C87CAE11B`. However this file's saved timestamp is **after hold completion**, so it cannot independently prove exact-frame PrintWindow parity.

The visible on-screen capture was saved **during the frame hold with an unchanged frame counter**. This is stronger than comparing unrelated screenshots taken seconds apart. Yet window dimensions differ from the source texture, DWM composition/scaling may intervene, and the test did not establish byte-exact source-to-window equality.

Neither the captured ROI nor the source/backbuffer equality demonstrates a world gameplay scene or all-frame black-screen resolution. Earlier sessions found black native windows at different, uncorrelated times.

## Memory stability failure

Process private bytes at sampled second **60.125**: **13,587,632,128**. The bounded resource guard requested cooperative `WM_CLOSE`; it was accepted, native process exited **0** at UTC `2026-12-04T12:54:46.7406653Z`.

The 100-second bounded soak **FAILED** despite process exit0. Memory allocation ownership and the cause of varying workload progression remain **UNKNOWN**. The earlier R338 shadow allocation diagnostics separately found 783 successful large-buffer trace events, predominantly late near/after a memory guard. Those are not proof of retained allocations or that the guard was caused by the traced call sites.

## Divergence

```text
DIVERGENCE STATUS: PASS (only for held frame1024)
EVENT: 1024
SUBSYSTEM: GPU CopyResource / swap-chain / native window temporal witness
EXPECTED: source and back buffer match; nonblack window inside same hold
ACTUAL: byte-identical source/backbuffer PNGs, nonblack on-screen ROI
FIRST DIFFERENCE: NONE FOUND at this sampled frame; intermittent black cause UNKNOWN
REPRO COMMAND: powershell_script NEPTUNE/tools/R340-OWNER-SAMEFRAME-WINDOW.ps1
ARTIFACT: owner-private private-evidence/R340-OWNER-SAMEFRAME-WINDOW-20261204
REGRESSION TEST: queue::tests::r335_window_witness_accepts_only_explicit_sampled_frame
```

## Rollback and next action

Unset `VICTORY_WINDOW_WITNESS_FRAME` and `VICTORY_BACKBUFFER_WITNESS` to disable both expensive diagnostic paths. The isolated original source baseline is commit `b133fef5`; R335 feature implementation commit is `b07d0b2d`, independently reversible. Keep GAME, R50/R297 checkpoints and prior native captures untouched.

**Next safe action:** reproduce a genuinely black window while the same-frame witness is active and record the first differing surface and draw state. Do not enable PSO prewarming, broaden residency, claim gameplay, or optimize FPS before the memory-guard failure is attributed.

Release ETA: **UNKNOWN**.
