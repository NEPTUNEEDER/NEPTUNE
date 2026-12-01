# NEPTUNE

native x86-64 Windows compatibility and graphics runtime

Current classification: INVESTIGATION
Public source state: R216 independent PE32+ inspection source merged into main; inherited title-runtime source and Git-history migration remain BLOCKED
Gameplay and rendering: NOT TESTED on this repository
Production release: BLOCKED
Completion date: UNKNOWN

R217 file-digest integration candidate (2026-12-02): PR #5 at head `cc24b17c0d7db2e97d28735c565cd49417cf8b14c8bbba9ccd0965841c67ff73` passed GitHub Windows Actions run `46753260366` (both required jobs, with separate Git blob SHA-1/SHA-256 and raw-file SHA-1/SHA-256 gates). The branch then merged the current R218 bounded PE baseline at `288964b2c5afd1a1de383c67ecb32006e86257e9337ed4d77570e49da2a8511c`; owner-local Windows regression passed 21 Rust tests, both dual-hash suites and seven policy negative controls. GitHub CI for that later branch revision is NOT TESTED at this snapshot. PR #5 remains open without independent human review. No gameplay or GPU workload was executed.

R217 dual Git blob mapping VERIFIED on main (2026-12-02): PR #6 retained three scoped commits through non-force fast-forward to 28dd5e8891f1b70f8e1e32d211a896e2b1826eae1660270c16b0929054915871. Exact-head GitHub PR run 46751616984 and main push run 46751954081 both completed SUCCESS for the provenance and native Windows jobs. Six synthetic fixtures, twelve canonical SHA-1/SHA-256 Git blob readbacks and five negative controls passed. This is blob-content provenance tooling, not runtime migration or gameplay.

R218 private migration inventory (2026-12-02): read-only committed Git-tree comparison found 239 legacy entries, 237 bounded blobs with independently rehashed Git IDs, two >16 MiB entries NOT VERIFIED, and 19 verified new-repo entries. Seven paths appear in both; only one has identical canonical blob bytes. An inherited historical BCPack object remains reachable in the old Git history. Source redistribution rights and 1:1 migration remain BLOCKED. File-level manifests are stored owner-local and NOT published.

R218 investigation evidence (2026-12-02): independently authored PE file inspection now uses bounded `Read + Seek` over DOS, COFF, optional and section headers with a 1 MiB maximum header buffer, instead of loading an entire file or rejecting every file larger than 64 MiB. On the owner Windows x86-64 system the updated source passed 21/21 Rust tests, strict Clippy and native read-only inspection of a private file larger than 64 MiB (exit 0). Synthetic regression includes real and virtual 128 MiB files, malformed-header mutations and injected I/O/seek failures. This is not an executed title, a renderer, memory high-water benchmark, or GitHub CI PASS yet. Private input and raw logs remain owner-local. See [R218 evidence](docs/R218-BOUNDED-PE.md).

R216 merged main evidence (2026-12-02): PR #3 integrated the independently authored `neptune-pe` Windows x86-64 PE32+ inspector at main commit `f24706c1743b8fd6a4952854b67be74effa1aa0ba037fa387ca22127ca44a235` using the allowed squash merge method. Exact PR Windows Actions run `46740117991` and main push run `46740456764` both completed SUCCESS for two required jobs: R211 `publication-policy` and `windows-native`. Verified scope: source SHA/Windows Rust 1.100.0 identity, Rustfmt, Clippy, 13 parser/CLI/bounded-stream tests, native build, positive executable self-inspection and negative malformed-file rejection. Initial PR run `46739490864` FAILED on a stale PowerShell negative exit; the final smoke step fix is verified in both successful runs. Historical runtime source, Xbox ABI loader, shader/GPU translation, gameplay/FPS, and long-title soak remain BLOCKED or NOT TESTED; no historical Git objects or game assets were imported.

R211 integration evidence (2026-12-02): four original bootstrap commits were fast-forwarded into main at 0378fb5bdd76a0babde1e3f59e154f261692aab6f7dcdbf4780b582d75200f29. Windows GitHub Actions PR run 46737631214 and main push run 46737810824 both completed SUCCESS for that exact source. Their scope is publication-path inspection, SHA-bound checkout and synthetic fail-closed negative controls ONLY. A separate owner-local synthetic test proved that an offending BCPack path remains rejected even after a later commit removes it from the current tree. Native Rust build, GPU execution, gameplay, FPS and long soak remain NOT TESTED in this repository. Source migration and release remain BLOCKED. See docs/ENGINEERING-TIMELINE.md and docs/SOURCE-PROVENANCE-GATE.md.

NEPTUNE targets a native x86-64 Windows execution path, with explicit ABI, loader, thread, TLS and exception boundaries. GPU work targets D3D12 command translation, shader semantics, GPU memory residency and safe fence/resource lifetimes. Matching CPU instruction sets does not establish platform compatibility.

## Repository state

This repository is the new project destination. Before R216, its initial commits contained only the existing GPLv3 license, independent project documentation and a publication-policy CI gate. R216 adds only newly authored PE32+ parsing and CLI code, not the historical runtime. The prior runtime implementation, binaries, private title files, generated shaders, logs and old Git history have NOT been imported. The previous repository is unavailable via the currently authenticated GitHub API. A 404 does not determine the reason.

The local investigation R210 checkpoint is e21f7f905f3c12260a721911b5e60c85f4969986. It previously passed a bounded Windows native CLI witness on a protected R50 executable, with SHA-bound negative controls. That result applies only to the old local source/executable, not to a binary built from this repository.

## CI semantics

The R216 workflow retains the R211 tracked-text and reachable-history publication gate as its first required job, then runs a separate source-bound native Windows Rust build, tests and executable smoke gate. R218's additional bounded-reader and 128 MiB CLI tests must pass on the exact PR merge SHA and subsequent main SHA before their coverage is called GitHub-verified. A green run would cover only those checks, not GPU correctness, gameplay, FPS or title soak. The historical R211-only green runs remain publication-policy evidence only.

The policy deliberately fails if Cargo.toml appears without a complete, required native Windows build/test job. The combined R217 candidate requires seven native CI gate-removal and negative-exit mutants to be rejected by its self-test; only the source-bound workflow run can verify that contract in GitHub Actions. This prevents an imported runtime from receiving a misleading green bootstrap-only CI check. See tests/source-policy.ps1.

## Provenance

The former Git history includes an inherited BCPack binary whose redistribution rights are unresolved. Removing it from a recent tree does not remove it from history. See docs/SOURCE-PROVENANCE-GATE.md before proposing any source migration. Keep license notices and attribution. Do not commit game executable/data, proprietary assets, keys, DXIL captures or other game-derived artifacts.

## Work order

Stability first. Verify legal source lineage and clean migration, then real Windows native CI and deterministic synthetic CPU/GPU fixtures, then owner-authorized title execution and reproducible frames. Performance measurements follow correctness. No FPS or completion ETA is claimed.

Read docs/ENGINEERING-TIMELINE.md for the evidence-gated milestones. This README is a status boundary, not proof of an implemented runtime.