# R903 Native ACCC/FSPX Soak and R904 Verification

2026-12-09, Windows x86-64, owner-local experimental NEPTUNE compatibility runtime.

**RESEARCH ONLY.** The public `main` branch contains `neptune-pe` fixtures, not this proprietary-title-compatible runtime. No commercial game files, shader specimens, caches, binary EXEs, frame captures or raw diagnostic logs are published.

## Experiment and build provenance

- R896: isolated clone of owner-local R875 source, **311/311 input files SHA-256 identical before mutation**. An FSPX decoder based on local reference `ref/Darner/crates/darner-shader/src/native.rs` (GPL-3.0 provenance) recognizes `ACCC` DXBC parts carrying `FSPX` native compute code. Existing shader translation and GPU pipeline creation were reused; no separate scheduler or pipeline framework.
- R898: prior original R842 LAZARUS shader specimens (29 no-DXIL programs) all decoded under the new parser but **0/29 translated**, correctly classified as FAIL. Primary reason: 28 descriptor provenance failures and one packed 16-bit operation.
- R899: added narrowly matched `made_raw()` descriptor reconstruction, adapted from `ref/Darner/crates/darner-shader/src/resource.rs`. With the **same 29 private specimens**, **13/29 translated**, **16/29 remained unsupported**. Focused synthetic and malformed-input tests: **2 passed, 0 failed, 1 owner-private test ignored**. The private 29/29 acceptance test still FAILS as required.
- R900: remaining failures classified as 8 `v_dot4c_i32_i8`, 3 lane-mask-as-data, 2 special operands (`vccz/execz/scc`), one 16-bit image atomic, one packed 16-bit operation, and one descriptor neither loaded nor built. Do not replace real shaders with placeholders or disable semantic guards.
- R901: `cargo test --locked --offline -p larp-shader --lib` exited 0 but executed **0 tests**. `cargo test --locked --offline -p larp-gpu --lib --features mip-tap` **46 passed, 0 failed, 1 ignored**. These regressions do not prove native rendering correctness.
- R902: `cargo build --release --locked --offline -p larp --features mip-tap` **PASS**, wall 81.64 s. Binary staged in isolated location. R879 known-good EXE and game input SHA-256 preserved.

| Pinned item | SHA-256 |
| --- | --- |
| R902 isolated `NEPTUNE.exe` | `58f445c503db8373aa10f2b6c4046acc34241b9b2fac32fac405507b3cad99de` |
| R879 known-good `NEPTUNE.exe` | `a24768607949409614fa0071bcb769afd5885c2e3c22eaec1d644eeed54b2d98` |
| Owner original game PE | `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993` |
| R902 `PROVENANCE.TXT` | `03587241ef4a286b270ad3b8f09c4c106001c0045bd01d1b0d8c3d486d331135` |
| R903 native runner script | `0d7a0820fb69f215128ecf1b064037a456ef9ac4bfc573b013882bd96d435689` |
| R904 read-only verification script | `4518a3c8ea7627ff73055f02541f716b818e7d01de77d15751f6a588b6f946d5` |

## R903 actual native Windows launch

- Title supplied locally by owner; R902 host EXE was launched as its own Win32 process PID 4296 at `2026-12-09T00:06:49Z`.
- Resolution **1664x936**; 30 FPS cap; Series S profile; streaming budget 2500 MB; upscaler disabled; pre-existing shader replacement and pipeline cache retained; preload defaults, 4 subrender workers and 8 ms pipeline wait.
- On launch the primary coding tool returned an **internal error after starting the process**, so **no R903 signed launcher/execution receipt was obtained**. This was not treated as a native test failure, repeated or hidden; the original process completed independently.
- Durable terminal Windows evidence: `CLOSE_REASON=TIME_BOUND`, `SC_CLOSE_ACCEPTED=1`, `OBSERVED_WALL_S=578.265`, `HAS_EXITED=1`, `NATIVE_EXIT_CODE=0`, `DIAGNOSTIC_SOAK_VERDICT=PASS`, original game hash unchanged. Native 575-second **bounded process soak PASS**; this is not a player-controlled gameplay receipt.
- Preload visual checkpoint at 240 s: `INPUT HELD — WAITING FOR GPU PIPELINES`, 80,940/97,315 pipelines (83%). At 300 s: 88,194/97,315 pipelines (90%), account-picker UI visible and frame overlay 30 FPS. Those frames are **not a playable scene**, so their 30 FPS must not be counted as gameplay FPS.
- At 385 s: `BACKGROUND BUILD — GAME INPUT AVAILABLE`, F9 overlay 21 FPS, GPU busy 61%, RAM commit ~14.9 GiB, VRAM used ~4.9 GiB, 52 recorded >50 ms stutters, longest 2046 ms; the game image at this checkpoint was **black**. Later captured PNG byte sizes and selected telemetry varied, so this is evidence of an intermittent rendering/capture failure, not proof all subsequent frames were black.
- All original frame captures and logs stayed owner-local; no manual input event-to-guest-read-to-character-motion or exact texture-parity witness was established.

## R904 signed independent terminal verification

- R904 read-only script revalidated exact game/known-good/candidate EXE hashes, Windows terminal state, two full diagnostic log hashes, **32/32 capture hashes**, and **6/6 Win32 memory census hashes**.
- **112 host FPS reporting windows**. P50 across all windows = **30 FPS**; this is distorted by non-playable preloader windows.
- Reporting windows with **>=1000 draws/frame**: 33, FPS P50 **22.8**, P95 of their *reporting-window average milliseconds/frame* **57.5 ms**.
- Reporting windows with **>=3000 draws/frame**: 21, FPS P50 **22.0**, P95 of their *reporting-window average milliseconds/frame* **57.5 ms**. These are not actual individual per-frame P95/P99 measurements.
- **25** FPS reporting windows recorded dropped draws with zero current compiling host pipelines.
- Mip-tap: **201** reports, maximum reported average missing mip accesses **195.97 per frame** in one reporting span; texture residency and correctness remain a blocker.
- Host shader log: **0** `malformed shader: no DXIL part` warnings after FSPX parser addition; **3** compute PSO refusals remain. Absence of that warning does **not** mean the 16 unsupported semantics or render artifacts are fixed.
- R904 signed execution receipt: `a3f3ce85a5cf7b755d3cd281`; receipt SHA-256 `d8c6c5f3a814b23b08cb55f9ec8a36178a21b57497b382f89bf829a3ccb4f817`; Ed25519 signature verified via DEADBYTE MCP. This authenticates a read-only evidence audit, not a fresh game execution.

## Acceptance boundary

| Criteria | Verdict |
| --- | --- |
| Isolated R902 native release build | PASS |
| Native 575-second real Windows process soak | PASS, R903 only |
| Fresh signed R904 evidence audit | PASS |
| Source FSPX translation coverage | PARTIAL, 13/29 |
| Stable 30 FPS in heavy world | FAIL; observed median 22.0 |
| Zero dropped draws | FAIL |
| No intermittent black output | NOT PROVEN |
| Player-controlled gameplay | UNVERIFIED |
| Correct texture residency / render parity | UNVERIFIED |
| Matched-scene A/B FPS gain over R879 | UNVERIFIED |
| Production release | BLOCKED |

## Engineering next boundary

Investigate why preloading 97,315 GPU pipelines blocks interactive startup for most of the run. Attribute queue expansion and ensure preloading does not repeat, construct unnecessary variants or hold input when valid work could be lazily made. Fix the 16 concrete shader semantic gaps and 3 refused compute PSOs before optimizing throughput; preserve descriptor/resource lifetimes and correct texture residency. Pin a deterministic manually controlled scene and collect true per-frame CPU/GPU timings, graphics parity, input-to-motion and texture misses. Only after proving a specific bottleneck add a **small** adaptive budget policy using physical memory, commit headroom, DXGI local/nonlocal budget and completed GPU fences. No new framework. No unsafe cleanup of originals or evidence.

NEPTUNE 3Rs: REDUCE WHAT MUST NOT EXIST; REUSE WHAT ALREADY EXISTS; RECYCLE WHAT IS NO LONGER USED. CORRECTNESS BEFORE PERFORMANCE. EVIDENCE BEFORE CLAIMS.

Earlier baseline: [R880 native soak and R893/R895 checks](R880-PLACED-VIEW-KEY-NATIVE-SOAK.md).
