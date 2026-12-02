# R251 — Atomic two-import native Win64 execution

Snapshot: 2026-12-02
Project: NEPTUNEEDER/NEPTUNE (original independent code)
Base main: 7a75750b2020206cc4d3d33f064a1e242c925341b17b8a351bcc42dd76e7d38a
Mode: INVESTIGATION, then guarded main integration
Owner physical platform: Windows x86-64 / Rust 1.100.0 / RTX 4060
Game boot: BLOCKED
Gameplay, native game frames, FPS, actual game soak: NOT TESTED
Production release / calendar completion: BLOCKED / UNKNOWN
Original legacy runtime history migration: BLOCKED by docs/SOURCE-PROVENANCE-GATE.md

## Contract and actual source boundary

R250 had both the earlier single-Win32 import and a separate dual
synthetic named-plus-ordinal callback path. R251 extends the shared
atomic provider table with two real pinned Win32 by-name exports while
preserving both R250 paths and the named guest PID adapter. R251 adds one independently authored 1536-byte PE32+ image with exactly one
KERNEL32.DLL import descriptor and two named imports:
GetCurrentProcessId and GetCurrentThreadId. Both have documented no-argument
Win64 u32 return signatures. No Xbox service or title-derived instruction is used.

The 41-byte original x86-64 caller looks up two adjacent private IAT slots.
Each CALL has 32 bytes of Win64 shadow space; one 8-byte local holds the first
DWORD return across the second call. R11 is recomputed after the first call
because Win64 treats it as volatile. The result is a wrapping sum of PID and TID.

Fixed bytes, both import thunks, name records, sections, descriptor, overlay
and image geometry must match the original fixture before host resolution.
R228/R246 bounded descriptor and symbol parsers independently report
one module, two name imports and zero ordinal imports. The data-only mapper
checks both original thunks and fixed 41-byte code before any guest execution.
The module is pinned with GetModuleHandleExW(0) until both OS exports have
returned and the private allocation has been freed. No arbitrary DLL loads.

The resolver stages both nonzero host pointers before any IAT write. If
either pointer is missing, both destination slots remain unchanged. Only a
complete staged pair is copied into a private RW IAT page not published to
guest code until after the fixed code page transitions RW to RX. RtlAddFunctionTable
registers a precise 40-byte Win64 stack prolog; lookup is observed before
execution and table removal is verified before VirtualFree. No RWX page.

## Test-first evidence

RED test: r251_cli_two_real_win32_imports_execute_on_exact_synthetic_pe.
Prior CLI returned exit 2 with usage, test process returned cargo exit 101,
and R251_EXPECTED_NATIVE_TWO_IMPORT_EXECUTION caught the missing behavior.
RED commit: e8603fa5f02d1e9ab9291ac636e91e9b422356f90dee5095ed97d0ea48a8a374.

Owner Windows GREEN:
- four R251 native CLI/ABI/negative/lifetime integration tests PASS
- one internal atomic staging test PASS: missing first, missing second,
  both missing leave two sentinels unchanged; both valid commit together
- eight independently mutated image bytes rejected; two CLI negatives exit 2
- 256 repeated plus 256 parallel synthetic native execution calls PASS
- both PID and TID observed, exact wrapping scalar oracle PASS
- RW -> RX code, private RW data, live-and-removed unwind table,
  source-file identity and allocation release PASS
- rustfmt, strict clippy, full Rust suite, offline build PASS
- source-policy SelfTest and RepoRoot PASS
- R222 Windows DLL/TLS/ordinal/forwarder differential PASS
- R240 physical RTX 4060 D3D12 four 4096-byte copy/fence/readback PASS
- R244 injected GPU timeout/premature/remove mutants rejected

Owner GAME executable was provided ONLY as a path to the R251 NEPTUNE CLI.
The CLI reads metadata and rejects a 120181760-byte non-synthetic input
before reading executable code, mapping code or calling any entry:
exit 2, R251_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION.
Owner file and CLI SHA-256 before and after matched. Title executed=0.
This is a pre-entry denial, NOT a boot, gameplay or FPS result.

## Reproduce on authorized owner Windows x86-64

    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo test --locked --offline -- --test-threads=1
    cargo build --locked --offline
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

The original synthetic tests run on Windows hardware; GitHub Actions runs
the same native source-bound CI fixtures. Hardware-dependent R237 tests
may still be ignored and are not covered by full cargo test success.
Hosted CI must be checked for the final pushed HEAD and for post-merge main.
No game assets, GDK binaries, derived shader caches or license-unclear code
are imported. Reference files and the Victory Diagnostics guide were read
for diagnostic terminology, not executed or redistributed.

## First difference and rollback

DIVERGENCE STATUS: BLOCKED
EVENT: 0, before Xbox title entry
SUBSYSTEM: guest Xbox import provider and service ABI
EXPECTED: all imported Xbox modules/functions matched to reviewed providers
ACTUAL: only two known Win32 no-argument exports in an original synthetic PE
FIRST DIFFERENCE: R251_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION
REGRESSION TEST: r251_missing_second_import_and_mutated_code_are_rejected
ARTIFACT: original source tests plus source-bound GitHub Actions logs

Rollback: revert the R251 integration commit on a new branch; rerun exact
Windows CI. Preserve R50, GAME, references, prior main history, and team worktrees.

NEXT SAFE ACTION: prove real typed Xbox-service ABI via an authorized,
independently authored synthetic guest/host contract before title entry.
