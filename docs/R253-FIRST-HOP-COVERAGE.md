# R253 — Redacted first-hop import coverage, not title execution

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Original source baseline: f0ad24fb2235c3ccb3a84affd88ad9eaa7d1f64f50eaa1f90733e7a09dcd43cd
Branch: investigation/r253-first-hop-20261202
Class: INVESTIGATION
Target: owner Windows x86-64, Rust 1.100.0, pinned kernel32 Win64 fixtures only
Boot: BLOCKED
Actual title gameplay/FPS/soak: NOT TESTED
Production/source migration: BLOCKED
Completion ETA: UNKNOWN

## Goal and exact scope

Count source-file imports with a *potential* name-and-module match to
the two host Win32 exports proven by R251's original native synthetic fixture.
The only candidate pairs are KERNEL32.DLL:GetCurrentProcessId and
KERNEL32.DLL:GetCurrentThreadId. Module comparison is ASCII-case-insensitive;
export comparison is exact case-sensitive. The scan uses the existing R228/R246
bounded and fail-closed descriptor/IAT parser, never resolves an import, loads
a DLL, executes guest code, publishes a private name, or simulates success.

Public CLI: `neptune-pe first-hop <path>`. A successful scan exits 0 as a
*diagnostic only*, and always prints `R253_TITLE_IMPORTS_VERIFIED=0`,
`R253_TITLE_EXECUTED=0`, `R253_BOOT_GATE=BLOCKED`. Name matches are
NOT verified service ABI matches, not Windows loader export resolution,
and not the Xbox module/ABI bridge. On a malformed PE, the CLI exits 2 and
does not print any partial R253 report.

No new dependency. No frame scheduling, D3D12 translation, shader lifting,
RAM optimization or GPU resident allocation is claimed.

## Test-first and regression

RED: `cargo test --locked --offline --test import_symbols
r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution
-- --exact --nocapture --test-threads=1` exited 101 on owner Windows because
the new first-hop CLI still exited 2 instead of reporting safe metadata.
The RED failure is a real user-visible behavior, not a compilation failure.
Commit cec5335 preserved the exact RED test.

GREEN: same focused test exited 0, 1/1 PASS, with marker
`R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2`.
It tests a genuinely authored PE32+ containing an exact pinned Win32
name, another DLL with the same symbol (must count zero), and a mutated IAT
(must reject without any output). No game bytes are present in fixtures.

The original `scan_import_symbols` public interface and aggregate results
are preserved by routing through the same bounded scanning function.
The ASCII name check is allocation-free, with two constant allowlisted
sequences and per-byte comparisons. No unbounded hash table or new framework.
R253 never treats these matches as an approved title binding.

R253 Windows CI test-first policy RED: source-policy -RepoRoot exit 1,
`R211_NATIVE_CI_INCOMPLETE` while the mandatory native R253 step was absent.
SelfTest included four removed/disabled/missing-throw negative mutants.
After the workflow step was inserted, source-policy -SelfTest and -RepoRoot
exited 0. Required marker: `R253_FIRST_HOP_NATIVE_CI_PASS`.

Strict Clippy caught one real `needless_range_loop` warning at -D warnings
after initial full Rust suite passed. Changed the loop to use
`modules.iter().enumerate()` and reran strict Clippy, Rustfmt, full Cargo
suite and offline build: all exit 0. No lint suppression was added.

## Private owner executable read-only boundary

Owner-provided PE32+ input, size 120181760 bytes, was inspected with the
new native R253 CLI. The before/after source SHA-256 and native CLI SHA-256
were compared locally and matched. No hash, path, symbol name, title byte
or per-import identity was committed.

```text
R253_IMPORT_MODULES=68
R253_IMPORT_NAMED=563
R253_IMPORT_ORDINAL=24
R253_HOST_CANDIDATES=0
R253_TITLE_IMPORTS_VERIFIED=0
R253_TITLE_EXECUTED=0
R253_BOOT_GATE=BLOCKED
```

Interpretation: none of the recorded direct import pairs matched BOTH
pinned R251 KERNEL32 functions. This does not exclude API-set forwarding,
dynamically resolved exports, or an eventual independently verified Xbox
service implementation. Zero *candidate names* is NOT a benchmark or a
proof that all 587 thunks are inherently incompatible.

First difference / negative admission:

DIVERGENCE STATUS: BLOCKED
EVENT: 0
SUBSYSTEM: first-hop host/guest import service contract
EXPECTED: every required guest service has an authorized, typed, live
          provider and validated loader/ABI/lifetime before title entry
ACTUAL: 587 name/ordinal import records parsed, 0 direct candidates for
        the two already proven host Win32 APIs; zero title services verified
FIRST DIFFERENCE: no proven title-specific import service binding
REPRO COMMAND: neptune-pe first-hop <authorized-file>
ARTIFACT: owner-local read-only evidence; path and hashes withheld
REGRESSION TEST: r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution

## Reference audit boundary

Read-only index of D:\Projects\NEPTUNE\ref included VIctory, foxhound,
ReVIctory, VIctory-xmem, native/graphics/shader references, and MrHydrate
notes. The VIctory-NVIDIA and foxhound LICENSE files contain GPLv3.
NEPTUNE is GPL-3.0-only, but a matching license does not prove rights to
specific inherited artifacts. No code or nonpublic data was copied.

VIctory-NVIDIA's Windows memory guidance reports system commit exhaustion
despite free RAM; ReVIctory's streaming notes describe ordering and map
lifetime trade-offs. These are *reference claims*, not observed NEPTUNE
benchmarks, so no memory optimization or frame generation feature was added.
One provided note labels an Xbox GDK artifact as leaked; its binary/hash
and any NDA-only GDK data were excluded from the implementation.

Primary public context:
https://github.com/microsoft/GDK
https://learn.microsoft.com/en-us/gaming/gdk/docs/gdk-dev/intro/introduction
https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getprocaddress

## Reproduction

```powershell
cargo test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
```

Observed owner Windows: full Rust tests PASS; Rustfmt PASS; strict Clippy
PASS; offline build PASS; source policy PASS; R253 native CI four mutants
rejected; R250 Windows SDK CONTEXT layout and deliberately wrong offset
PASS; R222 native MSVC DLL/TLS/ordinal/forwarder PASS; R240 physical owner
RTX 4060 D3D12 four 4096-byte exact copy/fence/readback loops PASS,
with its negative mutations. These physical fixtures do not render game frames.

Exact-head PR and post-main hosted CI: NOT TESTED at original documentation snapshot.
Subsequently verified on 2026-12-02:
- GitHub PR #78: https://github.com/NEPTUNEEDER/NEPTUNE/pull/78
- Exact-source PR Windows Actions:
  https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46876614090
  completed SUCCESS, both publication-policy and windows-native. Raw
  R231_PR_MERGE_SOURCE_BINDING_PASS merge=2bf18fbe source=93404fb parents=2.
- Non-force guarded fast-forward main: 6d2d953 -> 93404fb, readback exact SHA.
- Post-main Windows Actions:
  https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46877102520
  completed SUCCESS, both required jobs. Raw R214_CI_IDENTITY_PASS
  sha=93404fb, R253_FIRST_HOP_NATIVE_CI_PASS,
  R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2,
  R253_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4, R222 loader,
  R251 Win32 IAT, R240 D3D12 native CI, R250 unwind.
- GitHub default branch=main; repository Description and Topics updated
  after source verification. The existing original source and all concurrent
  R251 title admission commits remain present in the Git history.

No title instructions executed. Known-good R50 and all protected GAME/ref/dev
workspaces remain unchanged. Only new original source on its isolated R253
worktree is being proposed; no previous repo history is migrated.

Rollback: preserve origin/main baseline f0ad24f and other owners' commits.
Revert only R253-specific commits on a reviewed branch, then rerun exact-source
policy and native Windows CI. Never force-reset main.

Next safe action: verify one documented, independently authored Xbox service
contract with exact signature, ownership and negative return semantics on an
original synthetic PE before enabling any guest title entry.
