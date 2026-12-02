# R283 - Bounded redacted import coverage

Date: 2026-12-03 (Asia/Bangkok)
Class: EXPERIMENTAL read-only PE32+ metadata
Base main: 654631d3a8a44f6f7a617d22fe7133df08085c9cf723cb7ee1827dfa8450cf39
Development branch: integration/r283-bounded-import-coverage-20261203
Repository: NEPTUNEEDER/NEPTUNE
Target: Win64 x86-64; no game execution

## Objective and source

The existing bounded validated PE32+ import scanner already admitted up to
256 module descriptors, 4,096 thunks per module and 8,192 total imports.
R283 reuses its single validated symbol pass. It adds redacted per-module
named, ordinal, reviewed and unresolved counters and a CLI coverage report.
The vector grows only to the validated number of modules (at most 256).
No import names, executable bytes, shader data, private module names or
title-derived data are retained in the report.

Source: src/import_contract.rs and src/main.rs
Regression: tests/import_contracts.rs, r283_ prefixed tests
CLI: neptune-pe coverage <authorized-local-exe>

A coverage result is printed only after the complete scanner returns
success, with the original file-size recheck. Late malformed import thunks
must produce no partial stdout. A descriptor with no imported symbols
remains visible with zero counters. A hotspot is the module index with
the largest number of unresolved imports, lowest index on a tie.
Import coverage is not a guest ABI, Xbox HLE service, IAT binding,
mapped executable admission or title boot.

## Reproduction and test-first controls

On Windows owner machine:
- RED: cargo test --locked --offline --test import_contracts r283_ -- --nocapture --test-threads=1
  exit 101, 0 passed / 3 failed when the coverage CLI did not yet exist
  raw owner log SHA-256:
  159F1F2810CA07B0B8C7E2AD2886C6B4996BE347D77BF49FC1C21DFA82836E92
- GREEN: same command after bounded implementation
  exit 0, 3 passed / 0 failed
  raw owner log SHA-256:
  1D9DDD737D1BD7E692FF59461A556E67DD8FB12D1AD1EE862689B73BD3C44D2C

Positive synthetic fixture: two module descriptors with one public
Win32 named prototype and one unsupported ordinal. The output names no
source module or import. Negative and boundary controls:
- an empty second descriptor still reports a zero-count module
- no unresolved imports produces HOTSPOT=NONE, never a boot grant
- a late invalid ordinal bit rejects without printing a partial report

## Owner GAME read-only result

Owner-local input SHA-256, verified unchanged before and after:
E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993

Command: neptune-pe coverage <owner-local-GAME-executable>
Native executable SHA-256:
713C66D3E2BE48FAD425131C9A858840398AD4F0BA54D258AF31A4717F392D23

Exit 0. One observed CLI invocation took 35 ms, NOT a benchmark.
Import modules: 68. Total symbols: 587. Reviewed public Win32
prototypes: 4. Unresolved: 583. Guest executed: 0. Boot: BLOCKED.

Unresolved import hotspots by redacted module index:
- 4: 113 unresolved
- 62: 41
- 47: 38
- 65: 31
- 58: 29
- 28: 25 (23 ordinal)

This identifies concentration of unhandled interfaces. It does not
identify their names or implementation requirements. Selection of a
guest HLE service still requires a reviewed prototype and lifetime proof.

Owner private log: %TEMP%\NEPTUNE-R283-OWNER-COVERAGE-20261203.log
Log SHA-256:
0738BC9FF0D43FC9D7E6495316B5C0C1C097FE530F8A50B116D28FF28AB90ABB

## Scope and rollback

No game byte or third-party backend was copied. No import was bound.
No game entry was called. No gameplay frames or title soak was produced.
Original GAME, R50, ref, dev, team main and prior releases protected.

Verification before integration:
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo test --locked --offline -- --test-threads=1
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline

Rollback: reviewed revert of the R283 commit without force-pushing main.
Restore build outputs only through normal Cargo rebuild.
CI acceptance is tied to the exact resulting PR head, not this
pre-commit document. Gameplay/FPS/long title soak: NOT TESTED.
Release: BLOCKED. ETA: UNKNOWN.
