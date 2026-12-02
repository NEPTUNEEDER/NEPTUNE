# R251 — Title import count contract before any entry

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base main: e93b2b74a7205c5775686b538f9386a4888f5e00d3f6857890b7dbfd4c0c090d
Branch: investigation/r251-real-title-import-contract-20261202
Classification: INVESTIGATION
Target: Windows x86-64, Rust 1.100.0, pwsh 7.7.0
Game execution: BLOCKED
Gameplay / FPS / title soak: NOT TESTED
Production/provenance release: BLOCKED
Completion date: UNKNOWN

## Scope

Existing R245 tool independently classifies PE import module names by
physical-name observations, never binds or executes them. Existing R246
`neptune-pe symbols` validates PE32+ import thunks but used to require a
separate manual invocation. R251 performs both bounded scans inside the same
R243 source/inspector SHA-256-bound, read-only admission command.

A successful R251 command does NOT admit execution. The fixed output
`R251_VERIFIED_GUEST_BINDINGS=0` means the project has not verified any
Xbox-specific service ABI binding through this title admission path.
It does NOT claim that the title necessarily has zero usable Windows imports.

The script observes:
1. R243's original read-only inspect/import preflight, including exact input
   and CLI SHA-256 identity.
2. R245 first-hop module list, count, name syntax and physical-name classes.
3. A second check of the same CLI SHA-256 before invoking R246 `symbols`
   using the same input path.
4. Exactly five ordered, decimal metadata records:
   `symbols_modules`, `symbols_named`, `symbols_ordinal`,
   `symbols_total`, and `symbols_executed`.
5. Module count must equal R245's import descriptor count. Named, ordinal
   and TOTAL counts each must not exceed 8192 (R246 MAX_TOTAL_SYMBOLS)
   and their checked sum must equal total.
   Executed count must be exactly zero. No unknown/missing/duplicated field,
   mismatched count, out-of-budget count or nonzero execution witness is
   allowed. Exit from the Rust CLI must be zero.
6. R245's final input size/hash and CLI hash checks occur AFTER both scans.
   Only after all checks can R245/R251 aggregate receipts be printed.

No private module strings, ordinal numbers, imported symbols, title bytes,
shaders, files, caches, keys or other proprietary material are committed or
printed by R251. The earlier R245 API-set/file-presence observations remain
strictly file-name heuristics, NOT export binding or platform semantics.

This is a sequential hash-bound preflight, not an atomic OS file snapshot.
Mutation-and-restore during scans, malicious CLI output produced by an
attacker controlling the tool binary, transitive imports, delay imports,
API-set resolution, signatures, Xbox services and actual guest execution
are outside the verified boundary.

## Test-first RED

Existing baseline on main:
  cargo test --locked --offline --test title_import_admission -- --test-threads=1
    4/4 PASS
  cargo test --locked --offline --test import_symbols -- --test-threads=1
    8/8 PASS

Before implementation the R251 contract assertions failed exactly:
  cargo test --locked --offline --test title_import_admission -- --test-threads=1 --nocapture
  exit 101, 2 failed / 2 passed:
  R251_NO_SYMBOL_ADMISSION and missing R251_SYMBOL_MODULES=4.

RED commit:
  a545b96c8805a82881c9cb4b626c46c3d4543eaeb8e88ed6a3d30821dd33bb1d

## GREEN and negative controls

Single 36-line modification of tools/title-import-admission.ps1 to invoke
the existing bounded scanner, reject malformed/missing counts, and print
the R251 aggregate receipt only after the original R245 checks.

  cargo test --locked --offline --test title_import_admission -- --test-threads=1
    4/4 PASS
  cargo test --locked --offline --test import_symbols -- --test-threads=1
    8/8 PASS

Synthetic external CLI control verifies all four module classes and rejects:
  module count 3 claimed against two import descriptors
  total 4 claimed against named 2 + ordinal 1
  symbols_executed 1 instead of zero
  total 8193 claimed against named 8192 + ordinal 1 (observed fail-open
    RED exit 101, corrected by explicit total <= 8192 check)
  unexpected extra output field

For every negative, exit must be nonzero and no R251_BOOT_GATE receipt may
be emitted. CLI mock is only an untrusted-text classifier test; the original
R246 import_symbols parser tests are the separate real PE scanner evidence.

GREEN commit:
  d99c5c7dbe55af8ca1e68f92635e96f398d96e7b803cfec490e01d6d9ff18871
Total-budget RED test commit:
  7fde0cf9dd966bee6c92a14e60c3df4dd49d4369b0eea97f6bd3b7eb100a5a5c
Total-budget GREEN fix commit:
  0ebea24774288dda28318b2648fc4f15cd6d3cbbc73d006e024e56dbf4528b6d

## Owner Windows private title observation

The existing owner-local authorized PE input:
  input size 120181760 bytes, exact pre/post SHA-256 matched
  R245_IMPORT_DESCRIPTORS=68
  R245_PACKAGE_PHYSICAL=7
  R245_SYSTEM32_PHYSICAL=7
  R245_APISET_UNRESOLVED=47
  R245_MISSING_PHYSICAL=7
  R251_SYMBOL_MODULES=68
  R251_SYMBOL_NAMED=563
  R251_SYMBOL_ORDINAL=24
  R251_SYMBOL_TOTAL=587
  R251_VERIFIED_GUEST_BINDINGS=0
  R251_TITLE_EXECUTED=0
  R251_BOOT_GATE=BLOCKED
  R251_OWNER_GAME_UNCHANGED=PASS

The actual title hash and physical input path remain owner-local. No
native code from the inspected title was mapped RX or executed. A source
SHA match is identity of input, not a license or trusted-game certificate.

Exact owner invocation (replace private path and hash locally):
  pwsh -NoProfile -NonInteractive -File ./tools/title-import-admission.ps1 -RepoRoot . -CliPath <owner-build> -TargetFile <authorized-private-title> -ExpectedSha256 <owner-verified-hash>

## Divergence

DIVERGENCE STATUS: BLOCKED
EVENT: 0 before any guest machine-code execution
SUBSYSTEM: Xbox title import/service binding
EXPECTED: all required title import names/ordinals mapped to verified host
          service implementations with typed ABI, owner and lifetime
ACTUAL: 68 observed first-hop modules, 587 validated unbound thunk records,
        zero verified title guest-service bindings through admission
FIRST DIFFERENCE: service binding coverage, prior to guest entrypoint
REPRO COMMAND: tools/title-import-admission.ps1 against the owner input
ARTIFACT: owner-local read-only R251 output and before/after hashes
REGRESSION TEST: tests/title_import_admission.rs; tests/import_symbols.rs

## Rollback and constraints

Preserve R50, GAME, dev, github-workspace, ref and all teammate worktrees.
No broad historical source mirroring, prohibited binaries, package contents,
or license changes. This does not satisfy the separate source-provenance
publication gate in docs/SOURCE-PROVENANCE-GATE.md.

Rollback only R251 tool, tests and documentation on a clean successor branch
with a reviewed revert and fresh exact-source CI. No force push, reset of
another worktree, protected-path deletion or published title identifiers.

Next safe action: build and test an exact per-import service resolution
inventory against independently authored synthetic PE fixtures. Prove
typed host-service coverage and first-unresolved-import reporting before
any attempt to execute title entrypoint.
