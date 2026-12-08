# R880 Placed-View Key Native Soak

Date: 2026-12-09 ICT
Scope: owner-local experimental NEPTUNE runtime on Windows x86-64. This is research evidence, not a feature of the public `neptune-pe` package, not a commercial game release and not a player-control acceptance.

## Native execution

- Test: R880 bounded native execution using R879 isolated runtime and R875 descriptor-key candidate.
- Duration: 578.578 s, requested bound 575 s; cooperative `TIME_BOUND` close; Win32 process exited with native code 0.
- Output: 1664x936, 30 FPS cap, Series S profile, 2500 MB streaming budget, upscaler off, 8 ms pipeline wait; shared existing shader/pipeline cache.
- Recorded evidence: 32 frame captures, 6 Win32 memory censuses and 111 host FPS reporting windows.
- R881 read-only acceptance: PASS for this specific 575-second bounded native run; did not establish stable FPS, player input-to-motion or scene parity.
- R893 fresh independent read-only verification: PASS, 3/3 negative verdict controls, 32/32 capture hashes, 6/6 census hashes, pinned EXE/source/log/state/game file hashes. No native replay was performed during R893.

## Exact pinning

| Artifact | SHA-256 |
| --- | --- |
| Isolated R879 native EXE | `a24768607949409614fa0071bcb769afd5885c2e3c22eaec1d644eeed54b2d98` |
| R875 descriptor candidate | `e4c2c99a7d370a51a6835adada95bcfac23ed5a353659aeb536e42b70c20a4d1` |
| R880 terminal state | `442920a3c971771e5d36af8ac8d1cc5de5a64c1c67d2cb4efa3c1f46e7ce8b33` |
| R880 stdout | `400289ad2d5c4f456dbdbf3e30372f328d5d5a7c4d77d1b99191779289ef3c65` |
| R880 stderr | `b1540f04c02c60a999a27183f01c5774aa0264f028ebb5a461a4c0cfe6a43fc6` |
| R881 acceptance report | `f38b1f1d491ef033255b2c69c10792405e177fdb846a64f6b60a75259013c2db` |
| R893 verification script | `e946a7867a6b87e1c481815d4c1b7816d94fc9af175899f405b2c57b9cc3a406` |

R893 DEADBYTE MCP coding execution receipt ID: `f0cf00bb1e0087136ff3eef2`
Receipt SHA-256: `fe529ceb3dfc812434159650a6fcf43e6aaec9e94b728bce034196aa9021a85b`
Receipt Ed25519 signature: VERIFIED by the connected coding receipt verifier. This authenticates the recorded command result, not the runtime's correctness in untested conditions.

## FPS and resource findings

| Measurement | Observed |
| --- | ---: |
| Host FPS reporting windows | 111 |
| FPS median across reporting windows | 23.1 |
| Windows with >= 3000 draws per frame | 48 |
| FPS median of these heavy windows | 19.7 |
| Windows with missing draws while pipeline compilation count was zero | 56 |
| Write-combine-class committed bytes at 20 s | 1,749,819,392 B |
| Write-combine-class committed bytes at 145 s | 2,038,112,256 B |
| Change over those sampling points | +288,292,864 B |

The previous R873 instrumented trial terminated at 384.369 s due to resource guard. Its write-combine-class aggregate increased by 5,430,079,488 B between 20 s and 145 s. R880 showed much less growth and completed the bounded soak. These trials were **not matched-scene A/B** runs: no causal FPS gain, resource ownership, or final long-term memory fix is proven by this comparison.

Visual captures at late checkpoints include live 3D world/third-person scenes. Inputs were scripted in-process after preload; screenshots do not prove manual player input-to-motion. Screenshots, game files, shaders, caches, raw logs and private census files remain owner-local and are **not** published.

## Acceptance boundary

- Native 575-second process soak: PASS on R880 only.
- Source-focused tests: R878 logged 4 focused tests passing and 46 library tests passing, 1 ignored; not a gameplay test.
- Stable 30 FPS: FAIL.
- Zero dropped draws: FAIL.
- Player-controlled input-to-motion: UNVERIFIED.
- Render/texture parity across moving scene: UNVERIFIED.
- Matched-scene FPS and frame-time P95/P99 gain: UNVERIFIED.
- Production release: BLOCKED.

## Optimization doctrine

```text
01 REDUCE WHAT MUST NOT EXIST
02 REUSE WHAT ALREADY EXISTS
03 RECYCLE WHAT IS NO LONGER USED

EXECUTE ONLY WHAT MUST BE EXECUTED
CORRECTNESS BEFORE PERFORMANCE
EVIDENCE BEFORE CLAIMS
```

Use existing runtime accounting and fences before introducing a governor or adding workers. Hardware-specific budgets must derive from live physical memory, dedicated/shared video memory and measured pressure rather than one static 4/6/8 GB policy. Never retire a D3D12 resource while an in-flight GPU queue can still reference it. Do not reduce texture residency or sacrifice rendering completeness to manufacture a frame-rate number. Keep legacy `LARP_*` environment controls until their call sites and compatibility surfaces are audited; outward NEPTUNE branding does not imply an unverified ABI-wide rename.

## R894/R895 shader-failure correlation

Independent read-only checks of hash-pinned owner-local native logs and previously captured failure specimens, 2026-12-09.

- R894 stderr census (R880): 29 compute-stage log lines for `malformed shader: no DXIL part`; three distinct D3D12 compute host-pipeline refusals with HRESULT `0x80070057`. R880 also had 56 reporting windows with dropped draws and zero pipelines compiling. These aggregate windows do not establish a per-draw causal link.
- R842 LAZARUS captured 34 original shader inputs: 29 without a DXIL part and five with a DXIL part but unsupported read-only descriptor operations. R843 checked their container headers/chunk offsets with zero malformed headers.
- R895 independently verified hashes of the R842 source specimens and compared their 16-digit identifiers against R880 log lines: **29 distinct malformed compute shaders in R880 matched exactly the 29 no-DXIL specimens in R842, 29/29; zero unmatched identifiers**.
- The captured no-DXIL files have valid DXBC container headers but hold an `ACCC` chunk and `FSPX` payload instead of a DXIL part. This requires real format/semantics research, not fabricated placeholder DXIL or skipping required draws.
- Local references in `ref/larp`, `ref/larp-amd`, `ref/OceanDrive` and Gimzzy-Larp 2.0 still reject missing DXIL parts. Copying them does not repair this format gap.
- R879 native build enabled `mip-tap` but not `diagnostics`. Per-draw missing-pipeline reason accounting is conditionally compiled under `diagnostics`. The 3 refused compute PSOs are a separate failure surface.

R894 script SHA-256: `014732acd69c86f2b2f21f6b20b237c4b5609e88ebfc614e4ce24eabc7b14db1`. Signed receipt ID `71de1b8a8bb562ba7181d31f` verified.

R895 script SHA-256: `81b18878d3457b88086b9e24f46855c5c3fb295c914c224e9ea5cf40d9a5d21e`. Signed receipt ID `18670c513e8c0da56693f785`, SHA-256 `3082a2b2236f465bedf6dd7e32689d3769020399ce52ec4510a4966b43b85501`, signature verified. No private shader input or game data was published. No fix built or released.
## Next discriminating checks

1. Matched-scene cold/warm run on the same executable, camera trajectory and cache state; capture true per-frame CPU submission, GPU timestamps, Present gaps and frame-time P50/P95/P99.
2. Correlate write-combine allocation base and generation to D3D12 heap/resource owner, retirement and completed GPU fence; distinguish Windows private commit from DXGI local/nonlocal budgets.
3. Trace all missing draws with `pipeline compiling = 0` back to shader translation, cache identity, descriptor lifetime and host pipeline availability.
4. Capture human-controlled input event, matching guest input witness and frame-to-frame player/camera motion in one signed receipt.
5. Keep private game data and derived binary specimens off GitHub; preserve known-good EXE, original game hashes and local rollback.

Historical failed 575-second run: [R513 native 936p soak and device removal](R513-NATIVE-936P-SOAK-AND-DEVICE-REMOVAL.md).
