# R228 — bounded load-time PE32+ import name inspection

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base main: e82d59904b1edf0777e3fd1f9b7993d69796339400d6e684be87c04520d2dbd5
Scope: INVESTIGATION / independent public-source PE inspector
Target: Windows x86-64, Rust 1.100.0 MSVC
Production release: BLOCKED
Gameplay, graphics, FPS, long soak: NOT TESTED
Completion date: UNKNOWN

## Purpose

The existing R220/R221 synthetic image mapper requires an input/image
<=16 MiB. R216 inspect_reader can validate headers in much larger files
without copying raw section bytes, but cannot list import DLL names.
R228 adds one separately bounded, read-only entry point:

    neptune-pe imports <path>

This command does not load DLLs, resolve symbols, inspect exports, patch an
IAT, call TLS callbacks, transfer executable pages or invoke an entry point.
It reads DLL *names* from the PE32+ load-time IMAGE_IMPORT_DESCRIPTOR array.
These are declarations in a file, not proof that any DLL can be found,
loaded, mapped, initialized or safely executed on the host.

The host DLL search order also depends on KnownDLLs, API sets, loaded
module state, application directory, process configuration, redirection
and policies. Merely checking local copies or System32 is not loader proof.
No attempt was made to synthesize absent proprietary provider DLLs.

## Exact source scope

src/import_scan.rs — new header-first, seekable reader using the existing
R216 bounded header validator and one raw RVA-to-file-offset translator.
src/reader.rs — expose existing read_at to the same crate (no public API).
src/lib.rs — export the import_scan module.
src/main.rs — add imports CLI preserving existing inspect behavior and
exit code 1 (I/O), 2 (format), 0 (success).
tests/import_scan.rs — 14 synthetic tests.
tests/cli.rs — two additional native CLI tests.
.github/workflows/ci.yml — mandatory native executable positive/negative
R228 step after cargo build, with distinct success marker.
tests/source-policy.ps1 — reject missing R228 CI step through negative
contract mutation in addition to earlier CI gates.

All code/fixtures are independently written. No proprietary title
code or data is published, including file names, import lists or hashes
from privately inspected game material.

## Bounded I/O and failure cases

- Header buffer <=1 MiB regardless of the claimed file size.
- Directory size <=1 MiB, at most 257 records x 20 bytes scanned.
- At most 256 import modules, at most 128 bytes per module name.
- Each RVA is translated through a raw-backed section range into a
  bounded file offset, not read from a fabricated in-memory mapping.
- Ambiguous overlapping sections, pointer overflow, rawless tails,
  unbounded strings and missing terminator fail closed.
- Module names must be nonempty printable ASCII with no slash,
  backslash or colon.
- Absent directory yields an empty list; partial directory is rejected.
- Binary remains untouched. Caller rechecks file size after scanning;
  simultaneous same-size mutation cannot be ruled out without a file
  snapshot, ownership lock or content hash.
- This is load-time import-name inspection only. Delay-load imports,
  forwarded exports, ordinal binding, API-set resolution and transitive
  dependencies are outside the checked contract.

## Reproduction

In an isolated Windows x64 worktree with the pinned Rust 1.100.0:

    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline --jobs 2 -- -D warnings
    cargo test --locked --offline --jobs 2 --test import_scan -- --test-threads=1
    cargo test --locked --offline --jobs 2 --test cli -- --test-threads=1
    cargo test --locked --offline --jobs 2 -- --test-threads=1
    cargo build --locked --offline --jobs 2
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/git-blob-pair-tests.ps1

Use an isolated CARGO_TARGET_DIR on a low-free-space owner machine.
Do not commit compiler caches or any sample private executable.

## Direct observed results before GitHub publication

Baseline was 65/65 runnable Rust tests with 2 intentionally ignored R222
fixture tests. Before implementation, the new R228 test failed to compile
with E0432 and exit 101: import_scan module absent. That is missing
functionality, not an observed existing behavioral bug.

After implementation:
- New import_scan fixtures: 14/14 PASS, including valid, absent, tail,
  malformed name, unterminated descriptors, size/budget, overlapping
  sections, max name length and positive last raw-backed byte controls.
- Native CLI suite: 8/8 PASS, including new command and malformed PE.
- Rustfmt, strict Clippy and full offline suite: PASS.
- Publication self-test: 5/5 required-gate removal mutants rejected.
- Publication policy: PASS on owner Windows working copy.
- R222 actual MSVC DLL / Win32 LoadLibraryExW differential: PASS with
  callback ordering, worker TLS, missing DLL/export negatives and 2/2
  explicitly enabled Rust fixture cases; scratch cleanup PASS.
- Git dual SHA-1/SHA-256 oracle: PASS.

A separate private local PE was scanned read-only for import declarations
without execution. Its metadata is not copied to this repository and no
runtime compatibility is inferred.

GitHub PR exact-source CI: PASS — PR #27 run 46776233375 completed SUCCESS for publication-policy and windows-native at e1e49d4272ee6cc291e28c63a7db38090436931c2fe3b3b5f833278c98e3c31e.
GitHub post-merge CI: PASS — main run 46776538289 completed SUCCESS for both jobs at 62a689ef316200fa7d4bae389b46e5cf9d743906fd36ce99a4a4a2414991d0e9. PR head and merged-main tree SHA-256 both 6ceb94f43aea7aeb8d50884bb440151eda25dab9a2df1258e8ed2fef613f96b2.
Independent human review approval: NOT OBSERVED.

## Divergence

DIVERGENCE STATUS: PASS for synthetic raw-backed module-name inspection
EVENT: 1
SUBSYSTEM: PE32+ import descriptor reader
EXPECTED: valid synthetic two-module import names are read in declaration
order without touching the target's executable state
ACTUAL: identical names and count observed in native CLI test and pure
seekable reader; malformed controls rejected
FIRST DIFFERENCE: none for that tested subset; provider resolution UNKNOWN
REPRO COMMAND: cargo test --locked --offline --jobs 2 --test import_scan -- --test-threads=1
ARTIFACT: tests/import_scan.rs (public synthetic fixture only)
REGRESSION TEST: imports_are_read_in_order_without_mutating_source

## Rollback / following gate

Revert only the specific R228 commits after review. Do not rewrite main,
change source licensing, remove team work or alter the protected R50 image.

Next safe action: obtain exact PR Windows CI including the mandatory R228
native step, then compare source-tree parity and rerun main CI after merge.

Primary source:
https://learn.microsoft.com/en-us/windows/win32/debug/pe-format
https://learn.microsoft.com/en-us/windows/win32/dlls/dynamic-link-library-search-order

## Reconciliation with teammate CI contract

Team main e82d599 already integrated the distinct R227 native loader CI
contract requiring the exact R222 step and invocation. R228 is the
separate import-name inspection milestone. Its CI/policy changes add
one mandatory R228 step and a seventh removal negative without removing
any R222 or R227 checks. The older R227 import investigation branch and
four local commits remain preserved as evidence; only the scanner and CLI
were cherry-picked onto current main. Main publication is not asserted
until a new exact-source PR and Windows CI pass.

## R228 PR CI failure and direct shell correction

On GitHub Actions R228 PR #27, exact head a983373c, run 46775816200,
publication-policy PASSED but windows-native FAILED. The raw job log shows
`R228_BOUNDED_IMPORT_SCAN_CI_PASS count=10 malformed_exit=2`, then the
step ended with exit 1, and the later R222 and native CLI steps were
SKIPPED. This was a Windows PowerShell step completion defect: after
asserting a deliberately malformed PE returned exit 2 and printing the
PASS marker, the step did not explicitly normalize its exit state.

Correction: after every positive/negative assertion and the PASS marker,
explicit `exit 0` is required. The previous intentional malformed native
exit remains tested as 2. This is not a weakening of the negative test.
The corrected exact head must run on hosted Windows CI before R228 can
claim integration PASS. Earlier success markers cannot override job FAIL.

## Hosted CI closure and source identity

R228 PR #27 exact head e1e49d4272ee6cc291e28c63a7db38090436931c2fe3b3b5f833278c98e3c31e ran publication-policy and windows-native to SUCCESS in Actions run 46776233375. The raw Windows log includes `R228_BOUNDED_IMPORT_SCAN_CI_PASS count=10 malformed_exit=2`, `R222_REAL_WINDOWS_LOADER_DIFFERENTIAL_PASS`, `R222_NATIVE_EVENT_ORDER_MUTANT_REJECTED`, `R222_OWNED_SCRATCH_CLEANED`, and `R216_NATIVE_EXE_SMOKE_PASS`. The earlier failed run 46775816200 remains evidence of the shell failure and cannot be relabeled green.

Squash merge was non-force to main 62a689ef316200fa7d4bae389b46e5cf9d743906fd36ce99a4a4a2414991d0e9. The PR source and merged main Git tree SHA-256 both equal 6ceb94f43aea7aeb8d50884bb440151eda25dab9a2df1258e8ed2fef613f96b2. The post-merge main Actions 46776538289 completed SUCCESS for both required jobs on the exact merge commit. This closes R228 source integration, not game entrypoint execution, title compatibility, physical GPU rendering, FPS, soak, or release provenance.
