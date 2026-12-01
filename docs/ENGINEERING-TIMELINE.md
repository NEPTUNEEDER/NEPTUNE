# NEPTUNE — Evidence-gated engineering timeline

Snapshot: 2026-12-02. Destination: NEPTUNEEDER/NEPTUNE. Default branch: main.
Calendar deadline: UNKNOWN.

This is a dependency sequence, not a claim that work has already been delivered.

R211 evidence (2026-12-02): new GitHub SHA-256 repository main advanced by non-force fast-forward to 0378fb5bdd76a0babde1e3f59e154f261692aab6f7dcdbf4780b582d75200f29, preserving four independent commits. Source-bound PR Windows CI run 46737631214 and post-merge main Windows CI run 46737810824 both completed SUCCESS. Synthetic old-BCPack-path current-tree-removed/history-present mutation was rejected as designed on the owner machine, and synthetic scratch was cleaned. R50 remained unchanged. Scope: repository provenance-path gate ONLY; actual runtime source, native build, shader correctness, authorized title graphics and gameplay were not present and are NOT TESTED. Rights for former inherited source/history are still BLOCKED.

| Milestone | Exit criterion | Status |
| --- | --- | --- |
| R211 repository bootstrap | New repo branch, current README, source-provenance policy, signed local negative checks and real GitHub CI | PASS |
| Source rights and history boundary | Source/component ownership and attribution reviewed; restricted blobs excluded without rewriting protected local original | BLOCKED |
| R216 independent PE foundation | Native x86-64 PE32+ parser and CLI, strict Clippy, 13 scoped tests, bounded input | PASS (owner-local only) |
| R216 merged R211 + native CI contract | Preserve publication policy and require Windows native job; reject removal mutants | PASS (owner-local policy tests) |
| R216 first GitHub native CI | Exact PR source passes Rust tests, but final smoke step must have successful surrounding exit | FAIL run 46739490864: LASTEXITCODE remained 2 after expected negative; fixed harness local PASS; exact-head new CI NOT TESTED |
| Native Windows CI integration | Exact new HEAD compiles actual native x86-64 code and runs unit, ABI, PE, loader and negative tests | NOT TESTED |
| GPU correctness | Physical D3D12 synthetic fixtures: CPU oracle, command mapping, shader readback, fence/lifetime negative tests | NOT TESTED |
| Private title diagnosis | Separate authorization and provenance; observed exit, first failure, safe process/memory guards | BLOCKED |
| Gameplay verification | PresentMon PID-bound frame rows, visible title framebuffer and input; source-linked capture receipt | NOT TESTED |
| Soak | Repeated guarded long sessions with memory budgets, p99 frame-time and error/driver telemetry | NOT TESTED |
| Optimization | Same-workload baseline/candidate raw samples, variance, correctness and fallback | NOT TESTED |
| Release | Rights clearance, rebuilt artifacts, reproducible tests and audited release receipts | BLOCKED |

Old local work is not automatically evidence for a new repository revision. R210's protected-R50 binary results apply only to its original workspace. The new R216 source builds its own independent `neptune-pe.exe`; this is a PE inspector, NOT a native title loader or renderer. Independent public CI and post-merge native proof remain separate gates.

Priority: license/source boundaries, then native CI correctness, then source-bound GPU semantics and memory ownership. Frame generation, upscaling, HUD graphs and F1 settings cannot substitute for a working renderer or verified frame output.

ETA stays UNKNOWN until the actual-title, soak and cross-hardware gates have observed evidence. No completion date is inferred from green unit tests.
