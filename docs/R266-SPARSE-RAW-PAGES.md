# R266 SPARSE RAW PAGES — MACHINE EVIDENCE

Date 2026-12-02
Repository NEPTUNEEDER/NEPTUNE
Initial HEAD b83df9e79f6eb3074e2a7a650b7d5eeb35694d4d55ae645e868fa81e8c3104f2
Class EXPERIMENTAL
Target owner Windows x86-64, Rust 1.100.0

R262 was metadata-only. R264 allocated private sparse virtual memory
but committed only zero pages. R266 extends the same owner to materialize
the selected original synthetic PE32+ header and section bytes without
executing guest code. No new loader or framework. The R264 read-only
VM test, entry fixtures and host export probe remain intact.

Exact method: SparseReservation::commit_fixture_pages(input,rvas).
It limits input to 16 MiB; re-parses the same bytes through
plan_read_only_image_layout; requires the plan to equal the
reservation's stored validated plan; and preflights all page RVAs,
duplicate requests, gaps and a bounded commitment budget before
mutating any Windows page. It stages one 4096-byte page locally,
copying header and section intersections; all uncovered bytes are zero.
VirtualAlloc commits it PAGE_READWRITE, copies the staged page,
VirtualProtect transitions it to PAGE_READONLY, VirtualQuery confirms
private owner, MEM_COMMIT and PAGE_READONLY. Unexpected Win32
failure poisons the owner and attempts full VirtualFree at its
original base. Drop retries failed cleanup without claiming success.

SparseReservation::read_page(rva) returns a 4096-byte value only for
owned committed PAGE_READONLY pages. It refuses uncommitted pages and
does not expose executable or writable pointers.

OWNER NATIVE TDD RED
cargo test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1
exit 101, E0599 methods commit_fixture_pages and read_page absent

OWNER NATIVE GREEN
R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0
R266_FILE_METADATA_NEGATIVES_PASS cases=5
R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7
R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0
4 tests passed 0 failed

Oracle: an original deterministic 1024-byte PE32+ fixture; 512
header bytes, 512 patterned raw bytes, 192 MiB virtual extent.
The three committed 4096-byte pages equal the exact header, the
raw section plus zero tail and one BSS zero page. VirtualQuery
observed correct ownership and permissions for each, with unused
virtual gap and BSS pages still MEM_RESERVE. 64 repeated
reserve/materialize/compare/release cycles passed.

Five corrupt-input negative cases reject before any OS commit.
Seven request or budget negative cases preserve existing pages
and never allow partial data acceptance. All active local Rust
regression tests exit 0, including the R264 late OS failure
and full synthetic native ABI tests. Ignored tests remain untested.

NATIVE CI FAIL-CLOSED
New required windows-native step runs exact sparse_raw_pages test.
AST policy binds Cargo command, exit guard, four exact stdout
witnesses and one ThrowStatement. Missing/disabled, false
success and truncated marker variants are rejected.

CI policy RED before adding actual step:
R211_NATIVE_CI_INCOMPLETE R266 sparse PE raw-byte Win32 read-only differential
exit 1

CI policy GREEN after adding actual step:
R266_NATIVE_CI_NEGATIVES_PASS cases=9
R211_POLICY_SELFTEST_PASS
R211_TRACKED_TEXT_POLICY_PASS files=139
cargo fmt --all -- --check PASS
cargo clippy --all-targets --locked --offline -- -D warnings PASS
cargo test --locked --offline -- --test-threads=1 PASS
cargo build --locked --offline PASS
source-policy -SelfTest PASS, -RepoRoot . PASS

DIVERGENCE STATUS PASS FOR SYNTHETIC DATA-ONLY PAGES
EVENT 1
SUBSYSTEM host Win32 private virtual memory
EXPECTED header and raw section are byte-identical to file,
other committed tails zero, untouched pages MEM_RESERVE
ACTUAL 4096-byte comparisons and VirtualQuery states match
FIRST DIFFERENCE NONE inside tested synthetic pages
REPRO COMMAND cargo test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1
ARTIFACT tests/sparse_raw_pages.rs
REGRESSION TEST r266_native_file_to_private_ro_pages_exact_bytes

NO GAME COMPATIBILITY CLAIM
R266 does not use or execute owner GAME bytes. No IAT binding,
unverified Xbox service mapping, guest entry, GPU command lowering,
shader translation, frame presentation, gameplay or FPS. GAME boot
BLOCKED. Gameplay, title frame telemetry, title long soak NOT TESTED.
192 MiB reserved virtual address space is not a 192 MiB physical
RAM saving. Only 12288 committed bytes were proven, not working set.
Release BLOCKED. Calendar finish date UNKNOWN.

PROVENANCE
Original Rust + public Win32 APIs + original PE fixture. Directories
D:\Projects\NEPTUNE\ref and Victory Diagnostics Windows are only
reference inventory. No external third-party source, leaking SDK,
executable assets, shaders, or data are copied.

ROLLBACK
Reviewed revert of only R266 integration on a fresh main-based
branch; rerun the source-bound native and full Rust regression.
Preserve R50, prior R264 and newer team work, owner GAME and ref.

NEXT SAFE ACTION
Investigate validated synthetic relocation page parity at first
difference without giving arbitrary guest bytes execute permission.
