# NEPTUNE

native x86-64 Windows compatibility and graphics runtime

Current classification: INVESTIGATION
Public source state: source migration not yet approved or completed
Gameplay and rendering: NOT TESTED on this repository
Production release: BLOCKED
Completion date: UNKNOWN

R211 integration evidence (2026-12-02): four original bootstrap commits were fast-forwarded into main at 0378fb5bdd76a0babde1e3f59e154f261692aab6f7dcdbf4780b582d75200f29. Windows GitHub Actions PR run 46737631214 and main push run 46737810824 both completed SUCCESS for that exact source. Their scope is publication-path inspection, SHA-bound checkout and synthetic fail-closed negative controls ONLY. A separate owner-local synthetic test proved that an offending BCPack path remains rejected even after a later commit removes it from the current tree. Native Rust build, GPU execution, gameplay, FPS and long soak remain NOT TESTED in this repository. Source migration and release remain BLOCKED. See docs/ENGINEERING-TIMELINE.md and docs/SOURCE-PROVENANCE-GATE.md.

NEPTUNE targets a native x86-64 Windows execution path, with explicit ABI, loader, thread, TLS and exception boundaries. GPU work targets D3D12 command translation, shader semantics, GPU memory residency and safe fence/resource lifetimes. Matching CPU instruction sets does not establish platform compatibility.

## Repository state

This repository is the new project destination. Its initial commits contain only the existing GPLv3 license, independently written project documentation and a publication-policy CI gate. The prior runtime implementation, binaries, private title files, generated shaders, logs and old Git history have NOT been imported. The previous repository is unavailable via the currently authenticated GitHub API. A 404 does not determine the reason.

The local investigation R210 checkpoint is e21f7f905f3c12260a721911b5e60c85f4969986. It previously passed a bounded Windows native CLI witness on a protected R50 executable, with SHA-bound negative controls. That result applies only to the old local source/executable, not to a binary built from this repository.

## CI semantics

The workflow in .github/workflows/ci.yml scans tracked text and reachable Git history for prohibited paths and checks an independently implemented negative-test policy. It uses a read-only checkout and no game data. A green run means publication-path policy only, NOT runtime compilation, GPU correctness, gameplay, FPS or long soak.

The policy deliberately fails if Cargo.toml appears before native build/test gates are added to this repository. This prevents an imported runtime from receiving a misleading green bootstrap-only CI check. See tests/source-policy.ps1.

## Provenance

The former Git history includes an inherited BCPack binary whose redistribution rights are unresolved. Removing it from a recent tree does not remove it from history. See docs/SOURCE-PROVENANCE-GATE.md before proposing any source migration. Keep license notices and attribution. Do not commit game executable/data, proprietary assets, keys, DXIL captures or other game-derived artifacts.

## Work order

Stability first. Verify legal source lineage and clean migration, then real Windows native CI and deterministic synthetic CPU/GPU fixtures, then owner-authorized title execution and reproducible frames. Performance measurements follow correctness. No FPS or completion ETA is claimed.

Read docs/ENGINEERING-TIMELINE.md for the evidence-gated milestones. This README is a status boundary, not proof of an implemented runtime.
