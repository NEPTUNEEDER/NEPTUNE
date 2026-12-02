# R259 - native Win64 guest API-set PID/TID differential

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base main: 36a26479529cd50c7aa0c8b67611ea5d83748a33cc7651a9fb285d91b131c849
Branch: investigation/r259-typed-apiset-two-win32-20261202
Class: INVESTIGATION
Clean-room native synthetic ABI: PASS
Public NEPTUNE Xbox title boot: BLOCKED
Real game rendering/FPS/FPSBOX/soak: NOT TESTED
Former-source/historical repository migration and production: BLOCKED
Completion calendar date: UNKNOWN

## Observed starting point

R257 read-only title inspection found two public Win32 Process/Thread ID
imports through the exact versioned API-set module contract
api-ms-win-core-processthreads-l1-1-0.dll:
GetCurrentProcessId and GetCurrentThreadId, both Win64 DWORD WINAPI(void).

The prior shared bounded PE32+ parser correctly classified their prototypes
but did not bind any host exports or execute any guest instruction.
The previously verified R251 native synthetic guest used exactly those two
prototype names from KERNEL32.DLL and had a real two-call Win64 ABI,
private all-or-nothing IAT, W^X code/data protections, and verified
RtlAddFunctionTable / RtlDeleteFunctionTable lifetime. Baseline R251
native Windows test selection: 4/4 PASS. Reuse this working machinery.

API sets describe logical compatibility contracts, not necessarily a physical
DLL. Microsoft public reference:
https://learn.microsoft.com/en-us/windows/win32/apiindex/windows-apisets

## Original R259 slice

- Create one independently authored 0x600-byte PE32+ fixture, based on
  the original R251 synthetic test PE; no title/game bytes.
- Preserve original 41-byte x86-64 Win64 call sequence, stack alignment,
  32-byte shadow area, two by-name IAT entries and unwind metadata.
- Change only the descriptor to RVA 0x2120 (raw file offset 0x520),
  holding the exact public api-ms-win-core-processthreads-l1-1-0.dll
  contract and zeroing the previous physical KERNEL32.DLL string.
- Compare the ENTIRE guest input to the original registered fixture BEFORE
  resolving any host provider or allocating executable pages.
- Reuse the already-loaded kernel32 owner pin; resolve exactly the reviewed
  GetCurrentProcessId and GetCurrentThreadId DWORD(void) pointers.
  Neither the module name nor the export names are derived from guest input
  at runtime. No LoadLibrary and no filename interpretation of the API set.
- Reject missing either native provider BEFORE a private IAT slot is written.
  Keep provider pinned until both guest calls return, unregister unwind,
  then release the native allocation and provider module reference.
- Preserve exact older R251 KERNEL32.DLL variant and fail closed on any
  crossed-mode input. The CLI command run-apiset-two-verified accepts
  ONLY the fixed 1536-byte synthetic guest, never a real title image.
- No Xbox service HLE, arbitrary DLL resolution, title TLS, exception
  dispatch for title code, shader translation or graphics command capture.

## Test-first evidence

Initial RED: two new original synthetic Windows tests executed and failed
assertions on absent run-apiset-two-verified CLI, Rust exit code 101,
0 PASS / 2 FAIL. Both tests failed for the intended missing execution path,
not syntax/compile errors. A first PowerShell RED wrapper incorrectly
looked for Rust assertions in stdout; raw stderr showed the behavioral RED.

The initial test was committed at:
d1e873e8f01047662d0f40b88a74aeb8056db6ff061be3b08b4358d38e03efc4

Original production commits:
d9d6b7a12bc53dec05d726c2435c36e4f524c6a7542005260c664e8b9eadf941
ed7533e703354135ad1e727b4764b32f4615f6b4175c1add2eba26b81c432b88
c1d1ab22e7c2a0c8309f8a6222ab0a16d5d7a62f9c7e026bf1f3b87fe3b07543

GREEN native Windows:
R259_APISET_NATIVE_WIN64_ABI_PASS bound_slots=2
R259_APISET_NEGATIVE_ADMISSION_PASS mutants=10 controls=2
R259_APISET_ATOMIC_HOST_PROVIDER_PASS negatives=3 positive=1
R259_APISET_NATIVE_LIFETIME_PASS serial=256 parallel=256

The native child PID is checked against the spawned child process ID.
The observed TID is nonzero; guest output is compared to the wrapping
sum of real host PID+TID. Both private IAT slots are bound.
Negative mutants test module name, version, descriptor RVA, stale name,
both symbol names, IAT/ILT, machine opcode, unregistered bytes, legacy
mode crossover and oversized foreign executable. All reject without
unreviewed guest execution; original input remains byte-identical.

The 512 serial+parallel synthetic calls exercise allocation, provider pin,
private IAT isolation and unwind ownership on Windows. This is NOT a
long-session actual game or actual title gameplay soak test.

CI contract RED: source-policy -RepoRoot . exit 1 with
R259_NATIVE_WITNESS_MISSING. Four negative CI mutants test removal of
either native test witness, checked-error branch and success marker.
CI contract GREEN: the existing real Win64 import_bridge step requires
both R259 markers with a top-level checked throw:
R259_APISET_NATIVE_WIN64_CI_PASS cases=2
R259_NATIVE_CI_NEGATIVES_PASS cases=4
No separate advisory/no-op test step, shortened regression gate or
reduced unrelated CI requirements.

## Exact owner Windows source verification

Source commit before documentation and integration:
97d967331ca190a663edc96515afb74bb93e7aca1e4d8c29c596d59a9d37027e

Commands:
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

All commands above PASS on owner Windows. R222 reports real Windows loader
differential PASS. Physical RTX 4060 D3D12 copy and fence:
R240_PHYSICAL_D3D12_PASS adapter=10de:2882 loops=4
bytes_per_buffer=4096 gpu_copy_bytes=16384.
This is a synthetic GPU copy/readback fixture, NOT a title renderer.

Private GAME main-image read-only after fresh R259 native build:
contract_modules 68
contract_named 563
contract_ordinal 24
contract_recognized_win32_u32_void 2
contract_recognized_win32_bool_handle_bool 1
contract_unresolved_named 560
contract_unresolved_ordinal 24
contract_first_gap module=1 thunk=0 reason=unsupported-name
R253_HOST_CANDIDATES=2
contract_boot_gate BLOCKED
contract_title_executed 0
R253_TITLE_EXECUTED=0
R253_BOOT_GATE=BLOCKED

Calling run-apiset-two-verified with this private title image was
REJECTED with exit 2 before reading or executing any unknown title code:
R259_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION.
The owner title SHA-256 before/after was byte-identical. Raw owner title
paths, hashes, reports and private screenshots stay in an untracked
owner-only investigation folder, outside Git.

## Divergence

DIVERGENCE STATUS: PASS (fixed original synthetic guest ABI only)
EVENT: original Win64 two-call synthetic entry
SUBSYSTEM: PE import descriptor -> typed API-set alias -> pinned Win32 host
EXPECTED: process/thread IDs from independent Windows child-process oracle
ACTUAL: two IAT slots bound; native guest result equals PID+TID; unwind
        registration/unregistration; private allocations and module released
FIRST DIFFERENCE: R257 metadata-only path had 0 guest host IAT bindings;
                  R259 fixed original API-set synthetic fixture has two
REPRO COMMAND:
    cargo test --locked --offline --jobs 1 --test import_bridge r259_ -- --nocapture --test-threads=1
ARTIFACT: original source test in tests/import_bridge.rs
REGRESSION TEST: r259_public_apiset_two_imports_call_real_host_on_native_win64
                 r259_apiset_mutants_cannot_reach_native_guest_entry
                 r259_apiset_private_iat_pinning_survives_serial_and_parallel_calls

## Boundaries, provenance and rollback

No use or copying of leaked Xbox GDK, copyrighted game data, binary shader
payloads, unreviewed VIctory source, BCPack or protected repository history.
Existing local legacy R50 and full GAME remain unchanged. Preserved all
team work in dev, github-workspace, ref and separate worktrees.
Former-source license/provenance migration remains BLOCKED.

Most real-title import prototypes and Xbox HLE services are still missing.
No title entry instruction executed. No guest graphics, FPS, FPSBOX, game
GPU residency or gameplay; all remain BLOCKED or NOT TESTED.
No delivery timeline can be inferred from success on two public Win32 APIs.

Rollback: use clean investigation branch and reviewed revert of R259
incremental commits or the eventual squash main commit, followed by
fresh source-bound Windows CI. Never rewrite main or delete protected data.

Next safe action: establish a contained non-admin owner-authorized
execution boundary, then collect a first-fault trace of the existing
legacy R50 title launch without publishing or copying game assets.
Do not bypass a denied authorization boundary.
