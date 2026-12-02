# R264 — Windows sparse virtual address ownership

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base HEAD: 7023d2f6eea61e5be0621daffef03436809a7e66eb53b7d3e392eb1e77ae2e2e
Class: EXPERIMENTAL, original code; no executable loader
Owner target: Windows x86-64, Rust 1.100.0, Win32 kernel32
GAME boot: BLOCKED
Title frames/FPS/long soak: NOT TESTED
Release: BLOCKED
ETA: UNKNOWN

## Machine boundary

R262 image_map::plan_read_only_image_layout computes section geometry
without allocating SizeOfImage. R264 adds sparse_vm::SparseReservation,
a private data-only Windows virtual address owner operating on the existing
SparseImagePlan. It does not call guest code, load Xbox services, relocate
executable pages, bind IAT, map title bytes, or translate shaders.

The existing native_entry.rs executable fixture remains unchanged. The
R220 16 MiB synthetic byte mapper remains unchanged. R263's first-gap
host-name probe is preserved. No other repo or runtime is vendored.

Win32 calls:
    VirtualAlloc(NULL, SizeOfImage, MEM_RESERVE, PAGE_NOACCESS)
    VirtualQuery(page)
    VirtualAlloc(page, 4096, MEM_COMMIT, PAGE_READWRITE)
    VirtualProtect(page, 4096, PAGE_READONLY, &old)
    VirtualQuery(page)
    VirtualFree(original_base, 0, MEM_RELEASE)

No PAGE_EXECUTE*, no PAGE_EXECUTE_READWRITE, no instruction cache
flush because this module creates no executable code. The reservation
has one owner and is not intended to be shared between threads.

Hard caps: 1 GiB virtual reservation, 16 MiB commit budget, 256 section
descriptors, 1 MiB headers. The initial implementation supports only
page-aligned synthetic section RVAs and 4 KiB host pages; unsupported
geometry fails closed before VirtualAlloc. A real title's section layout
has NOT been used with this API. Section admission and request budget are
checked before any page mutation. Unexpected OS state/protection failure
poisons the owner and releases its entire private reservation. If the
release itself fails, the owner remains poisoned and Drop retries without
manufacturing a PASS receipt.

## Observable original test evidence

Native test-first RED, before src/sparse_vm.rs was added:
    cargo test --locked --offline --test sparse_vm -- --nocapture --test-threads=1
    exit 101, E0432 unresolved import neptune_pe::sparse_vm

Native synthetic GREEN (owner Windows):
    R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192
    R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7
    R264_MALFORMED_RESERVATION_REJECTED cases=5
    R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0
    4 passed; 0 failed

The 192 MiB virtual extent is a *reservation*, not 192 MiB allocated
physical RAM. Two 4 KiB pages are committed and transitioned from RW
to READONLY. The untouched large synthetic BSS section remains
MEM_RESERVE, confirmed by VirtualQuery. Thirty-two explicit release
cycles return the previous address to MEM_FREE. The private
post-commit OS-state drift test uses commit_one inside the Rust unit
test to create an inconsistency; an ensuing batch returns failure,
poisons the owner, releases all pages and cannot be reused.

CI RED was captured after adding new R264 source-policy requirements but
before including the synthetic native job:
    R211_NATIVE_CI_INCOMPLETE (... R264 Windows sparse virtual memory ...)
    exit 1
R264 CI source-policy GREEN:
    R264_NATIVE_CI_NEGATIVES_PASS cases=9
    R211_POLICY_SELFTEST_PASS
    R211_TRACKED_TEXT_POLICY_PASS

The Windows hosted CI job runs the real native test and checks the
four exact stdout markers and process exit. Source policy requires
the step enabled, a top-level Cargo invocation, a top-level if with a
throw on nonzero/missing markers, and the native success witness.
Nine deliberate mutations (missing step, native command, throw,
four output witnesses, success marker, disabled step) must fail.

## Repro

Run from this repository root on Windows x86-64:

    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo test --locked --offline --test sparse_vm -- --nocapture --test-threads=1
    cargo test --locked --offline --lib r264_os_late_failure -- --nocapture
    cargo test --locked --offline -- --test-threads=1
    cargo build --locked --offline
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

Do not interpret a passing cargo build as a successful gameplay
compatibility result. Hosted Windows CI and exact-main CI are
separate gates and must be checked using their actual run/head SHAs.

## First difference

DIVERGENCE STATUS: BLOCKED
EVENT: 0 (no guest instruction)
SUBSYSTEM: Windows private virtual memory reservation
EXPECTED: R262 virtual image metadata can be represented by a bounded
          non-executable owner without committing full SizeOfImage
ACTUAL: owner Win32 synthetic 192 MiB reserve and 8 KiB commit passed
FIRST DIFFERENCE: R262 metadata-only plan vs R264 owned, read-only Win32 pages
REPRO COMMAND: cargo test --locked --offline --test sparse_vm -- --nocapture --test-threads=1
ARTIFACT: tests/sparse_vm.rs and local Windows output; no GAME byte artifacts
REGRESSION TEST: tests/sparse_vm.rs and src/sparse_vm.rs unit test

This does not prove native GAME image mapping, title-owned memory, guest
CPU execution, GPU command mapping, GPU residency, texture correctness,
frame presentation, gameplay, FPS, or long-session stability. Those
remain BLOCKED / NOT TESTED as applicable.

## Provenance and rollback

Original Rust and public documented Win32 memory APIs only. No copy of
VIctory, foxhound, ReVIctory, proprietary Xbox SDK, title executable,
game-derived bytes, private logs or keys. No changes to R50 checkpoints.
Reference concepts were considered but not transplanted wholesale.

Rollback: revert only R264 code+CI+documentation on a new branch,
run source-policy and Windows CI, and preserve other team commits.

Microsoft Win32 primary docs:
https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-virtualalloc
https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-virtualfree
https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-virtualquery
https://learn.microsoft.com/en-us/windows/win32/api/winnt/ns-winnt-memory_basic_information

Next: define a page-backed section-copy experiment on wholly original
synthetic PE data with byte-level oracle and rollback. Do not execute
arbitrary guest code or claim the resulting pages are mapped GAME pages.
