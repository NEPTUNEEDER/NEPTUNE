# R289 — current process pseudo-handle import contract

Date: 2026-12-03. Class: native PE32+ metadata contract; no title entry.
Base after reconciliation: main `e1c3c25f50a1e82e3bca090103e6dd1354c806d43aeb1d89916ef93d565d3e07`.

Read-only owner GAME audit on the original pre-change main reported 68 modules,
563 named and 24 ordinal imports. Four public Win32 prototypes were reviewed;
the first unresolved import was module 1 / thunk 1. An independent, bounded
read-only PE inspection identified its public name as `GetCurrentProcess` in
the exact `api-ms-win-core-processthreads-l1-1-0.dll` descriptor.

Microsoft documents `GetCurrentProcess` as `HANDLE(void)`, returning a
process-local pseudo handle that requires no `CloseHandle`. Pointer width and
handle semantics differ from the existing `DWORD(void)` ID contracts. R289
therefore adds a separate `recognized_win32_handle_void` counter to the
bounded import audit and CLI, and includes it in per-module reviewed totals.
It does not bind an IAT slot, expose a host handle to the title, or infer Xbox
handle-table compatibility. It changes no source-file or executable loader.

Test-first RED: the exact independent synthetic API-set fixture failed because
`contract_recognized_win32_handle_void 1` was absent and the import remained
unresolved (Cargo test exit 101). GREEN: exact contract and three negative
mutants (case, module version, ordinal) passed. The prior R263/R264 synthetic
host-name fixture used `GetCurrentProcess` specifically as an *unreviewed*
export. R289 updates that fixture to the still unreviewed public
`GetCurrentThread` export while retaining its first-gap, host-presence,
single-pass, redaction and malformed-late-thunk assertions. Before that
fixture update, full regression exposed four genuine failures; after it,
`import_contracts` passed 37/37. This is a fixture contract migration, not a
waiver or suppression of failing tests.

Clean committed-source Windows run: 30 Cargo test binaries, 241 PASS, zero
FAIL, five ignored; `cargo fmt --check`, strict Clippy, offline release build,
source-policy self-test and repo gate passed. The full test log remains owner
local with SHA-256 recorded in TASK-LEDGER.TXT. The first unguarded command
chain also showed four `r273_dispatch_identity` failures caused by its dirty
tree guard; a clean commit and explicit exit-code run passed. Neither run is
reported as title, GPU, gameplay or performance verification.

Read-only owner GAME audit with the new release executable: five recognized
public prototypes, 582 unresolved imports, first gap module 1 / thunk 4,
`contract_boot_gate BLOCKED`, `contract_title_executed 0`; GAME SHA-256 was
equal before and after. No title instruction or draw was executed.

Official Win32 contract:
https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-getcurrentprocess

Rollback: revert the scoped R289 commit and documentation from a new branch,
then rerun source-bound Windows CI. Preserve GAME, R50, old logs and ref.
The inherited GPL-3.0-only repository and upstream provenance do not permit
an unqualified CC0-only project release claim.

## GitHub verification addendum

PR [#152](https://github.com/NEPTUNEEDER/NEPTUNE/pull/152) ran exact-head
pull_request Actions [46958435913](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46958435913)
on `dcbf8c3fb86d7dd0bf73dd3362e4e33a0f96180f6d3f5e0104aad3929c2cdb7e`.
Both publication-policy and windows-native completed SUCCESS. The hosted
R255 import contract step logged `R289_HANDLE_VOID_CONTRACT_ONLY_PASS` and
`R289_HANDLE_VOID_NEGATIVES_PASS cases=3`, with 37/37 tests in that binary.

GitHub squash merged #152 to main
`2f59d01eec453178c91f4d285474fe6bcfe7066836f6f449a90128c53a4bf599`.
The independent main push Actions
[46959132995](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46959132995)
completed SUCCESS for both required jobs on that exact main SHA. GitHub PR,
main branch, and Actions were read back after merge. This verifies hosted
synthetic/native CI gates, not GAME entry, world rendering or FPS.
