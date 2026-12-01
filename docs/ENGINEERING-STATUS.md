# NEPTUNE engineering status — 2026-12-02

Scope: new independent PE32+ inspection substrate. Not a port.

| Boundary | Status | Basis |
| --- | --- | --- |
| AMD64 PE32+ parser | PASS | Owner-local Rust positive/negative and range-truncation tests |
| Capped input / error propagation | PASS | Owner-local bounded-stream injected error and cap tests |
| Native Windows executable | PASS | Owner-local CLI `--version` and PE32+ self-inspection |
| Rust formatting / Clippy / test | PASS | Owner-local Rust 1.100.0, fresh checks required after each source edit |
| First GitHub Actions attempt R214 | FAIL | Run 46737107831: checkout E128; action created SHA-1 while origin advertises SHA-256; compilation and tests skipped |
| R215 native SHA-256 checkout revision | NOT TESTED | Owner-local SHA-256 fetch and PR merge checkout passed; exact-head revised GitHub Actions must run separately |
| Original inherited code import | BLOCKED | Unresolved historic data/source provenance documented in R90 |
| Native title loader + ABI / TLS | NOT TESTED | Not present in this clean foundation |
| D3D12 command mapping, shaders, memory residency | NOT TESTED | Not present in this clean foundation |
| Authorized title gameplay | NOT TESTED | No game title executed in R214 |
| Renderer FPS, long-title soak, stability | NOT TESTED | No native renderer / PresentMon receipt |
| Production release | BLOCKED | Runtime functionality and provenance not established |

Synthetic parser and native CLI evidence cannot establish Xbox compatibility or any frame rate. Physical hardware tests from earlier owner-local branches do not transfer to this new source revision.

Gated milestone order:

1. Publish independent foundation and observe exact-source GitHub Windows CI
2. Independently review rights and compare safe historical source components
3. Re-establish native loader, import ABI, TLS, unwind differential proof
4. Verify GPU command and shader semantics on synthetic physical fixtures
5. Verify memory ownership, fence-driven reclamation and persistent-device soak
6. Obtain authorized native title entry/window/PresentMon evidence
7. Complete title long soak, GPU parity and cross-hardware matrix
8. Recheck provenance, notices, native binaries and release readiness

No date can be derived responsibly from these unresolved gates. ETA UNKNOWN.
