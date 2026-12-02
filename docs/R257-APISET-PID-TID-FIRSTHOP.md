# R257 — exact Win64 API-set PID/TID first-hop classification

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base: ff3e3ee427b47eaeb1d3bdcbce1ab54ead97756531f8979aee63e6b57213057e
Source branch: investigation/r257-apiset-processthreads-firsthop-20261202
Class: INVESTIGATION
Title boot: BLOCKED
Gameplay, game FPS and long soak: NOT TESTED
Production release and inherited-source migration: BLOCKED
Completion date: UNKNOWN

## Observed defect and bounded change

The R256 team supplied exact public Win64 BOOL(HANDLE,BOOL) prototype
recognition for the FIRST owner-title API-set import:
api-ms-win-core-processthreads-l1-1-2.dll!SetProcessPriorityBoost.
That test was already merged to main. R257 did not reimplement it.

Owner-local R50 with --strict and NO --execute independently found
one GetCurrentProcessId and one GetCurrentThreadId import in the actual
title's MAIN IMAGE, both through the public Win32 API-set contract
api-ms-win-core-processthreads-l1-1-0.dll. Without that contract,
NEPTUNE's shared bounded parser counted zero PID/TID host candidates.
This is a real classification mismatch, not a failed GPU or game boot.

R257 adds two crate-local functions in src/import_scan.rs that recognize
ONLY these two exact case-sensitive export names, from either kernel32.dll
or exact API-set version l1-1-0; module spelling is case-insensitive.
src/import_contract.rs and scan_first_hop_coverage use the SAME helper
and existing bounded symbol scanner. Import ordinals are never inferred
from names; unknown API-set versions, modules, or symbol spellings fail
closed. Existing R256 BOOL(HANDLE,BOOL) classification remains unchanged.

Recognition is metadata ONLY. The new API set is NOT loaded,
resolved to a physical host, pinned, bound to a guest IAT, called,
or used to authorize game execution. No new Windows process policy
or Xbox HLE service was implemented. No game bytes are in the changes.

## Test-first and commit sequence

RED:
  fb8c1f2c702cf9693a27817fedc43bff3499e25ceafbe70a38cb8e2f9646e265
  cargo test --locked --offline --jobs 1 --test import_contracts r257_ -- --test-threads=1 --nocapture
  Windows native exit=101; two assertion failures:
  actual recognized Win32 U32(void) 0 vs required 1
  .NET harness's first RED status check mistakenly searched stdout
  for assertions written by Rust to stderr; direct stderr read verified
  both intended behavioral failures, not a compiler error.

GREEN:
  6e64e2c02bff78d34101ca2e1e6ec87ae5016892a70011929568b6bd0df5967b
  same focused tests exit=0; 2 PASS:
    r257_api_set_pid_tid_are_shared_first_hop_candidates_not_boot
    r257_api_set_id_prototypes_fail_closed_on_module_and_symbol_mutants
  Original synthetic input only; both contracts and first-hop CLIs agree.
  Negative controls: unknown module, wrong version, wrong symbol case,
  wrong ordinal and module spelling capitalization. Boot stays BLOCKED.

CI contract:
  10b45eb6feeedff9b6f88b3d68923e3217ca90efd1a5febe091a5c929a83959e
  Test-first RED source-policy -RepoRoot exited 1:
    R255_REQUIRED_MARKER_MISSING R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS
  69566721c18abf8886358dad8269ded0d5caf40c58a03f6df1b2131264cf2cd5
  GREEN: both new witness markers required in existing R255 native
  Cargo test step, with explicit R257 native success marker and a
  top-level AST source-policy condition. Three in-memory CI mutants
  rejected if either witness or the success marker disappears.
  R255/R256 existing negative gates remain intact. Full native import
  contract test suite 15 PASS, source-policy -SelfTest PASS and
  source-policy -RepoRoot . PASS.

## Owner Windows native and authorized GAME read-only evidence

Target: Windows x86-64 / Rust 1.100.0 / owner RTX 4060.
Commands on exact source 69566721:
  cargo fmt --all -- --check
  cargo clippy --all-targets --locked --offline --jobs 1 -- -D warnings
  cargo test --locked --offline --quiet --jobs 1 -- --test-threads=1
  cargo build --locked --offline --jobs 1
  pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
  pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
  pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot .
  pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
  pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

All above PASS. Physical RTX 4060 R240 synthetic D3D12 fixture:
  R240_PHYSICAL_D3D12_PASS adapter=10de:2882 loops=4
  bytes_per_buffer=4096 gpu_copy_bytes=16384

On the owner-provided private GAME main image, running the newly built
neptune-pe contracts and first-hop CLIs READ ONLY reported:
  contract_modules 68
  contract_named 563
  contract_ordinal 24
  contract_recognized_win32_u32_void 2
  contract_recognized_win32_bool_handle_bool 1
  contract_unresolved_named 560
  contract_unresolved_ordinal 24
  contract_first_gap module=1 thunk=0 reason=unsupported-name
  R253_HOST_CANDIDATES=2
  contract_boot_gate BLOCKED
  contract_title_executed 0
  R253_TITLE_EXECUTED=0
  R253_BOOT_GATE=BLOCKED

The original owner GAME SHA-256 was checked before and after this
read-only scan, equal; no title image code was invoked. Owner-specific
paths, private raw imports and log content are NOT published. The
private observations are kept under investigation/R257-OWNER-PRIVATE-STRICT-20261202
outside Git.

Independent R50 strict (host pass-through disabled) map/bind earlier
in this same local milestone reported MAIN image: 88 HLE, zero host,
96 title, 403 missing; six title DLLs were mapped. Non-strict R50
previously resolved many host APIs, but these are different policies
and module graphs; do not subtract the counts to infer coverage.
The R50 executable was pinned by previous SHA-256 checkpoint.
No R50 title --execute run was performed; owner session is elevated
and the previously denied runas boundary remains enforced.

## Divergence and limits

DIVERGENCE STATUS: PASS (read-only metadata only)
EVENT: two exact Win64 API-set name/prototype classifications
SUBSYSTEM: shared PE32+ import parser and first-hop candidate counter
EXPECTED: count both known public WINAPI DWORD(void) prototypes consistently
ACTUAL: two candidates; two U32(void) signatures and one R256 BOOL signature
FIRST DIFFERENCE: previous module=1 thunk=0 UnsupportedModule now
  UnsupportedName; the named import still lacks a reviewed signature
REPRO COMMAND: neptune-pe contracts <owner-authorized-private-title>
ARTIFACT: private owner-local aggregate receipts, untracked
REGRESSION TEST: r257_api_set_pid_tid_are_shared_first_hop_candidates_not_boot

This is not guest import resolution. 560 named and 24 ordinal imports
remain without reviewed prototypes. Title ABI, TLS, native exceptions,
graphics commands, shader emission, frame presentation, frame cadence,
residency, real gameplay and long-session stability remain BLOCKED or
NOT TESTED. A reviewed API-set name is not a physical DLL path and
Windows API-set host mapping can vary by OS.

Publication gate: only original Rust tests/code and public Win32 API
contract names. No inherited VIctory source or proprietary game data
was copied, and the former Git history remains BLOCKED by the existing
source-provenance gate. Additional human independent review is not
required by the owner; exact-source CI and policy remain mandatory.

Rollback: narrowly revert the R257 classifier, tests, source-policy,
CI and documentation on a clean successor branch, rerun native CI.
Preserve GAME, R50, ref, dev, github-workspace and teammates' worktrees.

Next safe action: bind only the reviewed API-set DWORD(void) exports
to a pinned Windows provider with exact ABI through the original
synthetic guest IAT, and fail closed for every unresolved import.
Do not execute the private title until all guest service and
process containment gates pass.
