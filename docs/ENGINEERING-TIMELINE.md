# NEPTUNE — Evidence-gated engineering timeline

Snapshot: 2026-12-02. Destination: NEPTUNEEDER/NEPTUNE. Default branch: main.
Calendar deadline: UNKNOWN.

This is a dependency sequence, not a claim that work has already been delivered.

| Milestone | Exit criterion | Status |
| --- | --- | --- |
| R211 repository bootstrap | New repo branch, current README, source-provenance policy, signed local negative checks and real GitHub CI | NOT TESTED |
| Source rights and history boundary | Source/component ownership and attribution reviewed; restricted blobs excluded without rewriting protected local original | BLOCKED |
| Native Windows CI integration | Exact new HEAD compiles actual native x86-64 code and runs unit, ABI, PE, loader and negative tests | NOT TESTED |
| GPU correctness | Physical D3D12 synthetic fixtures: CPU oracle, command mapping, shader readback, fence/lifetime negative tests | NOT TESTED |
| Private title diagnosis | Separate authorization and provenance; observed exit, first failure, safe process/memory guards | BLOCKED |
| Gameplay verification | PresentMon PID-bound frame rows, visible title framebuffer and input; source-linked capture receipt | NOT TESTED |
| Soak | Repeated guarded long sessions with memory budgets, p99 frame-time and error/driver telemetry | NOT TESTED |
| Optimization | Same-workload baseline/candidate raw samples, variance, correctness and fallback | NOT TESTED |
| Release | Rights clearance, rebuilt artifacts, reproducible tests and audited release receipts | BLOCKED |

Old local work is not automatically evidence for a new repository revision. Native R210 local synthetic CLI passes were observed against a protected R50 binary in the original workspace; the new repo has no executable to test yet.

Priority: license/source boundaries, then native CI correctness, then source-bound GPU semantics and memory ownership. Frame generation, upscaling, HUD graphs and F1 settings cannot substitute for a working renderer or verified frame output.

ETA stays UNKNOWN until the actual-title, soak and cross-hardware gates have observed evidence. No completion date is inferred from green unit tests.
