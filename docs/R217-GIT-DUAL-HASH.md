# R217 — SHA-1 and SHA-256 coexistence for Git blobs

Date: 2026-12-02
Status: INVESTIGATION
Destination: NEPTUNEEDER/NEPTUNE
Source anchor: main c0a612f9011ddbc01152df59cef03ede1f18ce2b8d2dd71fcce4c390f0501a4e
Native gameplay: NOT TESTED
Historical runtime migration and release: BLOCKED

## Problem

The local original checkout uses Git SHA-1 and contains 40-character object IDs.
The replacement public repository uses Git SHA-256 and contains 64-character object IDs.
Git object IDs are computed over the object type, decimal length, NUL separator and object bytes.
They are not interchangeable merely by extending or shortening a hexadecimal string.
Converting a blob's ID does not convert tree or commit IDs because their data encodes other object IDs.
Do not fetch/push/cherry-pick old objects into the new repository as a substitute for provenance review.

Git's own transition documentation: https://git-scm.com/docs/hash-function-transition
Both object formats can exist in independent repositories with a content-based mapping.
This work does not configure a cross-format Git transport or re-encode Git history.

## Implementation

tools/git-blob-pair.ps1 has two read-only modes and no external PowerShell modules.

Raw-file mode:
- Open a literal path and read a bounded maximum of 16 MiB
- Report SHA-256 of raw file bytes
- Report Git SHA-1 and Git SHA-256 blob IDs over the same raw bytes
- Optional expected raw SHA-256 and expected Git blob IDs fail closed

Canonical Git-blob mode:
- Require an existing Git checkout and an exact 40/64-digit object ID
- Read the real repository's object format using git rev-parse --show-object-format
- Refuse an object ID of the wrong length or a non-blob
- Query exact blob type and size with git cat-file -t/-s
- Refuse blobs over 16 MiB before reading contents
- Read raw object bytes from git cat-file blob using .NET's binary stdout stream
- Recompute the native-format ID from those bytes and demand equality
- Emit raw SHA-256 plus both Git blob object IDs, with no object copy or repository mutation

SHA-1 here is for linking historical identities, not for cryptographic trust.
Raw SHA-256 is the stronger content integrity boundary. Both modes hash bytes; they do not
establish copyright ownership, redistribution rights or equivalence of transformed source code.

Do not compare raw checkout bytes to Git blob IDs without considering .gitattributes:
text conversion, clean/smudge and CRLF can change blob bytes. Prefer canonical mode
for object-to-object provenance comparisons.

## Exact run commands

From a Windows PowerShell 5.1 or PowerShell 7 session in the new repository:

    powershell.exe -NoProfile -NonInteractive -File .\tests\git-blob-pair-tests.ps1
    powershell.exe -NoProfile -NonInteractive -File .\tools\git-blob-pair.ps1 -LiteralPath .\Cargo.toml

To inspect an existing canonical Git blob without exporting the original material:

    git ls-tree HEAD -- Cargo.toml
    powershell.exe -NoProfile -NonInteractive -File .\tools\git-blob-pair.ps1 -GitRepository . -GitObjectId <EXACT_64_HEX_OID>

Use a 40-hex object ID with a SHA-1 checkout. For the original checkout do not publish its
contents or arbitrary object path names. Capture only the required hash evidence privately.

## Reproduced checks (owner-local, pre-commit)

- Six original synthetic fixture byte streams: empty, ASCII, UTF-8, embedded NUL, CRLF,
  and 1 KiB binary sequence
- Independent git hash-object --no-filters reference in separate freshly initialized
  sha1 and sha256 repositories for all six files
- Twelve canonical stored-blob readbacks via git hash-object -w and git cat-file blob
- Five deliberately invalid expected hashes / oversize inputs rejected
- Publication-policy self-test rejects four missing CI-contract mutations
- Synthetic temporary repositories deleted after tests
- Protected R50 SHA-256 unchanged from FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A

The two source-tree probes additionally read:
- old SHA-1 current-tree docs/asset-policy.md blob ID 6316fe9d737eeb7ff8c714806317e2ef7907fc45
  with exact byte SHA-256 ff92a32429a0095ef59a26e21b3601b7783b50af8fd7efc88bbfeb7f82333af0
- new SHA-256 current-tree Cargo.toml blob ID
  4b4667dd88cc1db942affc4e1e17b192148404d3339311fb2c7503dda8e964b8
  with exact byte SHA-256 e8f5d9b65fad5ce74310633b0a5e58286382a9711467596bca02c47cf65ce724

These samples exercise the data path but are NOT evidence of complete source transfer.
No restricted code/bytes were copied into this repository.

## CI and regression

The Windows native CI job runs the synthetic cross-format test after Rust tests,
with a nonzero-exit gate. tests/source-policy.ps1 requires the job step's name and rejects
its removal as a synthetic mutant. That contract checks presence; actual test success
was read from exact-head hosted CI. PR #6 run 46751616984 and main push run 46751954081 both completed SUCCESS at 28dd5e8891f1b70f8e1e32d211a896e2b1826eae1660270c16b0929054915871 for both publication-policy and windows-native jobs. R217 blob mapping integration PASS does not imply source migration or gameplay.

## Limits and rollback

This is not a cross-format Git object database or transparent Git history converter.
It does not support blobs greater than 16 MiB (bounded by design).
No tree/commit/reference mapping, signed-tag preservation, Git LFS migration,
source license clearance, or cross-format packfile interoperability was implemented.
No GPUs, title execution or FPS were measured.

Rollback: revert the R217 commits on a reviewed integration branch, then rerun the R216
provenance and native Windows workflows. Leave the old checkout and R50 checkpoint intact.

Next safe action: produce a private per-file provenance and permission inventory for the
old CURRENT TREE, then review which source files may be legally reauthored or imported.
A 1:1 old history mirror and the game workload remain BLOCKED.
