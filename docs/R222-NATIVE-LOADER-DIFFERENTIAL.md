# R222 — Native Windows loader differential

Date: 2026-12-02
Classification: INVESTIGATION
Destination: NEPTUNEEDER/NEPTUNE
Source baseline: 01fbcfc84ff361170b6e7893f39c7c97889d122c0ac01675fc624c2cb1c8c96c
Branch: investigation/r222-native-loader-oracle-20261202
Owner OS: Windows NT 10.0.26300 x64
Compiler: MSVC x64 19.51.36252, Rust 1.100.0
Release: BLOCKED
Title execution / graphics / FPS / soak: NOT TESTED
Exact-head GitHub R222 CI: PASS — PR #18 run 46765147222 and post-merge main run 46765638816, both completed SUCCESS at 563118d23d630551930ac3d1a29a2a7a588e7dd87445011dc975e59c767ff1e9
Completion ETA: UNKNOWN

## Scope

Compile an original synthetic MSVC PE32+ DLL with a real named import
of GetCurrentProcessId, one static __declspec(thread) TLS variable,
a single explicit .CRT$XLB TLS callback and an ordinary DllMain.
Build one native Windows test host from the same C source.
Load with absolute-path LoadLibraryExW and constrained DLL search flags.
Check actual GetProcAddress, native import call, process TLS callback
before DllMain, fresh worker thread static TLS initialization and
isolation, thread attach counts, bounded wait, handle close and unload.

Feed the exact same original DLL file bytes to NEPTUNE's R220/R221
data-only PE32+ mapper and import/TLS directory validator. The Windows
loader executes the DLL; NEPTUNE never executes code from the DLL.
This proves only an observed shared metadata and loader event seam.

## Sources added

tests/r222-native-loader.c
tests/r222-native-loader.ps1
tests/r222_loader.rs
.github/workflows/ci.yml (mandatory Windows fixture step)

All source is original. No private game executable, shaders, assets,
derived data, former runtime source or Git history imported.

## Owner-local observed results

R222_OS_IMPORT_DIRECTORY_BYTES=80
R222_OS_TLS_DIRECTORY_BYTES=40
R222_OS_TLS_TEMPLATE_BYTES=8
R222_OS_TLS_CALLBACK_COUNT=1
R222_LOADER_IMPORT_BINDING_PASS
R222_TLS_ATTACH_ORDER_PASS
R222_STATIC_TLS_THREAD_ISOLATION_PASS
R222_MISSING_EXPORT_NEGATIVE_PASS
R222_MISSING_DLL_NEGATIVE_PASS
R222_EVENTS process_tls=1 process_dllmain=1 thread_tls=1 thread_dllmain=1
R222_NATIVE_EVENT_ORDER_MUTANT_REJECTED
R222_REAL_WINDOWS_LOADER_DIFFERENTIAL_PASS
R222_OWNED_SCRATCH_CLEANED

Two native-file Rust fixture tests PASSED with explicit --ignored.
They assert import by name GetCurrentProcessId, nonempty TLS callbacks,
TLS template at least four bytes, and reject two mutations in memory
only: zero import RVA with nonzero size, and TLS directory size 39.

The C mutation changes one callback's event number from 11 to 13 in a
scratch-only copy. The actual native host rejected it with exit 2
and first difference "TLS/DllMain process attach order". No protected
source file was modified in that mutation.

Signed DEADBYTE-MCP expanded test receipt:
467d95bfb53d42bdcebe7ee6
DLL SHA-256 from that build:
1728505C2D812A2B1B79DF9137AD91C174560A8D2C8102D5090BA78404BCD7E2
Native host SHA-256 from that build:
2C6A87CFB558D8BED4027BFAF665AA6ED01020C933A273634862C10362AA6584

The first native fixture succeeded but the Rust differential failed with
Windows error 32 while creating Cargo target. The fix was to set a unique
CARGO_TARGET_DIR under the owned test scratch instead of the worktree.
The original test then PASSED with receipt ff0b35363bca3dd9f90e955e.
These executable SHA hashes are per-run observations, not promises of
bit-for-bit reproducible MSVC binaries.

## Reproduction

From repo root on Windows x64 with MSVC C++ tools and Rust 1.100.0:

    pwsh -NoProfile -NonInteractive -File .\tests\r222-native-loader.ps1 -RepoRoot .
    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo test --locked --offline -- --test-threads=1
    cargo build --locked --offline
    pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File .\tests\git-blob-pair-tests.ps1

Normal cargo test deliberately ignores the two R222 OS-loader fixture
tests. Only the mandatory R222 CI step compiles the native DLL, calls
LoadLibraryExW, injects the C mutation, runs both explicitly ignored
Rust tests against that actual DLL, checks two tests ran and enforces
observed PASS markers. Rust suite success alone is not R222 proof.

## Differential

DIVERGENCE STATUS: PASS — inspected synthetic Windows DLL fields only
EVENT: 1 process attach, 2 first worker thread attach
SUBSYSTEM: PE32+ import lookup and TLS metadata vs Windows native loader
EXPECTED: GetCurrentProcessId import resolves; callback runs ahead of
DllMain process attach; both fresh threads observe static TLS=23;
changing worker TLS does not change main TLS.
ACTUAL: same fields observed by the Windows host, and raw DLL metadata
accepted by NEPTUNE; native mutant rejected before false PASS.
FIRST DIFFERENCE: NONE for the checked fields; broader ABI is UNVERIFIED
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File .\tests\r222-native-loader.ps1 -RepoRoot .
ARTIFACT: tests/r222-native-loader.c; tests/r222-native-loader.ps1; tests/r222_loader.rs
REGRESSION TEST: native_msvc_dll_metadata_matches_win32_loader
REGRESSION TEST: native_msvc_dll_malformed_directories_fail_closed

## Limitations

- Windows loader performs import binding and TLS. NEPTUNE does not.
- Single DLL and one worker. No exception/unwind, loader-lock racing,
  forwarded imports, GPU resource lifetime, real title or long soak.
- Windows 11 owner-local result; separate GitHub Windows runner must
  reproduce on exact source before integration.
- Existing restricted old repository and its history are excluded.
  Rights and license provenance for any inherited component remain BLOCKED.
- R50 at D:\Projects\NEPTUNE\R50\NEPTUNE.exe remains protected.
  Expected SHA-256 FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A.

Public references:
https://learn.microsoft.com/en-us/windows/win32/debug/pe-format
https://learn.microsoft.com/en-us/windows/win32/dlls/dllmain
https://learn.microsoft.com/en-us/windows/desktop/dlls/dynamic-link-library-best-practices

Rollback: reviewed revert of scoped R222 commits on a new branch,
with full Windows CI; never force-push main or modify R50.

Post-integration evidence: PR #18 merged into main by non-force fast-forward, preserving four scoped R222 commits and both R223 correction commits. GitHub post-merge main CI run 46765638816 completed SUCCESS for publication-policy and windows-native. Exact-head PR run 46765147222 also completed SUCCESS; independently read raw Windows job log contains the R222 real loader, event-order mutant, missing DLL/export and scratch cleanup markers, as well as 2/2 explicit native-fixture Rust tests. No independent human approval was observed. Repo Description and Topics were updated and read back; main remains the default branch.

Next safe action: implement one synthetic and authorized import-binding ABI fixture under isolated process control, with Windows native differential and fail-closed negative gate. No title execution or gameplay claim.
