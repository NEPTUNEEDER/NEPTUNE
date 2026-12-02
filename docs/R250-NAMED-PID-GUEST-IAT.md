# R250 — original named guest service through Win64 private IAT

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base main: 22e5f5537bb070216e991633e264880f6ad323df0da0d5ed60b1f8514f543e4c
Branch: investigation/r250-synthetic-win32-iat-20261202
Class: INVESTIGATION
Owner hardware: Windows x86-64 / Rust 1.100.0 / RTX 4060
Game boot: BLOCKED
Gameplay, FPS, real-title long soak: NOT TESTED
Production release: BLOCKED
Calendar completion date: UNKNOWN

## Objective and precise boundary

Connect R234/R249's original, fixed synthetic PE32+ guest caller with R249's
fixed Win32 host-export probe, preserving the real Win64 ABI, the existing
private IAT, W^X, and R249's dynamic unwind-table lifetime. This is one
independent host API-backed synthetic service, not a general Xbox loader.

New exact source variant changes only the original R234 PE import symbol
NeptuneSubU32 to NeptunePidU32, in the existing 0x600-byte owner-authored
fixture's on-disk 0x4d2..0x4e0 name range. The reviewed import DLL
NEPTUNE_HOST.DLL, lookup/IAT thunks, PE geometry, and 21-byte x64 caller
remain fixed; the full source is compared against the exact allowed bytes.

Native path:
1. R228 bounded PE module scanner requires exactly NEPTUNE_HOST.DLL
2. Bounded symbol scanner requires one import-by-name and zero ordinals
3. Original R234 PE image mapper remains DATA ONLY
4. Private 8192-byte committed allocation has 4096-byte RW code page and
   4096-byte separate RW, non-executable IAT/UNWIND_INFO page
5. Only original 21 reviewed instruction bytes copied to private first page
6. IAT points to original typed Win64 extern "system" guest service adapter
   fn(u32,u32)->u32, with two guest arguments ignored for this exact service
7. Code page becomes RX, never RWX; instruction cache flushed
8. R249 RtlAddFunctionTable and lookup verify correct unwind entry first
9. Guest caller loads the private IAT and makes a Win64 native indirect call
10. Adapter calls existing R249 probe_host_export with three fixed literals:
    kernel32.dll / GetCurrentProcessId / u32-void. R249 GetModuleHandleExW(0)
    acquires a module reference; GetProcAddress resolves only the exact export;
    the host call uses its documented fn()->u32 ABI; FreeLibrary releases it
11. Guest caller returns the PID; dynamic function table is deleted and
    absence is verified before private pages are released
12. Result must be nonzero and equal to the current process PID before PASS

No arbitrary guest-provided module, export, signature, code bytes, jump
address or imported PE is executable. If the fixed host lookup fails, the
adapter returns the sentinel 0 and the outer native execution reports an
error after unregistering unwind and releasing owned memory. A failed
unwind teardown follows existing R249 fail-closed leak-on-uncertain rules.

## Test-first RED

Test 1: run_verified_synthetic_pid_import_pe did not exist.
  cargo test --locked --offline --test import_bridge r250_original_named_pid_service_calls_host_and_rejects_mutants -- --nocapture --test-threads=1
  RED exit 101; Rust E0432 unresolved import.
  Commit 38ad9207215d7ef459d5f22f1c4d0df4aef6f22f54c3aafd6f7c64da5db084f9

Test 2: CLI command run-pid-verified did not exist.
  cargo test --locked --offline --test import_bridge r250_cli_process_id_crosses_original_synthetic_guest_iat -- --nocapture --test-threads=1
  RED exit 101; child process exit 2 where exact native PID success exit 0 required.
  Commit ddef185c65ed04504dc92ad522d5c93c94ddd7bd0209a13e3eb9746deaf83e21

Implementation:
  Commit 3b4c6ec4b5e417ed11b8966152cf9f84eced2ddf1a09008199c22ad70789c9fb

## GREEN owner Windows

  R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8
  R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4
  R250 import_bridge full 13/13 PASS

The child-process test measures PID using Command::spawn().id() and compares
it with a return value obtained via a native instruction stream's private
IAT and existing host Win32 API probe. It also checks code-page RW -> RX,
separate private IAT remaining RW, nonzero IAT target, function table
registration and removal, and freed allocation. Mutants cover unknown
export/provider, changed IAT/ILT, opcode mutation, file overlay, and
cross-variant name/ordinal confusion. CLI checks overflow/extra argument,
wrong variant and non-PE file.

Full fresh owner commands, all exit 0:
  cargo fmt --all -- --check
  cargo clippy --all-targets --locked --offline -- -D warnings
  cargo test --locked --offline --quiet -- --test-threads=1
  cargo build --locked --offline
  pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
  pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
  pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
  pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

R222 native MSVC loader: R222_REAL_WINDOWS_LOADER_DIFFERENTIAL_PASS and
R247_WIN64_FORWARDER_PASS / R247_FORWARDER_MUTANT_REJECTED.
Physical owner RTX 4060: R240_PHYSICAL_D3D12_PASS adapter=10de:2882,
loops=4, bytes_per_buffer=4096, gpu_copy_bytes=16384. This is a distinct
bounded synthetic copy/fence/readback fixture, not rendering or title FPS.
Default Rust tests retain ignored owner-only cases; they are NOT TESTED.
Hosted CI must be verified separately on the exact PR head and main SHA.

## Private title input: fail-closed read-only observation

Owner GAME path remained entirely outside GitHub and generated artifacts.
Input length: 120181760 bytes
CLI executable SHA-256: DDC8C612849FAD2D7CBA0D25C34B0866B830463FEB185BD71BDB54FE460F531F
Owner title SHA-256 before/after:
E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993

  neptune-pe run-pid-verified <owner-GAME-path> 19 5
  exit 2; R250_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION

The path was passed only to a file-reading, bounded 1536-byte synthetic
CLI gate. No Xbox title process or its instructions were launched. No
title asset, import string, cache, shader, key or byte sequence was
committed or uploaded.

## Divergence and limits

DIVERGENCE STATUS: BLOCKED
EVENT: 0 before title execution
SUBSYSTEM: real Xbox title OS services and import resolution
EXPECTED: all required Xbox imports map to reviewed ABI-compatible host
          services with correct lifetime and full guest/platform semantics
ACTUAL: one original synthetic named guest-to-host PID bridge with an exact
        private IAT and known Win64 ABI; no Xbox title service bound
FIRST DIFFERENCE: R250_UNSUPPORTED_SOURCE_LENGTH_NO_EXECUTION for private
                  GAME file; no real Xbox import/service resolution
REPRO COMMAND: neptune-pe run-pid-verified <authorized-title-path> 19 5
ARTIFACT: owner-local terminal output and before/after file hash
REGRESSION TEST: r250_cli_process_id_crosses_original_synthetic_guest_iat

Xbox ABI/services, arbitrary import binding, TLS/SEH integration, shader
lifting, D3D12.x translation, GPU residency/eviction, title frame
presentation, gameplay and FPSBOX remain unsupported or NOT TESTED.
No published competitor performance or third-party notes are treated as
verified NEPTUNE data. No completion date is supportable yet.

R50, GAME, github-workspace, dev, ref and other contributors' worktrees
remain protected. Former inherited-history redistribution is BLOCKED
per docs/SOURCE-PROVENANCE-GATE.md. No new dependencies are introduced.
Peer review is optional per owner instruction; source-bound CI, license,
GitHub restrictions, target evidence and release gates are not waived.

Rollback after integration: reviewed revert of R250 squash merge on a
separate successor branch, followed by fresh exact-source Windows CI;
never reset team worktrees or force-push main.

Next safe action: original two-import all-or-none admission using a
bounded synthetic PE. Reject the entire guest image before any native
entry call if one name, ordinal or typed service remains unresolved.

Primary documentation:
https://learn.microsoft.com/en-us/cpp/build/x64-calling-convention
https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getmodulehandleexw
https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getprocaddress
https://learn.microsoft.com/en-us/windows/win32/api/winnt/nf-winnt-rtladdfunctiontable
