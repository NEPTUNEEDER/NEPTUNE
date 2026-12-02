# R233 — Controlled PE32+ image-to-native entry differential

Date: 2026-12-02
Classification: INVESTIGATION
Base: NEPTUNEEDER/NEPTUNE main 68e7016c25e44e4b603445cf28ec7a60b5bc4bd939cf7701707529e00c304310
Target: Windows x86-64 MSVC, Rust 1.100.0, original synthetic PE32+ bytes
Source: src/image_map.rs, src/native_entry.rs, tests/mapped_entry.rs, tests/source-policy.ps1, .github/workflows/ci.yml
Production release: BLOCKED
Xbox title boot / frames / gameplay / FPS / long soak: NOT TESTED

## What actually runs

An independently authored PE32+ file with a single 0x200-byte .text raw section carries the exact existing 15-byte R230 Win64 leaf instruction stream. R233 reuses the R220 bounded `map_synthetic` mapping operation and the existing R230 physical Windows W^X execution code.

Exact sequence:

1. Reject input unless file length is 0x400 bytes and PE32+ headers parse as AMD64.
2. Require one .text section, preferred ImageBase 0x140000000, entry RVA 0x1000, mapped size 0x2000, headers 0x200, raw data at 0x200, `IMAGE_SCN_CNT_CODE | IMAGE_SCN_MEM_EXECUTE | IMAGE_SCN_MEM_READ`.
3. Reject any declared data directory including imports, TLS and relocations; require all directory fields zero.
4. Require file-backed entry bytes exactly equal the reviewed R230 original 15-byte leaf; require the remainder of its raw section to contain only zeros. Mutants fail before entering executable allocation.
5. Call `map_synthetic(input, preferred_base)` to materialize the *data-only* PE image, with zero DIR64 fixups.
6. Verify mapped RVA 0x1000 bytes equal the same reviewed 15-byte instruction sequence. This checks the first map-to-entry boundary.
7. Copy **only these 15 verified bytes** into a separate private Windows page: VirtualAlloc(PAGE_READWRITE), VirtualQuery state, VirtualProtect(PAGE_EXECUTE_READ), VirtualQuery state, FlushInstructionCache, a Win64 ABI call, then VirtualFree(MEM_RELEASE).
8. Compare returned u32 to an independent modulo-2^32 scalar oracle. The test confirms source PE bytes remain unchanged.

This is **not** a general PE image loader. The data-only image Vec is never marked executable. We do **not** execute in-place at a guest image base or process arbitrary entry code. Windows does not bind guest imports, call guest TLS callbacks, establish guest unwind tables or translate GPU commands. No title code or unauthorized assets were executed or uploaded.

## Test-first evidence

R233 baseline: SHA-256 main 68e7016, clean isolated Windows investigation worktree. Existing R230 native probe and R220 image mapper verified in source before mutation.

RED: commit b2c86242b6446a44c2882518a2edda988f92bfd90c1db9a604b27917903c9420 added `tests/mapped_entry.rs`. `cargo test --locked --offline --test mapped_entry -- --test-threads=1` returned compiler E0432 (`run_verified_synthetic_pe_entry` missing), exit 101.

GREEN: commit eb9557aa372ab5174dab4391dea062f63f23afa239a27ac9e06035f57de10e12 added the guarded execution bridge without a general JIT API. Owner physical Windows x64 run printed:

```text
R233_MAPPED_PE_NATIVE_ABI_PASS cases=4
R233_OPCODE_MUTANT_REJECTED
R233_RAWLESS_ENTRY_REJECTED
R233_UNSUPPORTED_SEMANTICS_REJECTED
R233_BOUNDED_FILE_NEGATIVES_PASS
test result: ok. 5 passed; 0 failed
```

Negative fixtures respectively mutate a valid x64 subtraction opcode, move the entry RVA into the rawless virtual tail, add a declared directory, remove executable section flags, put nonzero bytes after the reviewed code and truncate the input file. All are rejected; no guest code is called. Four noncommutative argument tuples include wraparound.

Owner-local `cargo fmt --all -- --check`, strict offline Clippy, full offline Rust regression and native build were run against the implemented code. Full default Rust regression: 91 nonignored PASS, with 2 R222 native MSVC DLL fixture tests **ignored by that command** and requiring a separate explicit Windows DLL oracle.

## Native CI fail-closed contract

Commit b8e466a50ec0ef6c28012312838bd2c08585b35af735a55ac12de93991bc5b73 adds R233 to mandatory Windows CI source-policy contract. On that intermediate commit, SelfTest rejected **11** removed-gate mutants while `-RepoRoot .` reported the expected RED:

```text
R211_NATIVE_CI_INCOMPLETE (?m)^      - name: R233 fixed synthetic PE entry differential$
R233_REQUIRED_STEP_RED_EXIT=1
```

Commit c1c31f61189f81e71db394353dca94ee5f93eca39f78fe61fb3dcbaf793b3a6d added the actual mandatory Windows step running `cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1` and requiring all five markers above. Both source-policy SelfTest and RepoRoot then PASS, including `R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9` and `R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11`.

## Commands

```powershell
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo test --locked --offline --test mapped_entry -- --nocapture --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
```

Final owner-local exact revision bc99b88723a76a94e804025087fe62376d630ef0f415519ce5a3cde455fae90d: all listed commands including the separate R222 MSVC native DLL/LoadLibraryExW differential returned success. R222 two explicitly enabled native tests 2/2 PASS with callback-order mutant, missing DLL and missing export negatives; owned scratch cleaned. Full ordinary Rust 91/91 nonignored PASS and 2 R222 fixture tests ignored only in the *ordinary* cargo run. R50 executable SHA-256 observed unchanged FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A.

## Risk, provenance and rollback

The only executable leaf is original independently authored synthetic code. The file cannot load or run the private GAME directory or unrelated PE entry. For any future guest loader, independently verify PE relocations, import services, page transitions, ABI, TLS, unwind, exceptions, thread ownership and close any missing semantic boundaries before exposing untrusted guest code.

R50, owner legacy `dev` and `github-workspace` remain unmodified. Inherited source/history licensing is unresolved; do not migrate or publish that code until authority and provenance are proven.

Rollback before merge: discard only this owned investigation branch. After merge: reviewed revert of the R233 implementation/CI squash commit followed by exact-source Windows regression; preserve the old R230 probe and all known-good R50 material. No force push.

## Source-bound GitHub integration witnesses

- PR #34 exact-head GitHub Actions: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46787112315. Source SHA-256 bc99b88723a76a94e804025087fe62376d630ef0f415519ce5a3cde455fae90d. publication-policy SUCCESS; windows-native SUCCESS. Decoded raw logs include R214_CI_IDENTITY_PASS, R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11, R233_REAL_FIXED_PE_ENTRY_CI_PASS, R233_MAPPED_PE_NATIVE_ABI_PASS cases=4, four negative markers, R222_REAL_WINDOWS_LOADER_DIFFERENTIAL_PASS, R228_BOUNDED_IMPORT_SCAN_CI_PASS, R230_REAL_WIN64_MACHINE_CODE_PASS, R216_NATIVE_EXE_SMOKE_PASS.
- Squash merged main: 56a8bd7775716f3808b23c81194875f3f964c77a54dcabf3201890c2e0717259.
- Independent post-merge main Actions: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46787417222. The same two jobs completed SUCCESS on **exact merged main** SHA; decoded raw R233, R222, R228, R230, Git identity and source policy markers verified independently. These are physical Windows runners executing independently authored synthetic fixture bytes, not game code.
- Owner-local private GAME was scanned with the exact R233 native `neptune-pe.exe`: Windows executable `neptune-pe 0.1.0`, PE32+ header check exit 0, image-size metadata 184995840 bytes, load-time import metadata count 68 with 68 rows, file hash unchanged before/after; no title code or module list published. Read-only command wrapper initially failed at an incorrect PowerShell -join expression after the header scan; it was corrected and rerun with all checks passing. This is **not** an actual title execution receipt.

ETA: UNKNOWN. Synthetic PE native execution is not gameplay and does not prove GPU, frame generation, F1 HUD, or long-soak stability.
