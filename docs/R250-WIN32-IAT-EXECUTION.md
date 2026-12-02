# R250 — Real Win32 export through a synthetic PE32+ IAT

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base: 22e5f5537bb070216e991633e264880f6ad323df0da0d5ed60b1f8514f543e4c
Classification: INVESTIGATION
Host execution: PASS (one exact synthetic Win64 guest caller)
Xbox game entry / gameplay / FPS / game soak: NOT TESTED
Xbox title boot: BLOCKED
Production release: BLOCKED
Completion date: UNKNOWN

## Execution boundary

R249 separately proved an original synthetic Win64 indirect IAT caller to an in-process Rust service and a fixed, typed kernel32 GetCurrentProcessId export lookup. R250 connects those two paths. Exactly one new original 1536-byte synthetic PE fixture is admitted, with one named import KERNEL32.DLL!GetCurrentProcessId and the prior fixed 21-byte caller. Every input byte is compared against a separately constructed original fixture before the OS export lookup. The bounded import descriptor and symbol scanners independently verify the one imported module, one named symbol and zero ordinal symbols.

GetModuleHandleExW(0) pins the already loaded kernel32 module. GetProcAddress resolves only the literal GetCurrentProcessId. A private RW IAT slot receives its address. The original 21-byte x86-64 caller, with 40-byte stack adjustment and 32-byte Win64 shadow space, executes from a private RX page. The IAT page stays RW. Windows dynamic unwind metadata is registered, observed and removed before pages are freed. The module reference remains owned until the call has returned and its pages have been torn down, then FreeLibrary releases the reference. The returned PID equals the native process PID.

This is not a generic PE loader, Xbox service implementation, arbitrary DLL resolver or title execution. The source PE remains data-only. No game code or asset was copied to source, fixtures or GitHub. No inference about Xbox call signatures or Windows-to-Xbox ABI equivalence is made.

## First-difference test and regression

Test-first RED was reproduced before implementation:
- cargo test --locked --offline --test import_bridge r250_ -- --nocapture --test-threads=1
- exit 101, E0425 missing run_verified_win32_import_pe
- Test-first commit: aa5c7b0df37a907eb86c98c2cbf55c6a7663da0d1ff28ce5264c6c7ce3155a01

GREEN on owner Windows x86-64:
- r250_native_win32_export_through_exact_synthetic_iat: PASS
- r250_unreviewed_module_symbol_thunk_and_code_never_execute: PASS; eight mutants rejected
- r250_cli_calls_known_win32_export_and_rejects_other_binaries: PASS; exact child PID and two CLI negatives
- R249 original host-export CLI: PASS
- cargo fmt, strict cargo clippy, full cargo test, offline cargo build: PASS
- source-policy selftest and repository checks: PASS
- R222 Windows MSVC DLL/TLS/ordinal/forwarder: PASS
- R240 owner physical RTX 4060 D3D12: PASS, four 4096-byte readbacks, fence order and byte mutants
- Git staged diff check: PASS

Owner-supplied GAME executable was supplied only to the R250 NEPTUNE CLI, NOT Windows CreateProcess on the game itself. The inspect and symbols commands returned 0: PE32+ AMD64, 68 imported modules, 563 name/24 ordinal thunks, 587 total. The run-win32-import-verified command returned exit 2 and R250_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION. Owner-local title and NEPTUNE CLI SHA-256 before/after matched; title code executed=0. Private title bytes, assets, shader data and keys were not uploaded.

## Reproduction (from R250 source worktree)

    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo test --locked --offline -- --test-threads=1
    cargo build --locked --offline
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

Exact GitHub CI evidence must bind to the final pushed source commit. The local test snapshot does not claim a hosted CI result, release or gameplay.

DIVERGENCE STATUS: BLOCKED
EVENT: 0 (title pre-entry)
SUBSYSTEM: Xbox import service admission
EXPECTED: every title import matched to a reviewed, correctly typed Xbox service with valid host lifecycle
ACTUAL: one byte-verified synthetic PE calls one fixed Win32 service, but zero Xbox title services are implemented
FIRST DIFFERENCE: R250_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION for owner GAME input
REGRESSION TEST: r250_cli_calls_known_win32_export_and_rejects_other_binaries

Rollback: revert the two R250 test/implementation commits and this evidence commit on a separate branch, then rerun exact-source CI. Never reset main, modify GAME/R50, or delete other team worktrees.

NEXT SAFE ACTION: synthetic two-import provider table with atomic all-or-none admission, independent typed callbacks and bounded ownership before any Xbox guest entry.
