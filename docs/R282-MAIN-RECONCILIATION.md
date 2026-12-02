# R282 — Reconcile changed default main with DXIL cache and Win64 metadata

Date: 2026-12-03 Asia/Bangkok
Class: INTEGRATION / exact main reconciliation
Repository: NEPTUNEEDER/NEPTUNE
Our source before reconciliation:
56e89ab6cd3951cb454c6d97a29d0a39b42d0a08ae54673300f2566091f67038
Observed changed default main, preserved as merge second parent:
654631d3a8a44f6f7a617d22fe7133df08085c9cf723cb7ee1827dfa8450cf39
Old common ancestor:
85d8d45f9a6e9cf0a82362722b70bd74e5a73c7035aeac0b52fb5450b19fe021
R50 checkpoint, GAME, ref, dev and other team worktrees preserved.

## Rationale and exact source boundaries

Main advanced concurrently. The new main squash commit is titled
"Integrate DXIL precompile and verified Win64 import contracts".
It includes the original R271 source-keyed HLSL to DXIL precompiler,
plus a NEW R280 read-only six-argument Win64 CreateThread
prototype classifier. It does not bind a guest IAT, execute
guest CPU instructions or create title threads.

Our existing branch includes R272 HLSL preprocessor rejection,
R279 forged DXBC magic with matching manifest rejection,
R280 forged DXBC container-size rejection and R274/R275
cross-worktree absolute-root test negatives.

A read-only git merge-tree on the two current parent commits
found eight conflicts: workflow, README, task ledger, timeline,
DXIL replay note, precompile script, its cache tests, and
source-policy. The source side from our existing branch was
strictly the existing tested superset of the original cache and
CI gates; it was retained in those conflict files.
The new main CreateThread metadata was merged automatically
into src/import_contract.rs, src/main.rs, tests/import_contracts.rs.
New main's original docs/R280-PUBLIC-CREATETHREAD-PROTOTYPE.md
was preserved; its original R271 cache history is also in Git
parents. Existing source R271 new CI binding marker in the
merged tests/r259-dxil-compute.ps1 remains available.

No force-push, no main rewrite, no policy bypass, no third-party
backend transplant, no GAME-derived code or copyrighted assets.

## Before-commit focused Windows verification

Owned worktree:
D:\Projects\NEPTUNE\integration\NEPTUNE-R271-DXIL-PREWARM-20261202
Log directory:
%TEMP%\NEPTUNE-R282-20261203

Command:
cargo test --locked --offline --test import_contracts r280_ -- --nocapture --test-threads=1
Outcome: exit0, 2/2 tests, four synthetic negative mutants.
Stdout SHA256:
7A2ED80ED7C8BBD3334A10DF8CAB4D4E1089ACFE9141D24CFB758A5F86D21FA9
Markers:
R280_PUBLIC_THREAD_PROTOTYPE_ONLY_PASS
R280_PUBLIC_THREAD_PROTOTYPE_NEGATIVES_PASS cases=4

Command:
pwsh -NoProfile -NonInteractive -File .\tests\r271-precompile-cache.ps1 -RepoRoot .
Outcome: exit0, source H/M 2, no-rewrite, invalidation 3;
R272 macro/include negative 2; R279 magic forgery negative 1;
R280 DXBC size forgery negative 1, original negatives 4.
Stdout SHA256:
BE84C7E22890136F32048382DD1E0503400687B5758186F14FFDD10505F8FF9B

Command:
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
Outcome exit0, stdout SHA256:
56C372D907C2EFCB67B6F72624631611236F182CF0B6CF137A509DDBFD515E0B

Command:
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
Outcome exit0, stdout SHA256:
27E13C9282159A673AA4503C52CCB92E20C18191771DBED924EFEBC2C3BC349C

## Limitations and acceptance

The exact clean two-parent commit is
b40e32d667e6ecda9488e1cc3f5bf8a15573eaa3d639b8c944dcbfe06d9da031
with parents 56e89ab (prior R281) and 654631d (new main).
Fresh owner Windows offline full Rust 230 passed / 0 failed /
5 ignored across 31 harnesses; rustfmt, Clippy -D warnings,
locked offline build, source-policy SelfTest/RepoRoot and
source-keyed DXIL cache test all exit0.
Full Rust stdout SHA256:
7BE25AA40DD61AF7BB4605E0ADEAA4F187E8B13B96A3E3E03461FEF1C934B783
Physical RTX4060 original synthetic D3D12 PSO/fence
GPU readback 256/256 scalar oracle PASS, stdout SHA256:
4398AFBDFC3CEBEE9311769833FA6B53A36CEAC82D0D49CA83EECB91300EE324
The original R271 new-main R259 DXIL cache consumption marker
also passed under exact source.
DXIL cache test stdout SHA256:
BE84C7E22890136F32048382DD1E0503400687B5758186F14FFDD10505F8FF9B

On that exact clean committed source, owner private GAME
size 120181760 bytes was read only with before/after
SHA256 identity unchanged. Native EXE SHA256:
85E4610960F72138165515BFED41244AB2221D6620B9D75EE9CC14C9ADE19B23
Owner native 'imports' exit0, stdout SHA256:
241FD7097ABC26B5E689B90671903B9F0229A159BC70779D0597973628F7D52E
Read-only first-gap API-set exit0, module1/thunk1,
host export present, guest ABI/bound/executed 0,
boot gate BLOCKED, stdout SHA256:
A86D83AF5F8A7B2F5CDCAB178A057D677891BD3413C98EDC371C15C4B286F2D4
run-verified exit2, R247_UNSUPPORTED_TITLE_NO_EXECUTION,
stderr SHA256:
03A682477D0FAEA7060C78BE4F03991FCD026BF39DFB3FC8A2276402D8AC062B
Original R280 public CreateThread prototype advances
read-only import metadata and first gap but does not
establish executable guest ABI, binding or title boot.

Hosted exact PR-head CI still must be verified separately
after publishing final source. Title boot BLOCKED,
gameplay/native FPS/title long soak NOT TESTED. ETA UNKNOWN.

Protected default main branch has NEPTUNE MAIN GUARD
ruleset 28565245. Required publication-policy and
windows-native checks must pass for the actual pull_request
merge source with strict status binding, then normal squash
merge. Do not use workflow_dispatch successes as PR proof.

Rollback: preserve existing exact merge parents and use a
targeted revert only in a new isolated integration branch
after negative and regression testing. No reset/force
on main, nor edits/deletions under GAME, ref, dev, R50.
