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

## Owner current-source evidence

Exact source merge commit 85af505b9230e0ede4eccfb4d5fbc18d6ac50e9d0293ce9431f7e910ebf70f56.
Local Windows x64 Rust 1.100.0.
Focused import contract tests 35 passed, 0 failed.
Full locked offline Rust regression 231 passed, 0 failed, 5 ignored.
Rust format, strict Clippy, native cargo build: exit 0.
Source-policy SelfTest and RepoRoot: exit 0.
R271/R272/R279/R280/R284 cache negative controls: exit 0.

The shared Cargo target executable gave exit 2 for both "coverage"
and "triage" although current source implemented both. Its SHA-256:
01E776A3000FCC969CC4C40C73646F0BC14B202E7E42A3A6D60821046B9ECC53.
A fresh isolated target using "cargo build --manifest-path
Cargo.toml --bin neptune-pe --target-dir %TEMP%\\NEPTUNE-R285-ISOLATED-85af505
--locked --offline" compiled the expected current source.
Isolated EXE SHA-256:
8BEAA8CEE3E095D384D0F23F811DF75B3611C3E12A8468CC8DC84D5E22C11A0C.
The shared target artifact was not revision-proven. Root cause of
its stale contents is UNKNOWN, although worktree target collisions
are a possible explanation. Do not infer binary identity from
a green "cargo build" line alone.

Owner-only GAME read-only isolated-EXE probes:
coverage exit0 modules=68 imports=587 reviewed_prototypes=4 unresolved=583.
triage exit0 Windows candidates=146 imports, console HLE candidates=15
imports, other=426 imports; guest bindings=0; title executed=0.
contracts exit0; run-verified exit2 R247_UNSUPPORTED_TITLE_NO_EXECUTION.
Original GAME SHA-256 unchanged:
E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993.
No title-derived material copied, no gameplay or title soak.

Physical RTX4060 synthetic DXIL dispatch 256 words and fence=1 PASS.
Physical D3D12 copy 4 loops / 16384 bytes PASS.
Local synthetic self-executable coverage and triage both exit0;
malformed README coverage exit2. New native CI step asserts this
artifact boundary on GitHub Windows exact checkout, with its own
positive and negative controls. Hosted CI: NOT TESTED until
new branch head check run is complete.

Raw private owner-local logs under %TEMP%\\NEPTUNE-R285-FULL-20261203:
tests.log SHA256 8203CC4DB6CAB9AFBC037EB4FF14C3FC085C770B04B274BB6BDA364A3DC7AE36
clippy.log SHA256 16340EB8D545CA5C30F3BCF91F0B479FC2B80ECD3BB91213B34E59CFA9EB9F23
isolated-build.log SHA256 F30E3712AEF361EDEFB5A890C00091554EA449C5573DE60CBED59C5C6CA6B3EA
gpu-dxil.log SHA256 FB9B0A15138EC114E32C75803203BF44D9B98ED57AF7F4ABB6FB92279E33AD7C
gpu-d3d12.log SHA256 0A5A4BD45D341518CDDF2C14933BCD7DED87D1709B47B447F4D5D09E9E480CC7
policy-self-postCI.log SHA256 41F0BE59B251B1076ADC087C6BA08A95ADC04787C3870D8F03EAE9E4C764EB90
policy-repo-postCI.log SHA256 46FE25999553EC84F4A4F0D512BFC45832C63E3651107D4564A8B7D69BE5C374

## Rollback

Revert only R285 integration commit against first parent ff926961
on isolated branch and rerun CI. Preserve original import branch,
main, R50, GAME, ref, dev and teammate worktrees. Never force push.