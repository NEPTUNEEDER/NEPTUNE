# R222 — Reject partially overlapping DIR64 relocations

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Base: main at 2734e593f6992bb61ba10d4684b7681e9fd1c2eb35a14e5320cc3010cb4527d8
Branch: investigation/r222-dir64-overlap-20261202
Host: owner Windows x86-64, Rust 1.100.0, Git SHA-256 object format
Release: BLOCKED
Completion date: UNKNOWN

## Defect and scope

The R220 data-only PE32+ image mapper processed IMAGE_REL_BASED_DIR64
relocation entries and guarded only identical starting RVAs with a BTreeSet.
A DIR64 write occupies an eight-byte range. Two distinct start addresses,
such as RVA 0x1040 and 0x1044, therefore alias bytes [0x1044, 0x1048).
Before the fix, the second entry was accepted and updated bytes belonging
to the preceding relocated pointer. The first incorrectly accepted location
was the second BTreeSet insert in src/image_map.rs, not a D3D12 or Xbox ABI call.

The implementation now checks the immediately preceding and following
BTreeSet start addresses before modifying image bytes. If their distance
from the proposed start is less than 8 bytes, it fails closed with
"overlapping DIR64 relocation". Exact duplicate starts continue to fail
with the original "duplicate DIR64 relocation" error.

The change does not introduce an allocation, additional dependency, executable
memory mapping, import resolution, TLS, EH, OS execution or GPU operation.
This is still a bounded 16 MiB data-only synthetic mapper.

## Test-first proof

PRE-FIX:
cargo test --locked --offline --test image_map rejects_partially_overlapping_dir64_targets_in_both_orders -- --test-threads=1

RED Windows exit: 101 (expected test failure)
First counterexample: entries 0x1040 and 0x1044, partial 8-byte overlap
Evidence: C:\Users\DEADBYTE\AppData\Local\NEPTUNE\r222-dir64-evidence-20261202\pre-fix-overlap-negative.log
SHA-256: CABE265D037F7D601AF2AF1DD7AF862F2539B08FD2900BE8550DFE6155C4840D

A separate adjacent nonoverlap control at 0x1040/0x1048 PASS on pre-fix
source, demonstrating the expected valid boundary.

POST-FIX:
cargo test --locked --offline --test image_map rejects_partially_overlapping_dir64_targets_in_both_orders -- --test-threads=1
cargo test --locked --offline --test image_map accepts_adjacent_nonoverlapping_dir64_targets -- --test-threads=1
cargo test --locked --offline --test image_map rejects_duplicate_dir64_entries -- --test-threads=1
cargo fmt --all -- --check
cargo test --locked --offline -- --test-threads=1
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

All commands above PASS on owner Windows after the source change.
Focused overlap cases: offsets (0x40,0x44), (0x44,0x40),
(0x40,0x47), (0x47,0x40). Adjacent 0x40/0x48 PASS.
Full image_map integration: 23 tests PASS; complete Rust suite:
44 tests PASS (6 CLI, 23 image map, 6 PE, 9 reader).
Full regression log:
C:\Users\DEADBYTE\AppData\Local\NEPTUNE\r222-dir64-evidence-20261202\post-fix-full-regression.log
SHA-256: D7A1620A175F061CFE22D49B9A340901FB30EB263DE58664FC6AFB7C0470C953
Post-fix src/image_map.rs SHA-256:
A3EEE258BEB8C8483A0F995CEFBBB8546CD632BA30C23C305E0111751E27E85D

## First difference

DIVERGENCE STATUS: FAIL (pre-fix synthetic mapping)
EVENT: 2
SUBSYSTEM: PE32+ IMAGE_REL_BASED_DIR64
EXPECTED: reject second 8-byte fixup beginning at RVA 0x1044
ACTUAL: accepted 0x1044 after processing a fixup at 0x1040
FIRST DIFFERENCE: BTreeSet checked equality of start addresses only
REPRO COMMAND: cargo test --locked --offline --test image_map rejects_partially_overlapping_dir64_targets_in_both_orders -- --test-threads=1
ARTIFACT: owner-local red log above, no title-derived data
REGRESSION TEST: rejects_partially_overlapping_dir64_targets_in_both_orders

POST-FIX: PASS for the four overlapping cases, legal adjacency and
existing duplicate-start rejection.

## Limits, provenance, rollback

The PE relocation format defines DIR64 as a 64-bit fixup and provides a
12-bit offset within a 4 KiB block. The fail-closed overlap check is a
NEPTUNE synthetic-mapper invariant, NOT evidence that every Windows
loader rejects a malformed overlapping relocation directory. Reference:
https://learn.microsoft.com/en-us/windows/win32/debug/pe-format

Physical native title execution, import binding, TLS, exception dispatch,
D3D12 execution, shader parity, GPU VRAM residency, frames, FPS and long soak
are NOT TESTED on this new source. Former source/history redistribution and
production release remain BLOCKED by provenance and independent-review gates.
No proprietary game input, shader cache, old history, or protected binary was
committed. R50 protected executable stays outside this worktree.

Rollback: revert the scoped R222 fix and tests on the review branch.
A rollback restores the previous vulnerable synthetic mapping behavior;
use it only to diagnose divergence, not to claim security.
Main remains untouched by this investigation until reviewed and integrated.
