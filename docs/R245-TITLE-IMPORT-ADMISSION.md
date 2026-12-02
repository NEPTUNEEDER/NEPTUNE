# R245 — First-hop title import admission

Status: INVESTIGATION
Source parent: R243 branch 9dfdcc1eea7cd850bf0409a4bee479367f9f439fb1cbf0b3ef5d50e733977296
Target: owner Windows x86-64
Game boot, rendering, gameplay and FPS: NOT TESTED
Production: BLOCKED

## Contract

tools/title-import-admission.ps1 calls the R243 SHA-256-bound, read-only
PE preflight, then invokes only NEPTUNE's original "imports" command.
It does not run the inspected PE, use LoadLibrary, initialize DLLs,
resolve exports, mount XVD files, manipulate a console license or execute
an Xbox entry point. Both input and inspector SHA-256 are checked against
the R243 preflight witness before and after the additional scan.

The first-hop import descriptors are counted into four mutually exclusive
*file-name observation* classes:
- physical file with matching name in executable directory;
- physical file with matching name in Windows System32;
- api-ms-win/ext-ms-win API-set contract (UNRESOLVED, never assumed to exist);
- no matching file in either physical search location.

The program does not model API-set maps, KnownDLLs, DLL redirection,
SxS, app package dependencies, exports, forwarded exports, imported
functions/ordinals, delay-load imports, recursive DLL imports, signature
verification, game-specific system services or executable compatibility.
Physical existence does not mean a file is a valid DLL. No result from
this probe authorizes execution. R247 corrects the previous fail-open verdict:
R245_BOOT_GATE=BLOCKED even when zero physical DLL names are missing.
A successful first-hop file check does not establish Xbox ABI, export binding
or safe entry. See R247-TITLE-BOOT-ADMISSION.md for RED/GREEN evidence.

## Evidence

Owner-local first-hop classification against a privately held large
AMD64 PE32+ title file: 68 descriptors, 7 app-folder file observations,
7 System32 file observations, 47 unresolved API-set descriptors and 7
physical-name misses. Result: R245_BOOT_GATE=BLOCKED,
R245_TITLE_EXECUTED=0, source SHA-256 unchanged.

The private executable path, imported module names, symbols, game bytes
and assets are not part of this repository or document. Counts are not
evidence of export compatibility. Windows Authenticode status alone does
not establish Xbox package trust.

Focused four-case Windows test covers normal native self-observation,
wrong hash refusal, missing source refusal, and a generated CLI mock that
asserts all four descriptor classes. The mock is parser-only evidence,
NOT a PE loader or real module-binding test. Mutate-and-restore races
between hash observations remain outside the R243/R245 guarantees.

## Reproduce

From the R245 worktree on owner Windows:

    cargo test --locked --offline --test title_import_admission -- --test-threads=1
    cargo test --locked --offline --test title_preflight -- --test-threads=1
    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo build --locked --offline

After building, for an authorized local PE:

    pwsh -NoProfile -NonInteractive -File ./tools/title-import-admission.ps1 -RepoRoot . -TargetFile '<private authorized PE>' -ExpectedSha256 '<64-hex hash>'

No test ever launches the title. To test boot later, implement and validate
Xbox import/ABI and service mappings on synthetic owned fixtures first, with
an isolated, fail-closed execution harness. A successful file-name lookup is
not an adequate predicate for running the title.

Rollback: reviewed revert of R245 script, test and documentation only,
then rerun exact-source CI. Preserve R243/PR58, other branches, R50 and GAME.
