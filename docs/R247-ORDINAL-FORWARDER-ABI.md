# R247 — Windows ordinal and forwarded export ABI differential

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Worktree: integration/r246-symbol-metadata-main-20261202
Parent: R246 aac747026b81e7bc39adce4325554e3a78ee03a580444070037ece4326c5320a
RED commit: 8d7a0b1cb77c7b8ceb23a650988111247696db1ff78cb33c6414e9efc213419b
Implementation commit: f3601b11aa1abd1908692ee103b7e6ad15d4094ffcd5e8b3e3e7239624ff53dd
Target: owner Windows x86-64 with MSVC /W4 /WX and Rust 1.100.0
Actual title execution: NOT TESTED
Game rendering / FPS / soak: NOT TESTED
Production release: BLOCKED
Completion date: UNKNOWN

## Boundary

Extends the existing original R222 native Windows loader oracle, not a general
title loader. The same owned synthetic C DLL is built with MSVC and exported
using tests/r247-exports.def. Function r247_ordinal_mix is exported at
ordinal 77 with NONAME. A separate symbol r247_forwarded_pid forwards to
KERNEL32.GetCurrentProcessId. Win64 host GetProcAddress resolves ordinal
and forwarder, invokes both, and checks unsigned 32-bit scalar return
values, source names and distinct out-of-range ordinal denial.

The Win64 native OS loader resolves this original synthetic DLL. NEPTUNE
itself does not bind external exports, execute arbitrary guest executable
bytes, implement Xbox APIs, handle title TLS/unwind, translate shaders or
render any frames. A physical native reference oracle is not emulation.

No title DLL, executable, assets, shader binary or game-derived material
were copied or committed. R50 and the owner's GAME tree remain unchanged.

## Failure and correction

Test-first RED commit 8d7a0b1: native R222 host reported
R222_FAIL=R247_ORDINAL_77_MISSING. Its wrapper failed with
R222_NATIVE_LOADER_FAILED and exit 1. No game executable was invoked.

After adding original C implementation and a .def file, physical Windows
printed R247_WIN64_ORDINAL_ABI_PASS and R247_WIN64_FORWARDER_PASS.

One early negative fixture changed the target forwarder to a symbol absent
from KERNEL32. MSVC LINK rejected it at build with LNK2001; this was a
link-time error and is NOT a runtime negative PASS. The corrected mutant
changes only the exported alias name in a uniquely owned scratch .def.
It now compiles, Windows loads the mutant, GetProcAddress cannot find
r247_forwarded_pid, and the host returns error 2 at
R222_FAIL=R247_FORWARDED_EXPORT. The wrapper asserts no false
R247_WIN64_FORWARDER_PASS and prints R247_FORWARDER_MUTANT_REJECTED.

GetProcAddress ordinal negative uses the out-of-range value 65535.
**It does not assume that a hole within an export address table returns
NULL.** Microsoft documents that nonconsecutive .def ordinals can yield
an invalid non-NULL pointer. NEPTUNE must validate EAT entries before
ever converting an untrusted ordinal into an executable function pointer.

## Observed owner native evidence

Run:
    pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .

Markers observed:
    R247_WIN64_ORDINAL_ABI_PASS
    R247_WIN64_FORWARDER_PASS
    R247_FORWARDER_MUTANT_REJECTED
    R222_NATIVE_EVENT_ORDER_MUTANT_REJECTED
    R222_LOADER_IMPORT_BINDING_PASS
    R222_STATIC_TLS_THREAD_ISOLATION_PASS
    R222_MISSING_DLL_NEGATIVE_PASS
    R222_REAL_WINDOWS_LOADER_DIFFERENTIAL_PASS
    R222_OWNED_SCRATCH_CLEANED

The explicitly ignored MSVC-dependent Rust differential was run:
2/2 PASS. The full normal Rust regression, fmt, strict Clippy, build,
source-policy SelfTest/RepoRoot and diff check all completed exit 0
on the R247 source before documentation-only changes. The ordinary
test suite still ignores four hardware-dependent fixtures.

Read-only private-file preflight was also repeated using the existing
R246 neptune-pe symbols command. Owner file size 120181760 bytes,
68 modules, 563 named thunks, 24 ordinal thunks (587 total),
exit 0. Exact private file and inspector SHA-256 matched before/after.
No title entry was executed. R50 baseline SHA-256 matched its protected
known-good value. Do not publish private file contents or symbol strings.

## First difference from desired game boot

EXPECTED: each imported Xbox/Win32 symbol bound to a verified provider
and signature, followed by controlled guest TLS/unwind and entry execution.
ACTUAL: verified Win64 reference GetProcAddress on an original synthetic DLL
only. No general Xbox symbol provider or title-specific ABI is installed.
DIVERGENCE STATUS: BLOCKED for title launch and gameplay
FIRST DIFFERENCE: Xbox import service contracts and general loader absent
REPRO: pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
REGRESSION: R247_WIN64_ORDINAL_ABI_PASS; R247_FORWARDER_MUTANT_REJECTED

## Source references

https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getprocaddress
https://learn.microsoft.com/en-us/cpp/build/exporting-functions-from-a-dll-by-ordinal-rather-than-by-name
https://learn.microsoft.com/en-us/windows/win32/debug/pe-format

## Rollback

Revert the R247 implementation commit, then RED test commit in reverse
order under review. Rerun R222 native differential, Rust suite and
source-bound GitHub CI. Do not force-push main or reset dirty legacy
workspaces. R50, GAME and team worktrees are not rollback targets.

Hosted PR #64 exact reconciled code source ed919961981dc5087ab983ca7c2edc892cbc42755e894bc1e9c1f58978124c39
was tested by GitHub Actions run 46860308935: publication-policy and
windows-native completed SUCCESS. Decoded native job observed
R231_PR_MERGE_SOURCE_BINDING_PASS source=ed91996 merge=227fc0f,
R247_WIN64_ORDINAL_ABI_PASS, R247_WIN64_FORWARDER_PASS,
R247_FORWARDER_MUTANT_REJECTED, R222_REAL_WINDOWS_LOADER_DIFFERENTIAL_PASS,
and R240_NATIVE_D3D12_CI_PASS. Owner-local fresh RTX 4060 native
D3D12 four 4096-byte GPU copy/fence/readbacks also completed PASS.
These results do not prove title execution or Xbox ABI. Any follow-on
source/documentation revision must be checked at its own exact head.

Next safe action: independent review of PR #64 before merging. Generic guest export resolver, title
execution, graphics and long-session game soak remain separate milestones.
