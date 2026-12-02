# R242 — Native CI early-success control-transfer rejection

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Baseline main: 8d937c1ba23c4e978e99853d384f4bd5a4037c81a0fe12762521477225661ed6
Worktree: D:\Projects\NEPTUNE\investigation\NEPTUNE-R242-CI-AST-20261202
Owned files: tests/source-policy.ps1, this evidence note, README.md, docs/ENGINEERING-TIMELINE.md

## Objective and first observable divergence

Mandatory Windows native CI step validation checked that the exact command was present
under an enabled named step. That is not proof that the command or later assertions
execute. On current main, an unconditional `exit 0` inserted before R236 invocation
was accepted by the static source-policy checker.

DIVERGENCE STATUS: FAIL (original)
EVENT: 1
SUBSYSTEM: tests/source-policy.ps1 / Assert-NativeCi
EXPECTED: an early success transfer prevents mandatory assertions and must be rejected
ACTUAL: original source-policy accepted it as an executable native step
FIRST DIFFERENCE: R236 named run block, before `$observedDxgi = @(& pwsh ...)`
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
ARTIFACT: owner Windows command output; exact test-first source commit 016e778
REGRESSION TEST: R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED

Test-first RED: exit 1, R242_NATIVE_CONTROL_TRANSFER_ACCEPTED case=before-exit.
The initial outer Windows PowerShell 5.1 wrapper also promoted native stderr
to an exception before recording the real exit. A revised read-only harness
used Continue for the expected failure and observed pwsh exit 1 explicitly.
The wrapper error is not counted as the product RED.

## Bounded repair

Use the built-in PowerShell Parser on each mandatory differential step's
actual indented `run: |` script. Reject AST ExitStatementAst or ReturnStatementAst
at any nesting level, including single-line conditionals and semicolon chains.
Also fail closed on syntax errors in the parsed block. Preserve the original
named-step command binding and R235/R236/R237/R240 controls.

No new dependency, YAML parser, performance optimization, SDK or runtime subsystem.
The R228 independent negative CLI test's deliberate `exit 0` remains outside
these mandatory differential blocks and is untouched.

Seven adversarial controls:
- `exit 0` before required invocation
- nested `if ($true) { exit 0 }` before invocation
- `$null = 1; exit 0` on a single line
- bare `return` before invocation
- nested `if ($true) { return }` before invocation
- `exit 0` after required command, before assertions
- conditional `exit 0` after command

One positive control: string literal containing "exit 0" and "return"
must not be classified as executable control flow.

## Owner Windows observed outcomes

Test source commit: 016e7783c28fbb878f2583e25f7fa4c47b101c1a3be7fd7abab19f3f59bc351e
Fix source commit: 2419f04851f1e81d8ebe8514c13687c056ed6fdba172a771ada40ea3391bb461

```powershell
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
```

GREEN: seven mutants rejected, one literal positive accepted, SelfTest exit 0.
Tracked-text/history and actual CI workflow check exit 0.
Full Rust test result: 102 passed, 0 failed, with 4 explicitly ignored.
Rustfmt, strict Clippy and native build: exit 0 on owner Windows Rust 1.100.0.
Owner physical RTX 4060 R240 unchanged fixture: 4 x 4096 bytes readback
match independent scalar pattern, fences completed 1..4 before owners release,
device and scratch teardown completed; process exit 0. This is not renderer
execution or residence/eviction API verification.

Actual user-supplied GAME executable was opened read-only by built `neptune-pe`:
PE32+ AMD64 header, import enumeration 68 modules, both commands exit 0.
Original file SHA-256 and size exactly unchanged before/after.
Current `neptune-pe` supports only inspect/imports/version/help. No title
entry executed and no game data or imports copied to public source.

## Failure boundary and limitations

This is a syntactic PowerShell AST fail-closed contract for `exit` and
`return` in the mandatory native run blocks, NOT complete control-flow
verification. Dynamic invocation, unrelated actions, arbitrary YAML semantics
and other ways to suppress command execution are not proved safe.
Conservative AST rejection can reject an unreachable `return`, by design.

GitHub PR exact-head and post-main CI must be observed separately. Do not
infer them from owner-local results. R238 PR #47 contains a narrower three-case
regex repair but has not been merged at the original source snapshot; this
change was implemented on current main in an isolated worktree, not on its
head branch.

Protected R50 SHA-256:
FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A
No writes/deletes to R50, GAME, dev, github-workspace, R238, or reference notes.

Runtime classification: INVESTIGATION.
Game boot, gameplay, frame presentation, shader translation, actual residency,
FPSBOX, long soak and cross-hardware parity: NOT TESTED.
Production release and inherited-source provenance: BLOCKED.
Completion date: UNKNOWN.

Rollback: reviewed revert of R242 tests/source-policy.ps1 changes on the
isolated branch, restore main@8d937c1; R50 and protected folders unaffected.
