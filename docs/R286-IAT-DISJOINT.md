# R286 — Disjoint PE32+ import address tables

Date: 2026-12-03
Base: ff926961d52491fbef302b95852de64a533ace0b858e262ba7a22c92edcff7be
Scope: owner-authored synthetic PE32+ import scanner; no game execution

## Defect

Two DLL import descriptors may claim the same FirstThunk IAT range.
R246 validated each descriptor's OriginalFirstThunk against its own IAT
but never compared writable IAT ranges across descriptors.
One crafted file returned modules=2, named=2, ordinal=0 although both
descriptors referred to the same IAT cells. Such claims are ambiguous
for eventual loader patching and must not be accepted as valid contracts.

## Fix

Remember each completed IAT half-open RVA range [start,end), including
the eight-byte zero terminator. Reject every intersecting pair before
publishing the aggregate. The number of descriptors is already capped
at 256. Adjacent non-overlapping tables remain accepted.
No import is resolved, executed, or bound by this change.

## Fresh evidence

RED: cargo test --locked --offline --test import_symbols
rejects_aliased_iat_ranges_between_import_descriptors
observed failure with Ok(ImportSymbolCounts { modules: 2, named: 2, ordinal: 0 })
exit 101, before implementation.

GREEN after implementation: same focused test passed, exit 0.
Native CLI test also checks exit 2, no symbols_total, no input mutation.
Full import_symbols test suite 12/12 passed after test amendment.
Full repository run before commit failed in r273_dispatch_identity:
4 tests require a clean tracked-source checkout (R214_TRACKED_SOURCE_MODIFIED).
Do not treat that pre-commit run as a functional regression.
Full post-commit validation and hosted CI must be recorded separately.

Reference: https://learn.microsoft.com/en-us/windows/win32/debug/pe-format

## R285 source reconciliation and owner-native replay

2026-12-03. Initial PR #143 head 9d043bc passed hosted PR
publication-policy and windows-native on Actions runs 46950221467
and 46950347024. First squash merge failed with GitHub
`Base branch was modified` because main moved to R285 ff950914.
Isolated merge 66989aaf8c3f311edb744f094074cf297414831f636853cf47a26eacb712b18e
reconciled that main without conflicts. This is not a gameplay build.

Owner Windows exact merged-source evidence:
- `cargo test --locked --offline -- --test-threads=1`: 231 passed, 0 failed, 5 ignored
- `cargo fmt --all -- --check`: exit 0
- `cargo clippy --all-targets --locked --offline -- -D warnings`: exit 0
- `cargo build --locked --offline`: exit 0
- `tests/source-policy.ps1` SelfTest and RepoRoot: both exit 0
- `tests/r271-precompile-cache.ps1`: exit 0 with corrupt cache negatives
- `tests/r240-d3d12-lifetime.ps1 -ProbeHardware`: 4 x 4096B GPU copies, fence/readback PASS
- `tests/r259-dxil-compute.ps1 -ProbeHardware`: twice 256-word scalar/GPU parity, DXIL precompile HIT
- `cargo run --locked --offline -- run-verified <owner-local-game>`: exit 2
  `R247_UNSUPPORTED_TITLE_NO_EXECUTION`; SHA-256 unchanged
- Full Rust test log SHA-256 `AD671D5E3A49217608D1B1510BD04BD4A5A3CCC6D5DE868ED91355646578F7E2`
- Native R240 physical log SHA-256 `3B71946926F1001D595E817B1E7BB5FEC2ED30E6263F9457EEAD767D9EBCB4F5`

GAME execution, native title FPS and title soak remain BLOCKED or NOT TESTED.
No external Victory code or proprietary game data added to this commit.
Hosted exact final HEAD CI is a separate integration gate.
Rollback: revert the R286 squash commit, not R285 or protected R50.
