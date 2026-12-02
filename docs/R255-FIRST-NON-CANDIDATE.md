# R255 — First non-candidate import coordinates

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base: 37c42d7bd64b0dc643d263a0f7873fccf38439e4ce742635a14b99f23d4d124e
Branch: integration/r255-linear-20261202
History: linear commits only; owner GitHub repository rules forbid merge commits
Class: INVESTIGATION
Platform: Windows x86-64, Rust 1.100.0
Boot: BLOCKED
Gameplay, frame presentation, game FPS and title long soak: NOT TESTED
Production/source provenance gate: BLOCKED
Calendar ETA: UNKNOWN

## Objective

Report the zero-based location and kind of the first PE32+ load-time
import which is NOT an exact typed name+DLL candidate in the shared
R253/R256 contract audit. This does not resolve anything; even a candidate
is NOT a bound Xbox title service.

The current metadata-only candidates are strictly:
KERNEL32.DLL + GetCurrentProcessId (DWORD(void))
KERNEL32.DLL + GetCurrentThreadId (DWORD(void))
api-ms-win-core-processthreads-l1-1-2.dll + SetProcessPriorityBoost (BOOL(HANDLE,BOOL))

The third entry is an R256 ABI prototype; R257 additionally recognizes
GetCurrentProcessId and GetCurrentThreadId from the exact Win64 API-set
api-ms-win-core-processthreads-l1-1-0.dll. All are type classification,
not proof of an Xbox service implementation or authorized process mutation.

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
Current linear TDD source commit `16ffe5b`; earlier proof existed in
abandoned non-linear R255 PR #83 and was reproduced on the rebased branch.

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
R255_HOST_CANDIDATES=3
R255_NON_CANDIDATES=584
R255_FIRST_MODULE_INDEX=1
R255_FIRST_THUNK_INDEX=0
R255_FIRST_KIND=named
R255_VERIFIED_GUEST_BINDINGS=0
R255_TITLE_EXECUTED=0
R255_BOOT_GATE=BLOCKED
```

This shows three of 587 imports match narrowly pinned Win32/API-set ABI
prototypes from R256/R257; the first remaining gap is module 1/thunk 0.
The title import list contains 563 named and 24 ordinal entries in 68
descriptors (from R251/R253/R256 read-only evidence). No matched
prototype has been linked to a verified Xbox guest service binding.
API-set *classification* is not API-set forwarding or resolution.
Title-specific services, dynamic imports, Xbox loader, entry admission
and GPU command translation are not implemented by R255.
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
  five coordinate CI fail-closed mutation controls, five contract audit
  controls and six R256 API-set witness mutation controls.
- Owner Windows rebased R255 on R256: import_symbols 11/11 PASS,
  import_contracts 13/13 PASS, full offline Cargo tests exit 0,
  Rustfmt/strict Clippy/native build exit 0.
- R222 real Windows DLL/TLS loader differential exit0.
- R240/R254 owner physical RTX 4060 D3D12 4x4096-byte exact
  readbacks, fences and preallocation admissions exit0, with
  R254_DXGI_PREALLOCATION_ADMITTED four times.
- Owner private GAME metadata exit0, 3 recognized prototypes,
  584 unresolved symbols, first module 1/thunk 0; native run-verified
  returned exit 2 with R247_UNSUPPORTED_TITLE_NO_EXECUTION.
  GAME file SHA-256 and compiled CLI SHA-256 unchanged, without
  printing private hashes or names; zero title instructions executed.

Original two-parent PR #83 source 34916fd had exact GitHub CI SUCCESS
but GitHub ruleset GH013 rejected its merge-commit ancestry on main.
R255 linear source (16ffe5b / e7e04e4 / CI source-policy+workflow)
has a new SHA. Exact linear PR and post-main CI remain NOT TESTED
until separate source-bound GitHub readback. No gameplay/FPS/soak claims.

DIVERGENCE STATUS: BLOCKED
EVENT: 0
SUBSYSTEM: load-time import candidate coverage
EXPECTED: every required title service identified, type-checked and
          bound to an authorized implementation before guest entry
ACTUAL: 587 imports; 3 typed R256/R257 Win32 API-set candidates;
        584 not classified, 0 verified Xbox bindings, 0 title execution
FIRST DIFFERENCE: descriptor index 1 / thunk index 0 / named
FIRST GAP REASON: unsupported-name (owner-local combined R257 contract CLI)
REPRO COMMAND: neptune-pe first-uncovered <authorized-local-file>
ARTIFACT: owner-local aggregate receipt; filename and hashes withheld
REGRESSION TEST: r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code

## Rollback and next safe action

Known-good base: main 37c42d7 plus verified R256 API-set/fence team
history. Revert only R255 linear commits in a new isolated branch,
rerun tests, and integrate through the repository's allowed squash
method. Never force-push, create a merge commit on main, reset the
protected known-good R50, or remove the user GAME / references.

Next safe action: implement a separately documented and independently
authored, typed first title-service contract with exact ABI/ownership
error semantics on an original synthetic fixture. Do not execute
untrusted private GAME bytes until all requested import bindings
and loader/exception prerequisites are proven.
