# R249 - Native Win64 dynamic unwind-table lifetime

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Source baseline: main 2b7e6f5c1c6b28354e0e94a4281946b984aa78a82bb5b7b5fed39a8111a95f52
Branch: investigation/r249-native-unwind-20261202
Class: INVESTIGATION
Target: physical owner Windows x64 / Rust 1.100.0 / MSVC ABI
Game boot, GPU rendering, FPS, gameplay soak: NOT TESTED
Production: BLOCKED

## First difference

The original 21-byte R234/R248 Win64 indirect host callback is a non-leaf
function: LEA R11; MOV RAX,[R11]; SUB RSP,0x28; CALL RAX;
ADD RSP,0x28; RET. It adjusts RSP and calls host code.
Before R249 it ran with no dynamically registered RUNTIME_FUNCTION.
Microsoft x64 convention requires unwind metadata for this class of frame.
The existing correct arithmetic result did not establish unwindability.

RED: a real CLI child was required to report native function-table
registration plus successful removal. On original main, test
r249_cli_has_live_unwind_metadata_and_removes_it_before_release
failed with R249_UNWIND_LOOKUP_NOT_VERIFIED, cargo exit 101.
Commit d9e9e16 stores the test-first witness.

## Bounded correction

src/native_entry.rs now uses the existing private two-page allocation:
- First 4096-byte page: only the original exact-verified 21-byte caller,
  written RW, then protected RX and flushed for instruction coherence.
- Second page: existing non-executable RW bound host IAT at RVA 0x1000,
  and original synthesized 8-byte UNWIND_INFO at RVA 0x1100.
- Metadata bytes: 01 0E 01 00 0E 42 00 00.
  Version=1, prolog size=14, 1 unwind code, no frame register.
  UWOP_ALLOC_SMALL with OpInfo 4 encodes exactly 40 bytes at code
  offset 14, matching the four-byte SUB RSP,0x28 at offsets 10..13.
- One boxed, stable RUNTIME_FUNCTION has BeginAddress=0,
  EndAddress=21, UnwindData=0x1100.
- RtlLookupFunctionEntry must return NULL before RtlAddFunctionTable.
  After registration it must return this exact table and image base.
  Only then can the fixed native indirect host call execute.
- RtlDeleteFunctionTable must succeed; a second lookup must return NULL
  before freeing the table or private code/data pages.
- If the OS cannot confirm deletion, the function returns an error
  and deliberately leaks those two private pages and the table rather
  than free memory that the OS may still reference.

No Windows title DLL resolution, general PE entry execution,
guest exception handler, title code, asset/shader access, or HLE
service dispatch is introduced. No external dependencies.

## Owner Windows reproducible commands

Run inside the R249 worktree:

```powershell
cargo test --locked --offline --test import_bridge r249_cli_has_live_unwind_metadata_and_removes_it_before_release -- --nocapture --test-threads=1
cargo test --locked --offline --test import_bridge -- --nocapture --test-threads=1
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
```

Observed:
- R249 focused child GREEN 1/1, exit 0, marker
  R249_NATIVE_UNWIND_REGISTRATION_PASS.
- Full import_bridge 8/8, exit 0, with 256 serial lifetimes and
  128 calls from 4 concurrent workers checking registration/removal.
- Full Cargo suite exit 0. The ordinary suite ignores 2 owner-only
  R222 DLL cases and 1 R237 physical snapshot; not counted as PASS.
- Rustfmt, strict Clippy, build, source-policy SelfTest and RepoRoot
  all exit 0.
- Separate owner R222 native MSVC DLL/TLS test 2/2 PASS, exit 0,
  R222_REAL_WINDOWS_LOADER_DIFFERENTIAL_PASS.
- Owner RTX 4060 R240 real D3D12 copy + fence + readback 4/4,
  4096 bytes each, 16384 total, exit 0,
  R240_OWNER_PHYSICAL_D3D12_PASS.
- The R240 non-local DXGI usage does not return to the first
  reading every iteration; no universal reclamation claim.
- GAME was NOT run by R249. Previous R247/R248 owner's real title
  size gate deliberately returned exit 2. This still does not
  constitute title execution or gameplay.
- Hosted branch/main source-bound CI: NOT TESTED at this local stage.

## Limits and next boundary

Function table presence, table identity and teardown were observed
through Windows APIs on the owner machine. This does NOT prove
RtlVirtualUnwind accurately reconstructs a suspended non-leaf
machine frame or that exceptions can cross it. That requires
a separate synthetic controlled-context differential.

R50 and legacy dev/source worktrees were not changed. The public
repository contains only independently authored synthetic instructions.
Inherited source provenance and production release remain BLOCKED.
Rollback before merge: revert only 2d99153 on this isolated branch,
then rerun all focused/full/native regressions. No reset of unrelated
branches and no force push. ETA to gameplay: UNKNOWN.

Next safe action: R250 - compare RtlVirtualUnwind of this exact
synthetic frame against a controlled Win64 stack-state oracle,
without throwing or routing an exception through arbitrary title code.
