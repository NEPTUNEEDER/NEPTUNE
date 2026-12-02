# R285 — Main DXBC + bounded import reconciliation

Date: 2026-12-03. Class: INTEGRATION.
Main parent: ff926961d52491fbef302b95852de64a533ace0b858e262ba7a22c92edcff7be.
Import parent: bac81d8b4628c1c9fc74085b6eb6786ce7ed1e14075a624ca9fd64b080182635.
Original import work: PR #139.
DXBC work: merged PR #141, hosted CI run 46947263660 (2/2 required jobs SUCCESS).
Branch: integration/r285-import-dxbc-reconcile-20261203.

## Change and ancestry

Original source code and negative tests from the import branch
were merged without replacing or rewriting current main.
Incoming changes are in src/import_contract.rs, src/main.rs
and tests/import_contracts.rs, with original R283 and R284 docs.
README.md, TASK-LEDGER.TXT and docs/ENGINEERING-TIMELINE.md
conflicts resolved by retaining BOTH parent content bodies.

R283 coverage counts bounded import metadata without printing names.
R284 import triage groups modules into host-candidate, HLE-candidate
and unknown families; it does NOT bind guest imports.
R284 DXBC safety from main validates per-part offsets and payload
sizes against the cached container. No guest native title path.

## Source provenance

Original imported Rust from existing NEPTUNE PR #139, not copied
from local third-party reference worktrees.
DexNom/VIctory 64bd58f inspected as GPL-3.0-or-later reference
(no external code or proprietary BCPack tables imported).
Owner GAME, R50 and ref trees remain read-only.

## Verification contract

- full Rust locked offline regression exit 0
- rustfmt and strict Clippy exit 0
- native build exit 0
- source-policy SelfTest and RepoRoot exit 0
- malformed DXBC precompile cache negative controls retained
- owner read-only import coverage/triage probes, unchanged GAME SHA-256
- exact-HEAD GitHub publication-policy/windows-native jobs SUCCESS
- no gameplay, frame parity, FPS or title soak claim

At authorship R285 combined verification NOT TESTED.
Title entry BLOCKED. ETA UNKNOWN.

## Reproduce

pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline

## Rollback

Revert only R285 integration commit against first parent ff926961
on isolated branch and rerun CI. Preserve original import branch,
main, R50, GAME, ref, dev and teammate worktrees. Never force push.