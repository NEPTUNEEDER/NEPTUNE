# R293 — Native Win64 epilog verification

Date: 2026-12-03
Classification: INTEGRATION / original synthetic AMD64 code
Base: main 3d71b5b20281c1e4bc8dddd50f499e4f3d7223a23bf87c894503057a53a1e490
Scope: src/native_entry.rs; tests/import_bridge.rs
Owner GAME and all protected R50 / ref / dev artifacts must remain untouched.

## First difference

The existing 21-byte synthetic Win64 IAT caller ends in add rsp,40; ret
at code offset 16. The two-call R251 and R259 callers are 41 bytes, with
their corresponding epilog at offset 36. R290 has a 36-byte caller, with
its epilog at offset 31.

Prior R250 semantic_check ran RtlVirtualUnwind at offsets 10,14,16
for EVERY non-Dual imported caller and unconditionally reported
virtual_unwind_epilog=true. Offset 16 was a real epilog for the 21-byte
caller but body code for R251/R259/R290. This made the claimed epilog
proof broader than the actual machine boundary exercised. It does not,
by itself, establish that normal title gameplay is broken.

The Windows x64 exception unwinder determines whether RIP is in an
epilog by scanning the code stream. The legal epilog in this fixture
starts with add rsp,constant and ends with ret.

Primary public references:
https://learn.microsoft.com/en-us/cpp/build/exception-handling-x64
https://learn.microsoft.com/en-us/cpp/build/prolog-and-epilog
https://learn.microsoft.com/en-us/windows/win32/api/winnt/nf-winnt-rtlvirtualunwind

## Narrow change

- Preserve byte-exact PE admission, host pin, W^X, private IAT,
  function-table ownership and existing body checks.
- Match each exact caller to an explicit epilog offset:
    original 21-byte import: +16
    original dual 55-byte import: +50 (56-byte stack frame)
    R251/R259 41-byte two-import: +36
    R290 36-byte process-handle bridge: +31
- Refuse an unexpected tail before allocation.
- Invoke the real Windows RtlVirtualUnwind from the actual ADD RSP
  epilog for every branch before reporting virtual_unwind_epilog.
- Return the verified code offset only after semantic_check succeeds.
- Tests assert independent machine bytes and offsets, then corrupt
  each epilog and require rejection before executable admission.

The first commit added the regression assertions before implementation.
There is no observed RED execution yet; do not fabricate one.

## Verification

    cargo fmt --all -- --check
    cargo clippy --workspace --all-targets --locked -- -D warnings
    cargo test --workspace --locked --test import_bridge r293_ -- --nocapture --test-threads=1
    cargo test --workspace --locked -- --test-threads=1
    cargo build --workspace --locked
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

CI must run on Windows x64 at exact PR head. The GitHub runner is not
the owner's GPU. NO title bytes, files, shader cache, or leaked GDK
code are used, and no title execution is admitted.

## Status and rollback

R293 native CI: NOT TESTED at document creation.
Title guest ABI binding: BLOCKED.
Actual gameplay, FPS, F1 overlay, title shader and title soak: NOT TESTED.
Completion date: UNKNOWN; no unsupported gameplay ETA.

Rollback: revert scoped R293 commits on a clean main branch, then rerun
all native CI. Do not reset protected R50 or delete any user worktrees.
