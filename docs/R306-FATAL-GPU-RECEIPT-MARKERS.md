# R306 - Fail closed on fatal native GPU markers

Date: 2026-12-04 (Asia/Bangkok)
Phase: INTEGRATION, original code and synthetic regression
Repository: NEPTUNEEDER/NEPTUNE
Base main: 42dca5a97be177968db1a1b57f93d954a6e7f1e10d3e9a71982ca0b614cfada6
Latest main included by ordinary two-parent merge: 1f3c5f35d1b573aa5d8b342add52680a458c5d96654e56df39af765805fc33ff

## First difference

The original src/gpu_trace.rs verified the synthetic R240/R254 copy/fence/readback
success transcript but missed three native R240 C++ failure-exit markers:

- R240_ADAPTER_10DE_2882_NOT_FOUND (return 34)
- R240_D3D12_DEVICE_LUID_MISMATCH (return 37)
- R240_UNSUPPORTED_MODE (return 2)

A success transcript plus a marker returned GpuReceipt rather than an error.
Six injections cover prefix and suffix; one benign selftest marker stays allowed.
This is log consistency verification, not hardware attestation.

## Exact changes

tests/r256_gpu_fence_trace.rs: new negative and positive synthetic oracle.
src/gpu_trace.rs: three tokens added to existing fail-closed match.
No new dependency, heap allocation, runtime dispatch, or title data.

Test-first RED commit 5ef50eab206b3c6313d2d26f775f94422ff3809c84e2c772e082ccb0b8f8577d
Owner Windows RED command:
cargo test --locked --test r256_gpu_fence_trace r306_fatal_device_events_cannot_hide_behind_complete_success -- --exact --nocapture
Exit 101: falsely accepted GpuReceipt jobs=4 gpu_copy_bytes=16384.

Fix commit 205dddab1969a0abd145fd17762bcd68ddbc1f9fe96175352def3d90e299f63d
Formatting commit 6145f546797e1072a436a317322212a2c50c2287a2a60687ae29975f40fc132c

## Owner-local Windows verification

Rust 1.100.0. Focused 1 PASS. GPU suite 14 PASS, 1 ignored.
Full workspace 263 PASS, 0 FAIL, 5 ignored (32 suite result lines).
cargo fmt --all -- --check : exit 0
cargo clippy --workspace --all-targets --locked -- -D warnings : exit 0
cargo test --workspace --locked -- --test-threads=1 : exit 0
cargo build --workspace --locked : exit 0
source-policy.ps1 -SelfTest and -RepoRoot . : exit 0

Raw files stay owner-private under
D:\Projects\NEPTUNE\investigation\R306-VERIFICATION-GREEN-20261204
Full Rust workspace stdout SHA-256
95D893DFD6C8505EDB7679A49269D36AAC6AD4E3D7149CB7210448D771F2E680
GPU trace stdout SHA-256
B079F902B407FADD298BCCAA66A69CC7ECDFEA305F39F974AE111EA980289B58

Historical owner R297 stderr SHA-256 was read-only verified:
6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D
24,888 bytes, 52 lines. No literal Present, ExecuteCommandLists,
queue or fence event token; absence of a logged event is NOT evidence
that native GPU work did not happen.

## Limits and rollback

No new guest launch, physical GPU test, DXGI Present, gameplay or FPS.
The title launcher is still BLOCKED by process argument profile bounds.
Do not use a different executor to evade that boundary.
R50, GAME and the legacy Victory runtime are unchanged.
Exact-head hosted Windows CI must PASS before main integration.
Rollback: revert only the R306 squash commit, never reset or force-push main.
Playable ETA UNKNOWN pending source-bound title queue and Present receipts.
