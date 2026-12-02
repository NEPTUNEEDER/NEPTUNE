# R296 — Win64 GetProcessId(HANDLE) import prototype

Date: 2026-12-03
Phase: Integration / original synthetic contract only
Repository: NEPTUNEEDER/NEPTUNE
Source: src/import_contract.rs, src/main.rs
Tests: tests/import_contracts.rs
Reference: https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-getprocessid

## Observed mismatch

The already integrated R290 implementation pins kernel32.dll and executes
an original, byte-verified synthetic Win64 PE32+ IAT caller:
GetCurrentProcess(void) -> HANDLE, then GetProcessId(HANDLE) -> DWORD.
The host-export side checks the real process ID and its lifetime.

The independent R253/R289 metadata audit only recognizes
GetCurrentProcess as HANDLE(void). It still classifies the exact public
GetProcessId symbol as an unresolved name. No title ABI, IAT map,
service dispatch or host-forwarding permission follows from recognition.

## Smallest change

Recognize ONLY the case-sensitive named symbol GetProcessId from a
case-insensitive exact kernel32.dll source module. Classify it as the
distinct DWORD WINAPI(HANDLE) public Win64 prototype, not DWORD(void).
Do not generalize to arbitrary API-set versions, kernelbase, ordinal
numbers, similarly spelled exports or Xbox services.

A new recognized_win32_u32_handle counter is added to ImportContractAudit.
Count it in module reviewed sums and total accounting. The existing
redacted CLI contracts, coverage and first-uncovered totals include it;
the first-hop legacy DWORD(void) classifier remains intentionally narrow.
The audit still scans and validates every descriptor and both lookup/IAT
thunks before publishing a result. No DLL is loaded by the classifier.

## Test-first raw evidence

- Commit 0965acd9: added original PE32+ positive, four negatives,
  and a corrupt late-IAT negative before production implementation.
- First hosted workflow 46973706502 FAILED in Rustfmt (formatting only).
- Commit 43cb0ca8: exact-format cleanup from the hosted diff.
- Hosted workflow 46973960066 then observed the expected Rust E0609
  missing-field RED in three independent test accesses. This is a
  compiler-level missing-contract witness; it is NOT a runtime crash.
- Implementation commits d03e23ff and 2931133a classify the public
  prototype and update the redacted native CLI.
- Final exact-head Windows CI success must be observed before merge.
  Do not infer GREEN merely from an accepted GitHub commit.

## Regression contract

The positive fixture requires 1 named recognized HANDLE->DWORD contract,
0 other recognized prototype classes, 1 unsupported USER32 ordinal,
first gap module=1/thunk=0, unchanged input, and:
  contract_boot_gate BLOCKED
  contract_title_executed 0

Negative controls:
1. wrong-case GetProcessId spelling -> unsupported-name
2. wrong import module -> unsupported-module
3. unsupported API-set mapping -> unsupported-name
4. same export encoded as ordinal -> unsupported-ordinal
5. corrupt second descriptor after valid first -> error, zero partial receipts

All tests use synthetic source bytes only. No private GAME path,
import name, XDK bytes, machine-code patches or shader caches are published.

## Reproduce

    cargo fmt --all -- --check
    cargo clippy --workspace --all-targets --locked -- -D warnings
    cargo test --workspace --locked --test import_contracts -- --test-threads=1
    cargo test --workspace --locked -- --test-threads=1
    cargo build --workspace --locked
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

## Limits and rollback

Recognition is NOT guest import resolution. Every guest IAT binding remains
zero. Native code execution is limited to original pre-registered synthetic
fixtures. Actual title entry is BLOCKED; gameplay FPS, real Present,
shader translation and title long-session soak remain NOT TESTED.
A real GAME re-triage has not been performed during R296 because remote
machine authority/usage was unavailable. Do not claim an updated GAME
unresolved-import count or performance.

Revert only this R296 squash commit on an isolated branch and rerun
exact-source Windows CI; preserve main history, R50, GAME, ref, dev and
all protected worktrees. Title boot date: UNKNOWN.
