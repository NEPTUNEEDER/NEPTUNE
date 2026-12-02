# R266 — Owned Win64 CreateThread host ABI

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Original RED baseline: b83df9e79f6eb3074e2a7a650b7d5eeb35694d4d55ae645e868fa81e8c3104f2
Integrated parent after rebase: 1d7aed9588f662955b9fec13df5df6dc5c53b89671f97a21b9d9f2d0f81cb8fa
Branch: integration/r266-host-thread-sparse-main-20261202
Target: Windows x86-64, Rust 1.100.0, GPL-3.0-only
Class: HOST-ONLY NATIVE PROBE, NOT Xbox/guest thread dispatch
Title boot: BLOCKED
Gameplay, actual-game FPS and title soak: NOT TESTED
Production: BLOCKED

## Reviewed public contract

Microsoft CreateThread (processthreadsapi.h):
https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createthread

HANDLE CreateThread(
    LPSECURITY_ATTRIBUTES attributes,
    SIZE_T stack_size,
    LPTHREAD_START_ROUTINE start,
    LPVOID parameter,
    DWORD flags,
    LPDWORD thread_id
);

Microsoft WaitForSingleObject:
https://learn.microsoft.com/en-us/windows/win32/api/synchapi/nf-synchapi-waitforsingleobject

R266 uses exactly six typed parameters and a fixed in-process Rust
extern "system" thread callback. Windows x64 ABI: RCX, RDX, R8, R9,
then the fifth and sixth parameters on the caller stack. rustc emits
the call to the public kernel32 import. This is compiler-generated
host code, NOT execution of an arbitrary guest machine-code callsite.

Fixed input: null security attributes, 64 KiB requested initial stack
commit, owned function pointer, owned Arc pointer, CREATE_SUSPENDED
(0x00000004), writable output thread ID. A caller-selected flag
other than CREATE_SUSPENDED is denied *before* CreateThread.

The callback consumes exactly one Arc reference and reports its own
GetCurrentThreadId. The caller retains another Arc reference. Its
work is a constant bounded arithmetic return (rotate_left(7) xor
0x59a6d20f), no guest memory or foreign process interaction.

## Physical native witness on the owner Windows machine

TDD RED: original run of
cargo test --locked --offline --test thread_abi -- --nocapture --test-threads=1

3/3 failed at R266_UNIMPLEMENTED. The failure was behavioral after
compilation, not a setup or syntax error.

TDD GREEN, unchanged focused command:

R266_OWNED_THREAD_HOST_ABI_PASS cases=4
R266_UNREVIEWED_FLAGS_REJECTED cases=5
R266_SERIAL_HANDLE_LIFETIME_PASS iterations=32
test result: ok. 3 passed; 0 failed

The owned thread is observed nonsignaled (WAIT_TIMEOUT) with zero
callback calls before ResumeThread; the expected prior suspend count
is one. The worker's thread ID equals the sixth-argument output DWORD,
is nonzero, and differs from the parent thread ID. After a finite
wait the exit code matches an independently computed scalar oracle.
CloseHandle succeeds, then the caller-owned Arc is released.

Negative inputs: flags = 0, 1, 0x10000, 0x10004 and 0xffffffff.
Every one yields PermissionDenied / R266_UNREVIEWED_FLAGS_NO_THREAD.
No arbitrary callback pointer, thread address, process ID or DLL name
is accepted from the caller.

## Full local regression

Executed on the isolated R266 checkout:

cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

All commands completed with exit zero in one fail-fast command chain:
R266_FULL_LOCAL_GATE_PASS.
After team R266 sparse-raw-pages main moved to 1d7aed9, preserved both
native CI steps across a manual workflow conflict resolution.
The complete suite was rerun on the new main base and passed, 212 Rust
tests green, five owner-only tests ignored, zero Rust test failures:
R266_SPARSERAW_REBASED_GATE_PASS.
Some owner-only hardware and MSVC-dependent Rust tests were ignored,
not counted as validated. The CI workflow now has an exact marker-gated
R266 native Windows test step; hosted exact-source CI remains to verify.

## Boundary, failure modes, follow-up

This proves one public Windows host API on the owner machine. It does
NOT prove an Xbox Game OS CreateThread contract, Xbox API-set loader,
guest thread/TLS/exception compatibility, title import binding or entry.
A successful CreateThread handle is not proof the start callback ran:
the test explicitly resumes, waits, reads the exit code and closes.

The finite wait is 5000 ms; a timeout is a hard error, not a PASS.
If ResumeThread fails, the function fails closed and drops its handle.
A worker-owned Arc reference may remain live until process termination
when a thread never runs. This rare failure path is not production-grade
resource recovery and must be resolved before exposing a general thread
service. No forced thread termination is used.

Next safe engineering step: independently authored synthetic PE32+
six-argument indirect IAT call with Win64 stack/register oracle and
a separately verified public process-thread API-set semantic mapping.
Keep guest title execution BLOCKED until each import and ownership
contract is verified.

Provenance: only independent original Rust source and Microsoft public
Win32 documentation. No GAME, R50, SDK, private code, shader or
reference repository byte sequence is copied.

Rollback: revert the single R266 integration commit after review of
the exact tree, and rerun native source-bound GitHub CI. Preserve the
original GAME, ref, dev, R50 and all team worktrees.
