# R624 — Native GPU submission gap, R620 Reflex probe

## Scope

Read-only performance diagnosis plus one isolated owner-local native diagnostic runner. No production rendering patch, FPS claim, driver change, Scheduled Tasks or original game mutation.

The user-reported regression is 5–7 FPS with low GPU BUSY, high frame time and no missing shader pipelines. Before adding an adaptive governor, measure the existing CPU/command submission path.

## Source identity

Native R607 diagnostic EXE `E:\NEPTUNE-R607-PIPELINE-OWNER-RUNTIME\NEPTUNE.exe`, SHA-256 `c1bb00ca01f2f7b5f89083fd380da4152dc1d2729a60e7302e4e0546ee3845dd`.

Game in `D:\Projects\NEPTUNE\GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe`, SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`. The runner tests with a private game path only; no game files or captures are committed. The native test script was normalized to LF after the first Windows CI run rejected mixed line endings with R236_NONCANONICAL_INDEX_EOL. No runtime logic was altered by that normalization.

Native source `crates/larp-gpu/src/reflex.rs`, SHA-256 `e7a9f981bf36e656b7e203a52c898f551f6fac479e1effc8c16c58b818205011`. It calls `NvAPI_D3D_Sleep` before the title update tick while low latency is active, and records sleep duration only in debug logs. `crates/larp-game/src/settings.rs` SHA-256 `a52ae4b51cb03609a2b75a6a8bcffe3845a954f8a851e6e55eecabcc2552fd81` supports `LARP_REFLEX=off|on|boost` already. This is an existing control. No new governor is needed to test it.

`crates/larp-gpu/src/cardzones.rs`, SHA-256 `df628e25dcc6f144600f903d22c596f95703c15faa6a661e284ca8c8c3423604`, distinguishes the GPU idle interval before a next command submission (`a submission not yet sent`) from time after submission before execution. **This is not an exclusive CPU execution timer**.

Reference roots consulted read-only: `D:\Projects\NEPTUNE\ref\larp`, Gimzzy-Larp variants, OceanDrive. The upstream and OceanDrive projects carry GPL-3.0-or-later source provenance. No unreviewed source transplant.

## R624 closed native evidence

Source: `tools/R624-UNSENT-GAP-CORRELATION.ps1` SHA-256 `437fbaf16eedc3e257d5f547c039d8af9bb6eabba82199e27d76276303f70009`.

Input: R615 closed state SHA-256 `04578d9c31f1c65381338b84fbe9b577dfb330e528b1cee9ec6d0e0be3d70126`. Native stderr SHA-256 `b8ea1c9641120d74484ecd7fe40a398a4a9bd22a49072c1f4ac9e6d42cbcc19c`.

The auditor strips ANSI tracing colors and joins **41 native host FPS reports to 41 GPU card-zone reports**, rejecting unmatched timestamps. Of those, **14 windows >=1,000 draws/frame**. Median over those 14 windows:

| Measured field | Median |
|---|---:|
| FPS | **5.75** |
| Frame time | 174.15 ms |
| CPU-side host preparing | 28.10 ms |
| GPU graphics queue | 34.17 ms |
| GPU idle interval before later submission | **134.409 ms** |

Sample 2026-12-07T18:40:44.457Z: FPS 5.9, frame 170.6 ms, preparing 27.4 ms, GPU graphics 34.13 ms, unsent 133.549 ms, 3,207 draws. Missing host pipelines 0; pending compilation 0 in its host report.

Audit status PASS, signed action receipt `b4a55ce97125d14e5082daf1`, signature verified. Report `R624-UNSENT-GAP-CORRELATION-20261208.TXT` SHA-256 `1535fddd6bae3e0ceaec1eecc4e1ef0fbe6ca6199bbb2b6a88cdaada2b19fc93`. Auditor self-test receipt `242106b6ee0a7ce2a1146758`.

### Workload warning

R615 checkpoint 180 seconds is a rendered cinematic. R617 checkpoint 180 seconds is nearly all blank while loading. Both captures were verified by original PNG SHA before deriving review-only scaled JPEGs. **R615 vs R617 is not a matched-scene performance comparison**.

R617 disabled GPU timestamp profiling and changed subrender workers relative to R615. It still tripped the below-10-FPS watchdog at 5.2 FPS after 32.117 seconds. No inference that GPU timestamp profiling causes or fixes the regression. The per-window numbers above are R615-only measurements, not cross-run causal effects.

## R620 controlled diagnostic

`tools/R620-REFLEX-OFF-NATIVE-575S.ps1` is a source copy of the existing R617 runner, with an isolated output path, corrected run labels and just one runtime setting change: `LARP_REFLEX=off`. It preserves `SUBRENDER_WORKERS=4`, `LARP_CARD_TIMES=0`, 1664×936, preloader threads 12, pipeline wait 8 ms, 30 FPS cap, native TAA2, shader manifest and EXE hashes. The original native runtime and game are not rebuilt.

- Script SHA-256 `f5060e62b9d904e86959c8ee7c2a18b0912693db0858d08d69578722623483f4`.
- Existing verdict selftests **9/9 PASS**, signed receipt `eb3e98cf777fcf086aa1b78c`, signature verified (canonical LF script); earlier mixed-EOL selftest receipt `4f95a92cc577cb495072b1fa` also passed.
- Native R620 run **PENDING** while another owner-local `NEPTUNE.exe` is running. Do not kill or duplicate.
- Native runner keeps C/D/E disk guards, RAM/private guards, SHA preconditions, owned-process identity, capture checkpoints, cooperative `SC_CLOSE`, early abort after sustained below-10 FPS for >=30 sec after 180-sec grace.
- An exit code of 0 after FPS abort is **not** 575-second soak PASS. A-B scene mismatch blocks FPS improvement claims even if one run's FPS is higher.

## Next decision

If R620 crosses the same world workload, match heavy-draw scene and compare `fps`, `preparing`, `graphics queue`, `unsent`, Reflex mode witness and image hashes. If no comparable workload or no native receipt, status **UNVERIFIED**, not faster.

If Reflex-off resolves the gap under an equivalent scene, investigate the smallest hardware-backed adaptive policy on the existing Reflex settings seam. Otherwise inspect runtime submission call path and synchronization between queue release, game tick and GPU send before mutating it. Avoid speculative shader/preloader rewrites.

Release gates: `STABLE_30_FPS=FAIL`; `PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED`; `575_SECOND_SOAK=NOT_PASSED`; `PRODUCTION_RELEASE=BLOCKED`. UI text stays `NEPTUNE STATUS` (no `NEPTUNE / MONITOR`) and no UI redesign is claimed in this patch.
