# R217 - Dual file digests and native CI closure

Status update 2026-12-02: GitHub PR #5 run 46753260366 at head cc24b17c0d7db2e97d28735c565cd49417cf8b14c8bbba9ccd0965841c67ff73 completed SUCCESS for publication-policy and windows-native; both the Git blob OID cross-format oracle and independent streamed file digest gate passed. The candidate subsequently merged the R218 bounded PE source at commit 288964b2c5afd1a1de383c67ecb32006e86257e9337ed4d77570e49da2a8511c; owner-local Windows tests 21/21 and both hashing suites PASS. GitHub CI for the later commit is NOT TESTED at this update. PR remains OPEN pending independent review, and main remains separately maintained.
Branch: investigation/r217-dual-hash-20261202
Base: c0a612f9011ddbc01152df59cef03ede1f18ce2b8d2dd71fcce4c390f0501a4e
Scope: independently authored file-integrity witness and CI controls only.
Classification: INVESTIGATION. Release: BLOCKED.

## Format boundary

This new GitHub repository uses Git SHA-256 objects (64 hexadecimal digits).
The previous local Git repository uses Git SHA-1 objects (40 hexadecimal digits).
Git OIDs include Git's object header and are NOT ordinary hashes of checked-out files.
No object-format conversion, old-source import, force-push or transfer of historical objects occurs in R217.

File evidence now carries both ordinary SHA-1 and SHA-256 digests computed over the
same single bounded input stream. SHA-256 is the primary integrity/security digest;
SHA-1 is retained only for legacy correlation. A SHA-1 match is not a substitute for
SHA-256 integrity verification.

## Mechanism

tests/dual-hash.ps1 uses .NET IncrementalHash SHA1 and SHA256 over one read-only
FileStream. The read buffer is 65,536 bytes, input cap 67,108,864 bytes, with
file sharing restricted to readers. Overflow/oversize is an error.
Both expected digests must be provided together, with strict length checks.
Neither algorithm is used to rewrite Git object IDs.

.github/workflows/ci.yml adds a native Windows job step AFTER executable build.
The step checks two known vectors and five mutants, recomputes both executable
digests, verifies the paired witness, and asserts a deliberately corrupted SHA-256
is rejected with the correct diagnostic. tests/source-policy.ps1 makes the
new step a required native CI gate and rejects removal of that step.

## Owner-local evidence

Host: Windows x86-64 MSVC, rustc 1.100.0, PowerShell 5.1 and 7.7.
The isolated checkout was cloned from the exact new main SHA-256 revision.
Source-policy negative controls: 4/4 native gate-removal mutations rejected.
Hasher: 2 known-answer vectors and 5 negative controls, both PowerShell versions.
Rust fmt: PASS. Rust all-target Clippy: PASS. Rust tests: 13/13 PASS.
Native build: PASS, no new Rust dependencies.
Exact extracted native CI step executed on Windows: PASS; corrupted SHA-256
returned a nonzero exit code with R217_SHA256_MISMATCH.

Built neptune-pe.exe: 206848 bytes.
SHA-1:   4c9a6d39bbbc221b755e4f57e6e55a8517b5dc91
SHA-256: a6232dc081149ae5429ac0293811c388f1ac1888e9cb7cbe4748e033d2727470

The executable hash identifies this owner-local build, not a reproducible-release
or authorized-title witness. No gameplay, frames, FPS, memory residency, shader
translation or soak claim follows from these results.

## Regression commands

pwsh -NoProfile -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -File ./tests/dual-hash.ps1 -SelfTest
powershell.exe -NoProfile -File ./tests/dual-hash.ps1 -SelfTest
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline

The Windows CI step itself is in .github/workflows/ci.yml and is mandatory
under the source-policy contract. Owner-local execution does not substitute
for source-bound public GitHub Actions.

## Protection and rollback

The former Git repository, R213 Git bundle, R50 and private title files remain
outside the new repository and were not changed by R217. Historical inherited
BCPack provenance and platform-account policy remain unresolved.
Do not import legacy history, binary blobs or private game data.

Rollback: revert the R217 isolated commits after review. No remote changes
occurred at the time of this candidate record. Completion date UNKNOWN.
