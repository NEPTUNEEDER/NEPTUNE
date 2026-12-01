# R220 — Synthetic PE32+ image and DIR64 mapping

Date: 2026-12-02
State: INVESTIGATION
Source base: 5a4a61bda22b4f33534b98a03973a040f0276e324d914b6675160c7b0dbe34ed
Workspace: D:\Projects\NEPTUNE\investigation\NEPTUNE-R220-PE-IMAGE-MAP-20261202
Target: Windows 11 Pro build 26300 / x86_64-pc-windows-msvc / Rust 1.100.0

## Purpose

R218 inspected DOS, COFF, optional and section headers without loading raw section
data. It did not construct a mapped image or apply base relocations.
R220 adds an independent, data-only synthetic image mapping step to expose the
first layout and relocation defects before executable virtual memory is considered.

## Contract and implementation

- src/image_map.rs exposes map_synthetic(input, mapped_base).
- Input length and mapped image SizeOfImage are independently bounded by 16 MiB.
- The mapping is a Rust Vec of DATA bytes. No VirtualAlloc, VirtualProtect,
  LoadLibrary, thread, TLS callback, DllMain, exception dispatcher or jump is used.
- The PE32+ inspector checks the input before section mapping.
- SectionAlignment and FileAlignment must be supported, power-of-two and
  consistent. Reject zero extents, header overlap, out-of-bounds raw and
  virtual sections, virtual overlap and raw overlap.
- Copy SizeOfHeaders once. Copy each raw section to its RVA. The remainder of
  VirtualSize is zero-filled. Reject virtual bounds shorter than raw extents.
- If mapping at the preferred ImageBase, leave relocation targets unchanged.
- If rebasing, reject IMAGE_FILE_RELOCS_STRIPPED or missing relocation directory.
  Require relocation data to be backed by section raw bytes.
- Parse IMAGE_BASE_RELOCATION block headers and Type/Offset entries.
  Support ABSOLUTE padding (0) and x64 DIR64 (10) only. Reject every other
  relocation type, malformed length, bad 4 KiB page alignment, duplicate patch,
  cross-section/out-of-bounds patch or patch inside relocation table.
- Use 64-bit wrapping arithmetic for relocation delta and target update.
- There is no import resolution, TLS template, exception directory registration,
  native host executable allocation, entry-point execution or graphics API.
  These remain NOT TESTED.

The strict overlap and alignment rules are the bounded R220 subset. The result
is not a claim that every Windows-loadable PE is accepted.

## Local verification commands

Executed on the owner Windows x86-64 machine:

```powershell
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline --jobs 2 -- -D warnings
cargo test --locked --offline --jobs 2 --test image_map -- --test-threads=1
cargo test --locked --offline --jobs 2 -- --test-threads=1
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File .\tests\git-blob-pair-tests.ps1
```

R220 initially FAILED strict Clippy for four modulo-alignment expressions.
The expressions were changed to is_multiple_of without weakening the lint.
The next focused run PASS: 21/21 synthetic mapper tests, strict Clippy PASS.
Final owner-local run after COFF-relocs-stripped negative: Rust 42/42 PASS
(21 original and 21 mapper), Rustfmt PASS, strict Clippy PASS, native build PASS,
publication policy selftest PASS, SHA-1/SHA-256 blob oracle PASS including
synthetic fault-injection cases. GitHub PR #10 CI run 46757809081 and
post-merge main CI run 46758122028 both finished SUCCESS (publication-policy
and windows-native) on exact source. The reviewed Git tree comparison showed
identical SHA-256 tree object 48fae3d7fbd293052f1ef121f5f0d1b80cadfbb96f70747e396520c9db5362fe
between PR HEAD and squash-merged main; independent human review count was 0.

Regression covers copied section bytes, virtual zero-fill, preferred base,
positive DIR64 rebasing and reverse delta, raw/virtual overlap, malformed block
length, wrong relocation type, unbacked relocation data, duplicate target,
cross-section patch, section alignment, stripped relocation flag, 16 MiB
input/image caps and byte-copy-only behavior.

## First-difference record

DIVERGENCE STATUS: PASS (offline synthetic section layout only)
EVENT: 1
SUBSYSTEM: PE32+ sections and base relocation
EXPECTED: a 64-bit pointer at RVA 0x1040 is shifted from 0x140001234 to
0x150001234 when loaded base changes from 0x140000000 to 0x150000000
ACTUAL: same value observed in R220 synthetic mapped buffer
FIRST DIFFERENCE: NONE for the test field RVA 0x1040
REPRO COMMAND: cargo test --locked --offline --jobs 2 --test image_map dir64_rebase_matches_independent_u64_oracle
ARTIFACT: tests/image_map.rs (original synthetic-only fixture)
REGRESSION TEST: dir64_rebase_matches_independent_u64_oracle

This is **NOT** a native Windows loader differential. The expected pointer
is an independent calculation from the documented PE relocation rule, not
an observed Xbox or Microsoft loader trace.

## Provenance and production gates

No previous suspended repository source, game executables, private title data,
shader caches, keys, old Git objects or logs are copied or committed.
The original R50 owner-local protected binary remains unchanged and is NOT used
as an executable fixture by this change.

Exact-source GitHub PR CI: PASS — 46757809081. Post-merge main CI: PASS — 46758122028 at main commit 28da79aeb96a4f607a185c3c5f52857140afae9ff3eec664cedd534c07fb3919. No human review approval recorded; source license and release gates stay separate.
Physical title CPU execution: NOT TESTED.
GPU D3D12 translation, shader semantic parity and VRAM residency: NOT TESTED.
Actual gameplay, FPS, frame-time and long soak: NOT TESTED.
1:1 inherited source migration and production release: BLOCKED.
Completion date: UNKNOWN.

Specification basis: https://learn.microsoft.com/en-us/windows/win32/debug/pe-format

Rollback: reviewed revert of R220's exact source/test/documentation commits.
Do not modify existing R50 or unrelated worktrees.

Next safe action: create an independent, data-only PE32+ import-table and
TLS-directory validation fixture with negative ABI bounds tests before any
native code execution or claim of title compatibility.
