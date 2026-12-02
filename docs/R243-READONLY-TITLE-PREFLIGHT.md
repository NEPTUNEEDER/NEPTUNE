# R243 — Read-only PE title preflight

Status: INVESTIGATION
Base: NEPTUNEEDER/NEPTUNE main 6363be7a5c94a1cdd7f39348073f524ae95d7ae64516ca4e7bf93f4f6ff82fbc
Scope: tools/title-preflight.ps1 and tests/title_preflight.rs.
No proprietary title, game-derived code, imported DLL names, or assets are checked in.

## Contract

The script accepts an owner-supplied local PE path and an optional expected SHA-256.
It never invokes that PE. It executes only the explicit NEPTUNE CLI, in three
read-only modes: --version, inspect and imports. It rejects missing, reparse
point, too-small and over-512 MiB inputs. The same original input is hashed
before and after both inspections; length and hash must match. Imported DLL
names are not forwarded to the summary, only the independently counted total.
Unexpected CLI output or exits fail closed. There are no file writes.

Expected input is an owner-authorized binary. This tool does not establish
rights, signature trust, loader compatibility, Xbox service coverage or game
execution. A file changed and restored between observations can evade two
hash checks; the tool cannot create an atomic snapshot of an externally owned
file. Do not run it against untrusted links or concurrently mutable inputs.

## Commands

On Windows with pwsh and the repo's native Rust toolchain:

```powershell
cargo build --locked --offline
cargo test --locked --offline --test title_preflight -- --test-threads=1
pwsh -NoProfile -NonInteractive -File ./tools/title-preflight.ps1 -RepoRoot . -TargetFile ./target/debug/neptune-pe.exe
```

For owner-local source provenance, explicitly bind a privately held input hash:

```powershell
pwsh -NoProfile -NonInteractive -File ./tools/title-preflight.ps1 -RepoRoot . -TargetFile '<authorized local PE path>' -ExpectedSha256 '<64 hex characters>'
```

The input path and content remain local. Keep any real-title logs private.

## Owner Windows results at implementation stage

- Test-first RED: 4/4 tests failed with no script available, Rust exit 101.
- First implementation: 3/4 tests passed; negative non-PE fixture was smaller
  than the intentionally enforced minimum 512 bytes and therefore did not
  reach the parser. The fixture was corrected, not the size limit.
- GREEN: 4/4 focused Windows tests passed, exit 0.
- Existing NEPTUNE inspector returned inspect/imports exit 0 for an
  owner-supplied large AMD64 PE32+ file. The file's before/after SHA-256
  remained identical and module count was cross-checked. The script printed
  R243_PREFLIGHT_PASS and exit 0. No title bytes or imported names are included
  in this document. No game executable was started.

## Negative and regression coverage

1. Valid native PE returns exact inspected and import-count witnesses.
2. Wrong expected SHA-256 fails with R243_EXPECTED_SHA256_MISMATCH.
3. An existing non-PE file larger than 512 bytes fails at the inspector.
4. A missing input fails before any CLI invocation.

Not exercised: concurrent mutation races, reparse-point fixtures, huge input
fuzzing, alternate Windows versions, physical gameplay or long-session soak.

## Boundary

R243 is an input identity and static-format evidence gate. R230's synthetic
native execution, R237's CPU admission and R240's physical D3D12 fixture do
not form an Xbox title runtime merely by passing individually.

Gameplay/rendering/FPS: NOT TESTED
Production release: BLOCKED
Completion deadline: UNKNOWN
Rollback: reviewed revert of the R243 code and documents followed by fresh
source-bound CI; do not reset another developer's branch or remove R50/GAME.
