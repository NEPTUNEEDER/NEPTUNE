# R249 — Original typed Win32 host export probe

Date: 2026-12-02
Scope: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Source base: main 3fc0c671654bbabf8fe349a48ab61fd1552839821d5028d5a794a7f4c67419ae
Review policy: optional peer review waived by owner; CI, rights and release gates unchanged
Status: PASS for one known Windows-host export on owner Windows
Game execution: BLOCKED
Gameplay / frame presentation / FPS / title soak: NOT TESTED
Production release: BLOCKED
Completion date: UNKNOWN

## First missing boundary addressed

R248 proved one exact original synthetic Win64 PE calling an owner-controlled
Rust function through an IAT slot. It did NOT bind a Windows export. R249 adds
a separate, narrowly typed host-export probe, not a general Xbox API layer.

New CLI syntax:

    neptune-pe probe-host-export kernel32.dll GetCurrentProcessId u32-void

The exact module/export/signature triple is allowlisted before any Win32 lookup.
GetModuleHandleExW(flags=0) obtains a strong reference to the already loaded
kernel32.dll in THIS process. No LoadLibrary or DLL search takes place.
GetProcAddress looks up only the exact literal GetCurrentProcessId name.
The result is called as the public WINAPI prototype DWORD(void) on Win64.
The strong module reference is released with FreeLibrary after calling.
An early error uses the same owned reference's Drop cleanup.
No raw function pointer is exposed through CLI output.

Microsoft public references:
- https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getmodulehandleexw
- https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getprocaddress
- https://learn.microsoft.com/en-us/windows/win32/dlls/run-time-dynamic-linking

Module handle acquisition is not module-origin authentication. This is a
one-process, one-known-export probe; not an unrestricted DLL resolver, not
an API-set contract solver, not forwarded Xbox export support.

## Test-first negative-to-positive evidence

R249 test was created before the CLI implementation.

    cargo test --locked --offline --test host_export_cli r249_typed_host_export_process_id_and_fail_closed_names -- --nocapture --test-threads=1

RED: cargo exit 101, child exit Some(2) where positive required Some(0).
The CLI did not have the host-export command.

GREEN owner Windows: R249_REAL_WIN64_HOST_EXPORT_PASS positives=1 negatives=7
The returned PID exactly matched the child process ID from Windows
Command::spawn(); the module was pinned and released.
Negative inputs: wrong module, wrong symbol capitalization, wrong ABI
width/arity, wrong module capitalization, trailing whitespace in symbol,
and surplus command-line argument. Invalid combinations exit 2 before
GetModuleHandleExW, GetProcAddress, or any attempted call.

No game, console executable, inherited Victory code, SDK data or
proprietary shader/cache is referenced by the new source/tests.

## Exact source and protection

Initial clean source checkpoint:
2b7e6f5c1c6b28354e0e94a4281946b984aa78a82bb5b7b5fed39a8111a95f52

Another owner's main update advanced to:
3fc0c671654bbabf8fe349a48ab61fd1552839821d5028d5a794a7f4c67419ae
That update added R247 ordinal/forwarder diagnostic files, but none
overlapped R249's four changed source/test paths. The R249 worktree
was fast-forwarded to this exact new main without reset, force or
content overwrite. All owner Windows tests were rerun on the new base.

Commits:
- 31eeae4011c65ee6926b7d998c07c0895b2f7cbf299e90060a77fae7b61bad35
  Test typed Win64 host export admission
- 63c91c775440c67149f44469f6fcfa71aff303397548cb46645244a95f11aedf
  Bind pinned kernel32 export under Win64 ABI

## Owner Windows verification after the new main update

    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo test --locked --offline --quiet -- --test-threads=1
    cargo build --locked --offline
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
    git diff --check

All commands returned exit 0. R247_WIN64_ORDINAL_ABI_PASS,
R247_WIN64_FORWARDER_PASS, R247_FORWARDER_MUTANT_REJECTED and
R222_REAL_WINDOWS_LOADER_DIFFERENTIAL_PASS were independently observed
in the fresh R222 native suite on the combined current source.
Four owner-only tests ignored by the normal cargo suite remain NOT TESTED.
No R249 physical GPU test or game execution has been performed.
Hosted GitHub exact-source CI is NOT TESTED at this local evidence snapshot.

## Divergence and release boundary

DIVERGENCE STATUS: BLOCKED
EVENT: 0 (pre-title-execution)
SUBSYSTEM: Xbox title service import binding
EXPECTED: every guest import maps to a reviewed host service with proven
          prototype, ownership, loader semantics and ABI.
ACTUAL: one allowlisted Windows host API exported function called from
        a native CLI child. Zero Xbox title exports bound.
FIRST DIFFERENCE: no Xbox-to-host import resolver or title ABI translation.
REPRO COMMAND: neptune-pe probe-host-export kernel32.dll GetCurrentProcessId u32-void
ARTIFACT: owner-local raw native CLI test output; source/test commits above
REGRESSION TEST: r249_typed_host_export_process_id_and_fail_closed_names

This does not replace first-hop title import admission. API-set contracts,
guest-to-host function signature mapping, real game loader, shader translator,
D3D12.x command translation, frame presenter and gameplay remain missing.
A pointer obtained through GetProcAddress must not be cast using an inferred
signature; only the exactly reviewed, documented prototype is invoked.
No calendar completion date is evidence-backed.

Rollback: reviewed targeted revert of the R249 source/test/docs commits
from the integrated branch followed by fresh exact-source CI.
Do not reset or remove R50, GAME, dev, ref, or team worktrees.
