# R263 — First unsupported import: host export name presence

Date: 2026-12-02
Target: Windows x86-64 / Rust 1.100.0 MSVC
Repository: NEPTUNEEDER/NEPTUNE
Class: INVESTIGATION -> INTEGRATION
Original base: main d00af6b4edc6cf7c9f1721153270e740cecc2cfad6a569da9ae7c00a57958967
Reconciled parent: main de4d6b72313a81b19c101e1d1e2115bb8cd4e51d7a80fccebb678266cd860922
Worktree: integration/NEPTUNE-R263-HOST-EXPORT-PREFLIGHT-20261202
Actual Xbox title boot and release: BLOCKED
Gameplay, real-game frame/FPS and game long soak: NOT TESTED
Completion ETA: UNKNOWN

## First difference: imported name and host availability

R263 uses the existing bounded PE32+ descriptor/thunk parser and R253/R257
contract classifier to find the first noncandidate import, not a guessed
guest entry point. The private GAME is read from its owner-local path
without loading its code, changing its bytes or printing its symbol name.

Owner GAME preflight:
  120181760 bytes / 68 import modules / 563 names / 24 ordinals
  reviewed Win32 prototypes: 2 DWORD WINAPI(void), 1 BOOL WINAPI(HANDLE, BOOL)
  unresolved: 560 names plus 24 ordinals = 584
  first noncandidate: module 1 / thunk 0 / unsupported-name
  first module family: exact public process/threads API-set namespace

The R263 CLI examines ONLY the first noncandidate name. If and only if
the source descriptor names kernel32.dll or one of the two exact
public processthreads API-set versions already admitted by the project,
it probes the matching ASCII name against the already loaded kernel32
export table. It pins the provider with GetModuleHandleExW(flags=0),
calls GetProcAddress, checks the return pointer only for nullness, then
releases the pin with FreeLibrary. It never invokes the pointer,
guesses a calling convention, rewrites a guest IAT, loads arbitrary
guest DLLs or executes the guest image.

Observed owner read-only output:
  R263_FIRST_MODULE_INDEX=1
  R263_FIRST_THUNK_INDEX=0
  R263_REVIEWED_SOURCE_MODULE=1
  R263_KERNEL32_NAME_PRESENT=1
  R263_GUEST_BOUND=0
  R263_GUEST_EXECUTED=0
  R263_BOOT_GATE=BLOCKED
  GAME and neptune-pe.exe SHA-256 matched their own pre/post readback.
  run-win32-apiset-two-verified rejected the private GAME, exit 2.

This is evidence that an ALREADY LOADED Windows kernel32 module exports
the exact same ASCII name as the first unreviewed guest import. It is
NOT evidence that the Xbox API-set maps to kernel32 on the host OS,
that the export signature, return value or side effects match, or that
the symbol is usable by a title. A Win32 export address is not a
verified Xbox service. Direct game boot remains blocked.

Official API semantics:
  https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getprocaddress
  https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getmodulehandleexw
  https://learn.microsoft.com/en-us/windows/win32/apiindex/windows-apisets
  https://learn.microsoft.com/en-us/windows/win32/apiindex/api-set-loader-operation

## Test-first proof

BASELINE: import_contracts 15/15 passed on original main.
RED: target test r263_public_kernel32_export_name_exists_but_guest_entry_is_blocked
  cargo test --locked --offline --test import_contracts r263_public_kernel32_export_name_exists_but_guest_entry_is_blocked -- --exact --nocapture --test-threads=1
  exit 101; requested CLI did not exist, actual exit 2.
  Test commit: e0c80fd

GREEN: use original synthetic 1536-byte PE32+ fixture modified to import
the published GetCurrentProcess export under kernel32.dll. The original
R253 parser/metadata reader and R249 provider pin are reused.
  cargo test --locked --offline --test import_contracts r263_ -- --nocapture --test-threads=1
  3/3 passed. Witnesses:
    R263_PUBLIC_HOST_NAME_ONLY_PASS
    R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3
    R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS
  Entire import_contracts suite: 18/18 PASS.
  Rustfmt / strict Clippy / offline native build: PASS.
  Implementation commit after R260 reconciliation: d7ede64

Positive synthetic test proves public export-name presence and immutable
source. Negative tests prove that changing a public export's case, its
module scope, switching to a noncandidate ordinal, or corrupting a later
IAT thunk does not manufacture a positive report. No partially valid
success evidence escapes a failed full table scan.

The R263 CLI uses a second pass over the SAME bounded shared parser to
read one already-admitted first-gap coordinate. It verifies identical
counts across passes. This does not protect against an adversary mutating
a file with the same length and counts during both scans; treat all
observations as advisory until there is an immutable snapshot/hash
binding. The owner GAME file was separately hashed before/after.

## Windows CI

Native Windows job uses an exact direct cargo test --test import_contracts
r263_ command, checks the child exit and all three exact witnesses,
and throws on absent/failing evidence. Publication policy checks the
top-level PowerShell AST, step enabled state and direct assignment.

Policy RED: source-policy.ps1 -SelfTest exit0 with
R263_NATIVE_CI_NEGATIVES_PASS cases=8; before adding the workflow,
-RepoRoot . exited1 due R211_NATIVE_CI_INCOMPLETE on the absent R263 step.
Policy commit: 9b8f614
Workflow GREEN: -SelfTest and -RepoRoot . both exited0;
existing R260 seven and R261 six negative controls also stayed GREEN.
Workflow commit: 0a16a87

GitHub PR exact-source CI and post-main CI: NOT TESTED at this
documentation creation snapshot. They are separate from owner Windows
build/hardware evidence and must be inspected after publication.

## Source and ownership boundary

No third-party GPU backend, VIctory source, restricted BCPack tables,
private GAME bytes, raw import strings, shader cache or crash payloads
are committed. Reference work remains read-only per
docs/R257-VICTORY-BACKEND-SOURCE-INVENTORY.md and
docs/SOURCE-PROVENANCE-GATE.md. No new dependencies.

R260 native x64 minidump support, R259 DXIL compute work, R261 GPU
budget/fence checks and the protected R50 checkpoint are preserved.
This milestone adds no performance optimization or FPS result.
No independent reviewer approval gate is introduced.

Rollback: revert only the R263 successor integration commit on a
new clean branch from current main and run full Windows CI again.
Never force-push main or modify owner GAME/R50/ref.

Next safe action: identify and verify the exact documented ABI and
host-provider mapping for the first gap before introducing an original
synthetic call adapter. An address-presence hit is never executable
authorization.
