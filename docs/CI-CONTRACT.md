# R214 CI architecture

Source: independently authored PE32+ tool, not a migrated title runtime.

One job on `windows-2022`. Windows x86-64 MSVC is the only validated CI target. No cache-key optimization or parallel GPU execution in the initial correctness baseline.

1. Native Git SHA-256 repository initialization and fetch of the exact `GITHUB_REF`, then strict `HEAD == GITHUB_SHA` verification. Default `actions/checkout` created a SHA-1 repo and failed before compilation in run 46737107831. Native owner-local SHA-256 fetch of the same PR merge ref succeeded.
2. Confirm Rust `1.100.0` and `x86_64-pc-windows-msvc`.
3. Source identity script rejects wrong SHA, wrong compiler and dirty source tree in three independent negative controls.
4. Rustfmt, strict Clippy for all targets, locked Cargo regression tests.
5. Compile and actually execute native Windows `neptune-pe.exe`.
6. Validate `--version`, positive native self-inspection and explicit negative exit 2 on a non-PE input.

The CI workflow grants only `contents: read`, needs no persisted checkout credentials, and fetches public Git objects with native Git. Git SHA-256 compatibility is verified before any source-dependent tests. On the default `main` branch, concurrency group includes source SHA; an earlier main run cannot be cancelled by a later main commit. Pull-request runs can be cancelled when superseded.

Checks are serialized in one job to avoid conflicting build outputs. A green exit code without source and behavior binding does not establish correctness. A future change invalidates its preceding evidence.

Not covered: console loader ABI/TLS, Direct3D12 translation, shader semantics, GPU residency, physical GPU parity, title gameplay and real-title soak. Do not remove required checks to improve build time. Measure build-performance work separately.
