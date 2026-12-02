# R260 - exact API-set edge and atomic host-provider negatives

Date: 2026-12-02
Repo: NEPTUNEEDER/NEPTUNE
Base main: 73d43e6df142f92528c8c3a4336165abd7371cf2840a8468ae4f7bb15a9d8d9f
Original branch: investigation/r260-apiset-boundary-negatives-20261202
Class: INVESTIGATION -> INTEGRATION
Native ABI negative coverage: PASS
Game entry: BLOCKED
Actual game graphics, FPS and game long soak: NOT TESTED
Inherited old history and production publication: BLOCKED
Calendar completion: UNKNOWN

## Why this is not another API-set runtime

The owner/team independently merged the same public R259 Win64 API-set
PID/TID native synthetic guest ABI while a separate R259 topic branch was
in source-bound CI. Both source revisions had green Win64 CI, but were not
byte-identical: R259 public main uses run-win32-apiset-two-verified while
the other branch used run-apiset-two-verified, different helper names
and marker contracts. Directly merging both would create duplicate
runtime code and conflict with the user's one-person maintainability goal.

PR #93 remains closed as superseded after evidence of both green CI runs.
Its nine test-first/surgical original commits remain on the non-force-pushed
topic branch for historical evidence. R260 starts at the canonical R259
main and adds NO second host export wrapper, CLI command or PE loader.

R259 main already proves two native Win64 DWORD WINAPI(void) calls, actual
PID/TID child-process oracle, exact byte-image admission, a private
two-slot IAT, RW -> RX W^X, unwind teardown and 256 serial plus 256
parallel native lifetime observations. Existing R259 negative cases
cover 7 byte mutants plus oversized arbitrary executable refusal.

## Original R260 additional independent negative boundary cases

Test r260_apiset_version_second_ilt_and_legacy_mode_fail_closed:
- Same public API-set logical contract, but change ONLY the last digit
  in version l1-1-0 to l1-1-9 without changing PE dimensions.
- Change ONLY the second lookup thunk at raw offset 0x4b8, with an
  assertion ensuring the original byte was not already zero.
- Submit the independently known original R251 KERNEL32.DLL module
  variant to the API-set-only command; do not silently accept it.
- All three original synthetic negative inputs return exit 2 with
  R259_UNREVIEWED_APISET_IMPORT_NO_EXECUTION.
- A valid R259 original public API-set PE returns exit 0 and the
  pre-existing R259_APISET_WIN32_TWO_IMPORT_PASS host-process witness.
- The input file bytes are independently checked after every native call.
- Marker: R260_APISET_EDGE_NEGATIVES_PASS negatives=3 positive=1.

Test r260_exact_apiset_host_provider_set_rejects_missing_pointer:
- Directly exercise the already-present private fixed_service_table for
  SyntheticImportKind::Win32ApiSetPidThreadId; do not create an adapter.
- Three negative cases: missing process ID pointer, missing thread ID
  pointer and both missing.
- Each must fail with R250_ATOMIC_SERVICE_TABLE_INCOMPLETE before any
  guest IAT pointer is written.
- One complete (101,202) pointer pair returns exactly [101,202].
- Marker: R260_APISET_ATOMIC_PROVIDER_PASS negatives=3 positive=1.

Source: tests/import_bridge.rs and src/native_entry.rs.
Original synthetic fixtures and public Microsoft API-set names only.
No game executable, assets, leaked Xbox SDK, shader payload or copied
VIctory implementation included.

## Native CI test-first and owner Windows verification

First write source-policy AST requirements for the exact two witnesses,
a direct native lib test command, a checked native test exit plus output,
and one top-level success marker on the existing enabled R234 Windows
import_bridge step. Before changing workflow:
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    Exit 1: R260_EDGE_WITNESS_NOT_REQUIRED

Four static negative mutations remove: the new import_bridge witness,
the direct native unit command, the checked throw, or the success marker.
Every mutant must fail the CI AST gate.
    R260_NATIVE_CI_NEGATIVES_PASS cases=4

Then add to the existing real native R234 Windows step:
    R260_APISET_EDGE_NEGATIVES_PASS negatives=3 positive=1
    cargo.exe test --locked --offline --lib r260_ -- --nocapture --test-threads=1
    R260_APISET_ATOMIC_PROVIDER_PASS negatives=3 positive=1
    R260_APISET_CI_PASS cases=2

Owner Windows on original R260 source:
    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline --jobs 1 -- -D warnings
    cargo test --locked --offline --quiet --jobs 1 -- --test-threads=1
    cargo build --locked --offline --jobs 1
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
    pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot .

All above owner Windows checks PASS at code source
be11397c0b9037fe76a254359e00c6890a129462824fd927b3e8ba36fbe87cf5.
The RTX 4060 physical D3D12 fixture still reports 4 exact copies/fences
of 4096 bytes, not a real game renderer.

Fresh owner-only GAME read-only on the canonical R259/R260 built CLI:
    contract_modules 68
    contract_named 563
    contract_ordinal 24
    contract_recognized_win32_u32_void 2
    contract_recognized_win32_bool_handle_bool 1
    contract_unresolved_named 560
    contract_unresolved_ordinal 24
    contract_first_gap module=1 thunk=0 reason=unsupported-name
    R255_IMPORT_TOTAL=587
    R255_HOST_CANDIDATES=3
    R255_NON_CANDIDATES=584
    R255_FIRST_MODULE_INDEX=1
    R255_FIRST_THUNK_INDEX=0
    R255_VERIFIED_GUEST_BINDINGS=0
    R255_TITLE_EXECUTED=0
    R255_BOOT_GATE=BLOCKED

run-win32-apiset-two-verified on the actual owner GAME returns exit 2,
R259_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION. The owner title SHA-256
is identical before and after all read-only inspections. The private
absolute paths and input SHA receipts remain outside Git.
No title CPU code, title GPU command or title frame was executed.

## Boundary and next work

DIVERGENCE STATUS: PASS (three additional negative synthetic cases)
EVENT: original synthetic PE before any host export lookup
SUBSYSTEM: exact versioned API-set descriptor, ILT and pinned provider table
EXPECTED: bad version/ILT/module/pointer rejected without IAT execution
ACTUAL: all three bad PE cases exit 2; all three missing pointers reject;
        original known-good synthetic PE and complete pointer pair pass
FIRST DIFFERENCE: descriptor version byte, second import lookup thunk
                  or physical DLL module name; atomic pointer table completeness
REPRO COMMAND:
    cargo test --locked --offline --jobs 1 --test import_bridge r260_ -- --nocapture --test-threads=1
    cargo test --locked --offline --jobs 1 --lib r260_ -- --nocapture --test-threads=1
REGRESSION TEST: both named R260 functions above

No actual title execution is permitted by this synthetic-only CLI.
There remain 560 named and 24 ordinal imports without reviewed
prototypes and full Xbox services. CPU instruction compatibility is
not an Xbox system ABI contract. User-owned R50's historical behavior
does not transfer to current main merely by shared source names.

Completion planning is event gated rather than an invented deadline:
1. Owner-authorized NONADMIN contained R50 first-fault trace: BLOCKED.
2. Exact title import/service/TLS/SEH admission and source provenance: BLOCKED.
3. Shader semantic readback and real GPU command stream parity: NOT TESTED.
4. Actual title frames, P99 timings, FPSBOX and controlled profiles: NOT TESTED.
5. Real-game 30+ minute soak, leak/resource lifetime/FPS receipts: NOT TESTED.
6. Production release provenance and independent reproducible deployment: BLOCKED.

Rollback: reviewed revert of the eventual R260 incremental main change
with exact-source Windows CI rerun. Keep original R259 and older owner
R50/GAME/ref/dev/github-workspace/worktrees. No force push or broad cleanup.
