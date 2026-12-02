# R283 — Combined main and prior DXIL cache CI

Date: 2026-12-03. Class: INTEGRATION.
Main: 654631d3a8a44f6f7a617d22fe7133df08085c9cf723cb7ee1827dfa8450cf39.
PR #137: 014c5bdbb19d1bbc98ff15626d24cf13fa9be1b1287fb51462c23081a4ef4101.

Preserve main's original Win64 import metadata, execution code and tests.
Integrate R272 preprocessor fail-closed, R279 forged matching SHA-256
manifest with invalid DXBC magic and R280 forged matching-digest DXBC
container-size rejection. Native CI and source-policy now require
the exact witness markers. The merge retains both parent histories.

Prior hosted PR CI 46940282997 succeeded at 014c5bd.
Prior main push CI 46940610463 succeeded at 654631d.
Neither establishes this combined source passed CI.
Physical GPU synthetic checks are NOT GTA VI gameplay or frame parity.
GAME entry BLOCKED; gameplay/FPS/title soak NOT TESTED; ETA UNKNOWN.

Reproduce:
pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline

Rollback: revert R283 merge against the main first parent in an
isolated branch and rerun the gates. Preserve original R50, GAME,
ref, dev and team worktrees. No unreviewed backend code imported.
