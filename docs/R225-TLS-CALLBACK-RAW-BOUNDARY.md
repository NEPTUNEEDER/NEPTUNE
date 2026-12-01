# R225 — TLS callback target raw-backing boundary

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base main: f5e9457f49e5764f088110310c2210453b4ef41b2ecf69e0c2c20ef39b75c784
Local branch: investigation/r225-counterexample-20261202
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

A separate detached worktree at the exact R224 main commit received only
the new test file (the production source stayed unchanged). On owner Windows:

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

## Reconciliation onto current main

After the RED/GREEN audit against R224 base f5e9457f, remote main advanced
to 563118d23d630551930ac3d1a29a2a7a588e7dd87445011dc975e59c767ff1e9
with R222 native Windows synthetic DLL differential and R223 corrections.
A read-only merge-tree of the original R225 branch found a documentation
conflict in docs/ENGINEERING-TIMELINE.md. No original branch was rewritten.
Two source/test commits were cherry-picked into a fresh worktree based on
563118d. README and timeline were then updated without dropping R222 or R223.
On that exact source the default offline Windows Rust suite passed 65/65;
two R222 fixture-dependent tests were IGNORED by the default runner and are
not counted as R225 loader evidence. Rustfmt, strict Clippy and build passed.
The separate R222 native Windows loader regression was subsequently executed
on this reconciled source with:

pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .

Observed: R222_REAL_WINDOWS_LOADER_DIFFERENTIAL_PASS, 2/2 explicitly enabled
Rust fixture tests PASS, Win32 import binding and TLS ordering/isolation PASS,
missing DLL/export negatives PASS, callback-order mutant rejected,
owned scratch cleaned, exit 0. This is native Windows synthetic DLL execution
through the OS loader, not NEPTUNE execution of guest code.
Per-run observed SHA-256: DLL
81BAE5FC73CAF0B0897FD295E0C61030F4C93483CF97469FC3012375EA312637
and native host
642EE404E1CD2DE35865FDD37328212B9460A20340B92C98A433B543176FF72B.
Exact R225 PR #20 hosted CI 46766363743: publication-policy and windows-native both SUCCESS on source 4335f7e5ea26ef9d6ad70b863242b78f8bfbdb0c82c59d3438636faf939c5b09. Post-merge main CI 46767182745: both jobs SUCCESS on c5382e110f70302dac5deac566113eb6f13943c9e1f4be42c4af1f65fb15108c. Main source and test Git SHA-256 blobs equal the tested R225 source. Independent human approval NOT OBSERVED.

## Evidence boundary and integration gates

Owner-local RED/GREEN and native Windows differential evidence is separate
from hosted GitHub CI. Exact PR #20 and post-merge main runs above have now
completed with both required publication-policy and windows-native jobs SUCCESS.
This closes R225 source integration only, not title execution, GPU or release.
Independent human review approval is not asserted. No GAME data or original
runtime source/history was copied; protected R50 was not modified.

The accepted last-byte control establishes raw backing only. It does NOT
prove executable permissions, valid x86-64 instructions, ABI, loader
semantics, callback safety, or game compatibility.

Rollback: reviewed revert of the exact R225 source and regression changes.
Never force-push main. Preserve all teammates' branches and worktrees.
