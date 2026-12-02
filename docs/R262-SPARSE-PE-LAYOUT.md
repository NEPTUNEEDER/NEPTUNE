# R262 — Sparse PE32+ image layout without guest allocation

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base: d00af6b4edc6cf7c9f1721153270e740cecc2cfad6a569da9ae7c00a57958967
Branch: integration/r262-sparse-pe-layout-20261202
Class: INVESTIGATION → EXPERIMENTAL metadata-only integration
Platform: owner Windows x86-64, Rust 1.100.0, existing original source
Title boot: BLOCKED
Title gameplay, FPS, rendered pixels and long soak: NOT TESTED
Production and provenance: BLOCKED
Completion ETA: UNKNOWN

## Specific failure boundary

The existing R220 map_synthetic(src/image_map.rs) deliberately limits its
input and SizeOfImage to 16 MiB. The authorized owner GAME has a
SizeOfImage of 184995840 bytes (about 176.43 MiB) and a file size of
120181760 bytes, so lifting that cap would allocate the whole image
without solving missing imported services, TLS and GPU platform behavior.

R262 does NOT change map_synthetic or its 16 MiB fixture limit.
It adds plan_read_only_image_layout<R: Read + Seek> and the CLI:

    neptune-pe layout <authorized-file>

This accepts larger PE32+ geometry for analysis without materializing
section bytes, mapping address space, rebasing pointers, activating TLS,
resolving imports or entering any guest instruction.

## Memory contract and byte accounting

The validated PE header is read through existing inspect_reader and read_at.
At most 1 MiB of header is allocated, read twice plus a small preamble.
The section vector is bounded to MAX_SPARSE_SECTIONS=256 and overlap
checks are O(n^2) within that hard count limit. No input-length Vec<u8>
or virtual SizeOfImage allocation is created.

For each section, reject zero extent, nonaligned RVA/raw start, raw source
past file length, virtual extent past SizeOfImage, and overlaps between
virtual extents or file-backed raw spans. The existing PE inspector
checks PE32+, section table and basic raw ranges first. All sums have
checked arithmetic and the advertised unbacked byte count is:

    SizeOfImage - SizeOfHeaders - sum(SizeOfRawData)

This is metadata, NOT memory committed by NEPTUNE and NOT a measurement
of Windows working set, GPU allocation, RAM consumption or disk I/O
saved. A valid layout is NOT executable admission or compatibility.

A 1 GiB virtual file test supplies only 512 readable header bytes;
trying to read any raw section byte fails the Read oracle. Exact measured
read total is bounded at 2048 bytes in this synthetic test, not a claim
about all possible 1 MiB headers.

## Test first, first differences and regressions

Native RED on unmodified 280469c source:

    cargo test --locked --offline --test sparse_layout -- --nocapture --test-threads=1
    exit=101, tests=0/2
    R262_MISSING_LAYOUT_CLI
    R262_WRONG_REJECTION_0

Native GREEN on owner Windows:

    R262_LARGE_LAYOUT_CLI_PASS
    R262_SPARSE_NEGATIVES_PASS cases=7
    R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048
    R262_REORDERED_NONOVERLAP_PASS
    4 passed; 0 failed

Seven original one-field mutants reject virtual overlap, out-of-image
virtual extent, two raw alias variations, unsupported file alignment,
misaligned RVA and excessive header. The out-of-image extent is rejected
earlier by inspect_reader with "section table or raw ranges": the test
uses this observed first rejection, not an invented downstream error.
Permuting disjoint section descriptors preserves aggregate accounting.

Native CI omission RED after adding required source policy but before
creating the executable step:

    R211_NATIVE_CI_INCOMPLETE R262 sparse PE image header-only native differential
    exit=1

Native CI GREEN:

    R262_SPARSE_NATIVE_CI_PASS cases=4
    R262_SPARSE_NATIVE_CI_NEGATIVES_PASS cases=9

The GitHub Windows job directly invokes the real cargo integration test,
checks all four raw output witnesses, requires native zero exit, and
throws if any required witness is absent. The source-policy AST verifies
that the command is top-level in its enabled step, that the marker check
is a top-level if with a real throw, and that the success marker remains.
Nine selftest mutations remove the step, command, throw, four witnesses,
success marker, or disable the step; all must fail closed.
No required test or source gate is disabled for performance.

## Owner GAME read-only physical preflight

The locally compiled R262 CLI executed on the owner GAME file only for
read-only inspection. File SHA-256 before and after was exactly equal,
but is intentionally omitted from this public report. Its numeric output:

    R262_IMAGE_BYTES=184995840
    R262_RAW_SECTION_BYTES=120180736
    R262_ZERO_OR_GAP_BYTES=64814080
    R262_SECTION_COUNT=10
    R262_IMAGE_MAPPED=0
    R262_GUEST_EXECUTED=0
    R262_BOOT_GATE=BLOCKED
    R262_SPARSE_LAYOUT_PASS

This validates section layout geometry only. It does not prove guest
entry, mapping, relocation, process startup, CPU compatibility,
shader translation, frame presentation, gameplay or performance.
The current first-uncovered import coordinate is module 1, thunk 0;
584 of 587 imports are not typed-name candidates, and zero guest
bindings are verified. These are independent blockers.

DIVERGENCE STATUS: BLOCKED
EVENT: pre-execution image-layout planning, no guest event
SUBSYSTEM: PE32+ virtual image memory geometry
EXPECTED: bounded read-only accounting on >16 MiB image
ACTUAL: 10-section plan accepted; no allocation or code executed
FIRST DIFFERENCE: R220 map_synthetic SizeOfImage cap versus R262 read-only planner
REPRO COMMAND: neptune-pe layout <authorized-local-path>
ARTIFACT: owner-local redacted numeric log only; private title bytes excluded
REGRESSION TEST: tests/sparse_layout.rs

## Reproduction commands

    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo test --locked --offline --test sparse_layout -- --nocapture --test-threads=1
    cargo test --locked --offline -- --test-threads=1
    cargo build --locked --offline
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

Hosted Windows CI uses the repo's pinned toolchain and performs a second
native test on the exact PR merge revision. Owner-local tests are
separate evidence from hosted CI. No hosted PASS is claimed until the
particular SHA/workflow run is inspected.

## Provenance, scope and limits

R262 implementation and test fixture are original Rust. It does not
copy the owner's GAME, VIctory / foxhound / ReVIctory backend, leaked
GDK SDK, shader data, cache, protected R50 checkpoint, or ref assets.
The owner's "mr Hydrate notes" contain a leaked console SDK reference;
it is untrusted research data, not a build input. Victory Diagnostics
README explicitly warns that zero PresentMon frame rows cannot be
reported as FPS. GPL-3.0 code from reference repositories cannot simply
be pasted into this project's release without confirming actual
compatibility, notices, history and license scope.

The read-only source may change bytes between reads while keeping the
same length. The CLI rechecks file length; a before/after external SHA-256
check is used in the local title preflight, but the function alone
does not provide an atomic filesystem snapshot. It must never be
interpreted as permission to execute arbitrary code.

## Rollback and next step

Revert only the R262 integration commits on a separately tested branch.
Do not reset main, delete the R50 checkpoint, overwrite any teammate
worktree, or alter the GAME/ref originals. The existing 16 MiB
map_synthetic and source policy must remain intact after rollback.

Next safe action: implement a bounded, non-executable section-backed
VirtualAlloc reserve/commit prototype on an original synthetic large PE,
with explicit page ownership/W^X and first-fault tests. Do not enable
guest code execution until import/service, TLS, exception and provenance
gates are separately verified.
