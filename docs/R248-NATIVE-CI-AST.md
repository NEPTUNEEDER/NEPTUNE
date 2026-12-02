# R248 — Native CI PowerShell AST reachability

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Base main: f7ebd0f1ba607526f8209afba15c8936ddb1cf594d64332f4a46df62ac22d90a
Target: Windows x86-64, PowerShell 7, Rust 1.100.0
Title boot: BLOCKED
Gameplay / title rendering / FPS / game long soak: NOT TESTED
Production: BLOCKED; former inherited runtime provenance remains unresolved
Completion date: UNKNOWN

## First difference

The baseline tests/source-policy.ps1 required a named native Windows CI
step and an exact source-text command but did not reject a PowerShell bare
break before the mandatory command. A CI step can therefore exit without
executing its required check. Syntactic presence is not execution.

Owner Windows RED commit 20e0ab4 added an actual injected native CI
break-before-command negative. Running:
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
observed R248_NATIVE_BREAK_FAIL_OPEN and a terminating exception. This is a
deliberately failing regression, not a successful CI invocation.

## Narrow correction

Commit 7d9c2f4 uses the already independently authored tests/source-policy.ps1
AST control-flow guard from new-repository PR #63. On current main the
difference is confined to 131 added lines of that single file.
No CI workflow, game code, binary, runtime Rust, SDK or protected artifact
was modified. This supersedes the one-case R248 RED fixture with broader
direct source-policy self-tests:
- R242 exit/return, including nested and after-command: seven negatives;
  literal text positive control: one
- R244 required native command must be one direct top-level assignment:
  three negatives and one positive
- R246 break/continue, nested and before/after command:
  six negatives and one literal text positive control
- R244 GPU marker removal/movement negatives: two remain intact

## Fresh local observations

On owner Windows, the revised SelfTest and RepoRoot policy checks passed.
RepoRoot reported tracked text files=80 and historical paths=483.
Full offline cargo test -- --test-threads=1 exited 0, with four
owner-fixture dependent tests ignored by that ordinary test command.
cargo fmt --check, strict clippy and cargo build all exited 0.
R222 real MSVC DLL/TLS differential explicitly ran 2/2 PASS.
R240 RTX 4060 physical D3D12 copy/readback explicitly ran 4/4 with
4096 bytes per loop, observed fence 1..4, and byte-127 mutation rejection.
R244 four native failure injection exits 54 and one safe-release control
remained PASS. The GPU fixture never executes title GPU commands.

Source-bound hosted CI and post-merge main CI must be recorded only after
the exact revisions and raw job logs have been checked. Local PASS does not
imply hosted PASS.

## Limits

This is a conservative AST syntactic gate on selected required PowerShell
steps, not a complete PowerShell/YAML semantic or path-reachability proof.
Other control-flow constructs and external process effects are not proven.
The current game executable was not launched. No Xbox service ABI loader,
D3D12.x command lowering, shader ISA translator, title frame presenter,
game FPS, or game long soak was exercised by R248.

## Rollback

Before main integration, abandon the isolated R248 branch. After integration,
revert only the R248 squash commit on a new branch and re-run exact-source
Windows CI. Keep R247 title admission, private GAME, old legacy worktrees,
and R50 checkpoint unchanged.

NEXT SAFE ACTION: integrate R248 to main only after exact-head hosted CI
shows the expected AST negatives and source-binding receipt.
