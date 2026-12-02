# R281 — Import latest team DXBC container-size integrity control

Date: 2026-12-03 Asia/Bangkok
Class: INTEGRATION / correctness
Repository: NEPTUNEEDER/NEPTUNE
Prior existing integration HEAD:
  5e4e1ad578c144ffe5de1436621421af3564e464f8b951857b7553675ac94467
New exact team source from PR #137:
  014c5bdbb19d1bbc98ff15626d24cf13fa9be1b1287fb51462c23081a4ef4101
Original team source baseline:
  dec5b50012948777f9b3ad22e3563d320e1105b22558e91b086f5cb80ad84675
Protected main baseline at merge start:
  85d8d45f9a6e9cf0a82362722b70bd74e5a73c7035aeac0b52fb5450b19fe021

## Why this change exists

R279 rejected forged DXBC magic even when the digest manifest
was rewritten to match. A matching SHA256 and intact DXBC
signature still do not prove that the container-size header is
valid. DXBC ContainerSizeInBytes is LE u32 at byte offset 24.

Team original test-first source 014c5bdb found RED on unchanged
code with forged declared size and a new matching manifest.
R280_DXBC_CONTAINER_SIZE_FORGED_ACCEPTED (test fails).
Minimal source fix reads a bounded 32-byte header and checks
declared size against actual file length, nonzero part count,
part count <=128, and that the offset table fits in the file.
The test verifies invalid cached bytes cause a pristine rebuild.
This is structural cache admission, not a semantic DXIL validator.

The existing R280 source was not replaced or reset. A read-only
git merge-tree on the two pinned commits found only README and
engineering timeline conflicts. The actual merge was executed
with --no-commit --no-ff, those two existing documents retained
ours, and the new team's docs/R280-DXBC-CONTAINER-SIZE-CACHE.md
and the patch's original commit identity remain in merge history.

## Owner pre-commit focused verification

Worktree is D:\Projects\NEPTUNE\integration\NEPTUNE-R271-DXIL-PREWARM-20261202.
Raw logs: %TEMP%\NEPTUNE-R281-20261203.

pwsh tests/source-policy.ps1 -SelfTest: exit0, stdout SHA256:
56C372D907C2EFCB67B6F72624631611236F182CF0B6CF137A509DDBFD515E0B

pwsh tests/source-policy.ps1 -RepoRoot .: exit0, stdout SHA256:
F4907974286D9B89B0B57D41E0AED6CF97CA0E9308C669F954612DDD3053A773

pwsh tests/r271-precompile-cache.ps1 -RepoRoot .: exit0,
stdout SHA256:
BE84C7E22890136F32048382DD1E0503400687B5758186F14FFDD10505F8FF9B

Observed live markers:
R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2
R271_DXIL_PRECOMPILE_NO_REWRITE_PASS
R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1
R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1
R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3
R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4
R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2
R271_OWNED_TEST_SCRATCH_CLEANED

The CI workflow and tests/source-policy.ps1 now require
the extra R280 DXBC negative witness. Normal main
push/pull_request required event roots remain unchanged.

## Integration and safety boundary

Fresh full Rust suite, strict Clippy, rustfmt, build and physical
RTX4060 GPU execution on the final clean merge commit:
NOT TESTED until exact combined source is committed.
Hosted exact final HEAD CI and PR required contexts: NOT TESTED.
Prior R280 228-pass Rust and 256-word GPU evidence applies to
the older immutable source, not automatically this new merge.
Owner private GAME last read-only probed before this merge:
first-gap host export present but guest ABI/bound/executed 0;
run-verified exit2, no title boot, no game frame telemetry.
Title boot BLOCKED; gameplay/FPS/title long soak NOT TESTED.

GitHub's NEPTUNE MAIN GUARD still requires two actual PR
check contexts and squash-only merge, strict status. Do not
replace these with workflow_dispatch check results.
No unauthorized binary, shaders, GDK files or game bytes copied.

Rollback: retain both parent commits; revert only this
new integration on a reviewed isolated branch, then fresh
source-policy and full regression. Do not reset main, R50,
GAME, ref, dev or teammate worktrees.
