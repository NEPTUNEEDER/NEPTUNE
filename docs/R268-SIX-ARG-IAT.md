# R268 - Exact synthetic PE32+ six-argument indirect IAT

Date: 2026-12-02
Target: NEPTUNEEDER/NEPTUNE, Windows x86-64, rustc 1.100.0
Initial base: a03df2e61b4306f3fe9342ce3cd1bf5046231ecd2dd39351cc628204310cf3e5
Classification: HOST-ONLY SYNTHETIC ABI EXECUTION. NOT title execution.

## First difference

R234 already proved an original two-argument PE32+ indirect IAT callback.
R266 proved host Win32 CreateThread six-argument calling convention through
compiler-generated Rust host calls. Neither proved that a six-argument,
indirect machine-code call could forward both stack arguments correctly.

R268 adds exactly one original 41-byte Win64 nested caller. Its input
is a byte-exact original 1536-byte two-section PE32+ fixture only.
The verified, data-only PE mapper checks image and IAT bytes.
One private allocation holds an RX instruction page and a separate RW
IAT/unwind page. The source file never becomes executable.
One owned extern "system" Rust callback has the same six DWORD arguments.
No dynamic host DLL search or guest-provided pointer is possible.

Entry argument locations: RCX, RDX, R8, R9, [RSP+0x28], [RSP+0x30].
After SUB RSP,0x38, original arguments five and six are at
[RSP+0x60] and [RSP+0x68]. The fixed caller copies their lower DWORDs
to the nested Win64 call slots [RSP+0x20] and [RSP+0x28].
R10/R11/RAX are volatile. RSP is restored on return.
The existing Win64 unwind registration/check/teardown path is reused
with the 56-byte stack allocation record, no replacement subsystem.

## Test-first evidence (owner native Windows)

Initial test source had one Rust type-annotation defect (E0689), corrected
before producing behavioral RED evidence. Initial scalar oracle was
blind to one swap; rotation weights were corrected and all 6 per-slot
mutations and 5 adjacent swaps now produce distinct expected answers.

RED commit: abc6ade6b4ab3591334c108c509534cdac8105c488947393202ab181222461de
RED compiled and executed, exit code 101: 2 PASS, 2 FAIL at
R268_UNIMPLEMENTED. This is behavioral RED after compiler errors resolved.

GREEN original exact test command:
cargo test --locked --offline --test r268_six_iat -- --nocapture --test-threads=1

Observed:
R268_SIX_ARGUMENT_IAT_NATIVE_PASS cases=5
R268_ARG_MUTATION_ORACLE_PASS changes=6 swaps=5
R268_EXACT_SOURCE_NEGATIVE_PASS cases=9
R268_IAT_LIFETIME_PASS iterations=64
Result: 4 passed, 0 failed, 0 ignored, exit 0.

Exact source negatives: opcode, RIP displacement, import symbol, module
name, initial IAT thunk, import descriptor, raw executable tail,
truncated source, and writable-executable section mutation.
Each is rejected before invoking the host callback.

First complete local regression:
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

All exited 0 on owner Windows in isolated R268 checkout. The required
GitHub Windows-native step checks four exact witness markers and exit
status. Nine deleted/disabled/throw/witness mutants in source policy
were rejected. Hosted CI status is separate; see PR once published.

## Limitations and rollback

The result is NOT an Xbox guest-service ABI contract, guest import
binding, GTA VI executable entry, D3D12 game rendering, FPS or gameplay.
It executes only the fixed original 41-byte synthetic caller with an
owned process-local Rust callback. Historical R267 owner GAME
run-verified exit 2 and guest ABI verified=0 are not changed by R268.
Title boot and release BLOCKED. Gameplay, FPS and title soak NOT TESTED.

No GAME/ref/R50/VIctory/GDK/title bytes copied or modified.
Do not merge away other team worktrees. Roll back the R268 feature
commits by reviewed revert and rerun exact-source Windows CI.
