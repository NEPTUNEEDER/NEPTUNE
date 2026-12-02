# R231 — Git checkout EOL integrity repair

Date: 2026-12-02
Classification: INVESTIGATION
Target: NEPTUNEEDER/NEPTUNE, Windows x86-64, Git SHA-256, Rust 1.100.0
Failed main parent: 927c0c58c27a119b903468e126f3867cafeaea17cb6afd6db9682c83c5d75862
Observed failure: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46784036614

## First difference

GitHub main gained .gitattributes in commit a04d3a06891e992f6add0e6791127bf589185ff429dbe42d3c2a6ccc22722e36 and two documentation uploads. The new rule `*.ps1 text eol=crlf` exposed a preexisting mixed-EOL tracked blob:

```text
git ls-files --eol -- tests/source-policy.ps1
i/crlf  w/crlf  attr/text eol=crlf  tests/source-policy.ps1
git diff --quiet HEAD --
exit 1
pwsh -NoProfile -NonInteractive -File ./tests/ci-identity.ps1 -ExpectedCommit <main SHA> -ExpectedRustVersion '1.100.0'
R214_TRACKED_SOURCE_MODIFIED, exit 1
```

This was reproduced from a newly created detached checkout of the exact failed main commit in the owner's Windows SHA-256 Git repository. Other PowerShell sources had i/lf w/crlf and did not show the same drift.

Why: the CRLF-encoded Git blob for tests/source-policy.ps1 becomes subject to LF normalization when the new text attribute is applied. Git perceives a tracked content modification despite a fresh, unedited checkout. The strict R214 source identity gate correctly rejected that mismatch; it was not safe to weaken the gate.

## Smallest change

One exact-path exception after the wildcard in .gitattributes:

```gitattributes
*.ps1 text eol=crlf
# Existing tracked policy script has CRLF Git blob; keep source bytes verbatim.
tests/source-policy.ps1 -text
```

For this existing script, `-text` means no Git newline conversion. It does **not** change the bytes or security policy of the script, nor permit proprietary binaries. Other `*.ps1` files retain their existing CRLF checkout rule. The stale reference in the .gitattributes comment was corrected to docs/SOURCE-PROVENANCE-GATE.md. No historical blob was rewritten. No R50, private GAME, legacy dev source or remote configuration was changed.

## RED → GREEN on physical Windows host

```powershell
git diff --quiet HEAD --
pwsh -NoProfile -NonInteractive -File ./tests/ci-identity.ps1 -ExpectedCommit (git rev-parse HEAD) -ExpectedRustVersion '1.100.0'
git ls-files --eol -- tests/source-policy.ps1
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/git-blob-pair-tests.ps1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
```

Owner-local RED: `R214_TRACKED_SOURCE_MODIFIED` exit 1, with tracked tests/source-policy.ps1 shown modified and Git i/crlf w/crlf under wildcard attribute.

Owner-local GREEN at bd07780f40b2244b456b7ef33c15cdb3501cd287e5c26f25f93e82732d91183d: `R214_CI_IDENTITY_PASS`, exit 0; tracked source clean; `i/crlf w/crlf attr/-text`.

A **second fresh worktree** was created from the fixed commit. No user edits or build outputs were copied into that checkout. The new worktree was clean and `ci-identity.ps1` passed with matching HEAD and Rust version. `R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9` passed. That worktree alone was removed after verification; `SCRATCH_PATH_EXISTS=False`.

On fixed source, source-policy tracked-text gate PASS (44 files), history inventory PASS (112 paths), bounded scratch negative tests PASS, Git SHA-1/SHA-256 oracle PASS, Rustfmt, strict offline Clippy, full offline Rust regression, native build PASS. R222 synthetic MSVC DLL/Win32 loader differential executed independently, two explicitly enabled tests PASS and mutation / missing export / missing DLL controls PASS; owned scratch cleaned.

## Boundaries

- This fixes a reproducible CI source identity failure, not a native title loader or performance defect.
- Only the exact legacy policy script bypasses Git's automatic EOL conversion. Changing its bytes in future still triggers `git diff` and the R214 gate.
- Historical inherited source/proprietary rights, gameplay, GPU, FPS and long soak remain BLOCKED or NOT TESTED.
- The two old local workspaces `D:\Projects\NEPTUNE\dev` and `github-workspace` point to different legacy remotes and retain user changes; they were not reset or used as the source for this fix.
- GitHub PR/main CI results remain pending until exact source-bound runs complete.

Rollback: revert only the R231 .gitattributes change through reviewed Git revert, and re-run the unchanged R214 failing reproduction before considering alternative byte-preserving normalization. Never force-push or reset protected R50.
