# R264 — Windows API-set host loader at the first unbound import

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Target: owner Windows x86-64 / Rust 1.100.0 MSVC / RTX 4060
Classification: INVESTIGATION -> INTEGRATION
Original main base: 7023d2f6eea61e5be0621daffef03436809a7e66eb53b7d3e392eb1e77ae2e2e
Isolated workspace: integration/NEPTUNE-R264-APISET-PROVIDER-20261202
Branch: investigation/r264-public-apiset-provider-20261202
Game boot / release: BLOCKED
Gameplay / FPS / title soak: NOT TESTED
Completion date: UNKNOWN

## Exact first difference

R263 established that the owner GAME's first unreviewed import name exists
on already-loaded Windows kernel32, but not that Windows resolves the source
API-set DLL to that provider. R264 checks the Windows loader directly.

Owner private GAME, read-only:
  source length=120181760 bytes
  modules=68, named=563, ordinal=24, unresolved=584
  first gap module=1, thunk=0, reason=unsupported-name
  exact module=api-ms-win-core-processthreads-l1-1-0.dll

Early R264 synthetic l1-1-2-only implementation reported
R264_REVIEWED_APISET=0 on the owner GAME. That failed expectation was
captured and repaired only after a bounded independent read of the
original private GAME import descriptor confirmed the l1-1-0 version.
The host Windows LoadLibraryW fixed public literals for l1-1-0 and
l1-1-2 both mapped to KERNEL32.DLL via GetModuleFileNameW, and
GetProcAddress found independently public GetCurrentProcess and
GetCurrentProcessId names. The host also accepted l1-1-9, but NEPTUNE
intentionally rejects unreviewed versions instead of following OS
wildcard/fallback compatibility.

Final owner private GAME R264 CLI output:
  R264_FIRST_MODULE_INDEX=1
  R264_FIRST_THUNK_INDEX=0
  R264_REVIEWED_APISET=1
  R264_HOST_PROVIDER_MAPPED=1
  R264_PROVIDER_IS_KERNEL32=1
  R264_HOST_EXPORT_PRESENT=1
  R264_GUEST_ABI_VERIFIED=0
  R264_GUEST_BOUND=0
  R264_GUEST_EXECUTED=0
  R264_BOOT_GATE=BLOCKED

Owner R263 direct-kernel32 name observation still returned presence 1.
The existing verified native Win32 API-set guest-admission command
rejected the owner GAME, exit 2. GAME and native CLI SHA256 were
identical before and after read-only inspection. No guest instruction
ran, no guest IAT was bound and no GAME bytes are published.

This proves only a host OS API-set loader mapping on one Windows build.
It does NOT establish Xbox guest ABI/signature/return semantics, TLS,
lifetime or service compatibility. Game boot and production BLOCKED;
frame rendering, gameplay, FPS and actual-game soak NOT TESTED.

## Implementation and first-defect repair

The R263 first-gap host probe read the same import-symbol name twice,
which is a potential TOCTOU even when descriptor counts match.
Original native r264_first_gap_name_is_read_once reproduced
R264_SECOND_SYMBOL_SCAN on the double-read implementation. R264 now
captures first-gap coordinate, public module class and up to 255 ASCII
name bytes in one validated streaming import scan using the original
bounded PE parser. The name is kept in a private FirstGapNameSnapshot,
not printed or returned to external callers. No second PE parser or
guest image loader was created. This does not imply a stable immutable
snapshot against an independently malicious concurrent writer.

Only two exact fixed public API-set contracts are admitted for the
new host-loader probe: V110, V112. The literal UTF-16 public module
name is selected at compile-time and passed to LoadLibraryW. A
guest-provided DLL path is NEVER passed to Windows. GetModuleFileNameW
checks the pinned provider basename; GetProcAddress checks pointer
nullness only, NEVER invokes the pointer. FreeLibrary releases the
owned reference (RAII Drop covers error returns). Unknown names,
versions, ordinals and malformed IAT return no positive evidence.
There is no guest code execution or imported GAME data.

## Observed test-first evidence

Baseline import_contracts 18/18, source-policy SelfTest/RepoRoot PASS.
RED 1: absent probe-first-gap-apiset CLI produced Cargo exit 101.
RED 2: double-read import returned R264_SECOND_SYMBOL_SCAN.
RED 3: exact owner public API-set version l1-1-0 fixture failed
R264_REVIEWED_APISET=1 before the two-version fix.

GREEN native Windows focused test command:
  cargo test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1

5/5 PASS witnesses:
  R264_SINGLE_SCAN_FIRST_GAP_PASS
  R264_APISET_LOADER_NAME_ONLY_PASS
  R264_V110_PUBLIC_APISET_LOADER_PASS
  R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4
  R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS

Full owner Windows tests, cargo fmt --check, strict Clippy -D warnings
and offline cargo build PASS. A private FirstGapNameSnapshot struct
resolved real Clippy type_complexity warning with no lint suppression.

Source-bound CI contract: missing R264 named step was RED
R211_NATIVE_CI_INCOMPLETE (source-policy -RepoRoot exit 1), while
selftest rejected R264 10/10 missing-command, marker, throw and
disabled-step mutations. The required Windows workflow step executes
the exact native Cargo test and checks its return code and all five
witnesses, throwing on any failure. After the workflow addition,
source-policy -SelfTest/-RepoRoot both exited 0; inherited R263
8/8 and R262 9/9 negative controls remained PASS.

GitHub PR CI and post-main CI are NOT TESTED at this source snapshot.
Verify remote exact SHA and hosted publication-policy and windows-native
logs independently after publishing this branch.

## Provenance / rollback / next action

No private import names, GAME bytes, title shader/cache, leaked GDK,
restricted BCPack, or VIctory/ReVIctory/foxhound backend source added.
Only original synthetic PE fixtures and published Windows API calls
were used. Protected GAME, ref, dev, legacy R50 checkpoint and
concurrent R264/R265 worktree were not mutated. Source provenance
release gate remains BLOCKED per docs/SOURCE-PROVENANCE-GATE.md.

Official published Windows API-set and loader specifications:
  https://learn.microsoft.com/en-us/windows/win32/apiindex/windows-apisets
  https://learn.microsoft.com/en-us/windows/win32/apiindex/api-set-loader-operation
  https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-loadlibraryw
  https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getprocaddress
  https://learn.microsoft.com/en-us/windows/win32/api/libloaderapi/nf-libloaderapi-getmodulefilenamew

Rollback: reviewed revert of only R264 integration commit on a new
branch from current main, followed by exact Windows CI. No force-push.
Next safe action: independently document and test the exact guest ABI
signature, return and lifetime semantics before any synthetic adapter
or title guest call is admitted. Completion date UNKNOWN.
