# R268 — Original synthetic PE Win64 six-argument IAT bridge

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Parent source: a03df2e61b4306f3fe9342ce3cd1bf5046231ecd2dd39351cc628204310cf3e5
Branch: investigation/r268-six-arg-iat-20261202
Host: owner Windows x86-64
Scope: original synthetic PE32+ and host callback only
Title execution: BLOCKED
Gameplay, frame rendering, FPS, title soak: NOT TESTED
Release: BLOCKED

## Gap closed

R266 proved the public Win32 CreateThread six-parameter function ABI
using a compiler-emitted host call and an owned in-process callback.
That does not prove a guest PE can forward six full-width parameters
through its imported function pointer, including the two stack arguments.

R268 makes exactly one independently authored fixed PE32+ caller
execute on owner Windows. It passes six u64 arguments to an exact
in-process Rust extern "system" callback through a privately bound IAT
slot. It does not call CreateThread and does not implement an Xbox
thread service or title loader.

## Machine bytes and address geometry

The admitted source is one byte-exact 0x600-byte PE fixture derived
from NEPTUNE's existing original synthetic import fixture, with an
independently authored 38-byte caller and a single fixed import name.

Target Windows x64:
- RCX, RDX, R8 and R9 preserve the first four u64 arguments
- caller entry RSP mod 16 = 8, sub RSP, 0x38 aligns the next call
- original stack arguments [RSP+0x28] and [RSP+0x30] move to
  [new RSP+0x20] and [new RSP+0x28]
- RIP-relative MOV RAX,[RIP+0xFE1] at byte 24 resolves the
  private 8-byte IAT slot on page 2 (code base + 0x1000)
- call rax dispatches only to r268_owned_six_u64
- add RSP,0x38 and ret restore the caller stack

The IAT contains only an owned function pointer. All six arguments
are tested at the full 64-bit width. The callback returns an unsigned
wrapping weighted sum (3, 5, 7, 11, 13, 17). A scalar test oracle
computes the result independently from the machine instruction stream.

## Admissibility and ownership

The byte-exact fixture, PE32+ headers, one module/one named import,
bounded directory scanner, data-only PE mapper, code and source IAT
are checked before any executable allocation. One-byte mutations in
code, IAT, thunk, import name, directory, entry RVA and section flags
are rejected.

VirtualAlloc creates two private 4096-byte RW pages. Code is copied
once and set to PAGE_EXECUTE_READ (0x20); the IAT/unwind page stays
PAGE_READWRITE (0x04). VirtualQuery verifies allocation identity,
state and protections. FlushInstructionCache runs before execute.
The registered x64 function table records a 56-byte prolog stack
allocation with UWOP_ALLOC_SMALL. RtlVirtualUnwind verifies positions
in prolog, body and epilog using owned synthetic stack contexts.
The function table is removed and checked absent before VirtualFree.

If unregistering the unwind table fails, ownership is intentionally
leaked rather than free code/data which Windows might still reference.
No successful result is emitted for that error. This is not a general
guest-code lifecycle design or a proof of production fault recovery.

## Owner Windows verification

Test-first RED, after defining the fixed fixture but before execution:
cargo test --locked --offline --test six_arg_import -- --nocapture --test-threads=1
Result: 1 PASS, 2 FAIL at R268_UNIMPLEMENTED.

After implementation, the identical targeted command:
R268_SIX_ARG_IAT_NATIVE_PASS cases=10
R268_SIX_ARG_MUTANTS_REJECTED cases=12
R268_SIX_ARG_LIFETIME_PASS iterations=32
Result: 3 PASS, 0 FAIL.

Full branch verification:
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
git diff --check

All commands exited 0 on owner Windows. The source-policy suite additionally
emitted R268_NATIVE_CI_NEGATIVES_PASS cases=8 after removing required
commands, test markers, throw/success guard and disabling the native step.
Some pre-existing hardware-dependent or owner-only test cases are ignored
by Cargo; none are promoted to PASS on this evidence.

The R268 step in .github/workflows/ci.yml is required under windows-native.
Its child exit code and three exact distinct markers are checked, with
top-level fail-closed PowerShell AST enforcement and negative controls.
Hosted GitHub exact-commit CI must still be observed after publication.

## Limits and rollback

This is actual execution of synthetic x86-64 on the owner's Windows
machine, not simulation or static inspection. It is not game code.
No guest title entry, Xbox ABI CreateThread mapping, TLS/exception
semantics, GPU game rendering, gameplay or frame rate was exercised.
R267 documentation branch, GAME, R50, ref, dev, private game data and
older worktrees were not modified.

Rollback: revert only R268 commits after identifying the exact source
and rerun all mandatory Windows CI; preserve historical RED tests and
the protected known-good artifacts. No forced push to main.
