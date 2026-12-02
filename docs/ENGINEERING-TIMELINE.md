# NEPTUNE — Evidence-gated engineering timeline

Snapshot: 2026-12-02. Destination: NEPTUNEEDER/NEPTUNE. Default branch: main.
Calendar deadline: UNKNOWN.

This is a dependency sequence, not a claim that work has already been delivered.

R211 evidence (2026-12-02): new GitHub SHA-256 repository main advanced by non-force fast-forward to 0378fb5bdd76a0babde1e3f59e154f261692aab6f7dcdbf4780b582d75200f29, preserving four independent commits. Source-bound PR Windows CI run 46737631214 and post-merge main Windows CI run 46737810824 both completed SUCCESS. Synthetic old-BCPack-path current-tree-removed/history-present mutation was rejected as designed on the owner machine, and synthetic scratch was cleaned. R50 remained unchanged. Scope: repository provenance-path gate ONLY; actual runtime source, native build, shader correctness, authorized title graphics and gameplay were not present and are NOT TESTED. Rights for former inherited source/history are still BLOCKED.

R216 main integration (2026-12-02): PR #3 merged through the repository's allowed squash method at commit f24706c1743b8fd6a4952854b67be74effa1aa0ba037fa387ca22127ca44a235. Source-bound GitHub Actions PR run 46740117991 and post-merge main run 46740456764 both completed SUCCESS for R211 provenance plus native Windows jobs. This is independent PE32+ parsing and CLI verification, not old-runtime migration, title boot, GPU rendering or gameplay.

| Milestone | Exit criterion | Status |
| --- | --- | --- |
| R211 repository bootstrap | New repo branch, current README, source-provenance policy, signed local negative checks and real GitHub CI | PASS |
| Source rights and history boundary | Source/component ownership and attribution reviewed; restricted blobs excluded without rewriting protected local original | BLOCKED |
| R216 independent PE foundation | Native x86-64 PE32+ inspector and CLI, strict Clippy, 13 bounded tests | PASS — owner-local and source-bound GitHub Windows CI |
| R216 merged R211 + native CI contract | Preserve publication policy and require Windows native job; reject removal mutants | PASS (owner-local policy tests) |
| R216 initial native smoke harness | Negative rejection exit propagated to CI despite correct assertions | FAIL — run 46739490864; fixed without relaxing assertions |
| R216 exact PR CI | Both publication-policy and windows-native at PR merge SHA | PASS — run 46740117991 |
| R216 post-merge main CI | Both jobs at main commit f24706c1743b8fd6a4952854b67be74effa1aa0ba037fa387ca22127ca44a235 | PASS — run 46740456764 |
| R217 Git SHA-1/SHA-256 blob interoperability | Original object ID mapper, Git sha1/sha256 oracle, twelve real blob readbacks, five invalid-input controls, required Windows CI | PASS — exact-head PR 46751616984 and main push 46751954081, both jobs SUCCESS |
| R218 private read-only source inventory | Independently inspect exact legacy SHA-1 tree and new SHA-256 tree with content hashes, preserve source licenses and avoid publishing restricted history | BLOCKED — 237/239 legacy blobs rehashed, two >16 MiB NOT VERIFIED, historical restricted BCPack object present; rights unresolved |
| R218 bounded PE reader and GitHub CI | Header-only Read + Seek with 1 MiB cap; native 128 MiB synthetic tests; 21/21 Rust tests; exact-source Windows CI | PASS — PR run 46753399716 and main run 46753624755 both jobs SUCCESS |
| R218 final main integration | PR #7 merge commit d9e95ea0b44ee85883dfe262d852a17950a901be92619cffdf31c76b55b0c956 | PASS — main source and two required GitHub jobs verified |
| R218 native title file boundary | Owner-local private executable is recognized as PE32+ without executing entry point or reading raw section data | PASS — header inspection only; gameplay NOT TESTED |
| R219 synthetic Git scratch teardown | Reproduce intermittent Windows CI directory-not-empty error; bounded owner-scratch retries, fail-closed exhaustion and path-scope negative tests | PASS — exact-head PR #9 run 46755258857 and post-merge main run 46755593375, both Windows jobs SUCCESS; long-term recurrence rate UNKNOWN |
| R220 synthetic PE32+ section map and DIR64 relocation | Bounded data-only mapping, 21 positive/negative native Windows tests, no executable mappings | PASS — owner-local 42/42 Rust, PR #10 CI 46757809081 and main CI 46758122028; title execution NOT TESTED |
| R221 synthetic PE import and TLS directory validation | Bounds, raw backing, 64-bit IAT/lookup, ordinal/name, TLS VAs, rebased callback pointers; no import resolution or callback execution | PASS — owner-local 61/61 Rust tests and exact-head PR CI 46761064101 plus post-merge main CI 46761395501 both jobs SUCCESS; title loader execution NOT TESTED |
| R222 native Windows synthetic loader differential | MSVC x64 DLL+host; Win32 LoadLibraryExW import binding, process/thread TLS lifecycle, R221 metadata comparison with exact compiled DLL; negative/mutant controls | PASS — owner-local native witness and two fixture tests; exact-head PR #18 run 46765147222 and post-merge main run 46765638816 both publication-policy/windows-native jobs SUCCESS; native title loader NOT TESTED |
| R223 fail-closed PE import/TLS corrections | Nonzero bound import descriptor fields and invalid zero-length TLS VA reject; aggregate-import-budget fixture preserved | PASS — owner-local 21/21 focused and 63/63 full, strict Clippy/Rustfmt; PR #16 CI 46762856356 and main CI 46763239216 both jobs SUCCESS; title execution NOT TESTED |
| R225 TLS callback raw-backing counterexample | Rawless callback destination at virtual RVA 0x1200 rejected; positive last-file-backed-byte control accepted; no callbacks executed | PASS owner-local RED 101, 23/23 focused, 65/65 Rust on R222/R223 main base; two R222 fixture tests ignored by default but explicitly rerun 2/2 PASS with native MSVC DLL and Windows loader; PR #20 exact-head CI 46766363743 and post-merge main 46767182745 both jobs SUCCESS at c5382e11; title execution NOT TESTED |
| R228 bounded PE32+ import names | Raw RVA-to-file-backed DLL name inspection without loading any target; invalid names, overlaps, oversize and missing terminator reject | PASS owner-local 14/14 import and 8/8 CLI fixtures, Rust/Clippy, Win32 R222 oracle; PR #27 exact-head CI 46776233375 and post-merge main 46776538289 both jobs SUCCESS at 62a689ef; initial CI 46775816200 FAIL preserved and corrected |
| R227 mandatory native loader CI contract | Deleting R222 differential step or its invocation must make policy self-test fail; original Windows DLL oracle must still run | PASS — RED exit 1, six removal mutants rejected and owner-local Windows source-policy/Rust/Clippy/build and native R222 2/2 PASS; exact PR #23 Actions 46773577871 and post-merge main Actions 46773995458 both publication-policy/windows-native SUCCESS on e82d59904b1edf0777e3fd1f9b7993d69796339400d6e684be87c04520d2dbd5; title execution NOT TESTED |
| R230 fixed original AMD64 execution seam | Execute controlled leaf bytes on physical Windows: five-arg Win64 ABI, RSP entry alignment, W^X VirtualQuery and instruction cache, one-opcode divergence; fail-closed mandatory CI | PASS owner-local — 4/4 native entry tests (including 4,096 allocation/release cycles), 1 opcode mutant and Rust/Clippy/Rustfmt/build, source-policy nine removal negatives; PR #30 run 46778260968 and exact post-merge main 46778574641 both jobs SUCCESS on bda2a25101f6912abb31950f2352f9d9bd6fd13d6a631644c30b94176454df5e; title execution NOT TESTED |
| Native title loader / ABI CI integration | Game entry execution, import bridging, static TLS, unwind and exception behavior on authorized workloads | NOT TESTED |
| GPU correctness | Physical D3D12 synthetic fixtures: CPU oracle, command mapping, shader readback, fence/lifetime negative tests | NOT TESTED |
| Private title diagnosis | Separate authorization and provenance; observed exit, first failure, safe process/memory guards | BLOCKED |
| Gameplay verification | PresentMon PID-bound frame rows, visible title framebuffer and input; source-linked capture receipt | NOT TESTED |
| Soak | Repeated guarded long sessions with memory budgets, p99 frame-time and error/driver telemetry | NOT TESTED |
| Optimization | Same-workload baseline/candidate raw samples, variance, correctness and fallback | NOT TESTED |
| Release | Rights clearance, rebuilt artifacts, reproducible tests and audited release receipts | BLOCKED |

Old local work is not automatically evidence for a new repository revision. R210's protected-R50 binary results apply only to its original workspace. The new R216 source builds its own independent `neptune-pe.exe`; this is a PE inspector, NOT a native title loader or renderer. Independent public CI and post-merge native proof remain separate gates.

Priority: license/source boundaries, then native CI correctness, then source-bound GPU semantics and memory ownership. Frame generation, upscaling, HUD graphs and F1 settings cannot substitute for a working renderer or verified frame output.

Git object formats: GitHub main stores SHA-256 objects (64 hex). Separate SHA-1 and SHA-256 repos were initialized on Windows and produced 40/64-digit object IDs for the same synthetic input. This does not prove mixed-format fetch/push compatibility; no Git history was imported or converted. Details in docs/R218-BOUNDED-PE.md.

ETA stays UNKNOWN until the actual-title, soak and cross-hardware gates have observed evidence. No completion date is inferred from green unit tests.