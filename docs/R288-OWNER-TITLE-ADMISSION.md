# R288 — Owner-local title admission, no guest execution

Date: 2026-12-03
Class: INVESTIGATION / EXPERIMENTAL
Parent main: 2fd8cc133dabb7799768907040b889761479d7f13c8d9540ffdda3b4cf60b5a5
Branch: investigation/r288-owner-admission-20261203

## Purpose and safety boundary

An owner-provided executable may be inspected without being executed. The
existing original NEPTUNE `neptune-pe` accepts only reviewed synthetic 1024-byte
run fixtures. The actual owner title remains out of scope for guest execution.
R288 adds `scripts/r288-owner-title-admission.ps1` to make this boundary a
reproducible owner-local diagnostic rather than an ad-hoc shell command.

No game, asset, console SDK, imported shader or reference backend bytes are
copied into this repository. The script never launches the title executable.
It invokes the locally built `neptune-pe` for five bounded read-only probes.

The owner supplies both expected SHA-256 values and a fresh evidence directory.
A wrong runner digest, wrong title digest, missing file, small synthetic
fixture or reused evidence directory rejects before any title probe.
Output is private local evidence; do not upload the owner input or raw logs.

## Owner Windows observed evidence

- Baseline: original R287 source HEAD 0dc015fdd5f81f5053bc0658e563492e57df291422eac45489932c5bf414ab7f
- Exact R287 GitHub CI run 46953723537: publication-policy SUCCESS; windows-native SUCCESS; PR #145 merged into main as 2fd8cc1
- Owner isolated `cargo build --locked --offline --bin neptune-pe`: exit 0
- Fresh owner native runner SHA-256: F210DC8425E567D0AFC8C5E39E9ECF573CA2F0180735B4A812D164FA7961EB70
- Real owner title input length: 120181760 bytes; title SHA-256 remained identical before and after every probe
- Coverage: modules 68; imports 587; reviewed public prototypes 4; unresolved 583
- First uncovered: module index 1, thunk index 1, named
- API-set: host provider mapping and export presence observed; guest ABI verified 0, guest bindings 0, guest executed 0
- `run-verified`: exit 2 with `R247_UNSUPPORTED_TITLE_NO_EXECUTION`
- Owner-positive new script: exit 0, `R288_NATIVE_OWNER_ADMISSION_PASS probes=5 title_executed=0`
- Negative wrong runner SHA: exit 1, `R288_RUNNER_HASH_MISMATCH`
- Negative missing title: exit 1, `R288_TITLE_MISSING`
- Owner source worktree: clean after isolated native probes

## Fresh R288 committed-source verification

At R288 commit 68729e3f5778346868af58245392d8bafa7584f8ab29508b2b50fcf5a635d41a:

- Source policy SelfTest and RepoRoot: exit 0 each
- rustfmt: exit 0
- Locked offline Rust suite: 239 passed / 0 failed / 5 ignored across 31 test groups
- Strict offline Clippy: exit 0
- Locked offline native build: exit 0
- Newly built local runner SHA-256: F1160FBF4512E4AB58AB62DCEB9AF2D0E85F066BE6317B208DF14533BF8185AE
- Fresh owner admission using that exact runner: exit 0, five probes, title execution 0
- Negative reused evidence directory: exit 1, R288_EVIDENCE_PATH_EXISTS
- Owner game SHA-256 before/after remained identical
- R288 branch remains clean after build and probes

Raw Rust log SHA-256: 7A7D5F5173A2CC1DE16618972CECC687A78080C550E089BCAE4DFF8A7415A900.
All regression logs are owner-local at
`%TEMP%\NEPTUNE-R288-REGRESSION-20261203\`.
Exact hosted PR checks for the final R288 branch remain NOT TESTED until scheduled.

The local owner logs are under
`%TEMP%\NEPTUNE-S37-NATIVE-20261203\` and
`%TEMP%\NEPTUNE-R288-S37-POSITIVE-A\`.
These directories are not committed. The exact title hash is deliberately
not placed in the public source repository.

## Reproduce on the authorized owner's machine

Build the runner from a clean, identified NEPTUNE source checkout:

```powershell
cargo build --locked --offline --bin neptune-pe
Get-FileHash -Algorithm SHA256 -LiteralPath .\target\debug\neptune-pe.exe
Get-FileHash -Algorithm SHA256 -LiteralPath <authorized-title-path>
```

Then run the admission gate with hashes computed by the owner:

```powershell
pwsh -NoProfile -NonInteractive -File .\scripts\r288-owner-title-admission.ps1 `
  -RunnerPath <owned-neptune-pe-path> -TitlePath <authorized-title-path> `
  -ExpectedRunnerSha256 <runner-sha256> -ExpectedTitleSha256 <title-sha256> `
  -EvidenceDirectory <fresh-owner-local-evidence-directory>
```

Never treat this command as a title launch. It is strictly a read-only
metadata and rejection test.

## R288 final-integrity fail-closed regression

A synthetic owner-title substitute is deliberately mutated by a fake
runner on the fifth probe. No actual GAME bytes are used or changed.
Before moving the PASS marker, the negative test failed with
`R288_FALSE_PASS_LEAKED` (exit 1): success text was printed before the
final SHA-256 mismatch could be rejected. After the focused fix the
same test emitted `R288_FINAL_HASH_MUTATION_NEGATIVE_PASS` (exit 0),
with no earlier success marker from the owner admission script.

- Fix commit: `8dcc81b` — success marker after final hash verification
- CI contract commit: `82da951` — Windows negative test + source-policy guard
- Source-policy SelfTest and RepoRoot on `82da951`: exit 0 each
- Four CI witness-deletion mutants rejected
- Owner GAME read-only positive replay on `82da951`: exit 0; title SHA unchanged
- Hosted exact-final-head PR checks: must be verified separately

This verifies a failure-ordering invariant, not protection against an
adversarial concurrent file swap that restores original bytes before the
last hash. That TOCTOU boundary remains unsupported.

## Classification and next gate

- Original PE scanner and synthetic Win64 fixture: PASS for tested scope
- Real title metadata inspection: PASS
- First uncovered host export presence: PASS
- Verified guest service ABI and IAT binding: BLOCKED
- Actual title entry: BLOCKED
- Gameplay, render parity, title FPS, title prewarm and long soak: NOT TESTED
- Completion ETA: UNKNOWN

Next milestone: isolate one authorized, public first-uncovered Win64
service contract, prove guest ABI/ownership with negative synthetic fixtures,
then re-run the owner admission without weakening the existing fail-closed gate.

Rollback: revert only R288 commits after integration; preserve R50,
GAME, ref, dev and previous release artifacts.
