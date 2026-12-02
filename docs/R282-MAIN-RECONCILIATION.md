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

All the commands above were run on a staged merge, not an exact
clean commit. Clean full Rust, Clippy, fmt, build, owner RTX4060
physical GPU and hosted exact-head PR CI must be tested after
the two-parent source merge is committed. Do not reuse
R281 checks to qualify a different commit.

GAME title was last read-only probed before this merge:
first-gap host export present, guest ABI/bound/executed 0,
run-verified exit2 due to synthetic fixture admission gate.
The new public CreateThread prototype narrows read-only import
metadata but does not permit execution. Title boot BLOCKED,
gameplay/FPS/title long soak NOT TESTED. ETA UNKNOWN.

Protected default main branch has NEPTUNE MAIN GUARD
ruleset 28565245. Required publication-policy and
windows-native checks must pass for the actual pull_request
merge source with strict status binding, then normal squash
merge. Do not use workflow_dispatch successes as PR proof.

Rollback: preserve existing exact merge parents and use a
targeted revert only in a new isolated integration branch
after negative and regression testing. No reset/force
on main, nor edits/deletions under GAME, ref, dev, R50.
