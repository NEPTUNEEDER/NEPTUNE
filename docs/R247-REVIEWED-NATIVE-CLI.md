# R247 — Reviewed Win64 native execution CLI boundary

Snapshot: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Existing branch: investigation/r246-ci-early-control-transfer-20261202
Initial R246 head: 79acd49b2071acd1c0c2b67b8b865e0e9084e80685e38f15abeb217188811976
RED regression commit: 36b13ae90d33dcb8c90de049e38deaf271c787e0939889e18ca5d0f4ac8e4e14
GREEN implementation commit: 31148fa7b69c7a77617feec31e2043ceb8b1dc1090ea99766ac83a9b3dd31802

## Objective

Expose the *existing* R233 exactly verified synthetic PE Win64 leaf call
through the original neptune-pe CLI. Do not implement an unrestricted
title loader or execute the user's title file on the Windows host.

This closes one observable CLI-to-native-CPU seam without importing
legacy Victory source, game bytes or new dependencies.

## Provenance / protected state

R50, GAME, dev, github-workspace and all ref directories remain untouched.
The dev workspace has a separate Victory-derived game launcher implementation,
but its source has unreviewed inherited provenance and extensive local edits;
no files from it were moved into NEPTUNE. The main branch is unchanged.
The canonical source-provenance and independent-review gates remain active.

## Exact path and implementation

src/main.rs accepts 'run-verified <path>' only on Windows x86-64.
It opens a file for read, refuses lengths other than exactly 0x400
BEFORE reading executable contents, reads exactly 0x400 bytes into a
fixed stack allocation, and checks the file size again. It calls
the already-existing library function
native_entry::run_verified_synthetic_pe_entry(source, [20,2,3,5,7]).

The R233 library independently validates PE geometry, the absence of
import/reloc/TLS directories, the sole supported executable section,
exact 15-byte reviewed leaf code, and an all-zero unreviewed raw tail.
Only those fixed instructions pass into VirtualAlloc RW, copy,
VirtualProtect RX, FlushInstructionCache, native Windows x64 call,
then VirtualFree. No guest Xbox entrypoint, DLL lookup, shader
translation or graphics command is executed.

The independent scalar calculation:
(20 - 2) XOR 3 = 17; 17 + 5 - 7 = 15.
Positive process result must be 15, RW=4, RX=32, released=true.
Other values fail closed.

## RED before production code

Command:
```powershell
cargo test --locked --offline --test mapped_entry r247_cli_runs_only_exact_reviewed_synthetic_pe -- --nocapture --test-threads=1
```

Original observed result before implementation: test FAILED (cargo exit 101);
child exit Some(2) while positive asserted Some(0). No untrusted
code was executed. After implementation, the exact command PASS.

Test covers:
- positive: reviewed synthetic 1024-byte PE, real child process, Win64
  code result and W^X lifecycle; generated input unchanged
- negative: unrelated host PE executable rejected before any code
  can be executed; exit 2, R247_UNSUPPORTED_TITLE_NO_EXECUTION
- negative: one-byte machine-code mutation rejected; exit 2,
  R247_UNREVIEWED_ENTRY_NO_EXECUTION

Owner Windows focus result:
R247_CLI_NATIVE_SYNTHETIC_RED_GREEN_PASS negative=2 positive=1

## Owner title input negative boundary

Owner supplied exactly one game executable under GAME. On the
owner Windows machine, we ran the new NEPTUNE *CLI* against that file
without spawning or executing the game. The input size was 120181760
bytes, exceeding the 1024-byte reviewed synthetic acceptance boundary.
The CLI rejected it before reading the PE code or reaching native_entry.

Observed process exit 2, no stdout,
stderr: R247_UNSUPPORTED_TITLE_NO_EXECUTION.
Get-FileHash SHA-256 before and after were identical.
Local temporary process stdout/stderr files were removed.
No private title SHA, title filename, imported symbol, shader cache,
game bytes or derived title data is included in repository evidence.

The first PowerShell 5.1 wrapper attempt terminated on native stderr
as a NativeCommandError before after-hash/exit receipt capture.
This is not counted as a verified result. A separate bounded
Start-Process invocation verified exit=2 and input unchanged.

## Local verification

```powershell
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline --quiet -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
git diff --check
```

Owner Windows: each command above PASS after restoring Rustfmt,
with the original ignored owner-only hardware tests still ignored.
No new owner physical GPU test was run in R247; past R240 hardware
evidence remains past evidence.

## First difference and limits

DIVERGENCE STATUS: BLOCKED
EVENT: 1
SUBSYSTEM: CLI title execution
EXPECTED: lawful guest title entry under complete Xbox ABI/services and
          graphics runtime
ACTUAL: only the fixed, reviewed 15-byte synthetic Win64 leaf executes
FIRST DIFFERENCE: missing general guest loader and Xbox service bindings,
                  before a guest entrypoint is called
REPRO COMMAND: neptune-pe run-verified <owner-local title PE path>
ARTIFACT: owner-local process stderr, exit and SHA identity; no title data in Git
REGRESSION TEST: r247_cli_runs_only_exact_reviewed_synthetic_pe

Gameplay, frame presentation, graphics parity, frame times, game
residency/eviction, FPSBOX, long soak and title execution are NOT TESTED.
The fact that the exact host instruction set is x86-64 does not
establish operating-system, GDK or GPU binary compatibility.
Production release BLOCKED by missing compatibility functions and
unreviewed former source provenance. Calendar completion date UNKNOWN.

Next safe action: independently implement and validate an original,
bounded guest service-binding diagnostic before any general title
execution, using lawful public GDK contracts and synthetic fixtures.
No title jumps, no forced process termination, no source history
rewrite, no bypass of review or repository policy.

Rollback: reviewed revert of R247 CLI and regression commits on this
branch; rerun full source-bound CI. R246 baseline, R50 and user assets
remain the known-good restore boundaries.
