# R252 — Native Windows CI requires R250 import evidence

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Class: INTEGRATION / CI CORRECTNESS
Base: e93b2b74a7205c5775686b538f9386a4888f5e00d3f6857890b7dbfd4c0c090d
Original change: a14d8b80105f1b23c25dd03b6b07e0461b53c1098ad5d45a0c53e2359f622c0d
Reconciled baseline: 84928fdec7db0a3bc4f871ba54f88469131aba4079d942c0ff707593a2a69a8d
Git format: SHA-256. No force update.

## Defect and first difference

The R234 Windows CI step executed `tests/import_bridge.rs` but checked R234 output markers only. Later R250 integration tests could be removed, skipped or have their named positive/negative evidence disappear without violating the native-job marker contract.

Test-first RED in `tests/source-policy.ps1 -SelfTest`:
`R252_R250_MARKER_FAIL_OPEN` when a required output marker was removed.
A second RED: `R252_NO_THROW_MARKER_CHECK_ACCEPTED` when the marker failure path was changed from throw to Write-Output.

## Scoped correction

`.github/workflows/ci.yml` now requires eight exact R250 output markers in the existing R234 native Windows step, including dual import, Win32 IAT, typed guest PID, and negative mutation witnesses.
`tests/source-policy.ps1` checks these markers and verifies the top-level PowerShell AST assignment, foreach, if-condition, and throw statement. Four named negative CI mutants are rejected. Older R222/R230/R233/R234/R235/R236/R237/R240 and newer R250 native CONTEXT/layout gates are retained.

## Owner Windows execution results

```text
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
```

SelfTest: `R252_R250_MARKER_NEGATIVES_PASS cases=4`.
Existing native R250 CI negative controls: `R250_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=6`.
Source policy after source reconciliation: `R211_TRACKED_TEXT_POLICY_PASS files=99` and `R211_HISTORY_PATH_INVENTORY_PASS paths=838`.
Full Rust tests, strict Clippy, format and build exited 0; four explicit hardware/fixture tests were ignored, not converted into passes.
R222 real native MSVC DLL/TLS and forwarded export differential: PASS; 2 explicitly invoked loader tests passed and scratch cleaned.
R250 actual Win64 SDK CONTEXT size: 1232 bytes; wrong-offset mutation rejected; scratch cleaned.
R240 owner physical GPU `adapter=10de:2882`: four exact 4096-byte D3D12 copy/fence/readback cycles, 16384 bytes total, first-byte mutation rejected, owned scratch cleaned.

Owner-provided PE32+ title executable input was classified read-only by existing R245 guard:
```text
R245_INPUT_BYTES=120181760
R245_IMPORT_DESCRIPTORS=68
R245_PACKAGE_PHYSICAL=7
R245_SYSTEM32_PHYSICAL=7
R245_APISET_UNRESOLVED=47
R245_MISSING_PHYSICAL=7
R245_INPUT_UNCHANGED=1
R245_TITLE_EXECUTED=0
R245_BOOT_GATE=BLOCKED
```

No title instructions, shader assets, protected game bytes or keys were executed, modified, committed or published. The first-hop test does not bind Xbox exports or validate transitively imported services.
This result is not game boot, shader translation, rendering, gameplay, FPS or title soak.

## Remaining gates

PR exact-head GitHub Actions and post-merge main Windows CI: NOT TESTED at this document snapshot.
Xbox title ABI/service contracts: BLOCKED.
GPU title command mapping, shader correctness, frame presentation and FPSBOX: NOT TESTED.
Game runtime long soak: NOT TESTED.
Production release/source provenance: BLOCKED.
Calendar completion: UNKNOWN; no evidence-based ETA can be inferred from synthetic fixtures.

## Rollback

This CI change is isolated to a Git branch and exact commits. Revert the integration commit after recording the current main HEAD; do not reset or force-push main. Preserve R50, GAME, reference material and all team worktrees.
