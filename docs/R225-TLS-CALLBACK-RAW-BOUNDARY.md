# R225 — TLS callback target raw-backing boundary

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base main: 563118d23d630551930ac3d1a29a2a7a588e7dd87445011dc975e59c767ff1e9
Local branch: investigation/r225-reconciled-20261202
Classification: INVESTIGATION
Scope: synthetic, data-only PE32+ TLS metadata
Game execution: NOT TESTED
GPU/frame presentation/FPS/long soak: NOT TESTED
Release: BLOCKED
ETA: UNKNOWN

## Invariant

The supported synthetic TLS metadata subset must not accept a callback
target solely because its RVA belongs to a zero-filled virtual section tail.
This is a conservative source-backing rule, not a claim about the full
Windows loader contract or executable page permissions.

## Observed RED on unchanged base source

Fixture: existing 0x600-byte synthetic PE32+ file with .text raw RVA
[0x1000, 0x1200) and virtual RVA [0x1000, 0x1300).
Only the first TLS callback VA is changed to ImageBase + 0x1200.
The callback array is file-backed; the target has no source byte.

An isolated investigation worktree started at exact R224 main; its test was
run before any production source change. On owner Windows:

cargo test --locked --offline --test pe_directories tls_callback_target_in_zero_filled_virtual_tail_fails_closed -- --test-threads=1

Observed: test FAILED, exit 101 from Rust test harness.
Actual: Ok(DirectoryReport { imports: [], tls: Some(TlsMetadata {
  template_rva: 4432, template_bytes: 4, zero_fill: 16,
  index_rva: 4464, callback_rvas: [4608]
}) })
Expected: Err(Invalid("metadata not backed by file bytes"))
First difference: accepted unbacked TLS callback target RVA 0x1200.

## Smallest source change

src/pe_directories.rs, validate_tls: for each nonzero callback target,
replace view.mapped_section(dest, 1) with view.backed(dest, 1).
No loader, import resolver, executable memory, callback execution,
or new dependency is introduced.

tests/pe_directories.rs:
- tls_callback_target_in_zero_filled_virtual_tail_fails_closed
  rejects RVA 0x1200 with exact expected error.
- tls_callback_target_at_last_raw_byte_is_still_bounded
  accepts RVA 0x11ff as inert metadata and verifies input bytes unchanged.
  The fixture writes one 0xc3 byte at raw offset 0x3ff but never executes it.

## Observed GREEN on owner Windows

cargo test --locked --offline --test pe_directories -- --test-threads=1
PASS: 23/23 (includes both new controls).

cargo fmt --all -- --check
PASS: exit 0.

cargo clippy --all-targets --locked --offline -- -D warnings
PASS: exit 0.

cargo test --locked --offline -- --test-threads=1
PASS: 65/65 (CLI 6, image map 21, PE32+ 6, directories 23, reader 9;
library/main/doc test targets each have 0 tests).

cargo build --locked --offline
PASS: exit 0.

pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/git-blob-pair-tests.ps1
PASS: all three exit 0; source-policy negatives, tracked-text/history
checks, scratch cleanup negatives and independent SHA-1/SHA-256 blob
oracle reported PASS.

## Reconciliation and native Windows oracle

The R222 teammate integrated a new synthetic native MSVC DLL/host loader
witness on main 563118d23d630551930ac3d1a29a2a7a588e7dd87445011dc975e59c767ff1e9.
Only the original R225 regression and source commits were cherry-picked
onto that exact source; README/timeline were reconstructed to preserve
R222 evidence. No duplicate PE parser or title binaries were imported.

Owner Windows after reconciliation:

pwsh -NoProfile -NonInteractive -File .\\tests\\r222-native-loader.ps1 -RepoRoot .

PASS: LoadLibraryExW, GetProcAddress, native TLS-before-DllMain,
static TLS worker isolation, missing DLL/export negatives, C event-order
mutant rejected, 2/2 explicitly enabled Rust tests against the same
original MSVC DLL bytes and scratch cleanup.
The normal Rust suite was 65/65 PASS with 2 R222 tests ignored until this
mandatory, explicit native differential step. Clippy, format, publisher
selftests, Git SHA-1/SHA-256 oracle, native build and EXE self-inspection
also PASS. R50 SHA-256 remains unchanged.

This is actual Windows execution of *original synthetic test code*,
NOT an Xbox title, private game executable, renderer, GPU or FPS test.

## Evidence boundary and integration gates

All outcomes above are observed owner-local Windows executions, not
GitHub-hosted CI. A later PR must establish exact source HEAD and BOTH
publication-policy and windows-native SUCCESS before any integration claim.
Independent human review approval is not asserted. No GAME data or original
runtime source/history was copied; protected R50 was not modified.

The accepted last-byte control establishes raw backing only. It does NOT
prove executable permissions, valid x86-64 instructions, ABI, loader
semantics, callback safety, or game compatibility.

Rollback: reviewed revert of the exact R225 source and regression changes.
Never force-push main. Preserve all teammates' branches and worktrees.
