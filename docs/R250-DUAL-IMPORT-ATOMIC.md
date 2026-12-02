# R250 - Original two-import Win64 service table

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base: main 22e5f5537bb070216e991633e264880f6ad323df0da0d5ed60b1f8514f543e4c
Worktree branch: investigation/r250-two-import-atomic-service-20261202
Classification: INVESTIGATION
Title entry: BLOCKED
Gameplay, FPS, real-title soak: NOT TESTED
Production release and inherited-source provenance: BLOCKED

## Objective

Extend the independent original R234/R249 1,536-byte PE32+ synthetic data fixture from one import to two imports. Bind the entire original service set before allocating executable pages. Execute only original, byte-verified 55-byte Win64 code on the owner's Windows x86-64 CPU. This is NOT a general Xbox import resolver or a game loader.

## Exact bytes and ABI

PE source is derived from original independently-authored R234 synthetic fixture, with exactly three changes:
- .text raw starts at 0x200: replace original 21-byte caller with fixed 55-byte dual caller.
- Original IAT[0]=0x20d0 (named NeptuneSubU32); second on-disk IAT[1] at 0x408 becomes IMAGE_ORDINAL_FLAG64 | 77.
- Original ILT[0]=0x20d0; second ILT[1] at 0x4b8 becomes the same ordinal. Third entry remains zero.

Provider is one exact synthetic NEPTUNE_HOST.DLL containing one name import and one ordinal import, verified with the existing bounded real PE symbol scanner. All bytes of source (including unchanged original metadata) must match the independently built fixture; modifications and cross-variant substitution reject without execution.

Original named callback: a - b mod 2^32.
Original ordinal #77 callback: (a XOR b) + 0x13579bdf mod 2^32.
New 55-byte caller: save RCX/RDX in Win64 stack locals, call both typed extern "system" callbacks via adjacent private IAT slots, return sum of both u32 results mod 2^32. RSP subtract/add 56, 32-byte shadow space, 16-byte alignment before both calls, no nonvolatile register writes.

Source PE mapping is data-only. Both host callbacks must be available before VirtualAlloc. Private executable code is RW to RX; its adjacent private IAT remains RW. Both slots must be nonzero and equal their exact owner functions. FlushInstructionCache precedes the native call. Exact Win64 UNWIND_INFO (UWOP_ALLOC_SMALL 56, prolog size 4) is registered with RtlAddFunctionTable and inspected with RtlLookupFunctionEntry, then deleted before freeing pages.

CLI: neptune-pe run-dual-verified <path> <decimal-u32-a> <decimal-u32-b>. Requires exact 1536-byte source, both services, 2 successful native callbacks and full release/unwind observations. Other CLI commands preserve previous behavior.

## RED observed on owner Windows

cargo test --locked --offline --test import_bridge r250_ -- --test-threads=1

Observed exit 101; compiler E0432 unresolved run_verified_synthetic_dual_import_pe in two test locations. This confirms the tests required the missing feature before implementation.

## GREEN owner Windows

cargo test --locked --offline --test import_bridge r250_ -- --nocapture --test-threads=1
R250_TWO_IMPORT_WIN64_ABI_PASS cases=6
R250_TWO_IMPORT_MUTANTS_REJECTED cases=15
R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5
Test result: 3 passed, 0 failed.

cargo test --locked --offline --lib r250_ -- --nocapture --test-threads=1
R250_PROVIDER_ATOMIC_ADMISSION_PASS absent_sets=3 complete_sets=1
Test result: 1 passed, 0 failed.

The missing-provider test exercises the pure fixed-service-table admission function and verifies all three missing/partial sets reject, before the allocating code path. It does not simulate a real Xbox DLL provider failure. The byte mutations cover both IAT/ILT slots, altered module and symbol, changed machine code, additional ordinal, source overlay and old one-import images.

The following fresh commands completed exit 0 on the exact current owner worktree prior to documentation:
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline --quiet -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .

The full default suite still ignores four explicitly owner-dependent tests. The native R222 MSVC DLL/TLS oracle passed two explicit tests and ordinal/forwarder negative cases.

Independent fresh hardware fixture:
pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
R240_OWNER_PHYSICAL_D3D12_PASS gpu_copy_bytes=16384 loops=4
R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1
R250_OWNER_GPU_EXIT=0
Owner NVIDIA adapter 10de:2882, 4 x 4096-byte GPU buffer copy/readback, completed fences 1..4, byte-127 mutants rejected and COM owners released. Non-local budget usage did not return to pre-test baseline and no reclamation claim is made. This independent graphics fixture does not execute a game renderer.

## Preservation and unknowns

Owner private GAME files, R50, dev, historical github-workspace and all other team worktrees are untouched. No proprietary game content, Xbox runtime binary, SDK, private executable or shader is included in this change. This session executed no real title instructions and produced no game FPS, frame or soak receipt.

No peer-review gate is required by owner instruction. Exact-head GitHub Actions and post-merge main CI remain separate mandatory verification gates. Do not interpret source compilation, synthetic service execution or owner D3D12 fixture as GTA VI compatibility.

Rollback: revert only the eventual R250 integration commit on a new branch and rerun source-bound CI. Never force main or delete protected snapshots.

Next boundary: independently specified Xbox service-provider contracts and all-or-none binding, first on synthetic import tables, before any authorized title entry.

## Parallel R250 reconciliation on 2026-12-02

Concurrent main 7a75750b2020206cc4d3d33f064a1e242c925341b17b8a351bcc42dd76e7d38a integrates a separate independently authored exact 1536-byte Win32 IAT fixture calling the pinned real kernel32 GetCurrentProcessId export (R250-WIN32-IAT-EXECUTION.md). This worktree preserves that complete existing API, CLI and three test cases while retaining the original two-service synthetic fixture and tests from R250 dual branch. Both share one exact-source-admission native engine, not arbitrary dynamic DLL or Xbox dispatch.

The merged source adds the distinct Win32ProcessId service kind to the fixed provider enum, with a non-null pointer admitted only through the existing host_export fixed kernel32 owner (which pins module, resolves exact GetCurrentProcessId, releases after native execution). All four variants run bounded real import descriptor and symbol scanning. Dual calls bind both owner-defined functions atomically to adjacent slots; Win32 calls bind one pinned OS export pointer to the single exact synthetic IAT slot. Each fixture keeps separate exact-byte admission.

Before Git merge commit, fresh combined owner Windows focused result: six R250 integration tests PASS (three dual and three real Win32 IAT) plus one missing-provider unit PASS and strict Clippy exit 0. Full Rust tests, offline build and source-policy SelfTest PASS. The first source-policy RepoRoot check failed R211_UNSUPPORTED_GIT_ENTRY because the merge index had unresolved stage-1 entries; this is an index-state failure, not a source-code regression. The conflict must be resolved with git add and the policy rerun before the new merge commit is accepted.

No source from the owner's GAME was executed. No game boot, Xbox service ABI, frame, FPS, gameplay or long-soak result. The new combined source requires fresh owner exact-head regression and new GitHub PR CI; older hosted R250 PR CI applied to the prior head only.
