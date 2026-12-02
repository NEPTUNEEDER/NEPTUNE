# R255 — Source-bound R253 import-contract CI gate

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE (SHA-256 Git object format)
Source baseline: 0cd3210395530e9eb824c9b9077571361126f64b71a352bb7b66debc360cbcc5
Work class: INTEGRATION (not a production release)
Affected code: .github/workflows/ci.yml; tests/source-policy.ps1
Title boot: BLOCKED
Gameplay, native FPS and title soak: NOT TESTED
Calendar completion: UNKNOWN

## First difference and root cause

Concurrent upstream R253 had already implemented a bounded single-parser
source visitor, 'neptune-pe contracts' and 'neptune-pe first-hop' together,
with tests/import_contracts.rs including a shared-parser negative differential.
The existing Windows native CI workflow had a named R253 first-hop step,
and the general Rust test job ran tests, but did not require five named
contract-audit witnesses. Removing the contract-audit step from a workflow
was not rejected by source policy.

A test-first RED on Windows produced:
  R255_CONTRACT_CI_FAIL_OPEN
The initial mutant removed the entire R255 audit step and Assert-NativeCi
accepted the resulting fixture. The RED commit was deliberately preserved
as d3ebb48c321892d52fd52053d61a0f06de68b1eba544ff9098903a85e6a3cbfc.

## Change boundary

The exact Windows-native workflow step directly invokes the existing
  cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1
then checks its exit code and five independent output witnesses:
  R253_CONTRACT_FIRST_GAP_CLI_PASS
  R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS
  R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS
  R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS
  R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2

Source policy checks the direct AST invocation, top-level marker assignment,
native failure throw, and witness-loop throw, rejecting a removed/disabled
step, missing command, absent marker, or removed failure statement.
GREEN on owner Windows:
  R255_CONTRACT_CI_NEGATIVES_PASS cases=5
  R253_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4
  R252_R250_MARKER_NEGATIVES_PASS cases=4
  R211_POLICY_SELFTEST_PASS
  R216_RUNTIME_SOURCE_REQUIRES_NATIVE_CI_PASS
  R211_TRACKED_TEXT_POLICY_PASS files=107
  R211_HISTORY_PATH_INVENTORY_PASS paths=987

## Owner Windows verification

Executed on real Windows x86-64:
  cargo fmt --all -- --check
  cargo clippy --all-targets --locked --offline -- -D warnings
  cargo test --locked --offline -- --test-threads=1
  cargo test --locked --offline --test import_contracts -- --nocapture --test-threads=1
  cargo build --locked --offline
  pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
  pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
  pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

Owner result: R255_OWNER_IMPORT_CONTRACT_WITNESSES_PASS cases=5
Owner result: R255_OWNER_RUST_FMT_CLIPPY_BUILD_PASS
Owner result: R240_OWNER_PHYSICAL_D3D12_PASS gpu_copy_bytes=16384 loops=4
Owner result: R240_OWNED_SCRATCH_CLEANED
Physical GPU fixture uses R254 DXGI preallocation and scalar negative
controls; it is not actual GTA VI graphics or memory residency.

Rust test suite retains explicitly ignored hardware-dependent tests; an
ignored test is not an executed PASS.

## Runtime and license constraints

No changes to source parser, loader, game data, shader, hardware driver,
title images, keys or protected R50 artifacts. Existing main R253 private
read-only diagnostics observed 68 imported modules, 563 named + 24 ordinal
thunks, zero verified title guest-service bindings and first unsupported
thunk at module=0, thunk=0. Zero title instructions have executed.
Private GAME input not touched during this CI-only correction.
The historical title SizeOfImage (184995840 bytes) exceeds the unrelated
synthetic-only mapper ceiling (16777216 bytes). Arbitrary expansion would
not create a correctly mapped title.

Only original synthetic tests and published Win64 APIs were used; leaked
GDK materials in third-party notes were not used or copied. Production
source provenance still requires separate evidence.

## Rollback and next gate

The change is confined to a Git SHA-256 topic branch and its two CI files.
Revert the reviewed R255 changes after recording current main HEAD and
rerun exact-source GitHub Windows CI. Never force-update main or discard
R50, GAME, reference materials or teammates' worktrees.

Required next gate: independently establish the first unsupported guest
service provider ABI with legal documentation, then implement a minimal
synthetic typed differential. Do not attempt title entry or claim gameplay
until all required guest imports and image virtual-memory boundaries are
supported and verified.

Hosted exact-commit PR CI and post-main CI: NOT TESTED at document creation.
