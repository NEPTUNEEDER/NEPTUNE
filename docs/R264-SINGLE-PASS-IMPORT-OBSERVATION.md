# R264 — Single validated first-gap import observation

Date 2026-12-02 Asia/Bangkok
Repository NEPTUNEEDER/NEPTUNE
Base main 7023d2f6eea61e5be0621daffef03436809a7e66eb53b7d3e392eb1e77ae2e2e
Target Windows x86-64 / Rust 1.100.0 MSVC
Phase INVESTIGATION to INTEGRATION
Title entry BLOCKED, gameplay/FPS/title long soak NOT TESTED, production BLOCKED
Calendar ETA UNKNOWN

## Exact observed defect

R263 probe_first_gap_host_presence called the validated
audit_import_contracts then invoked the full validated import
scanner again to recover the first unrecognized name. It compared
module/name/ordinal COUNTS only, not bytes. Same-size edits of an
import name between passes could produce a misleading advisory
without changing counts. This was a read consistency limitation,
not evidence of arbitrary code execution or an actual attack.

Original R264 synthetic PE32+ test instruments the Read+Seek
interface. It counts reads performed while the cursor is at
offset zero. Same bytes, same Rust parser, same host. With source
R263 the complete contract audit used 6 first-header reads, but
host presence probe used 12. Test-first failure was exact:
  R264_DOUBLE_IMPORT_SCAN_DETECTED
  left 12 / right 6
  cargo test exit 101

## Surgical fix

src/import_contract.rs now contains one private
audit_import_contracts_with callback seam. The original
audit_import_contracts public interface wraps the same scanner
with an empty callback. Only the FIRST unreviewed symbol is
borrowed and captured in the same scanner run for the host-name
presence advisory, stored in the existing 256-byte fixed stack
array. It is not printed or retained in repository artifacts.

All module and ordinal counts, source module gating, late invalid
thunk rejection, host export presence lookup, zero title execution
and fail-closed advisory behavior remain unchanged. No second
scan occurs. This avoids a cross-pass name/count mismatch and
removes duplicate metadata traversal. Does not establish a
cryptographically immutable snapshot of a concurrently modified
file, PDB correctness, Xbox API-set semantics, guest ABI, or
game launch authorization.

Original R264 synthetic test after fix:
  R264_SINGLE_VALIDATED_IMPORT_PASS reads_at_zero=6
  R264_LATE_INVALID_IAT_NO_ADVISORY_PASS
  focused test 2/2 PASS
  original R263 3/3 tests preserved

No GPU optimization or FPS improvement is claimed; the lower
read count is a deterministic synthetic structural observation,
not an owner file I/O throughput or RAM benchmark.

## Native GitHub CI

Existing mandatory R263 first-gap Windows CI step now executes
cargo test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1
to run R263 and R264 tests together. The source policy checks
exact top-level command, child exit and all five exact markers,
plus a mandatory throw. Negative mutations remove each R264
witness:
  R264_NATIVE_CI_NEGATIVES_PASS cases=2

Test-first source policy before changing CI:
  source-policy.ps1 -SelfTest: PASS
  source-policy.ps1 -RepoRoot .: exit 1
  R211_NATIVE_CI_INCOMPLETE: missing command r26
After workflow correction:
  source-policy.ps1 -SelfTest: PASS
  source-policy.ps1 -RepoRoot .: PASS
Existing R263 8 negative mutants and R262 9, R261 6,
R260 7 remain mandatory.

Full owner Rust suite, fresh game admission rejection, native
hardware fixtures, and exact-source GitHub CI are recorded
separately. No private GAME file or third-party backend is in
hosted CI.

## Boundary, provenance, and rollback

DIVERGENCE STATUS: PASS (synthetic original differential only)
EVENT: R263 first-gap import metadata replay
SUBSYSTEM: bounded PE32+ import name observation
EXPECTED: first gap captured during one fully validated scan
ACTUAL BEFORE: 6 header reads for audit, 12 for host presence
FIRST DIFFERENCE: second full import-table traversal
REPRO COMMAND: cargo test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1
ARTIFACT: synthetic Rust fixture only, no game bytes
REGRESSION TEST: r264_one_complete_import_scan_for_first_gap_export_advisory
  r264_late_invalid_thunk_still_rejects_before_host_advisory

No external VIctory/foxhound/Darner source, BCPack tables,
proprietary shader, cache, game binary or derived content copied.
Public reference analysis and source provenance gates remain.
Protect owner GAME, R50, ref, and teammate worktrees.

Rollback after merge: reviewed revert of exact R264 squash
commit on a separate branch followed by fresh source-bound
GitHub Windows CI, no force push.

NEXT SAFE ACTION: identify the documented first-gap provider
and ABI signature using public Win32/API-set documentation,
then implement one authorized original synthetic typed adapter.
Do not execute proprietary title code on host-name presence.
