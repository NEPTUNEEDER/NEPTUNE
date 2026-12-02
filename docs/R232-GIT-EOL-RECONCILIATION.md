# R232 — Canonical PowerShell Git blob and CI/main reconciliation

Classification: INVESTIGATION. Timestamp: 2026-12-02.
Repository: NEPTUNEEDER/NEPTUNE (SHA-256 object format), default branch main.
Base: 927c0c58c27a119b903468e126f3867cafeaea17cb6afd6db9682c83c5d75862
Local correction: c6dee55baa2b4a9129b8c4ece9801112333fb883b04f6899c7822b55078f871b
Reconciled merge: 0837873577a055e8c658c85ad9b6770ffab969de383c3896f015a88d96d15d5a
Merge parents: c6dee55 and 8adb9ec (R229/R230 CI gates). Main was not updated by this work.

## First difference

A newly created Git worktree on owner Windows became dirty immediately for
tests/source-policy.ps1. The attempted merge aborted rather than overwriting it.

The new .gitattributes specifies `*.ps1 text eol=crlf`.
Git index stored the original CRLF bytes instead of a canonical LF blob.

At first observation:
- Index object: 57a44b601a65a311110fe94091d846115ab6a749b91f20d68a77a713da157349
- Worktree object with no filters: the identical 57a44b60... object
- Worktree object after Git clean filter: bb380088678a27ced199e3a03b818202fdcad702deba9cf9526922b73a8cff1b
- `git ls-files --eol`: `i/crlf  w/crlf  attr/text eol=crlf`
- `git diff --ignore-space-at-eol --exit-code`: 0
- Ordinary Git diff: 172 deletions, 172 additions due to line endings alone

Reference: https://git-scm.com/docs/gitattributes

## Reproduce RED and repair

R232 test was added before normalizing the index. It uses `git ls-files --eol`
and fails closed on an index other than `i/lf`. Owner Windows RED:

```text
R232_SCRIPT_INDEX_NOT_LF i/crlf  w/crlf  attr/text eol=crlf
R232_RED_EXIT=1
```

Single-file correction, no rewriting unrelated content:

```powershell
git add --renormalize -- tests/source-policy.ps1
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
```

Owner Windows GREEN: `i/lf  w/crlf  attr/text eol=crlf`;
self-test exit 0; policy exit 0. The semantic diff ignoring EOL shows
only nine new CI guard lines. Git index now contains canonical LF, while
the Windows worktree retains CRLF.

## Reconcile existing native execution and CI proof

Main already carries `src/native_entry.rs`: privately allocated RW pages
transition to RX and execute **fixed, original**, 15/7-byte AMD64 leaf code.
It cannot execute external title bytes. PR #26 adds four cargo command
no-op controls, five skip/ignore controls and one job-shadow negative.
R232 merge keeps both PR gates and mandatory R230 x64 native entry steps.

After reconciling both branches:
- Source policy 9 missing native gates PASS, 4 no-op PASS,
  5 skip/ignore PASS, 1 disabled-job shadow PASS
- Rust test suite PASS, two MSVC native-fixture tests ignored by the
  default command and separately exercised 2/2 PASS
- Rustfmt, strict Clippy, offline native build PASS
- `cargo test --locked --offline --test native_entry -- --nocapture --test-threads=1`
  4/4 PASS; Windows actual machine execution, ABI values, stack alignment,
  4096 private page lifetime cycles observed
- `tests/r222-native-loader.ps1` 2/2 native Win32 loader comparison PASS,
  mutant rejected, temporary scratch cleaned
- `target/debug/neptune-pe.exe --version` exit 0, self PE32+ inspection exit 0
  native exe SHA-256 D3999A990D2AD07E0A2CE7A9B9A6B4B9EAE0EF9648F8CC5C08851144F1C3A92B

DEADBYTE-MCP surgical edit receipts: a28e44f9f5e343af45ee2597,
fcd485abe80093f6b60a6dc0, ab411cd02c83303e2f0ef789.
Independent code review and current R232 exact-head GitHub CI still require
separate verification. Do not imply that a branch-local success proves a
public release.

## Observed failure on concurrent main and reconciliation

During R232, main independently advanced to
`68e7016c25e44e4b603445cf28ec7a60b5bc4bd939cf7701707529e00c304310`
with a canonical LF repair for the same script. GitHub Actions runs
46783817132, 46783994851 and 46784036614 each finished with
`publication-policy=success` and `windows-native=failure` before that
repair. Raw Windows job 143128655837 failed at
`tests/ci-identity.ps1:39 R214_TRACKED_SOURCE_MODIFIED`;
Rustfmt, Clippy, Rust tests, R222 and R230 steps were skipped in that run.
These failed runs are not claimed as native regression passes.

The source-policy semantic diff from previous main 927c0c5 to upstream
68e7016 was empty under `git diff --ignore-space-at-eol`.
Merge commit
`abdad11f5e0eaab0ced0e86ccca334cb17715fb96081078493a26ebbda26f2f8`
retains the already verified R232 index guard and R229/R230 command,
skipped-step and native job-scope controls while taking upstream's
independent source normalization and report. The merged source-policy
self-test and tracked-text inventory passed with index `i/lf`
and worktree `w/crlf`. Full Rust test/fmt/Clippy/build also passed again.
Do not treat either repaired branch as a GitHub CI pass until a new
exact-source workflow completes.

## Scope boundary / next gate

Legacy dev and github-workspace have uncommitted work and old remotes;
inspect them read-only. Preserve R50, GAME and all other worktrees.
No legacy source or private game data is committed or re-licensed.

Gameplay title execution, GPU translation, VRAM residency, frame presentation,
FPSBOX, real-title soak and cross-GPU parity: NOT TESTED.
Production release and inherited-source rights: BLOCKED.
Calendar completion date: UNKNOWN until executable milestone dependencies are met.

Rollback: close the R232 PR without merging, or reviewed revert of
c6dee55 and integration commit after merge, followed by fresh CI.
