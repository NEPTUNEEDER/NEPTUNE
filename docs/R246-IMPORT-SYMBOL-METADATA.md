# R246 — Bounded real-file import symbol metadata

Date: 2026-12-02
Classification: INVESTIGATION
Integration parent: main 1553a24d65dca03a5a47d6628c089a73402dd5f0bfa89a90267cacc667acb00d
Integrated code commit: de68754037ec6400997320da47b43d6e8e6577d192e256a7823c9597fb9f386b
Originally validated on R245-derived investigation commit: 7935d66b7f0b085a94cfebf87da4f6dfba0dcd1e7ae38ef6c97c51c61f0c9819
Target: Windows x86-64, Rust 1.100.0, owner-supplied authorized PE32+
Actual title entry execution: NOT TESTED
Graphics / FPS / gameplay / long soak: NOT TESTED
Production: BLOCKED
Completion calendar date: UNKNOWN

## Change and boundary

The pre-existing R228 read-only streaming import descriptor scanner still handles
DLL name checks. R246 adds scan_import_symbols in the same bounded reader,
plus the new neptune-pe symbols <path> command. No game executable, DLL,
guest instructions, TLS callbacks, graphics code, shader cache or assets are
executed or copied. The CLI intentionally prints only aggregate metadata,
never module or imported symbol names.

The scanner validates original import directory termination before traversing
the original-first-thunk (or first-thunk fallback), 64-bit by-name/ordinal
encoding, reserved ordinal bits, raw-backed hint/name strings, IAT mirroring,
and terminating zero thunks. Bounds: at most 256 modules, 4,096 thunks
per module, 8,192 total import symbols, 256 ASCII bytes per import name,
and the existing 1 MiB header bound. Every failed condition returns an error,
not a compatibility claim. No general PE import binding is implemented.

## Observed owner Windows evidence

Previously admitted privately held PE: 120,181,760 bytes. New read-only
symbol scan returned exit 0 with 68 import descriptors, 563 by-name
thunks and 24 by-ordinal thunks, totaling 587. SHA-256 of both the input
and the inspecting native CLI matched before and after. Marker:
R246_TITLE_EXECUTED=0. Private file path, exact hashes, imported symbol
strings, game bytes and assets are intentionally not published.

This is read-only metadata interpretation only. There is still no verified
export match, API-set resolution, Xbox service implementation, symbol ABI
bridge, transitive import resolution, loader, launch, gameplay or FPS.

## Verification

Before edits, R245 import_scan had 14/14 tests PASS and title import admission
had 4/4 PASS. After edits, R246 dedicated synthetic tests had 8/8 PASS
including native CLI output/no-leak test, wrong IAT, unsupported bound import
descriptor, ordinal reserved bits, raw-range boundaries, malformed names and
terminators. Existing R228 14/14 PASS.

Original strict Clippy first rejected explicit_counter_loop; source was
corrected without lint suppression. On correction, cargo fmt --check,
strict Clippy, cargo build and full cargo test finished with exit 0. Four
owner-only hardware-dependent test cases remain ignored by the normal suite.
Source-policy SelfTest PASS (including 15 native CI binding negatives);
source-policy RepoRoot PASS; git diff --check PASS.
PR #64 Actions run 46856374566 completed SUCCESS for publication-policy and
windows-native. R231_PR_MERGE_SOURCE_BINDING_PASS observed exact PR
source ac48de7cf230cb397d6949cd657b6bd49388357612e02e7d2cad91eb9efbb6d2
and PR test-merge 61614734d616a05a4b76d024c530a82fa27df8b1f624049a002b256531f3a83e.
Decoded Windows job 143374113630 ran tests/import_symbols.rs with 8/8
passing, alongside the existing native loader/ABI/D3D12 fixture gates.
No independent review (0 submissions) or merged-main CI is claimed.
This evidence binds the earlier PR source. A later documentation-only head
requires a fresh CI check before merge.

Reproduce from a checkout of this source revision (Windows):

    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo build --locked --offline
    cargo test --locked --offline -- --test-threads=1
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

For a separately authorized local PE, call neptune-pe.exe symbols on its
absolute path and compare SHA-256 of input and inspector before and after.
Do not put the private filename, import listing or hashes in CI logs.

## First difference from desired title execution

EXPECTED: every imported symbol resolved to a reviewed Xbox/Windows service
with proven signature, calling convention and lifetime.
ACTUAL: 587 metadata import thunks classified, zero exports bound.
FIRST DIFFERENCE: absent module export/ABI mapping and unsupported Xbox
services, not lack of CPU x86-64 instruction compatibility.
STATUS: BLOCKED for real title execution, NOT TESTED for gameplay.

## Rollback

Reviewed revert of the R246 commit(s) only, then rerun import_scan,
import_symbols, native CLI, full Rust suite and source-policy at the exact
restored revision. Preserve R245/R243, R50, private GAME and all team
worktrees. Revert is not evidence of physical recovery without fresh tests.
