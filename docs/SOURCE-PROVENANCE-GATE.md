# NEPTUNE — Source provenance and migration gate

Snapshot: 2026-12-02
Destination: NEPTUNEEDER/NEPTUNE
Current state: BLOCKED for publication of the former runtime source or Git history

## Observed local origin

Previous project checkout: owner-local Git repository in D:/Projects/NEPTUNE/github-workspace, investigation/r90-bcpack-provenance-20261130. This remote was NEPTUNEDS/NEPTUNE, which currently returns GitHub API 404. The user reports an account/repository suspension, but the API 404 alone does not prove its cause.

Most recent locally verified CI investigation: investigation/r210-ci-native-witness-20261202 at e21f7f905f3c12260a721911b5e60c85f4969986, inside a separate C: worktree. It has three local commits over source 8fd2e9a5b7e07423d0ce36483cc48568454ec285; these are not present in the new repository.

Protected R50 native executable: owner-local only. Previously observed SHA-256:
FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A
The executable and all private title files are excluded from publication.

## Blocking material

The prior project's R90 source document independently identified historical object path crates/victory-formats/src/bcpack-tables.bin, 77,982 bytes, SHA-256 1F1D4760419202BB5672F0C428CE51E456B5D08FBAEC8F371D043FD94E01C36B, Git blob 1e548501764588b06e2ed47aa7fed263cd797f3b, introduced by history ancestor 859bc00008705e56ca3431302ae264ec9ab6a35c.

Later code removed the table file and required an explicitly authorized external input. That change affects the current source tree, not pre-existing Git objects. Neither a GNU GPLv3 LICENSE file nor the Rust package license field establishes rights to redistribute an independently sourced binary.

Publication of a full mirror or old Git history is BLOCKED. No force-push, filter-repo rewrite, altered licenses or cherry-pick of unreviewed inherited code is authorized by this document. The original checkout, worktrees and checkpoint remain untouched.

## Exact promotion gates

1. Establish legitimate rights for upstream source and each inherited component. Keep copyright attribution and notices. Resolve the original repository/account policy boundary.
2. Create an inventory of the proposed CURRENT-TREE files, their source revisions, licenses and SHA-256. Inspect the actual contents, not filenames alone, for restricted binary data and secrets.
3. Obtain a reviewed scope for which files may be published. A clean snapshot without inherited historical objects can be considered only after the file-level provenance review; history scrubbing alone is not license clearance.
4. Add native Windows build and test jobs bound to the exact new-repository source revision before importing Cargo.toml. The initial CI must fail closed when runtime source appears without those jobs.
5. Run original synthetic unit, ABI, GPU and negative tests on the new HEAD, then get independent review. Only afterwards consider integration into main.
6. Keep game assets, game executables, shader caches, logs carrying unredacted private data and derived title artifacts out of all Git objects.

Do not use CI success as a license opinion. Do not use the new repository to defeat any active GitHub account or repository restriction. Resolve platform access independently before substantive migration.

## First difference from desired state

EXPECTED: approved, independently auditable source tree with source-bound Windows CI and clean provenance.
ACTUAL: a new repository initially containing only its LICENSE, with former runtime code retained locally.
FIRST DIFFERENCE: no reviewed authorized source transfer and a known restricted historical Git object.
REGRESSION: tests/source-policy.ps1 rejects forbidden paths, binary-like text and a runtime source appearing without native CI.
STATUS: BLOCKED (source migration), NOT TESTED (new-repo native execution).

Completion date: UNKNOWN. Reassess the gate after independent origin/rights review.
