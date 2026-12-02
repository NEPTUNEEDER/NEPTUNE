# R259 — Exact native Win64 API-set PID/TID bridge

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base checkpoint: 81a49a00d54a2b8992d87b7321226d382c09d76f06c8d2035c348c28ac1f41c9
Branch: integration/r259-native-apiset-win32-20261202
Class: EXPERIMENTAL native integration, not title execution
Target: Windows x86-64 / Rust 1.100.0 / original synthetic PE32+
Title boot: BLOCKED
Gameplay, actual-game FPS, frame pixels, title long soak: NOT TESTED
Production: BLOCKED
Calendar ETA: UNKNOWN

## Objective

Extend the already proven R251 two-import Win64 PE caller to exactly one
documented public API-set module:
api-ms-win-core-processthreads-l1-1-0.dll with two DWORD WINAPI(void)
exports GetCurrentProcessId and GetCurrentThreadId.

R259 does not implement an Xbox ABI, guest title entry, full API-set namespace,
Xbox GPU shader decoder or game DLL loader. It maps only the exact original
synthetic guest fixture to two pinned, already loaded kernel32 providers.

## Architecture and ownership

The R251 original 1536-byte PE32+ fixture and 41-byte x86-64 caller are reused.
The only R259 fixture changes are the import module RVA at file offset 0x44c
and the public API-set DLL name in the preexisting owned second section.

The original fixed guest caller invokes two 64-bit IAT slots. Register,
shadow-space, W^X and unwind contracts are inherited from the previously
tested R251/R250 implementation. Both typed exports resolve under one
GetModuleHandleExW pin before VirtualAlloc and before either IAT slot is
written. The exact full-image match is checked before export acquisition.

Private code page: RW -> RX; private IAT page: RW only.
After the synchronous guest call, RtlDeleteFunctionTable precedes resource
release, the pinned module is released after the indirect calls, and no title
instruction, external SDK or unreviewed module name is executed.

The public API-set metadata is not passed to LoadLibrary, the host does not
infer Xbox service prototypes and the guest cannot select an export by name.
The original R251 kernel32 command remains byte-exact and separately tested.

## Test-first evidence

Native RED at baseline 36a2647:
```text
cargo test --locked --offline --test import_bridge r259_ -- --nocapture --test-threads=1
exit=101
0 passed; 2 failed
R259_APISET_NATIVE_RED: new command absent, child exited 2
```

Native GREEN:
```text
R259_APISET_NATIVE_TWO_IMPORT_PASS
R259_APISET_NEGATIVE_PASS mutants=7 oversized=1
R259_APISET_LIFETIMES_PASS serial=256 parallel=256
3 passed; 0 failed
```

Child PID equals independently observed Windows child PID. TID is nonzero;
the synthetic native caller's return equals wrapping_add(PID, TID).
Both registered private IAT slots are nonzero and the original source bytes
remain identical. Seven single-byte mutations of metadata, IAT and code
plus one oversized executable are rejected with exit 2. Serial (256) and
parallel (4 x 64) calls require W^X, registered then removed Win64 unwind
metadata and released owners on every iteration.

Native CI witness:
```text
R259_APISET_NATIVE_CI_PASS cases=3
R259_NATIVE_CI_NEGATIVES_PASS cases=5
```

The R234 native Windows GitHub Actions step already executes the full real
import_bridge test binary. R259 checks all three captured output witnesses
with a failing throw for missing markers. The source-policy PowerShell AST
requires the marker array, top-level loop, error throw and success witness.
Five local CI mutants removing these controls must be rejected.
No CI step, regression test or negative marker was disabled to improve speed.

## Owner-local physical and differential boundary

The R222 native MSVC Windows DLL/TLS and R240 physical RTX 4060
D3D12 4 x 4096-byte copy/fence/readback fixtures passed in the R259 branch
before reconciliation. These are NOT translated GPU commands from the title.

Authorized owner GAME is inspected read-only by the built R259 executable:
```text
import_modules=68
named=563
ordinal=24
typed_PID_TID_candidates=2
other_typed_candidate=1
unresolved_named=560
unresolved_ordinal=24
first_gap=module:1 thunk:0 unsupported-name
title_imports_verified=0
guest_title_executed=0
boot_gate=BLOCKED
```

The GAME input SHA-256 matched before and after the preflight; the full
digest is not copied into this public report. Both R259 API-set executable
admission and legacy R247 title admission refused the oversized GAME with
exit=2. The fixture proof must not be called title execution or gameplay.

DIVERGENCE STATUS: BLOCKED
EVENT: first unsupported metadata candidate
SUBSYSTEM: title import contract / execution admission
EXPECTED: reviewed exact typed host service for each required import
ACTUAL: first uncovered named import at module 1 thunk 0; 560 named
        and 24 ordinal imports lack prototype recognition; no guest binding
FIRST DIFFERENCE: candidate coverage at module 1 thunk 0 (zero-based)
REPRO COMMAND: neptune-pe first-uncovered <authorized-title-file>
ARTIFACT: redacted owner-local console output only
REGRESSION TEST: R255 import_symbols first-uncovered; R259 synthetic
                 import_bridge and source-policy controls

This metadata difference is not necessarily the earliest actual runtime
fault. No guest title instructions have executed in the current main runtime.

## Relevant commands

```powershell
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
```

## Provenance and exclusion

R259 source is original synthetic Rust and static x86-64 bytes,
building on inherited, public-repository R251 code. ReVIctory, VIctory
NVIDIA, foxhound, owner diagnostics and the Hydrate notes were only inspected
for architectural context. No executable, cache, game data, unauthorized
Xbox SDK, BCPack table or proprietary file is imported or published.
The public inherited-source provenance/release gate remains BLOCKED.

## Rollback and next action

Revert only the R259 source and docs commits on a separate branch, retain
the R255 and R258 main ancestry, and rerun the exact native CI on the
reviewed result. Never force-reset the team's main branch.

Next safe action: test one actual first-gap named contract using published
API documentation and original synthetic semantics before allowing any
new guest title entry. Do not call the current 2-candidate recognition a
gameplay milestone.
