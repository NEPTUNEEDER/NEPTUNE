# R221 - bounded synthetic PE32+ import and TLS directory validation

Date: 2026-12-02
Classification: INVESTIGATION
Main base: 2734e593f6992bb61ba10d4684b7681e9fd1c2eb35a14e5320cc3010cb4527d8
Branch: investigation/r221-pe-import-tls-20261202
Environment: Windows NT 10.0.26300 / x86_64-pc-windows-msvc / Rust 1.100.0
Game execution: NOT TESTED
Production: BLOCKED
Target completion date: UNKNOWN

## Purpose and authority

R220 can map a bounded PE32+ file into a Rust byte buffer and apply synthetic
DIR64 relocations. It does not resolve imports or initialize static TLS.

R221 is a read-only directory validation seam. It does not call LoadLibrary,
GetProcAddress, LdrLoadDll, VirtualAlloc, VirtualProtect, DllMain, any TLS
callback, or an image entry point. No memory is executable. It reads only
original, synthetic, locally constructed PE fixtures from tests.

Canonical reference: https://learn.microsoft.com/en-us/windows/win32/debug/pe-format

## Checked invariants

src/pe_directories.rs exports inspect_synthetic_directories(input, mapped_base).
It first calls the R220 map_synthetic boundary (16 MiB input/image maximum).

Import directory, PE32+ DataDirectory[1]:
- Optional header NumberOfRvaAndSizes and SizeOfOptionalHeader must cover the field.
- Directory RVA and size must be jointly absent or jointly present.
- Directory is a multiple of 20-byte IMAGE_IMPORT_DESCRIPTOR records and
  includes an entirely null descriptor; max 256 non-null modules.
- Directory bytes, DLL names, lookup and IAT tables, and hint/name strings
  must be backed by original raw section content, not zero-filled BSS.
- OriginalFirstThunk may be zero; then FirstThunk supplies the lookup.
- PE32+ uses 64-bit thunk entries, null-terminated within max 4096 per DLL.
- Limit aggregate imported symbols to 8192 across all modules to reject metadata
  multiplication through repeated thunks/DLL descriptors; input cap alone is not enough.
- Name imports contain a 16-bit hint and a printable, null-terminated ASCII
  name; ordinal imports have only the top bit and the low 16 ordinal bits set.
- DLL/module names are printable ASCII with no slash, backslash, or colon.
- The supported *unbound synthetic* subset requires lookup and IAT words
  to match. Bound or already-resolved imports are explicitly rejected.
- No library is loaded and no address is resolved.

TLS directory, PE32+ DataDirectory[9]:
- Exactly 40 bytes; raw section-backed, not zero-filled.
- Four 64-bit VA fields: StartAddressOfRawData, EndAddressOfRawData,
  AddressOfIndex, AddressOfCallBacks.
- VAs are interpreted relative to mapped_base; rebasing requires R220 DIR64
  fixups at the source fields (and callback array entries, if any).
- Template start/end must both be null or both non-null, end >= start,
  and nonempty template bytes raw section-backed.
- Zero fill + initialized template length must remain <= 16 MiB.
- Index slot must be a 4-byte aligned writable-in-principle mapped location.
  Actual write access, TLS slot allocation, TEB/GS mechanics are NOT TESTED.
- Optional callback array must be 8-byte aligned, contain <=128 callbacks,
  be raw section-backed, be null-terminated, and point into mapped sections.
  These pointers are DATA, never invoked.
- Unsupported reserved TLS Characteristics bits are rejected.

This is a deliberately conservative *subset*, not an assertion that Windows
rejects every file outside it. No API-set lookup, forwarded export, delay-load,
bound import, duplicate dependency handling, per-thread memory, unwind, or
Windows loader-lock behavior is implemented. DOS/COFF/section checks come from
R218/R220 and remain independent.

## Owner-local observations before publication

Commands used from the isolated branch:

    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline --jobs 2 -- -D warnings
    cargo test --locked --offline --jobs 2 --test pe_directories -- --test-threads=1
    cargo test --locked --offline --jobs 2 -- --test-threads=1
    cargo build --locked --offline --jobs 2
    pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File .\tests\git-blob-pair-tests.ps1
    .\target\debug\neptune-pe.exe --version
    .\target\debug\neptune-pe.exe inspect .\target\debug\neptune-pe.exe
    .\target\debug\neptune-pe.exe inspect .\README.md

R220 baseline: 42/42 Rust tests PASS, strict Clippy PASS.
R221 focused: 19/19 tests PASS.
R221 combined: 61/61 Rust tests PASS, strict Clippy PASS, fmt PASS,
native build PASS.
Publication policy self-test and exact workspace scan PASS; independent Git
SHA-1/SHA-256 blob-oracle tests including negative controls PASS.
Native EXE self-inspection PASS; malformed README input rejected with exit 2.
The owner-local native EXE used was freshly built from this branch, SHA-256
639BD56CADF60F0D456582DBDFD80C152FEF1B9F6D177873B6B34351A5B30998.

First R221 focused run was 17 PASS / 1 FAIL. The failing negative fixture
shortened SizeOfOptionalHeader but did not move the section table, so the R220
mapper correctly rejected section layout earlier than the targeted R221
optional-header-count gate. The synthetic test fixture was corrected to
relocate both 40-byte section records. Then 18/18 PASS, followed by 19/19 when the aggregate-budget regression was added.

A separate ad hoc native smoke command failed in PowerShell 5.1 because
ErrorActionPreference=Stop intercepted *expected* stderr from malformed input.
It was rerun with the expected-negative command captured in a bounded
ErrorActionPreference=Continue scope and exit/diagnostic asserted; exit 2 PASS.
This is a test command harness issue, not a title-runtime defect.

An isolated source-only mutation disabled the aggregate symbol cap. The
repeated-thunk budget regression rejected it with cargo exit 101; the scratch
copy was deleted. The unmodified R221 test passed again. This proves the
negative gate detects that specific memory-amplification defect.

## Differential record

DIVERGENCE STATUS: PASS (R221 offline synthetic metadata only)
EVENT: 1
SUBSYSTEM: PE32+ import descriptor / TLS VA interpretation
EXPECTED: KERNEL32.dll, named ExitProcess hint 0x13 and ordinal 7; TLS
template RVA 0x1150 length 4 and callback RVA 0x1000, after proper DIR64
rebase from 0x140000000 to 0x150000000
ACTUAL: matches the independently constructed fixture bytes and expected RVAs
FIRST DIFFERENCE: NONE for the tested synthetic fields
REPRO COMMAND: cargo test --locked --offline --test pe_directories
ARTIFACT: tests/pe_directories.rs
REGRESSION TEST: import_names_ordinals_and_terminator_are_observed_without_binding
REGRESSION TEST: tls_rebase_requires_relocation_of_all_va_fields_and_callback

The fixture bytes and expected values are independent static calculations.
There is NO independent native Windows image loader execution differential.

## Release / rollback

Public source consists solely of new Rust code and synthetic tests.
No old repository objects, original proprietary program, leaked shader cache,
keys, game assets, private logs or title-derived bytes were migrated.
Protected R50 is unchanged; the original checkout is preserved.

Exact-head GitHub PR #13 CI run 46761064101: PASS for publication-policy
and windows-native. Post-merge main run 46761395501: PASS for both jobs at
commit d38d0f85c4cdf4972c39e1309c5201274ca96f3dd4baf98fda9fecc51541525f.
Independent human PR reviews observed: 0. Default branch main, Description
and Topics were updated with readback. Game execution remains NOT TESTED. Production and 1:1 old-runtime import BLOCKED.
Game execution, real GPU commands, physical VRAM telemetry, native gameplay,
FPS capture and long soak NOT TESTED.

Rollback: revert only the R221 scoped commits on a review branch. R220 source
base is the known-good return point; do not force-reset public main or modify
the protected R50 executable.

Next safe action: prove this data-only parser against an independent synthetic
host API/oracle for one import/TLS boundary before designing native binding.
