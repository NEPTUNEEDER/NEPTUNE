# R250 - Win64 RtlVirtualUnwind semantic differential

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base main: 3a7c3d45a978fb960e5d59ea2ea0822d0198ee16134b27f3b9cdbefa62ee7971
Branch: investigation/r250-virtual-unwind-20261202
Class: INVESTIGATION
Target: owner Windows x64, Rust 1.100.0 / MSVC x64 SDK, RTX 4060 for separate GPU regression
Production: BLOCKED

## First difference

The R249 21-byte, independently authored Win64 indirect host caller had a real
RUNTIME_FUNCTION table and valid RtlLookupFunctionEntry lifetime evidence.
It had NOT called RtlVirtualUnwind. A valid table lookup does not demonstrate
that the OS reconstructs caller RIP and RSP correctly.

Initial test-first RED: `cargo test --locked --offline --test import_bridge
r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1`
failed with exit 101 and R250_VIRTUAL_UNWIND_NOT_VERIFIED. Commit ce4971b.

GREEN: src/native_entry.rs calls the native Windows RtlVirtualUnwind API with
the exact registered R249 RUNTIME_FUNCTION, original RX 21-byte caller and
original RW UNWIND_INFO bytes 01 0E 01 00 0E 42 00 00.
No other code is made executable.

For three artificial CPU contexts on 16-byte-aligned owned stacks:

- Prolog, PC=code+10, before SUB RSP,40: pop sentinel from [RSP], restore
  RSP+8, require the exact expected caller RIP.
- Body, PC=code+14, at CALL RAX after SUB: undo 40-byte allocation, pop
  distinct sentinel from [RSP+40], restore RSP+48 and caller RIP.
- Epilog, PC=code+16, at ADD RSP,40 / RET: recover caller from the
  same distinct sentinel and restore RSP+48.

Each checks the actual RSP, RIP and null exception handler returned by the
OS. The code records a first-difference diagnostic with PC offset and
expected/actual registers on mismatch. RtlDeleteFunctionTable is performed
before releasing the private pages, including after a validation failure.
If removal fails, the code deliberately leaks the live table and allocation
rather than free OS-referenced memory.
No stack unwinding is *performed* by executing a throw; the contexts are
artificial and never resumed. No Xbox or title instructions execute.

## ABI layout independent check

The Windows SDK MSVC C++ oracle `tests/r250-win64-context-layout.cpp` asserts
actual sizeof(CONTEXT)=0x4d0, alignof(CONTEXT)=16,
ContextFlags offset=0x30, RSP=0x98, RIP=0xf8, sizeof(RUNTIME_FUNCTION)=12,
CONTEXT_CONTROL|CONTEXT_INTEGER flags=0x00100003. Strict /W4 /WX compiled
and ran on owner Windows with marker:

`R250_WIN64_CONTEXT_LAYOUT_PASS bytes=1232 flags=0x100003`

An independently compiled mutant assumes RSP offset 0xa0. MSVC rejects it
at static_assert with R250_MUTATED_CONTEXT_OFFSET_MUST_FAIL.
Marker: `R250_MUTATED_CONTEXT_OFFSET_REJECTED`.
Temporary compile artifacts are created under one invocation-owned TEMP
folder, and removed after the tool has exited.
Marker: `R250_OWNED_SCRATCH_CLEANED`.

## Reproduction on authorized Windows host

```powershell
cargo test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1
cargo test --locked --offline --test import_bridge -- --nocapture --test-threads=1
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
```

Observed owner Windows results: focused native R250 GREEN 1/1 exit 0,
`R250_NATIVE_VIRTUAL_UNWIND_PASS cases=3`; import_bridge 9/9 with 256
serial and 128 concurrent synthetic call lifetimes. Full default Rust test,
Rustfmt, strict Clippy, offline build, source-policy SelfTest and full repo
policy exited 0. CI architecture test-first RED returned exit 1 on removal
of R250 gate; GREEN rejects six removed/misplaced/disabled/missing-witness
controls, and validates top-level native invocation AST.

Independent R222 owner MSVC native DLL/TLS 2/2 with ordinal/forwarder PASS.
Independent R240 owner RTX 4060 physical D3D12 4x4096B copy/fence/readback
PASS, negative fence paths PASS. Neither test is game render or title GPU work.

Owner private GAME read-only boundary: existing 120181760-byte input was
passed to the freshly built NEPTUNE child. run-verified exited 2 with
R247_UNSUPPORTED_TITLE_NO_EXECUTION; run-import-verified exited 2 with
R248_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION. SHA-256 before/after matched.
The game was NOT executed. No private file/hash/bytes are committed.

Hosted exact-head PR/main GitHub Actions: NOT TESTED at documentation snapshot.
No actual exception dispatch, guest unwind, platform service HLE, GPU command
translation, shader lifting, gameplay, FPS, FPSBOX or game soak has been proven.

## Ownership, rollback and next safe boundary

No additional dependencies. R50/other worktrees/GAME/ref remain untouched.
Prior known-good main is `3a7c3d45`. Revert only R250 changes with reviewed
Git revert commits after checking upstream state; never reset unrelated work.

ETA to title gameplay: UNKNOWN. The unknown Xbox service/ABI mapping is still
an explicit execution blocker, not a missing performance optimization.
Next safe action: owner-authorized first-hop Xbox service/API contract mapping
from public documentation and independently authored fixtures, without
executing or publishing the private title until the first-hop contracts pass.
