# R280 - Public CreateThread prototype, metadata only

Date: 2026-12-03 (Asia/Bangkok)
Class: EXPERIMENTAL Win64 import metadata
Source SHA: 40a940b07344bff546de9e44ce8969cbc026e3b74528b8644607a1a5313ff8ad
Base SHA: 469da2aa0dd1acb183d62ba4ac2e5a195e4f1fcffcc2e8631f0ffed28628e68a
Repository: NEPTUNEEDER/NEPTUNE
Status: synthetic prototype recognition PASS; guest title execution BLOCKED

## Exact behavior

Read-only PE import classifier recognizes the exact public Win32
CreateThread entry name only for kernel32.dll or the fixed public
api-ms-win-core-processthreads-l1-1-0.dll contract. Module comparison
is case-insensitive and symbol comparison is case-sensitive.
The Win32 prototype returns HANDLE and takes six arguments:
LPSECURITY_ATTRIBUTES, SIZE_T, LPTHREAD_START_ROUTINE, LPVOID, DWORD,
LPDWORD. Source: Microsoft Learn, CreateThread (processthreadsapi.h),
https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createthread

This is metadata recognition only. It does NOT resolve a guest address,
bind a guest IAT, set executable pages, create a guest thread, promise
Xbox ABI equivalence, or permit title entry. The preexisting R266
host-owned CreateThread fixture and R268/R269 synthetic six-argument
IAT behavior are separate evidence, not proof of title compatibility.

## Repro and test-first defect

Red before classifier: cargo test --locked --offline --test
import_contracts r280_ -- --nocapture --test-threads=1 exited 101,
0 passed, 2 failed because the expected recognized prototype field
was absent from the CLI output. Owner TEMP RED log SHA256:
CF0237267FFBC858461453DFE20E2B5D164E352143F12EB42B7047B85FF63DF4

Green on implemented source: same command exit 0, 2/2 passed,
with four negative mutants: bad symbol case, unsupported API-set
version, wrong module and ordinal. Required markers:
R280_PUBLIC_THREAD_PROTOTYPE_ONLY_PASS
R280_PUBLIC_THREAD_PROTOTYPE_NEGATIVES_PASS cases=4

On clean committed SHA 40a940b, full offline Rust suite, strict Clippy
and offline build each exit 0. Precommit rustfmt/source-policy
SelfTest and RepoRoot also exit 0. Owner-only full regression log SHA256:
B807FD400DD945972C90044EC9597A85B05796DE4E3A193738EDA5747F9722DA

## Owner-only title read-only boundary

The existing source was examined without writing title bytes and
without invoking title entry. Owner GAME input SHA256 unchanged:
E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993

Total 587 imported symbols; four public Win32 prototypes recognized,
583 remaining unresolved. The first unresolved coordinate advanced
from module=1/thunk=0 to module=1/thunk=1, unsupported-name.
Guest ABI verified=0, guest bound=0, guest executed=0.
run-verified returned exit 2, R247_UNSUPPORTED_TITLE_NO_EXECUTION.
Owner-only private log:
%TEMP%\NEPTUNE-R280-TITLE-READONLY-20261203.log
SHA256 431E5470D78C1B2D5D587421FCA03F1B5571506D7F944CD6EA1768AEDA7FDF8E

No game executable, shader, title-derived function body, private
import list, third-party SDK binary or secret is stored in this repo.
Do not conflate GetProcAddress presence or import metadata with a
validated Xbox service or a verified guest Win64 call.

## Regression and rollback

pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo test --locked --offline -- --test-threads=1
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline

Revert the R280 source commit by reviewed revert of 40a940b if a
regression appears. Protected main, R50, GAME, ref and dev were not
modified. Required pull_request checks for this new SHA remain
unverified; manual workflow_dispatch cannot substitute for them.
Gameplay, FPS and long title soak: NOT TESTED. ETA: UNKNOWN.
