# R218 — Bounded PE32+ file inspection and dual-hash boundary

Snapshot: 2026-12-02. Classification: INVESTIGATION. Release: BLOCKED.

## Observed baseline

Source baseline: NEPTUNEEDER/NEPTUNE main at c0a612f9011ddbc01152df59cef03ede1f18ce2b8d2dd71fcce4c390f0501a4e.
Native toolchain: Git 2.54.0.windows.1, Rust 1.100.0, Windows x86-64 MSVC.
Owner-local checkout: D:\Projects\NEPTUNE\investigation\NEPTUNE-R218-BOUNDED-PE-20261202.
The baseline CLI materialized input bytes and rejected any file over 64 MiB before PE header validation. Its 13 original scoped tests passed.

Protected R50 and historical source remain outside this Git repository and are not changed, migrated or distributed.

## R218 design

`src/reader.rs` implements bounded `Read + Seek` inspection, using a caller-supplied observed file length. It reads the 64-byte DOS header and a fixed PE/COFF/optional preamble, checks the section table location and declared SizeOfHeaders, caps the resident header buffer at 1,048,576 bytes, then parses only the bounded header prefix. Raw section ranges are validated against the observed full file size; raw section bytes are never read.

`src/lib.rs` preserves the original complete-slice `inspect` behavior for regression and adds `inspect_header(header, file_size)`. `src/main.rs` checks file metadata before/after the inspection and keeps exit 0 for successfully classified headers, 1 for genuine I/O errors and 2 for malformed or unsupported images.

This is a conservative PE32+ **inspector**, not a PE loader or validator of signatures, content, imports, relocs, executable image mapping or Xbox-specific semantics. A concurrent file writer could change same-length contents without being caught by length-only checks; stable snapshot verification is NOT TESTED.

No untrusted source files, private game bytes or old repository objects were copied into this implementation.

## Reproduction and regression

Commands executed owner-local on Windows:

```powershell
cargo fmt --all -- --check
cargo test --locked --offline --jobs 2 --test reader -- --test-threads=1
cargo test --locked --offline --jobs 2 -- --test-threads=1
cargo clippy --all-targets --locked --offline --jobs 2 -- -D warnings
cargo build --locked --offline --jobs 2
.\target\debug\neptune-pe.exe inspect .\target\debug\neptune-pe.exe
```

Observed locally after R218 source and test changes: 21 scoped tests PASS (6 existing parser + 6 CLI + 9 reader), strict Clippy PASS, native build PASS, synthetic virtual large reader and actual Windows 128 MiB file tests PASS. Negative tests cover every small-header truncation, mutated header bytes, out-of-range sections, over-limit header, injected read failure, injected seek failure, and native CLI rejection of invalid DOS magic in a 128 MiB file. The tests allocate or create only synthetic inputs.

Owner-local private, read-only inspection of an installed, >64 MiB executable returned exit 0 with six metadata lines. The target entry point was NOT executed. Raw private evidence remains only on the owner machine; it must not be uploaded or used to claim game compatibility. Its per-process PeakWorkingSet64 queried after exit returned zero, which is an invalid memory high-water measurement. Therefore actual RAM savings and high-water remain NOT TESTED. The 1 MiB explicit header-buffer limit is a code invariant, not a working-set benchmark.

GitHub exact-head Windows CI: NOT TESTED until R218 branch is pushed. Post-merge main CI: NOT TESTED until a reviewed integration.

## SHA-1 / SHA-256 evidence

Git object names and raw file digests have different meanings. `git hash-object` hashes a typed Git object, not just raw file content; changing the repository object algorithm changes its Git IDs.

Observed on owner-local Git 2.54.0 with the same synthetic string:

```text
SHA-1 Git repository:   412665b77245383a2a15ebddebe97551477a4297
SHA-256 Git repository: 338d8554415f84a9958ff2874bdab45447da98b120a20f568f6d03c2e7c422ec
```

The two local repositories coexist but do not share Git objects. The Git hash transition design explicitly excludes intermixing two object formats in one Git repository; a SHA-1 client previously rejected the new SHA-256 Git remote with `mismatched algorithms: client sha1; server sha256`. New GitHub source therefore stays SHA-256; SHA-1 historical repositories remain separate and unmodified. Mapping objects by manifest or verified content hash is possible as a **separate future migration tool**, not proven interchangeable in-place.

Documentation: https://git-scm.com/docs/hash-function-transition.html and https://learn.microsoft.com/en-us/windows/win32/debug/pe-format.

## Exit criteria and rollback

- R218 review and GitHub exact-source Windows CI SUCCESS required before integration.
- No inherited title source, historical BCPack Git objects, game executables, assets, shader cache or private logs can be published.
- An inspector receiving a successful PE header is not a native loader, graphics engine, gameplay receipt or soak.
- Preserve R50. Revert isolated R218 commits through a reviewed PR if any regression occurs; do not force-push main.
- Completion date for the runtime: UNKNOWN.

Next safe action: run R218 exact-source GitHub Windows CI with all existing publication, strict Rust and native smoke checks retained.
