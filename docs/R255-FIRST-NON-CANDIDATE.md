# R255 — First non-candidate import coordinates

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base: cacf000fae943f388d7cd661c7b1a252dd33bb55f54eca9c4781d9b3d48fafb3
Branch: investigation/r255-first-uncovered-20261202
Class: INVESTIGATION
Platform: Windows x86-64, Rust 1.100.0
Boot: BLOCKED
Gameplay, frame presentation, game FPS and title long soak: NOT TESTED
Production/source provenance gate: BLOCKED
Calendar ETA: UNKNOWN

## Objective

Report the zero-based location and kind of the first PE32+ load-time
import which is NOT an exact name+DLL candidate for the two already
demonstrated, original Win32 host fixture exports. This does not resolve
anything; even a candidate is NOT a bound Xbox title service.

The eligible module/name pairs are strictly:
KERNEL32.DLL + GetCurrentProcessId
KERNEL32.DLL + GetCurrentThreadId

Module comparison is ASCII case-insensitive, export comparison is
case-sensitive. The new read-only CLI is
`neptune-pe first-uncovered <authorized-input>`. Results are aggregate
counts and numeric indices only; no owner-specific names, file content,
hashes, import thunk addresses, binary snippets, or title code are emitted.
For zero modules or all-candidate imported symbols the first indices and
kind are NONE, while the boot gate remains BLOCKED.

The final reconciled implementation projects the team's R253
`audit_import_contracts` result from `src/import_contract.rs` into the
R255 CLI witness. That audit already owns the first-gap index, thunk index,
reason and candidate counts. Both R253 and R255 use ONE bounded
`scan_import_symbols_with` traversal in `src/import_scan.rs`, with a
stack-backed per-symbol name buffer. R255 adds no duplicate parser,
first-gap state structure or import iteration. The shared parser still
rejects corrupt IAT comparisons, ambiguous raw RVA overlap, bound import
descriptors, invalid ordinal bits, malformed strings, oversized counts,
missing descriptor termination and other malformed import metadata.
Any failed scan prints no partial R255 success report.

The "first difference" is a candidate-coverage difference ONLY. It is
not the first runtime exception, does not establish a missing Microsoft
API implementation, and does not prove the import is the sole boot blocker.

## Red / green proof

RED:
```powershell
cargo test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1
```

Before the implementation the same native Windows command exited 101:
`R255_CLI_NOT_IMPLEMENTED stderr=` and `left: Some(2), right: Some(0)`.
Test-first commit `7faec48`.

GREEN: exact focused command exited 0 with 1/1 passed:
`R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5`.
Original PE32+ fixture checks:
1. First module exact pinned Win32 name, next module ordinal: first
   non-candidate descriptor 1, thunk 0, ordinal, total 2, candidates 1.
2. No pinned candidate: descriptor 0, thunk 0, named, 2 non-candidates.
3. Exact function name in the wrong DLL: descriptor 0, candidate count 0.
4. No imports: zero total; all three first-position fields NONE.
5. Corrupted lookup/IAT mismatch: exit 2 and ZERO R255 success lines.
Every positive path requires verified_guest_bindings=0,
title_executed=0 and boot_gate=BLOCKED; the input bytes are identical
before and after native CLI execution.

Native CI policy test-first RED: `tests/source-policy.ps1 -RepoRoot .`
exited 1 with `R211_NATIVE_CI_INCOMPLETE R255...` before a step
was added. Selftest GREEN validates five fail-closed mutants: removed
required step, removed exact command, removed throw, disabled step, and
removed success marker. The required Windows CI source step runs the
real test and asserts the exact differential marker and exit code.

## Authorized private GAME read-only probe

The owner explicitly directed a local read-only probe of the original
120181760-byte title file. With no source-specific strings or hashes
sent to GitHub, local SHA-256 before/after comparisons proved the input
and native probe executable were unchanged:

```text
R255_IMPORT_TOTAL=587
R255_HOST_CANDIDATES=0
R255_NON_CANDIDATES=587
R255_FIRST_MODULE_INDEX=0
R255_FIRST_THUNK_INDEX=0
R255_FIRST_KIND=named
R255_VERIFIED_GUEST_BINDINGS=0
R255_TITLE_EXECUTED=0
R255_BOOT_GATE=BLOCKED
```

This only demonstrates that the first import is not one of TWO pinned
Win32 host candidates. The actual title import list contains 563
named and 24 ordinal entries in 68 descriptors (from previous R251/R253
read-only evidence), none of which is a verified Xbox ABI binding.
API-set forwarding, title-specific service contracts, dynamic imports,
Xbox loader and GPU command translation are not implemented by R255.
This does not produce or imply any gameplay/FPS receipt.

## Source, ABI and provenance

The PE32+ lookup table and name/ordinal encoding follow Microsoft's
public PE/COFF specification:
https://learn.microsoft.com/en-us/windows/win32/debug/pe-format

The Microsoft Public GDK differentiates desktop Windows Gaming APIs
from console platform services; sharing AMD64 instruction encoding
does not prove matching service ABI:
https://github.com/microsoft/GDK
https://learn.microsoft.com/en-us/gaming/gdk/_content/gc/intro/overviews/introduction

All changed Rust and PowerShell source is original work in this repo.
Local research references under D:\Projects\NEPTUNE\ref were
inspected only; no inherited code, title derived payloads, NDA-only
GDK metadata, shader caches or private executable bytes were committed.

## Verification and gates

```powershell
cargo test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
```

Observed owner Windows after R255 source changes:
- TDD RED exit101 then GREEN focused 1/1, five synthetic cases.
- Additional independently authored all-candidates boundary case GREEN
  1/1: both synthetic imports are pinned Win32 host *candidates*,
  NON_CANDIDATES=0 and first location NONE, yet
  VERIFIED_GUEST_BINDINGS=0 and BOOT_GATE=BLOCKED. Marker:
  R255_ALL_CANDIDATES_STILL_BLOCKED_PASS candidates=2.
- Full offline Cargo suite exit0; Rustfmt exit0; Clippy -D warnings
  exit0; offline native executable build exit0.
- Source policy -SelfTest and -RepoRoot exit0, including R255
  five native CI fail-closed mutation controls.
- R222 real Windows DLL/TLS loader differential exit0.
- R240/R254 owner physical RTX 4060 D3D12 4x4096-byte exact
  readbacks, fences and preallocation admissions exit0, with
  R254_DXGI_PREALLOCATION_ADMITTED four times.
- Owner private GAME read-only metadata exit0, unchanged file
  and native CLI SHA-256; no title instructions executed.

Exact R255 PR GitHub CI and post-main CI: NOT TESTED until separate
exact-source GitHub readback. No workload boot/FPS/game soak claims.

DIVERGENCE STATUS: BLOCKED
EVENT: 0
SUBSYSTEM: load-time import candidate coverage
EXPECTED: every required title service identified, type-checked and
          bound to an authorized implementation before guest entry
ACTUAL: 587 import records; 0 from the two-function pinned Win32
        candidate allowlist; 0 verified Xbox bindings; zero game execution
FIRST DIFFERENCE: descriptor index 0 / thunk index 0 / named
REPRO COMMAND: neptune-pe first-uncovered <authorized-local-file>
ARTIFACT: owner-local aggregate receipt; filename and hashes withheld
REGRESSION TEST: r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code

## Rollback and next safe action

Known-good combined base: cacf000. Revert only R255 commits on an
isolated branch, rerun tests, then non-force integration. Never
reset protected main or remove R50, R251, R253, R254 or user GAME.

Next safe action: implement a separately documented and independently
authored, typed first title-service contract with exact ABI/ownership
error semantics on an original synthetic fixture. Do not execute
untrusted private GAME bytes until all requested import bindings
and loader/exception prerequisites are proven.
