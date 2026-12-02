# R230 — Fixed native x64 entry boundary

Classification: INVESTIGATION. Synthetic execution PASS on owner's physical Windows x86-64 machine. Actual title execution NOT TESTED. GitHub PR #30 and post-merge main CI both PASS on exact source. Production release BLOCKED.
Date: 2026-12-02
Base: NEPTUNEEDER/NEPTUNE main 0e38ce71e3e00bf14af27076beb06c9a3910d6e556395e5c7f866f9ea1e4aec8
Scope: src/native_entry.rs, src/lib.rs, tests/native_entry.rs, required Windows CI step and source-policy negative controls

## Objective and boundary

Introduce one independently authored, *fixed-code* AMD64 execution seam. It can execute neither a PE image nor caller-provided code. Never load assets, symbols, relocations or guest imports into executable memory. Do not claim Xbox ABI, native title execution, gameplay, frames or FPS.

This separates a physical Win64 machine/OS test from the existing data-only PE image mapper. It does not replace or weaken R222's MSVC DLL/TLS differential.

## Inspected source and reference contract

- tests/r222-native-loader.c and tests/r222-native-loader.ps1: actual Windows loader oracle, separate from R230.
- src/image_map.rs, src/pe_directories.rs, src/lib.rs, tests/cli.rs, .github/workflows/ci.yml, tests/source-policy.ps1.
- Microsoft Win64 x64 calling convention: first four u32 arguments in RCX/RDX/R8/R9, fifth at [RSP+0x28] on entry; caller reserves 32-byte shadow space.
- Microsoft VirtualAlloc/VirtualProtect/VirtualQuery/VirtualFree and FlushInstructionCache: private page lifecycle, state readback, cache synchronization.
- No private GAME payload, leaked SDK, inherited code or R50 executable was linked, executed or published for R230.

## Exact synthetic machine bytes

```text
8B C1             mov eax,ecx
2B C2             sub eax,edx
44 31 C0          xor eax,r8d
41 03 C1          add eax,r9d
2B 44 24 28       sub eax,dword ptr [rsp+0x28]
C3                ret
```

Scalar oracle: `((a-b) XOR c)+d-e` in modulo-2^32 arithmetic. Four representative argument tuples include wraparound. Byte mutation `2B C2` to `03 C2` changes subtraction to addition; the independent oracle detects first output difference.

A second fixed leaf `48 89 E0 83 E0 0F C3` returns `RSP & 15`. Measured caller contract is 8 on entry. Both leaf functions leave RSP and nonvolatile registers unchanged and perform no calls. They do not require an unwind frame.

## Allocation ownership and invariants

1. `VirtualAlloc(nullptr, length, MEM_COMMIT|MEM_RESERVE, PAGE_READWRITE)` creates a private owned page.
2. `VirtualQuery` checks that the committed region belongs to this allocation and is PAGE_READWRITE.
3. Copy **only** internal reviewed fixture bytes; do not accept file bytes, pointer arguments or external executable contents.
4. `VirtualProtect(..., PAGE_EXECUTE_READ, &previous)` transitions this region; require previous PAGE_READWRITE and query back PAGE_EXECUTE_READ. No RWX transition.
5. `FlushInstructionCache(GetCurrentProcess(), address, length)` must succeed.
6. Invoke through `unsafe extern "system" fn(u32,u32,u32,u32,u32)->u32`; compare returned value against independent scalar oracle.
7. `VirtualFree(base, 0, MEM_RELEASE)` must succeed before reporting PASS. Drop performs best-effort cleanup on earlier errors and reports no false success.

Limits: one page per call, statically fixed code size (15/7 bytes), no arbitrary guest execution. This is an experimental mechanism, not a general sandbox. A direct call to untrusted guest bytes is explicitly out of scope.

## Reproduction: owner physical Windows

```powershell
cargo test --locked --offline --test native_entry -- --nocapture --test-threads=1
cargo test --locked --offline --lib native_entry::tests::one_opcode_mutant_reaches_first_difference_not_same_answer -- --nocapture --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
```

Observed owner-local: test/native-entry 4/4 PASS including 4,096 repeated allocation/protection/execution/release cycles; internal one-opcode mutant PASS (different machine result); full ordinary Rust 70/70 PASS before R228 reconciliation, 86 nonignored Rust tests PASS on R228+R230 merged source; 2 prior R222 native DLL tests intentionally ignored by ordinary cargo test but explicitly rerun 2/2 PASS; strict Clippy/Rustfmt/build PASS. Separate native R222 script is required to run those two ignored tests and must be checked independently.

## RED evidence

- Commit 8e711ae4946f39ffe840f6f77b05ddec165e6ddd5f3de08f41b387a91de5918b: test had unresolved `neptune_pe::native_entry` (compiler E0432, exit 101).
- Commit 53ffa5672fd1d7f5ac9f04700b6921cf1b567843ece3aed570a6d8e5bc4c5217: source-policy introduced two required R230 workflow controls before workflow change. Owner machine SelfTest initially rejected eight removal mutants; after R228 source reconciliation, it rejects nine; actual source-policy fails with `R211_NATIVE_CI_INCOMPLETE ... R230 native x64 machine code differential` exit 1 until workflow execution is added.
- The correction adds an explicit Windows R230 step with mandatory observed output markers for four-argument-register/fifth-stack-argument, stack alignment, scalar argument-order negative, 4,096 private-page lifetime cycles, and one-opcode native mutant.

## GitHub exact-source integration evidence

- Exact PR #30 source: c9caae65a2e00df54f8981125ef845c10261aba1e2ee928d59cf07e9c7109e1e, reconciled R228 import scan and R230 machine execution with both merge parents preserved before squash.
- PR Actions: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46778260968 — publication-policy and windows-native completed SUCCESS; decoded raw logs include nine negative removal controls, R228 bounded import scan, R222 MSVC native loader differential, R230 original AMD64 code execution, 4,096 page lifetime iterations, stack alignment and opcode mutant, and native EXE smoke.
- Main squash commit: bda2a25101f6912abb31950f2352f9d9bd6fd13d6a631644c30b94176454df5e.
- Post-merge main Actions: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46778574641 — publication-policy SUCCESS and windows-native SUCCESS for exact main SHA, not reused PR evidence. Decoded logs include R230_REAL_WIN64_MACHINE_CODE_PASS and R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9 plus R222, R228 and original executable smoke.
- R50 known-good executable SHA-256 was read again on owner Windows host and matched the previous checkpoint: FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A.
- Owner-local private-title import metadata preflight is not a title-execution or gameplay receipt. Private module names, title content and identifying hashes are not published to this repository. No independent human review is asserted.

## Risks and blockers

- Windows x64 compiler ABI and page state are measured. Xbox process ABI, PEB/TEB, loader lock, TLS startup, imports, native exceptions, stack unwinding, SIMD callee-save, large guest mapping and multi-thread shutdown are NOT TESTED.
- No game entry point, GPU renderer, shader translation, frames, FPS, F1 HUD or gameplay/soak evidence.
- A fixed 15-byte original probe is not a dynamic recompiler, Xbox image loader, or a promise that instructions from arbitrary title files are safe.
- Running unknown executables is not authorized by this fixture.
- Historic source rights/provenance migration and production release remain BLOCKED.
- Completion date UNKNOWN, pending real native title bootstrap, physical GPU correctness, gameplay and soak.

Rollback: before merge, discard this isolated investigation branch and keep existing main/R50 unchanged. After merge, review revert of the R230 squash commit, followed by new exact-source Windows CI. No force-push.

Official references:
- https://learn.microsoft.com/en-us/cpp/build/x64-calling-convention
- https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-virtualalloc
- https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-virtualprotect
- https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-virtualquery
- https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-flushinstructioncache
