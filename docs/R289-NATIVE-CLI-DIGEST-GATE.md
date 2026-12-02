# R289 — native CLI SHA-256 preflight admission

Date: 2026-12-03
Mode: INVESTIGATION
Source: NEPTUNEEDER/NEPTUNE
Base: R288 main a7bb7633baec6a5ec4177ead34cc47b2b07d91534eb55f04638dbcd56af40d97
Owner worktree: investigation/R289-CLI-DIGEST-20261203
Target: Windows x86-64 MSVC, Rust 1.100.0

## First defect

The existing tools/title-preflight.ps1 checked the input PE digest before
and after inspection but calculated neptune-pe.exe's SHA-256 only while
printing its success receipt. A changed or stale native executable with
the same version and compatible CLI output had no expected-digest
precondition. This is an executable identity gap, NOT proof of why
the prior R287 output artifact differed from its recorded hash.

## Test-first reproduction

Added preflight_rejects_mismatched_native_cli_sha256 to
tests/title_preflight.rs before editing the script.

From the owner Windows worktree:

    cargo test --locked --offline --jobs 1 --test title_preflight preflight_rejects_mismatched_native_cli_sha256 -- --exact --nocapture --test-threads=1

RED: test FAIL, exit 101, because PowerShell rejected an unknown parameter
ExpectedCliSha256. The expected R289 digest mismatch marker was absent.

## Minimal fix

tools/title-preflight.ps1:
- Add optional ExpectedCliSha256 restricted to exactly 64 hex characters
- Hash the executable after reparse-point refusal and before any CLI call
- Compare with the caller-supplied digest when provided
- Fail with R289_EXPECTED_CLI_SHA256_MISMATCH before inspecting GAME on mismatch
- Hash the CLI again before success; reject drift with
  R289_CLI_CHANGED_DURING_PREFLIGHT
- Print the validated second digest in the existing R243_CLI_SHA256 receipt

tests/title_preflight.rs:
- Mismatching digest negative rejects without R243_PREFLIGHT_PASS
- Matching digest positive computes the actual test executable's hash
  and checks that full preflight succeeds with that exact digest

## Observed owner verification

    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline --jobs 1 -- -D warnings
    cargo test --locked --offline --jobs 1 -- --test-threads=1
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    git diff --check

All commands returned exit 0 on the clean post-fix worktree.
Focused title_preflight suite: 7 PASS / 0 FAIL.
Source-policy markers include R211_POLICY_SELFTEST_PASS,
R211_TRACKED_TEXT_POLICY_PASS files=179, and
R211_HISTORY_PATH_INVENTORY_PASS paths=1220.

The two owner code commits were rebased onto the exact R288 main base:
- 71470a3 Test native CLI digest admission boundaries
- d499aeb Enforce native CLI digest in title preflight

Owner push of d499aeb4fb286b2016f99ccf80fea1b043f271c73fa74cec8982ac64b42742be
to investigation/r289-preflight-cli-digest-20261203 was confirmed.

## Boundaries and limitations

The hash is an integrity precondition supplied by the caller; it is not
a digital signature or proof of a trusted build system. Checking before
and after invocation does not eliminate every time-of-check/time-of-use
race with an adversarial writer. No race injector or process image
identity attestation has been demonstrated.

The new tests run synthetic original PE fixtures, never the game.
R288 owner GAME triage and run-verified remain read-only fail-closed.
Guest ABI/service binding 0, title boot BLOCKED, gameplay/FPS/title
soak NOT TESTED. No proprietary game bytes, hashes or shader cache
are published here.

Rollback: revert only the R289 integration commit on a separate branch,
then rerun the original source-policy and Windows CI. Preserve GAME,
ref, dev, R50 and the SHA-1 historical workspace.

Next safe action: one original synthetic guest import ABI-binding
differential; do not widen the title admission gate without a proof.
