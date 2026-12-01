# NEPTUNE

native x86-64 Windows compatibility and graphics runtime

Current classification: INVESTIGATION
Public source state: independent R216 PE32+ inspection source integrated on a candidate branch; inherited runtime-source migration remains BLOCKED
Gameplay and rendering: NOT TESTED on this repository
Production release: BLOCKED
Completion date: UNKNOWN

R216 native source candidate (2026-12-02, INTEGRATION): the newly authored `neptune-pe` parser and capped CLI are staged in a SHA-256 source branch. Local Windows Rust 1.100.0 verification: 13/13 synthetic/native CLI tests PASS, strict Clippy PASS, native PE self-inspection PASS. R211 publication-policy static gate initially rejected Cargo source without native CI, then passed with the required Windows native job and 3/3 native-job removal negatives. This proves limited parser/CLI behavior only. First source-bound GitHub PR CI run 46739490864: R211 publication policy PASS and Rust native tests 13/13 PASS, but final smoke step FAIL because its deliberate negative exit 2 remained in PowerShell LASTEXITCODE. The fixed step now explicitly exits 0 after all assertions; owner-local extraction and rerun PASS. Revised GitHub CI and independent review remain NOT TESTED. No inherited title runtime, GPU backend, game assets or old Git history has been imported.

R211 integration evidence (2026-12-02): four original bootstrap commits were fast-forwarded into main at 0378fb5bdd76a0babde1e3f59e154f261692aab6f7dcdbf4780b582d75200f29. Windows GitHub Actions PR run 46737631214 and main push run 46737810824 both completed SUCCESS for that exact source. Their scope is publication-path inspection, SHA-bound checkout and synthetic fail-closed negative controls ONLY. A separate owner-local synthetic test proved that an offending BCPack path remains rejected even after a later commit removes it from the current tree. Native Rust build, GPU execution, gameplay, FPS and long soak remain NOT TESTED in this repository. Source migration and release remain BLOCKED. See docs/ENGINEERING-TIMELINE.md and docs/SOURCE-PROVENANCE-GATE.md.

NEPTUNE targets a native x86-64 Windows execution path, with explicit ABI, loader, thread, TLS and exception boundaries. GPU work targets D3D12 command translation, shader semantics, GPU memory residency and safe fence/resource lifetimes. Matching CPU instruction sets does not establish platform compatibility.

## Repository state

This repository is the new project destination. Before R216, its initial commits contained only the existing GPLv3 license, independent project documentation and a publication-policy CI gate. R216 adds only newly authored PE32+ parsing and CLI code, not the historical runtime. The prior runtime implementation, binaries, private title files, generated shaders, logs and old Git history have NOT been imported. The previous repository is unavailable via the currently authenticated GitHub API. A 404 does not determine the reason.

The local investigation R210 checkpoint is e21f7f905f3c12260a721911b5e60c85f4969986. It previously passed a bounded Windows native CLI witness on a protected R50 executable, with SHA-bound negative controls. That result applies only to the old local source/executable, not to a binary built from this repository.

## CI semantics

The R216 workflow retains the R211 tracked-text and reachable-history publication gate as its first required job, then runs a separate source-bound native Windows Rust build, tests and executable smoke gate. A green run would cover only those checks, not GPU correctness, gameplay, FPS or title soak. The historical R211-only green runs remain publication-policy evidence only.

The policy deliberately fails if Cargo.toml appears without a complete, required native Windows build/test job. Three deliberate gate-removal mutations must be rejected by its self-test. This prevents an imported runtime from receiving a misleading green bootstrap-only CI check. See tests/source-policy.ps1.

## Provenance

The former Git history includes an inherited BCPack binary whose redistribution rights are unresolved. Removing it from a recent tree does not remove it from history. See docs/SOURCE-PROVENANCE-GATE.md before proposing any source migration. Keep license notices and attribution. Do not commit game executable/data, proprietary assets, keys, DXIL captures or other game-derived artifacts.

## Work order

Stability first. Verify legal source lineage and clean migration, then real Windows native CI and deterministic synthetic CPU/GPU fixtures, then owner-authorized title execution and reproducible frames. Performance measurements follow correctness. No FPS or completion ETA is claimed.

Read docs/ENGINEERING-TIMELINE.md for the evidence-gated milestones. This README is a status boundary, not proof of an implemented runtime.
