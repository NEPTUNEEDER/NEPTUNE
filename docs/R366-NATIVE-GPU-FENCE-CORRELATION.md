# R366 — Opt-in native GPU memory and fence correlation

Snapshot: 2026-12-06 Asia/Bangkok. Stage: INVESTIGATION. Owner-authorized native Windows x86-64 on RTX 4060 / D3D12. Evidence-only document; no proprietary title data, screenshots, caches, keys, or inherited GPL implementation published.

## Question and change boundary

Earlier R363-R365 samples found 575-590 jointly retained shadow windows near the 12 GiB process-private memory guard. Those samples contained no completed-fence records, so treating all holders as leaks or safe-to-free resources would be invalid.

R365 source contains an opt-in `memtrace::emit()` call in `crates/victory-gpu/src/host.rs` `second_look()`, gated by `VICTORY_MEMORY_CORRELATION=1`. Without that flag **and** `victory_gpu::memtrace=info` logging, R365 emitted no memory correlation records.

The isolated R366 wrapper changed only its private output directory and those two observability settings. It reused the same clean GPL-derived R365 source commit, original diagnostic EXE, authorized title, Series S rendering configuration, cached pipeline seed, 12 GiB guard, owner checks and cooperative WM_CLOSE. There was no Rust edit or new EXE build.

- Source commit: `adfd81bd08d4cec2fa65496aa53016a83b2ab96e`.
- Native EXE SHA-256: `DFC80370060772A8AFA39A5F92925D86006A36F06D9A141F9BFD82B9BDEE283F`.
- Owner-private title input SHA-256: `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993` (no title content included).
- Local exact runner: `D:\Projects\NEPTUNE\tools\R366-OWNER-FENCE-CORRELATION-120S.ps1` SHA-256 `583d5da3df9c2accefc318e0d40a69ae027ab1ef31f5fe85adac304bfaebd086`. Signed coding file-write receipt `9b44c3337aa72313294c0959` independently verified `signature_valid=true`.

## Native execution and terminal outcome

Hash-pinned `powershell_script` coding command ran once, with fresh execution nonce, ending `exit_code=0`, `timed_out=false`, `elapsed_ms=107191.332`. Signed command receipt `4e351d39289e336bf0c2e339`, SHA-256 `f5f78a09576d68474d321c9a0c4bc139c11a69238419863e66032c2fff0045af` independently verified `signature_valid=true`.

Native title PID1704 started UTC `10:30:47.6034033`, closed UTC `10:32:32.7563556`. No scripted keys. Game-owned native window captured at 1834x1032 with `FOREGROUND_VERIFIED=1 PRINT_WINDOW=1`. Game input hashes were checked unchanged by the owner script.

At nominal sample 85.125 process-private bytes reached `15,400,824,832`, breaching the unchanged 12 GiB guard. The guard sent cooperative `WM_CLOSE_ACCEPTED=1`; native `EXIT_CODE=0`. **The requested 120-second soak FAILED.** Nominal sample labels are not elapsed wall-clock timestamps.

## Newly observed correlation

Raw stderr produced **100** `NEPTUNE_MEMORY_CORRELATION_V1` records and **18** shadow-window retention census records (one positive after ANSI stripping). This is real native GPU telemetry, not a synthetic pass.

At UTC `10:32:25.103777Z`, frame2369, the positive census recorded `slot_and_list_count=579` and `slot_and_list_bytes=2,629,828,608`. At UTC `10:32:28.507064Z`, frame2375, the correlation recorded:

```text
elapsed_ms=100002
local_budget_bytes=7537164288
local_used_bytes=4421804032
shared_used_bytes=4329279488
private_commit_bytes=15125114880
texture_count=5418
texture_live_bytes=3312779264
filled_texture_live_bytes=2177040384
upload_created_bytes=683824892
shared_created_bytes=3684432896
card_created_bytes=795903296
submissions_started=9830
submissions_finished=9829
completed_fence=9829
```

At the earlier frame1428 / elapsed50027ms, `submissions_started=5711`, `submissions_finished=5711` and `completed_fence=5711`; private committed bytes were 7,511,425,024.

**Interpretation boundary:** The window census and memory correlation are sequentially sampled, not an atomic per-resource snapshot. The final sample had one outstanding submission, but it does not establish whether any individual shadow's last reader was on that submission or an earlier one. The 579 retained windows must not be force-released solely because a global completed fence is near the latest submitted value. GPU memory lifetime root cause remains **UNKNOWN**. No performance comparison or gameplay proof is inferred.

## Raw evidence, verdict and rollback

Owner-private artifacts: `D:\Projects\NEPTUNE\private-evidence\R366-OWNER-FENCE-CORRELATION-120S-20261206`. State SHA-256 `dbdcaf996d9e48de5974a0a40ffc79dc283a1cafb37d7411d60d2e0d47386080`. Raw stderr SHA-256 `5599A1ABADE707121B59DA8A89E5E2EE545CFD155FE7C8BB03C369570B3A261A`.

```text
OBSERVABILITY: PASS — 100 correlated native records
120-SECOND LONG SOAK: FAIL — resource guard exceeded
WORLD GAMEPLAY: UNKNOWN
SUSTAINED FPS: NOT TESTED
GPU FENCE/SHADOW RELEASE ROOT CAUSE: UNKNOWN
PRODUCTION: BLOCKED
```

Existing R365 isolated HLE diagnostics test: 115 passed / 1 ignored, **not rerun in R366** because the executable and source were unchanged. No new GPU-lifetime regression was added.

Rollback: R366 only creates a new owner-private wrapper and output folder; protected R50/R356C/R362/R365 and game inputs are preserved. Public documentation is reversible with normal Git revert. Keep R366 raw evidence private.

Next safe action: capture resource-identity-scoped descriptor/list references, the submission that last used each shadow, and *that submission's* completed fence in one bounded diagnostic record. Add a synthetic negative test that catches premature GPU release before any resource recycling change.
