# NEPTUNE

native x86-64 Windows compatibility and graphics runtime

Current classification: INVESTIGATION
Public source state: independent PE32+ inspector, R220 bounded DIR64 image mapping and R221 synthetic import/TLS directory validation integrated in main; inherited runtime source and history migration remain BLOCKED
Gameplay and rendering: NOT TESTED on this repository
Production release: BLOCKED
Completion date: UNKNOWN

R221 synthetic PE import/TLS directory validation (2026-12-02): original bounded Rust PE32+ parser validates synthetic import descriptors, DLL and symbol names, 64-bit lookup/IAT thunks, ordinal/name imports, TLS template VA ranges, index slot and callback metadata after DIR64 rebasing. No DLL is loaded and no TLS callback is called. Owner Windows native baseline 42 tests PASS; R221 focused 19 PASS and combined 61 PASS with strict Clippy, Rustfmt, build, source-policy and Git hash-oracle regression. Initial negative fixture and PowerShell smoke harness errors were diagnosed and corrected without weakening the checks. Exact-head PR #13 CI run 46761064101 and post-merge main CI run 46761395501 completed SUCCESS for both publication-policy and windows-native at d38d0f85c4cdf4972c39e1309c5201274ca96f3dd4baf98fda9fecc51541525f; no independent human PR approval was observed. No actual game execution, graphics, FPS or soak evidence. See [R221 evidence](docs/R221-PE-IMPORT-TLS.md).

R220 synthetic image mapping investigation (2026-12-02): a new, independently written data-only PE32+ mapper copies aligned section bytes, zero-fills virtual tails and applies validated x64 DIR64 base relocations in a bounded Rust Vec (maximum input/image size 16 MiB). Native Windows owner-local tests 21/21 PASS, strict Clippy PASS after fixing four alignment-lint defects. The implementation does NOT allocate executable memory, resolve imports, run TLS, dispatch exceptions or call an entry point. Source-bound PR #10 CI run 46757809081 and post-merge main CI run 46758122028 both completed SUCCESS for publication-policy and windows-native at main commit 28da79aeb96a4f607a185c3c5f52857140afae9ff3eec664cedd534c07fb3919. Rust tests 42/42 PASS. Zero independent human PR review approvals were observed. Game execution, GPU, FPS, soak and production are not proven. See [R220 evidence](docs/R220-PE-IMAGE-MAP.md).


R219 Windows synthetic Git cleanup verified (2026-12-02): main Actions run 46752946963 exposed an intermittent `Remove-Item: The directory is not empty` after R217 hash assertions passed. Exact source PR #9 merged non-force with combined R218 bounded PE source and R219 fault-injection controls; PR run 46755258857 and post-merge main run 46755593375 both finished SUCCESS on SHA-256 commit ecaca82e3291c26a4af74fedbc8525348ca7d0774afd80eed7bf0ecd89a064ca. Eight bounded scratch-only deletion attempts, recovery, exhaustion and scope negatives remain enforced. This is test cleanup reliability, NOT a title runtime, GPU execution or gameplay receipt. See docs/R219-WINDOWS-SCRATCH-CLEANUP.md.

R217 dual Git blob mapping VERIFIED on main (2026-12-02): PR #6 retained three scoped commits through non-force fast-forward to 28dd5e8891f1b70f8e1e32d211a896e2b1826eae1660270c16b0929054915871. Exact-head GitHub PR run 46751616984 and main push run 46751954081 both completed SUCCESS for the provenance and native Windows jobs. Six synthetic fixtures, twelve canonical SHA-1/SHA-256 Git blob readbacks and five negative controls passed. This is blob-content provenance tooling, not runtime migration or gameplay.

R218 private migration inventory (2026-12-02): read-only committed Git-tree comparison found 239 legacy entries, 237 bounded blobs with independently rehashed Git IDs, two >16 MiB entries NOT VERIFIED, and 19 verified new-repo entries. Seven paths appear in both; only one has identical canonical blob bytes. An inherited historical BCPack object remains reachable in the old Git history. Source redistribution rights and 1:1 migration remain BLOCKED. File-level manifests are stored owner-local and NOT published.

R218 merged main evidence (2026-12-02): independent bounded PE file inspection uses `Read + Seek` with a 1 MiB maximum header buffer. PR #7 merged to main at `d9e95ea0b44ee85883dfe262d852a17950a901be92619cffdf31c76b55b0c956` after source-bound PR CI `46753399716` and post-merge main CI `46753624755` both completed SUCCESS for `publication-policy` and `windows-native`. Tests: 21/21 Rust tests including sparse/actual Windows 128 MiB synthetic files, malformed header mutations and injected I/O/seek failures; strict Clippy and native EXE smoke PASS. Owner-local read-only inspection of a private installed >64 MiB executable returned exit 0; title code was NOT executed, no FPS or gameplay receipt exists. OS high-water memory measurement remains NOT TESTED. No private input, raw logs or inherited runtime history was published. See [R218 evidence](docs/R218-BOUNDED-PE.md).

R216 merged main evidence (2026-12-02): PR #3 integrated the independently authored `neptune-pe` Windows x86-64 PE32+ inspector at main commit `f24706c1743b8fd6a4952854b67be74effa1aa0ba037fa387ca22127ca44a235` using the allowed squash merge method. Exact PR Windows Actions run `46740117991` and main push run `46740456764` both completed SUCCESS for two required jobs: R211 `publication-policy` and `windows-native`. Verified scope: source SHA/Windows Rust 1.100.0 identity, Rustfmt, Clippy, 13 parser/CLI/bounded-stream tests, native build, positive executable self-inspection and negative malformed-file rejection. Initial PR run `46739490864` FAILED on a stale PowerShell negative exit; the final smoke step fix is verified in both successful runs. Historical runtime source, Xbox ABI loader, shader/GPU translation, gameplay/FPS, and long-title soak remain BLOCKED or NOT TESTED; no historical Git objects or game assets were imported.

R211 integration evidence (2026-12-02): four original bootstrap commits were fast-forwarded into main at 0378fb5bdd76a0babde1e3f59e154f261692aab6f7dcdbf4780b582d75200f29. Windows GitHub Actions PR run 46737631214 and main push run 46737810824 both completed SUCCESS for that exact source. Their scope is publication-path inspection, SHA-bound checkout and synthetic fail-closed negative controls ONLY. A separate owner-local synthetic test proved that an offending BCPack path remains rejected even after a later commit removes it from the current tree. Native Rust build, GPU execution, gameplay, FPS and long soak remain NOT TESTED in this repository. Source migration and release remain BLOCKED. See docs/ENGINEERING-TIMELINE.md and docs/SOURCE-PROVENANCE-GATE.md.

NEPTUNE targets a native x86-64 Windows execution path, with explicit ABI, loader, thread, TLS and exception boundaries. GPU work targets D3D12 command translation, shader semantics, GPU memory residency and safe fence/resource lifetimes. Matching CPU instruction sets does not establish platform compatibility.

## Repository state

This repository is the new project destination. Before R216, its initial commits contained only the existing GPLv3 license, independent project documentation and a publication-policy CI gate. R216 adds only newly authored PE32+ parsing and CLI code, not the historical runtime. The prior runtime implementation, binaries, private title files, generated shaders, logs and old Git history have NOT been imported. The previous repository is unavailable via the currently authenticated GitHub API. A 404 does not determine the reason.

The local investigation R210 checkpoint is e21f7f905f3c12260a721911b5e60c85f4969986. It previously passed a bounded Windows native CLI witness on a protected R50 executable, with SHA-bound negative controls. That result applies only to the old local source/executable, not to a binary built from this repository.

## CI semantics

The R216 workflow retains the R211 tracked-text and reachable-history publication gate as its first required job, then runs a separate source-bound native Windows Rust build, tests and executable smoke gate. R218's additional bounded-reader and 128 MiB native CLI tests passed on the exact PR branch and subsequent main SHA in runs 46753399716 and 46753624755. A green run would cover only those checks, not GPU correctness, gameplay, FPS or title soak. The historical R211-only green runs remain publication-policy evidence only.

The policy deliberately fails if Cargo.toml appears without a complete, required native Windows build/test job. Three deliberate gate-removal mutations must be rejected by its self-test. This prevents an imported runtime from receiving a misleading green bootstrap-only CI check. See tests/source-policy.ps1.

## Provenance

The former Git history includes an inherited BCPack binary whose redistribution rights are unresolved. Removing it from a recent tree does not remove it from history. See docs/SOURCE-PROVENANCE-GATE.md before proposing any source migration. Keep license notices and attribution. Do not commit game executable/data, proprietary assets, keys, DXIL captures or other game-derived artifacts.

## Work order

Stability first. Verify legal source lineage and clean migration, then real Windows native CI and deterministic synthetic CPU/GPU fixtures, then owner-authorized title execution and reproducible frames. Performance measurements follow correctness. No FPS or completion ETA is claimed.

Read docs/ENGINEERING-TIMELINE.md for the evidence-gated milestones. This README is a status boundary, not proof of an implemented runtime.