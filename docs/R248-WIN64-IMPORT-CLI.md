# R248 — Native Win64 import CLI differential

Snapshot: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Branch: investigation/r246-ci-early-control-transfer-20261202
Initial HEAD: c280c83e06496fa26b739db834f4966c1a5c8fe659df0a72a50ae67feb7c5ee1

## Scope

Expose the original R234 exact-byte PE import bridge through the already
existing neptune-pe CLI. Not a guest title loader. Zero new crates.
No inherited Victory implementation, third-party executable or GDK
material is introduced. Never load a DLL from the title or execute
guest code.

New subcommand (Windows AMD64 only):
```
neptune-pe run-import-verified <path> <a> <b>
```

The command requires exactly one 1536-byte original R234 PE fixture,
the complete byte-for-byte verified source in native_entry, and two
strict decimal u32 input arguments. The library internally verifies
the PE layout, import descriptor, DLL identity, thunk names, private
page mapping and original 21-byte indirect-call code before execution.
The executable copy is a known original code sequence on a private
RW-to-RX page. The IAT and host-owned callback address stay in RW
non-executable memory. The native Win64 caller uses shadow space
and restores RSP before return. The host callback returns a wrapping
u32 subtraction.

Value oracle: a.wrapping_sub(b). Verified report:
code_before=4 (RW), code_after=32 (RX), data_after=4 (RW),
bound_iat=true, released=true.
No arbitrary guest input is made executable.

## RED / GREEN

Test-first fixture appended to tests/import_bridge.rs before source
implementation. Exact command:

```powershell
cargo test --locked --offline --test import_bridge r248_cli_import_boundary_runs_only_reviewed_win64_service -- --nocapture --test-threads=1
```

RED: cargo exit=101; first child exited Some(2), expected Some(0).
GREEN: R248_CLI_WIN64_IMPORT_ABI_PASS cases=6 negatives=4.

Six input pairs cover 0, 1, u32::MAX, wraparound and mixed-width
bit patterns; four negatives cover large unrelated PE, u32 overflow,
mutated import DLL identity, and changed caller opcode. The test
also checks the positive fixture remains byte-for-byte identical.

Commits before merge:
62308c90f44334ad9aeb1fb9791707f45a2958c6369f6cbcefa2316560c2077c
b45096257c591a732bc9997b9aee52663cec1fb6bd488313e33478d375c3404b

Current main moved independently to:
f7ebd0f1ba607526f8209afba15c8936ddb1cf594d64332f4a46df62ac22d90a

Merge-tree found exactly three conflicts:
README.md, docs/ENGINEERING-TIMELINE.md, src/main.rs.
Both evidence histories were preserved; dispatch retains inspect,
imports, symbols, run-verified and run-import-verified. No rename,
history reset, force push or teammate workspace mutation.
Merge commit e27748c939c52c926facaf6b20d128c482c3683a09f95f4f21c09d27bb542035
has two explicit parents.

## Reproduction and verification

```powershell
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline --quiet -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
git diff --check
```

Observed owner Windows all PASS, including full Rust suite and
PowerShell source policy, on the reconciled R248/main merged source.
The owner-only ignored hardware tests were not counted as PASS.

Owner local private game file probe:
the new neptune-pe command was invoked with the GAME input file.
It exited 2 and emitted
R248_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION.
Input SHA-256 matched before/after, no game process was launched,
stdout empty, and private temporary logs were cleaned.
The game itself was never executed, and no user game bytes,
file names, import names, shader cache or proprietary hashes were
committed.

DIVERGENCE STATUS: BLOCKED
EVENT: 1
SUBSYSTEM: Guest title entry / host service binding
EXPECTED: authenticated service/export resolution before guest dispatch
ACTUAL: the 1536-byte fixed synthetic acceptance gate rejects the title
FIRST DIFFERENCE: R248_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION
REPRO COMMAND: neptune-pe run-import-verified <owner-local-title-path> 1 2
ARTIFACT: owner-local exit code and before/after SHA comparison
REGRESSION TEST: r248_cli_import_boundary_runs_only_reviewed_win64_service

No game boot, Xbox service layer, D3D12.x command translation, shader
translation, residency manager, frame presentation, FPSBOX, frame
time or soak was established by this milestone. Production release
BLOCKED; old inherited source provenance BLOCKED; completion date
UNKNOWN.

The owner waived optional independent peer review for this branch
on 2026-12-02. This is not a waiver of enforced GitHub repository
rules, the source provenance policy, native CI gates or rights limits.
Any attempted merge must still show exact-source hosted CI and
post-merge main verification. No release compatibility claim.

Rollback: reviewed git revert of R248 test, implementation, and
merge commits as applicable. Re-run full exact-source tests.
Do not reset R50, GAME, dev, ref or teammate worktrees.
