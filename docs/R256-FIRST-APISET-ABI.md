# R256 — First public Win64 API-set import prototype

Snapshot: 2026-12-02
Project: NEPTUNEEDER/NEPTUNE
Initial main: d229f8c62a7c8f27370b3cf27eb9138a4e3c0b03ff1f2363f6dff7820bccb868
Owner system: Windows x86-64 / Rust 1.100.0 / MSVC / RTX 4060
Classification: INVESTIGATION — bounded native metadata; not host binding
Title boot: BLOCKED
Gameplay / FPS / title soak: NOT TESTED
Production release: BLOCKED
Calendar completion: UNKNOWN

## First imported module and symbol

Owner-authorized private GAME input:
  Length: 120181760 bytes
  SHA-256: E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993

Original NEPTUNE read-only imports CLI and Windows MSVC dumpbin /imports
observed the first imported module and named function:
  api-ms-win-core-processthreads-l1-1-2.dll
  SetProcessPriorityBoost

This API-set name is a contract identity, NOT a promise that a physical DLL
of that filename exists. Microsoft's public Win32 prototype is:
  BOOL WINAPI SetProcessPriorityBoost(HANDLE hProcess, BOOL bDisablePriorityBoost)
HANDLE is pointer-sized, BOOL is 32-bit on Windows x64. SetProcessPriorityBoost
modifies process priority-boost behavior. R256 only classifies that ABI:
it NEVER invokes SetProcessPriorityBoost, alters a process or enters GAME.

Primary public Windows references:
https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-setprocesspriorityboost
https://learn.microsoft.com/en-us/uwp/win32-and-com/win32-apis
https://learn.microsoft.com/en-us/windows/desktop/apiindex/windows-apisets

## Boundaries and original source change

R256 adds one exact name under one exact-version public API-set contract to
existing src/import_contract.rs. The import parser, lifetime, IAT parity,
malformed-input checks and fixed 256-byte transient symbol buffer are unchanged.
The added field recognized_win32_bool_handle_bool counts metadata prototypes,
separately from the two previously reviewed DWORD WINAPI(void) KERNEL32 names.
The two original first-hop host candidates remain unchanged: this contract
does NOT become a guest service binding or a permitted native call.

Previous incorrect first failure classification when a module was recognized
but the export name differed:
  ACTUAL before fix: UnsupportedModule
  EXPECTED:          UnsupportedName
Fixed by separating exact module recognition from export recognition.

Conservative behavior:
  Unknown module or version   -> UnsupportedModule
  Known module, unknown name  -> UnsupportedName
  Any unreviewed ordinal      -> UnsupportedOrdinal
  Invalid later import        -> error, discard all aggregate report
  Known-only import fixture   -> metadata scan success, boot BLOCKED

## Test-first RED and GREEN observations

RED #1: missing reviewed BOOL(HANDLE,BOOL) prototype classification:
  cargo focused test exit=101
  R256_MISSING_contract_recognized_win32_bool_handle_bool 1

RED #2: incorrect fallback for known module with bad symbol casing:
  cargo focused test exit=101
  ACTUAL UnsupportedModule, EXPECTED UnsupportedName

GREEN: five new original synthetic PE32+ tests and 8 existing R253 tests:
  13/13 PASS
  R256_APISET_BOOST_FIRST_IMPORT_PASS
  R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS
  R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS
  R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS
  R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS

Module spelling case is ignored. Export name case and wrong API-set version
are rejected. The known-only synthetic fixture still does not boot.
Corrupt later ordinal metadata causes rejection with no partial success.

CI RED: R256_APISET_CI_FAIL_OPEN reproduced when the native Windows CI gate
was not required to check the new marker. The existing R255 direct native Cargo
contract test step now checks five additional original synthetic witness
markers, with its own success marker. Source-policy checks that top-level AST
assignment, invocation, marker and throw are present and executable:
  R256_APISET_CI_NEGATIVES_PASS cases=6
  R255_CONTRACT_CI_NEGATIVES_PASS cases=5

Owner Windows verification on R256 implementation commit 3d5c87a9:
  cargo fmt --all -- --check                                PASS
  cargo clippy --all-targets --locked --offline -- -D warnings PASS
  cargo test --locked --offline -- --test-threads=1         PASS
  cargo build --locked --offline                            PASS
  pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest PASS
  pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot . PASS

Some hardware-only Rust tests remain ignored and are NOT counted as PASS.

## Owner GAME read-only result — NO TITLE EXECUTION

  contract_modules 68
  contract_named 563
  contract_ordinal 24
  contract_recognized_win32_u32_void 0
  contract_recognized_win32_bool_handle_bool 1
  contract_unresolved_named 562
  contract_unresolved_ordinal 24
  contract_first_gap module=1 thunk=0 reason=unsupported-module
  contract_boot_gate BLOCKED
  contract_title_executed 0

Before R256: first gap module=0, thunk=0; known prototypes=0.
After R256: first gap module=1, thunk=0; known prototypes=1.
This is classification progress, not a single resolved or executed import.
Original GAME and native CLI SHA-256 before/after unchanged.
Owner R256 CLI SHA-256:
05B40F0FE5696A35EEC3F70BBDD06C14D40D2FB8192F85D619A81F012C076919

Run-verified owner title entry: exit=2,
R247_UNSUPPORTED_TITLE_NO_EXECUTION. No title bytes entered.

DIVERGENCE STATUS: BLOCKED
EVENT: 0 — pre-entry
SUBSYSTEM: typed Win64 API-set guest provider
EXPECTED: source-backed typed import plus verified real guest service semantics
ACTUAL: first typed prototype classified; zero new guest bindings
FIRST DIFFERENCE: module 1, thunk 0, unsupported-module
REPRO COMMAND: neptune-pe contracts <authorized-owner-game-input>
ARTIFACT: owner-local redacted aggregate output and SHA-256 checks
REGRESSION TEST: r256_first_apiset_bool_handle_bool_prototype_is_known_but_not_bound

## Provenance, risk, rollback, next action

No executable, asset, shader cache, game byte sequence, leaked GDKX,
inherited disputed source or private export name was committed. Reference
directory inventory was read-only, 32 top-level groups; Microsoft public
API prototypes and original synthetic PE fixtures were the only code inputs.
Historical release source-provenance remains BLOCKED. This does not prove
Xbox Game OS API-set behavior, physical Xbox guest import resolution,
loader initialization, D3D12x, shader translation, memory residency,
title rendering, gameplay FPS, HUD, frame generation or title soak.

Concurrent team main moved to include independent R256 GPU fence ledger;
both source trees require reconciliation and fresh exact-head Windows CI.
Hosted PR/main CI status: NOT TESTED at initial documentation commit.

Rollback: reviewed revert of final R256 integration on a new branch and
fresh exact-source Windows CI. Preserve R50/GAME/ref/dev and team worktrees.

NEXT SAFE ACTION: synthetic typed Win64 HANDLE/BOOL guest-to-host oracle
with no owner process-state mutation. Prove argument/return/stack/lifetime
differential before proposing any real stateful host provider.
