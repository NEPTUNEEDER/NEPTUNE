# R249 — Exact synthetic PE32+ ordinal import binding

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base main: 3fc0c671654bbabf8fe349a48ab61fd1552839821d5028d5a794a7f4c67419ae
Branch: investigation/r249-synthetic-ordinal-service-20261202
Classification: INVESTIGATION
Title boot: BLOCKED
Gameplay/FPS/real title soak: NOT TESTED
Production release: BLOCKED
Completion deadline: UNKNOWN

## Objective and exact scope

Continue the original R234 owner-authored 1536-byte PE32+ Win64 private-IAT fixture and the R247 MSVC ordinal/forwarder reference oracle. Prove that NEPTUNE itself can bind one owner-defined, typed synthetic import-by-ordinal #77 and invoke an original in-process Win64 callback on the real Windows x86-64 CPU.

No Xbox system service, title-specific contract, graphics command, game-derived byte, shader or DLL lookup is implemented. Neither this change nor the earlier Win32 GetProcAddress oracle is a general loader. No arbitrary source bytes are executable.

## Boundaries

- Original byte-verified PE from R234 remains accepted only by run-import-verified, with callback NeptuneSubU32 = a.wrapping_sub(b).
- R249 derives an independent exact allowlisted PE by encoding IMAGE_ORDINAL_FLAG64 | 77 in BOTH import lookup and original IAT thunk (on-disk offsets 0x4b0 and 0x400). Every other original PE byte stays fixed.
- NEPTUNE's existing bounded import-symbol scanner verifies one module, zero named symbols and exactly one ordinal symbol before executable mapping.
- The only registered provider is the original synthetic NEPTUNE_HOST.DLL and the original typed extern "system" callback for #77. Semantics: (a XOR b) + 0x13579bdf modulo 2^32, matching the independently authored R247 C oracle.
- The same original 21-byte Win64 caller preserves RCX/RDX, reserves 32-byte shadow space with correct RSP alignment and restores RSP. Code page transitions RW -> RX only. Adjacent IAT page remains private RW and is never executable. FlushInstructionCache precedes call. Owned pages release after return.
- No dynamic GetProcAddress, no loaded Xbox DLL and no execution of original game instructions.
- CLI: neptune-pe run-ordinal-verified <path> <decimal-u32-a> <decimal-u32-b> (Windows x86-64 only). Input length must equal 0x600, input bytes must match the entire reviewed original ordinal fixture. Existing run-import-verified rejects ordinal fixtures and the ordinal command rejects name-based fixtures.

## RED (owner Windows)

First code change was tests/import_bridge.rs test-first:
    cargo test --locked --offline --test import_bridge r249_ -- --nocapture --test-threads=1
    exit=101, E0432 unresolved import run_verified_synthetic_ordinal_import_pe

Original RED commit: 85b323693006b69890329c858269acd9cbf1736ab6b707716bf17f9e2bc2bd24
Native implementation commit: 262a901488e6cd58abdb179974c3e668d496df040b2da68203af8e6133c84993

Second independent test-first CLI RED:
    cargo test --locked --offline --test import_bridge r249_cli_runs_only_verified_ordinal_service -- --exact --nocapture --test-threads=1
    exit=101, R249_NATIVE_CLI_FAILED (child returned 2 instead of 0 because no CLI dispatch existed)

CLI RED commit: 7492861dfa2db3bb7ed75dba61da9ad070e2f11b4d8059ede74440e7de461a64
CLI implementation commit: a740f424d6f4d53746682a83ee77fca8c40f355f974696c0500c3b1f27cd8188

## GREEN and negative controls

On owner Windows x86-64, Rust 1.100.0:
    R249_NATIVE_ORDINAL_77_ABI_PASS cases=6
    R249_ORDINAL_MUTANTS_REJECTED cases=7
    R249_CLI_ORDINAL_SERVICE_PASS positives=6 negatives=5
    focused result 3/3 PASS

Six scalar pairs include zero, u32 maximum, wrapping and mixed sign-bit patterns. Negative library inputs: IAT ordinal #78, lookup ordinal #78, reserved high ordinal bits, unregistered DLL, modified machine opcode, extra source byte and name-based fixture. Child CLI negatives: cross-variant input both directions, IAT ordinal #78, overflowed decimal argument and unrelated large executable. No mutated byte stream reaches an executable page.

## Full fresh owner regression

    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo test --locked --offline -- --test-threads=1
    cargo build --locked --offline
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

Each listed command exited 0 on owner Windows after the R249 CLI implementation. The R222 oracle included ordinal 77, forwarder and forwarder mutant, with 2/2 explicitly run native DLL tests. R240 independent physical RTX 4060 GPU: 4 exact 4096-byte copy/readbacks with completed fences, four byte-127 mutations rejected and COM owners released, plus R244 four failed waits correctly fail-closed. These are independent synthetic GPU tests, NOT title rendering.

## Private title-file read-only admission

The owner-supplied local file in GAME (120181760 bytes) was supplied as an argument to the freshly built R249 neptune-pe.exe, not launched as a separate title process.
    neptune-pe run-ordinal-verified <redacted-owner-GAME-path> 19 5
    exit=2
    stderr=R249_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION
    stdout=empty

Input and inspector SHA-256 matched before and after. Neither the source nor title code was modified, mapped as executable, forwarded to Win32 CreateProcess, or committed. Owner local CLI SHA-256: 1708B471D3B5AE94E50250D8B10E8E561BC75B32560AA0B1222F3F6080EA3E0E.

DIVERGENCE STATUS: BLOCKED
EVENT: 0 (real title code never entered)
SUBSYSTEM: Xbox executable admission and platform service binding
EXPECTED: Every required Xbox import resolved to an authorized, type-correct service before guest entry
ACTUAL: Only one independent synthetic ordinal #77 service and one synthetic named service have verified Win64 callbacks
FIRST DIFFERENCE: R249_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION on the real title; no general verified Xbox import provider exists
REPRO COMMAND: neptune-pe run-ordinal-verified <owner-authorized-title-path> 19 5
ARTIFACT: owner-local stdout/stderr and SHA-256 pre/post, no private source uploaded
REGRESSION TEST: r249_cli_runs_only_verified_ordinal_service

## Remaining limitations

Production/provenance release and actual Xbox title boot remain BLOCKED. CPU game execution, shader lifting, command translation, texture residency/eviction, gameplay, FPSBOX, frame-time statistics, game long-soak and cross-hardware game parity remain NOT TESTED. The synthetic 6-case ABI differential and independent RTX 4060 GPU fixture must never be reported as gameplay compatibility or FPS.

Hosted GitHub Actions PR #70 run 46865212107 completed SUCCESS for publication-policy and windows-native at exact source eef2c34e681d01aae212f351b31e38f8a73a257489906c3a55e1290296864b4b, synthetic merge 0695425647918d384361e747d55784f1a003192e94debca379a5b7713042735e. Raw R214 checkout identity and R231 PR merge/source parents=2 PASS; R249 ordinal callback (6), malformed ordinal (7), CLI positive (6) and negative (5), unwind registration, R222 native loader and R240 D3D12 markers PASS. GitHub PR #70 merged via squash at main commit 22e5f5537bb070216e991633e264880f6ad323df0da0d5ed60b1f8514f543e4c; exact main Actions 46865726092 completed SUCCESS for both jobs with R211 exact HEAD, R214 checkout identity, R231 push source binding, and R249/R222/R240 markers in raw logs. Owner waived optional human peer review only; release and game boot remain BLOCKED, gameplay and FPS NOT TESTED.

Combined native source also preserves the concurrent original R249 Win32 host-export probe, plus RtlAddFunctionTable/RtlDeleteFunctionTable metadata registration on both named and ordinal synthetic calls. Original ordinal tests require unwind_registered=true and unwind_removed=true before successful CLI receipt. Owner executed the merged original Win64 CLI: the private title passed as a read-only argument returned exit=2, R249_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION; the separate typed host-export probe returned exit 0 with the expected child PID. Original game bytes and native executable hashes matched before and after the checks. Owner explicitly waived optional human peer review, not mandatory correctness, source identity, local permission, provenance or CI gates.

## Rollback / next safe action

The branch preserves the source baseline and R50. To roll back after integration, perform a reviewed Git revert of the R249 squash integration SHA in a separate branch and rerun exact CI. Do not reset main or modify GAME, dev, github-workspace, ref, R50, or unrelated team worktrees.

NEXT SAFE ACTION: derive an original synthetic two-import service-table fixture and verify all-or-none multi-symbol admission and typed callbacks, without allowing unknown game title code to execute.

Sources: https://learn.microsoft.com/en-us/cpp/build/x64-calling-convention
https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getprocaddress
