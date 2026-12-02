# R253 — Bounded PE32+ import contract audit

Snapshot 2026-12-02
Repository NEPTUNEEDER/NEPTUNE
Base main f0ad24fb2235c3ccb3a84affd88ad9eaa7d1f64f50eaa1f90733e7a09dcd43cd
Target owner Windows x86-64, Rust 1.100.0, MSVC, RTX 4060
Mode INVESTIGATION -> CI-gated INTEGRATION
Title boot BLOCKED. Gameplay, native FPS, title soak NOT TESTED.
Production release BLOCKED. Completion date UNKNOWN.

## Technical contract

R251 executes two reviewed real Win32 DWORD WINAPI(void) exports through
an original synthetic PE32+ Win64 IAT. R246 counted import symbols but
never associated names with explicit prototypes. R253 extends that same
bounded read-only import parser without loading a DLL or executing code.

The existing parser still validates bounded descriptors, original thunk/IAT
parity, raw-backed RVA ranges, ordinal reserved bits, 256-byte ASCII names,
8192 total symbols, 4096 thunks per module and up to 256 modules.
Each validated symbol name exists only for its callback lifetime, never
as a retained whole-title import list. A later invalid thunk prevents all
audit results from being returned or printed.

Only two *prototype identities* are recognized:
- KERNEL32.DLL!GetCurrentProcessId => u32(void), Win64 WINAPI
- KERNEL32.DLL!GetCurrentThreadId => u32(void), Win64 WINAPI

DLL matching is ASCII case-insensitive. Export matching is case-sensitive.
Ordinal imports and every other module/name remain unsupported. A recognized
prototype is NOT a resolved or bound provider. Even if all names match,
the CLI always prints contract_boot_gate BLOCKED and
contract_title_executed 0. CLI exit 0 means only metadata inspection PASS.

Output is aggregate-only. No private module names, symbol names, file paths,
address values, original executable bytes or any title-derived file enter
GitHub output.

## Owner real GAME read-only evidence

Private source size 120181760 bytes. Observed SHA-256:
E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993

R253 owner's locally built NEPTUNE CLI SHA-256:
0D2ED4DF326907AEFA88A7D5E82DA8A00863B9B5CBE46286150A1A2F87844A33

    symbols_modules 68
    symbols_named 563
    symbols_ordinal 24
    symbols_total 587
    symbols_executed 0
    contract_modules 68
    contract_named 563
    contract_ordinal 24
    contract_recognized_win32_u32_void 0
    contract_unresolved_named 563
    contract_unresolved_ordinal 24
    contract_first_gap module=0 thunk=0 reason=unsupported-module
    contract_boot_gate BLOCKED
    contract_title_executed 0

GAME SHA-256 before/after unchanged. CLI SHA-256 before/after unchanged.
Game code executed 0. A zero recognized count means zero matches in the
TWO-ENTRY table, NOT that every symbol is proprietary or impossible to map.

DIVERGENCE STATUS: BLOCKED
EVENT: 0 before guest entry
SUBSYSTEM: Xbox import provider / service ABI admission
EXPECTED: complete source-verified typed module+symbol+ordinal mapping
ACTUAL: 587 imports; zero recognized by the narrow two-entry Win32 table
FIRST DIFFERENCE: module 0, thunk 0, unsupported-module
REPRO COMMAND: neptune-pe contracts <authorized-local-input>
ARTIFACT: owner-local aggregate CLI output, file SHA-256 readback
REGRESSION TEST: r253_cli_reports_first_unresolved_thunk_and_blocks_title_entry

## Test first and owner hardware

RED: new CLI missing; exit 2, cargo focused test exit 101, marker
R253_MISSING_CONTRACT_AUDIT_CLI.
RED commit d034990bf1f01363f681377970f6a8796520a9b4f0371381cd3e9a87855da41b.

GREEN: seven R253 synthetic tests PASS, including late corrupt ordinal and
IAT rejection, first mismatch, name/DLL casing, zero-import table and
recognized-only input that nevertheless cannot boot. Eight existing R246
symbol tests PASS; 24 R250/R251 native import_bridge tests PASS.
Full locked/offline Rust suite PASS with separate ignored hardware-dependent
cases; fmt, strict Clippy, offline build, source-policy SelfTest and RepoRoot
PASS. R222 real MSVC DLL, TLS, forwarded-export regression PASS.
R250 real SDK CONTEXT 1232-byte oracle and negative offset mutant PASS.
Owner physical RTX 4060 R240 D3D12, fence, exact four 4096-byte GPU
readbacks and mutation rejection PASS. This is NOT a game renderer.

Raw local logs under:
C:\Users\DEADBYTE\AppData\Local\Temp\NEPTUNE-R253-20261202\
cargo-tests.log, policy-selftest.log, policy-repo.log,
R222_NATIVE_LOADER.log, R250_WINDOWS_CONTEXT.log, R240_PHYSICAL_D3D12.log

Hosted GitHub exact-head and post-main CI must be rechecked on their final
commit IDs. No claim of hosted PASS at this documentation snapshot.

## Reference scope

Read-only inventory of D:\Projects\NEPTUNE\ref has 32 top-level groups.
Some contain GPL or other license files; that alone is not a clearance
of nested components or a right to copy restricted blobs. The notes file
named GTA6 port notes.txt expressly calls a GDKX hash "Leaked xbox GDK".
No leaked GDKX, title bytes, VIctory code, shader cache or third-party
binaries were used for R253. This project only uses original synthetic
tests plus documented public Win32 prototypes. The meshshader, Streamline,
framegen, RIFE, recompilation and diagnostic references are research
inputs for separately justified work, not measured optimization evidence.

The old repository/history source-transfer and license gate remains BLOCKED
under docs/SOURCE-PROVENANCE-GATE.md. Do not mirror inherited objects
without separate file-level permission and provenance.

## Reproducible commands on authorized Windows

    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo test --locked --offline -- --test-threads=1
    cargo build --locked --offline
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

Rollback through a reviewed revert of the R253 integrated commit on a
separate branch with fresh exact-source native CI. Preserve R50, GAME,
refs and the team's existing worktrees.

NEXT SAFE ACTION: establish an independently sourced prototype and
provider for the first unrecognized import module. Test an original
synthetic Win64 guest/host contract, including all-or-none admission,
before any title code is eligible to execute.


## Integrated owner Windows readback after concurrent main

Concurrent main 6d2d95304629be5610e1ee7888099520b7f7b98a3e25c39fe130e1c320cb56b8
adds R251 first-hop symbol count and 8192-budget admission. R253 reconciled
with that code, keeping its test matrix, script, README and timeline.
Combined merge commit before final evidence closure:
c5c0082dfafc641d1a4fbc8922f6a03f7a9a71c93fcce34154943deb21146493

Fresh integrated owner verification:
- cargo fmt/strict Clippy/full locked-offline Rust/build PASS
- R253 7/7 and R251 title_import_admission 4/4, 24/24 import bridge PASS
- source-policy SelfTest / RepoRoot PASS, 105 tracked text files
- native R222 DLL/TLS/forwarder, R250 SDK CONTEXT PASS
- RTX 4060 native R240 4x4096 bytes readback/fence PASS
- same protected GAME SHA before/after and native CLI SHA before/after PASS
- read-only R251 admission sees physical package=7, System32=7,
  unresolved API sets=47, missing physical DLL filenames=7
- combined R251 symbol total=587, verified guest bindings=0,
  R251 title executed=0, R251 boot gate=BLOCKED
- combined R253 first gap module=0 thunk=0 unsupported-module;
  contracts_boot_gate=BLOCKED; R253 title executed=0

Private raw integrated logs:
C:\Users\DEADBYTE\AppData\Local\Temp\NEPTUNE-R253-INTEGRATED-20261202\
cargo-full.log, policy-selftest.log, policy-root.log,
r222-loader.log, r250-context.log, r240-physical.log

Read-only module and contract classification is not a guest entry attempt.
The accepted synthetic Win64 original fixtures are not title compatibility.


## Final concurrent R253 reconciliation on owner Windows

Concurrent team main 93404fbf18d7010ca8e7a273297dbd944809734f2f353f77d732d8f0aa08541c
contains the original first-hop coverage CLI, fail-closed native CI step,
tests, README and docs. Team R253 and contract-gap R253 now use ONE
R228/R246 bounded descriptor+thunk scanner, without a second traversal
implementation. The only transient name storage is a fixed stack
array of 256 bytes. Both CLI modes redact names and report BLOCKED.

The conflict-aware merge initially caused source-policy -RepoRoot to
reject Git index stage-1 entries:
R211_UNSUPPORTED_GIT_ENTRY. This is a correct CI fail-closed behavior,
NOT an import parser defect. After resolving three conflict paths and
staging the source, source-policy SelfTest and RepoRoot both returned 0.

Combined exact-owner fixture evidence:
- Team R253 first-hop positive/negative tests 9/9 PASS
- R253 contract-gap tests 7/7 PASS, then an additional shared-parser
  positive/late-invalid-ordinal differential test PASS
- Combined original Win64 bridge and R251 title preflight still PASS
- Full locked/offline Rust, fmt, strict Clippy, source policy, build PASS
- Native R222 DLL/TLS/forwarder, R250 CONTEXT oracle/mutant PASS
- Owner RTX4060 D3D12 R240 fence/readback/resource release PASS

Original private GAME read-only outputs after reconciliation:
R253_IMPORT_MODULES=68
R253_IMPORT_NAMED=563
R253_IMPORT_ORDINAL=24
R253_HOST_CANDIDATES=0
R253_TITLE_IMPORTS_VERIFIED=0
R253_TITLE_EXECUTED=0
R253_BOOT_GATE=BLOCKED
contract_modules 68
contract_named 563
contract_ordinal 24
contract_recognized_win32_u32_void 0
contract_first_gap module=0 thunk=0 reason=unsupported-module
contract_boot_gate BLOCKED
contract_title_executed 0

New original NEPTUNE CLI SHA-256:
CC52FA8B49F0B54D0B3EDE2E0729DE0C4142F970E304FFEF18A2F38871B85E2B
Game original SHA-256 and CLI SHA-256 before/after MATCHED.
No game/title code executed. No load/host mapping or gameplay tested.

Rollback: revert this final integration commit on a separate branch and
rerun native source-bound CI. Never reset R50/GAME/team worktrees.
