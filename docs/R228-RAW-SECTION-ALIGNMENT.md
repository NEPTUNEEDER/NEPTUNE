# R228 - Reject misaligned PE32+ section raw sizes

Source baseline: NEPTUNEEDER/NEPTUNE main at `202d7721a37da87f500c00457da666bc9d43e812f370653ece073923c45899ed`.
Scope: R220 synthetic PE32+ data-only mapper. No executable memory or game execution.

## Contract
Microsoft PE image format requires a nonzero IMAGE_SECTION_HEADER.SizeOfRawData to be a multiple of OptionalHeader.FileAlignment.
Reference: https://learn.microsoft.com/en-us/windows/win32/debug/pe-format

## RED - owner Windows x64
A synthetic PE32+ image with FileAlignment 0x200 and .text SizeOfRawData 1 was accepted by `map_synthetic` at its preferred image base.
`cargo test --locked --offline --test image_map rejects_nonzero_section_raw_sizes_without_file_alignment -- --test-threads=1`
Observed: FAILED, exit 1. The mapper returned Ok where the test required `unaligned raw section`.

## Change
Verify `raw_size.is_multiple_of(file_align)` before copying raw bytes. Preserve the existing checks on raw file offset and header boundary.
Add 8 negative cases: .text/.reloc, raw size 1/0x1ff, preferred/rebased base.
Existing valid aligned sections remain accepted.

## GREEN - owner Windows x64
- Focused regression: 1 passed.
- `cargo test --locked --offline -- --test-threads=1`: 66 passed, 0 failed; 2 independent native MSVC DLL fixtures ignored.
- `cargo clippy --all-targets --locked --offline -- -D warnings`: PASS.
- `cargo fmt --all -- --check`: PASS.
- `cargo build --locked --offline`: PASS.
- `powershell.exe -NoProfile -NonInteractive -File tests/source-policy.ps1 -SelfTest`: PASS.
- `powershell.exe -NoProfile -NonInteractive -File tests/source-policy.ps1 -RepoRoot .`: PASS.
- `git diff --check`: PASS.

These are offline synthetic/data-only checks, not real GTA VI compatibility or RTX execution proofs.
The overlapping DIR64 fixup defect remains separately tracked by PR #12.
Do not merge without independent review. Rollback: reviewed revert of the R228 change on its investigation branch.
