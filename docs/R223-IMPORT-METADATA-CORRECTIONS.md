# R223 — import descriptor and empty TLS pointer boundary corrections

Date: 2026-12-02
Base: 01fbcfc84ff361170b6e7893f39c7c97889d122c0ac01675fc624c2cb1c8c96c
Branch: investigation/r223-reconciled-20261202
Classification: INVESTIGATION
Target: Windows 11 Pro build 26300 / x86_64-pc-windows-msvc / Rust 1.100.0
Game execution: NOT TESTED
Release: BLOCKED
ETA: UNKNOWN

## Context and scope

R223 was first developed on d38d0f85 with three source/test/document commits.
Before integration, main advanced to 01fbcfc with verified R221 documentation.
A read-only git merge-tree detected README and timeline content conflicts.
The two verified R223 test/source commits were cherry-picked onto the new
main-based branch without force-push. Documentation was reconstructed from
the new main so R221 verified CI evidence is preserved. The redundant R222
standalone parser remains isolated on its original investigation branch.


A parallel teammate committed R221 import/TLS directory validation to main.
The independent R222 branch 71d70ea56ac9bf8794b49838603bb60a8393854ecbfcfa069b8a1adac2bdea68
has an overlapping standalone metadata parser. It is retained separately
as an investigation checkpoint and MUST NOT be merged as a second parser.
R223 instead adds two original adversarial regressions to the existing
src/pe_directories.rs implementation.

No original game data, leaked GDK artifacts, legacy binary, proprietary source,
shader cache or prior Git history is copied or committed.

## Failure 1 — bound import descriptor accepted as unbound

Claim: the supported R221 unbound synthetic import subset rejects bound
IMAGE_IMPORT_DESCRIPTOR metadata.

Original 61-test main baseline PASS. Two first-difference inputs were created
from the existing synthetic import fixture.

- TimeDateStamp at descriptor byte offset +4 changed from zero to 1.
- ForwarderChain at descriptor byte offset +8 changed from zero to 2.
- OriginalFirstThunk and FirstThunk remained byte-identical.

Observed pre-fix: inspect_synthetic_directories returned Ok(DirectoryReport)
instead of DirectoryError::Invalid. Negative test exited 101.
Reason: validate_imports compared thunk values but never validated the two
descriptor fields. The code therefore accepted metadata outside its own
advertised unbound subset.

Fix: before resolving import name/thunks, reject either nonzero field.
No imports are loaded and no IAT is changed.

Test: rejects_nonzero_bound_import_descriptor_fields

## Failure 2 — empty TLS template with out-of-image VA accepted

Claim: a non-null TLS StartAddressOfRawData/EndAddressOfRawData pointer pair
must point to a valid mapped section even when the template byte length is 0.

Constructed input:
StartAddressOfRawData = EndAddressOfRawData = ImageBase + 0x4000
SizeOfImage = 0x3000.

Observed pre-fix: Ok(TlsMetadata { template_rva: 16384,
template_bytes: 0, ... }) despite the VA being outside the mapped image.
Negative test exited 101.

Reason: the parser validated the range only when length was nonzero.
Fix: explicitly verify that a zero-length non-null template VA points into a
mapped section before accepting it. A one-past-end address is conservatively
outside the supported R223 subset.

Test: rejects_zero_length_tls_template_pointer_outside_image

## Existing test fixture corrected

The R221 aggregate-import budget synthetic fixture places descriptors over
the previous base-relocation raw area. The first descriptor inherited a
nonzero TimeDateStamp from that area. After the new validation, the test
failed early on bound descriptor metadata rather than testing the budget.
The fixture now explicitly zeroes TimeDateStamp and ForwarderChain fields,
preserving the original 8192-import aggregate limit and its negative gate.
No production budget is enlarged and no test is skipped.

## Commands

```powershell
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline --jobs 2 -- -D warnings
cargo test --locked --offline --jobs 2 --test pe_directories -- --test-threads=1
cargo test --locked --offline --jobs 2 -- --test-threads=1
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File .\tests\git-blob-pair-tests.ps1
cargo build --locked --offline --jobs 2
```

Owner Windows local results after fixes:
- Focused pe_directories: 21/21 PASS (19 original + 2 new).
- All Rust regression classes: 63/63 PASS.
- Strict Clippy and Rustfmt: PASS.
- Exact PR #16 CI: PASS at head 51d65c0d61613cc6241613cffefd687c5d196f68b5d9b5069fadd52a521bca75, run 46762856356, both required jobs SUCCESS.
- Post-merge main CI: PASS at squash commit 40b9ebfe76c4296d4802fb0090c6f021b5cea3b32e7baeb8c282fb58b95f8dd6, run 46763239216, both required jobs SUCCESS.
- Git SHA-256 tree equivalence independently checked on owner Windows: PR source and merged main both 2d65b8db62b95edda359433beccc3a9406b2d3cb2f548bec1d57370fc1f78c9b.
- PR review approval: NOT TESTED; CI alone does not prove independent human review.
- No native game execution. No frame capture, GPU comparison or long soak.

## Differential record

DIVERGENCE STATUS: PASS (two corrected synthetic fields)
EVENT: 1
SUBSYSTEM: PE32+ Import Descriptor TimeDateStamp
EXPECTED: Invalid("bound import descriptor unsupported")
ACTUAL: matching Invalid after R223 change
FIRST DIFFERENCE: NONE after fix. Pre-fix first difference was
Ok(DirectoryReport) for nonzero TimeDateStamp.
REPRO COMMAND: cargo test --locked --offline --jobs 2 --test pe_directories rejects_nonzero_bound_import_descriptor_fields
ARTIFACT: tests/pe_directories.rs
REGRESSION TEST: rejects_nonzero_bound_import_descriptor_fields

Reference: https://learn.microsoft.com/en-us/windows/win32/debug/pe-format

## Integration gates

Do not merge if main has moved without source reconciliation.
Verify exact PR head in publication-policy and windows-native CI,
then verify post-merge main commit independently. Do not treat
synthetic success as hardware title compatibility.
R50 executable checkpoint remains protected.
Rollback is a reviewed revert of R223 commits, never force-push main.

Next safe action: perform an independent, read-only counterexample audit
of the remaining import-table/TLS metadata boundary cases on current main,
then add only a reproducible failing regression before any new loader code.
Production release ETA: UNKNOWN.
