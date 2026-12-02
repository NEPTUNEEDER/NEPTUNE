# R297 - Fail closed on owner admission runner mutation

Date: 2026-12-03
Class: INTEGRATION - original Windows PowerShell test and guard only
Exact baseline: 4d96dc765d2963b5f5d782cfc7574f48be64f75cc74f45d489aceb752a056773
Files: scripts/r288-owner-title-admission.ps1, tests/r288-owner-title-admission.ps1

## Observed first difference

The owner-local checkout was at SHA-256 Git commit 014c5bdb, not current main.
Its cached CLI (SHA-256 01E776A3...) supported inspect, but coverage returned exit 2
because that older CLI did not advertise coverage in --help. No parser defect
was inferred. A clean, detached exact-main worktree was created instead.

An isolated Windows x64 Rust 1.100.0 offline build of the exact baseline
completed successfully. The native CLI SHA-256 was
00AB5EF03818C8E09A77CDD4D8CE967A3E94479B386F20C12D60FF4E763FDF9E.
Local cargo fmt, Clippy -D warnings and complete cargo tests returned exit 0;
the existing R288 final-title-mutation negative and source policy were PASS.

An exact-source owner admission ran five metadata probes against the
unchanged owner-local title. Observed 68 modules, 587 imported symbols,
5 reviewed prototypes, 582 unresolved symbols and ZERO verified guest
bindings. First unreviewed contract: module index 1, thunk index 4.
Host API-set provider/export present does NOT establish the guest ABI.
run-verified returned exit 2 with R247_UNSUPPORTED_TITLE_NO_EXECUTION.
Title was SHA-256-identical before and after. Gameplay and title soak NOT TESTED.

## Root cause and test-first failure

The R288 script validated the runner hash before launching probes, then
validated only the title hash after probes. A runner that modified its own
file on the final synthetic probe could still cause a false success receipt.

1. RED test-only commit: 274dbb6fbcbba8f5203e287cc1287bae8da01dce5f7a124293f1e7d70aa440e6.
   Owner Windows PowerShell test returned nonzero with
   R297_MUTATED_RUNNER_ACCEPTED exit=0. The synthetic .cmd runner changed
   on the last probe; old admission script still declared success.
2. Fix commit: c756a41fe9a711df7a3bbc02eccaa80b940c131fe3ce22b51a8aaab295729d97.
   The finally block hashes the runner again after title integrity
   and before printing R288_NATIVE_OWNER_ADMISSION_PASS.
   Persistent digest mismatch raises R297_RUNNER_CHANGED_DURING_ADMISSION.
3. GREEN: R288_FINAL_HASH_MUTATION_NEGATIVE_PASS and
   R297_RUNNER_MUTATION_NEGATIVE_PASS on the fix worktree.
   Source-policy SelfTest PASS; RepoRoot PASS (193 tracked text files).
4. GREEN positive: the fix script and unchanged exact-main native runner
   ran all five real owner-local metadata probes. Both runner and title
   digest checks matched before/after; exit 0; guest executed 0.

## Boundary and provenance

This detects persistent runner replacement during admission. It does not
prove that a malicious process could not swap an executable between checks
and restore identical bytes; it is NOT a complete TOCTOU defense.
The native runner itself is original source. No game bytes, names, shader
cache, proprietary SDK code, keys, diagnostics executables or Victory
GPL-derived code were copied to GitHub.

The local GAME executable was never launched. A size-bounded run-verified
synthetic-only admission function refused it prior to executable mapping.
Do not treat a host-export presence or reviewed public signature as an
authorized guest ABI, IAT binding or permission to execute unknown title code.

## Reproduction

Use an authorized Windows x64 workspace on exact source with Rust 1.100:

    cargo fmt --all -- --check
    cargo clippy --workspace --all-targets --locked --offline -- -D warnings
    cargo test --workspace --locked --offline -- --test-threads=1
    pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

Positive title admission requires owner-local verified title/runner digests
and a new empty evidence directory. Run scripts/r288-owner-title-admission.ps1
with RunnerPath, TitlePath, ExpectedRunnerSha256, ExpectedTitleSha256 and
EvidenceDirectory. Never upload or commit private generated title logs.

## Integration and release gates

Final PR-head GitHub windows-native and publication-policy SUCCESS required
before integration; do not reuse pre-fix CI or the RED compiler/process exit.
Current game boot: BLOCKED. Title gameplay, FPS, F1 HUD, shader precompile
of title binaries and full title long soak: NOT TESTED. Completion ETA UNKNOWN.

Rollback: revert only the R297 squash commit on a fresh integration branch
then run exact-head CI again. Preserve R50, GAME, ref, dev, historical
checkouts, all user data and existing main history.
