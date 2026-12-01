# R222 — bounded synthetic PE32+ imports and TLS metadata

Date: 2026-12-02
Classification: INVESTIGATION
Origin commit: 2734e593f6992bb61ba10d4684b7681e9fd1c2eb35a14e5320cc3010cb4527d8
Target: Windows 11 Pro build 26300, x86-64 MSVC, Rust 1.100.0, Git SHA-256 repository

## Decision

Extend the independently written R220 data-only mapper with one PE32+ metadata
reader. Use a bounded Rust Vec image and source-file raw-section backing checks.
Do not allocate executable pages, resolve host DLL symbols, modify the IAT,
initialize a Windows TLS slot, start threads, invoke TLS callbacks or entry points.

NEPTUNE does not yet have an authorized native Xbox-title execution substrate.
Code that parses imports and TLS does not prove compatibility.

## Source

- src/pe_metadata.rs: inspect_synthetic_metadata, ImportModule, ImportSymbol,
  TlsMetadata. The public call constructs a synthetic mapped image via R220.
- src/lib.rs: exports pe_metadata.
- tests/pe_metadata.rs: 27 original synthetic fixtures and negative controls.
- The existing PE inspector, mapper and CLI remain unchanged.

## Bounded behavior

1. Independently cap input and mapped image to R220's 16 MiB bound.
2. Read import directory index 1 (PE32+, 20-byte IMAGE_IMPORT_DESCRIPTOR).
   Require a complete, zero-terminated descriptor array, supported unbound
   metadata, nonempty ASCII DLL name, 8-byte aligned INT/IAT, and a zero-
   terminated thunk array. Parse 64-bit ordinal and hint-name imports without
   binding. Max 32 import modules, 256 symbols per module and 128 ASCII name
   bytes. Reject all unsupported fields rather than emulating binding.
3. Read TLS directory index 9 (40-byte IMAGE_TLS_DIRECTORY64). Treat its
   first four pointer fields as virtual addresses, NOT RVAs. Convert relative
   to the requested mapped ImageBase. Reject stale VAs after rebasing.
   Validate initialized template bytes and optional callback addresses.
   Return index RVA and callback RVAs as DATA. Max 64 KiB initialized plus
   zero-fill template, max 32 callbacks. No callbacks are executed.
4. For every metadata span used, require bytes to be present in PE headers
   or a section's raw data. Values only present in zero-filled virtual BSS
   are rejected; any offset or length that exceeds the mapped image fails.
5. No third-party source, shader cache, game-derived bytes or executable
   is incorporated.

## Independent test oracles

- Valid named symbol has hint=7, ASCII name Alpha and IAT RVA 0x1080.
- Ordinal import has the high-bit flag and ordinal=3, no reserved bits.
- TLS initialized template is ASCII ABCD, zero-fill=8,
  AddressOfIndex=ImageBase+0x1150 and callback=ImageBase+0x1180.
- A manually enumerated list of six DIR64 relocations rebases TLS pointer
  fields from base 0x140000000 to 0x150000000.
- Mutation negatives cover descriptor terminators and sizes, missing and
  malformed names, IAT backing and alignment, ordinal reserved bits, TLS
  stale VA, reversed template, callback range and termination, zero-fill
  budget, directory truncation and partial file buffers.

## Reproduction

```powershell
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline --jobs 2 -- -D warnings
cargo test --locked --offline --jobs 2 --test pe_metadata -- --test-threads=1
cargo test --locked --offline --jobs 2 -- --test-threads=1
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File .\tests\git-blob-pair-tests.ps1
cargo build --locked --offline --jobs 2
```

Observed owner-local tests: 27/27 R222 and 69/69 total Rust PASS.
The RED control failed compilation with E0432 before the module existed.
The first strict Clippy attempt found collapsible_if. The conditional was
simplified, no warning was suppressed, and strict Clippy and full Rust suite
subsequently passed. At document creation: exact GitHub PR and post-merge
CI are NOT TESTED.

## Differential contract

DIVERGENCE STATUS: PASS (synthetic metadata only)
EVENT: 1
SUBSYSTEM: PE32+ TLS relocation
EXPECTED: the five TLS VA fields are shifted from ImageBase
0x140000000 to 0x150000000 using DIR64 relocation entries
ACTUAL: identical 64-bit values observed at manually enumerated RVAs
0x1100, 0x1108, 0x1110, 0x1118 and 0x1160
FIRST DIFFERENCE: NONE in tested synthetic RVAs
REPRO COMMAND: cargo test --locked --offline --jobs 2 --test pe_metadata relocated_tls_vas_match_independent_base_delta_oracle
ARTIFACT: tests/pe_metadata.rs
REGRESSION TEST: relocated_tls_vas_match_independent_base_delta_oracle

Microsoft PE format specification:
https://learn.microsoft.com/en-us/windows/win32/debug/pe-format

## Reference inventory limits

The local Victory Diagnostics README describes PID-bound PresentMon CSV capture.
It explicitly warns that no frame rows means no reportable frame rate.
No Victory executable was run by R222; no PresentMon trace was produced.
The local mr Hydrate text notes include references to allegedly leaked GDK
material and community claims. No such materials, hashes or paths were
incorporated, copied, compiled or published.

The GAME inventory contains .exe, .xvd, .rpf and .dll files. Their provenance
and execution rights have NOT been established. No title code was opened,
executed or benchmarked. No extrapolated gameplay, shader, FPS or long soak.

## Gate

Native PE import/TLS parser tests: PASS on synthetic fixtures.
Actual loader ABI bridge: NOT TESTED.
Authorized title execution: NOT TESTED.
GPU commands, D3D12 translation and VRAM: NOT TESTED.
Physical gameplay and 30-minute soak: NOT TESTED.
Inherited-source migration and production release: BLOCKED.
Release ETA: UNKNOWN.

Rollback: reviewed revert of the R222 commits only, preserving protected R50
and existing main history.

Next safe action: verify source identity, publication-policy and native-Windows
CI at the exact PR head before any merge.
