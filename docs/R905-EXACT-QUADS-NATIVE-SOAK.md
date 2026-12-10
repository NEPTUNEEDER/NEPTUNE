# R905 exact-quad preload native soak

2026-12-09. Owner-local Windows x86-64 research. Public main remains independent `neptune-pe` fixtures, not a title runtime. No game executable, shader specimens, caches, screenshots, private logs, or runtime binaries uploaded.

## Experiment

R905 used the identical R902 native EXE, game executable, shader replacements, shared cache, resolution 1664x936, frame cap 30, stream budget 2500 MB, 4 subrender workers and 8 ms pipeline wait as R903. **Only the existing `LARP_PRELOAD_EXACT_QUADS=1` configuration was enabled.** Source was not recompiled. The runner backed up SHA-verified pipeline cache index preimages. Shared cache and driver cache were warm; **not a cold-cache, matched-scene A/B test**.

| Preloader | R903 default | R905 exact-quad |
| --- | ---: | ---: |
| Listed prior pipeline keys | 83,593 | 83,593 |
| Quad-mask variants queued | 13,722 | 364 |
| Initial total work | 97,315 | 83,957 |
| Speculative variants avoided | — | **13,358** |
| Observed input-unhold from launch | ~340s | ~50s |

Runtime log verified `exact_quad_preload=true` and 364 recorded keys; actual finished count 83,959 included two newly created entries. R905 unhold 08:56:04 UTC from 08:55:14 process start. The large time difference is **cache-state confounded**; do not attribute all of it to the flag.

## Actual Windows native soak

R905 launched PID 7340 at 2026-12-09 08:55:14 UTC. The connector launcher returned an **internal error after successful process creation**, so **no signed launcher execution receipt exists**. The original game process was not replayed. Observed terminal state: `CLOSE_REASON=TIME_BOUND`, `SC_CLOSE_ACCEPTED=1`, `OBSERVED_WALL_S=578.583`, `HAS_EXITED=1`, `NATIVE_EXIT_CODE=0`, `MEMCENSUS_SUCCESSFUL_SAMPLES=6`, `DIAGNOSTIC_SOAK_VERDICT=PASS`, game input hash unchanged.

R906 verified hashes of original PNG captures at checkpoint 300 and 385, generated small private JPEG derivatives for visual inspection, then confirmed originals remained unchanged. Both images displayed live 3D scenes; checkpoint 385 showed a woman in a prison uniform by bars with subtitle `Go with the prison guard`. **These are scene-rendering witnesses, not proof of user-controlled player movement.**

## R907 signed independent read-only validation

R907 command exited 0. The verifier rechecked original R902/R879/game SHA-256, 32/32 frame captures, 6/6 Win32 memory censuses, both stdout/stderr hashes, exact-quad preload log markers and terminal process state. Signed receipt `585320b859aa3f4c7d3fb489`, SHA-256 `0c41757fa6070d9c471a8d436454be61f25f2120538d59e70964121acc0171a6`, Ed25519 signature rechecked valid.

| Metric | R903 | R905 |
| --- | ---: | ---: |
| Soak duration | 578.265s PASS | 578.583s PASS |
| All host FPS reporting windows | 112 | 112 |
| Heavy >=3000 draws/frame windows | 21 | 54 |
| Heavy FPS median | 22.0 | 20.6 |
| Scene >=1000 draws/frame FPS median | 22.8 | 21.0 |
| Windows with dropped draws and zero compiling | 25 | 52 |
| Max observed mip misses/frame in one reporting span | 195.97 | 223.41 |
| Compute PSO refusals | 3 | 3 |

R905 overall FPS median **23.6**, scene >=1000 draws median **21.0** across 67 windows. Heavy-window P95 of the **reporting window mean** frame time **67ms**; not actual individual per-frame P95. R905 had 367 mip-tap samples. Different scene-progression and shared cache state mean these numbers **do not establish a causal exact-mode FPS regression or improvement**.

The original 23-step scripted input file was reported loaded on host pad slot 0 but no guest-read or input-to-player motion witness was verified. Follow-on R908/R909 correlator commands were stopped by watchdog after output attempts; their text is **not a signed acceptance PASS**. 16 FSPX shader semantic cases and 3 compute PSO refusals remain. Render parity, full texture residency and stable 30 FPS **NOT proven**.

## Identity

- R902 EXE SHA-256 `58f445c503db8373aa10f2b6c4046acc34241b9b2fac32fac405507b3cad99de`
- R879 EXE SHA-256 `a24768607949409614fa0071bcb769afd5885c2e3c22eaec1d644eeed54b2d98`
- Title executable SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`
- R905 runner SHA-256 `59aa037f80f07e10c080e4edd739575f3490200022a3eb9bf3e67e81adbcfa2c`
- R907 verifier SHA-256 `7bcc5febd2dfaa52a37623d8ce320d944cd4eafb20cd50e4fda2a85c896e02e3`

## Outcome and next boundary

**575s native bounded soak PASS. Exact speculative preload reduction PASS. Stable heavy scene 30 FPS FAIL. Missing draws FAIL. Three PSO refusals FAIL. Player-controlled gameplay UNVERIFIED. Texture/render parity UNVERIFIED. Production release BLOCKED.**

NEPTUNE 3Rs: reduce unnecessary work, reuse the existing pipeline cache and DXGI-budget mip retention, recycle only unused texture resources after completed GPU fences. No new governor framework until exact missing draw causes, PSO HRESULT 0x80070057, unsupported FSPX semantics and texture residency are measured in a matched scene. No deletion of C/D/E roots, no source rebrand, no default production change, no merge to main.

Previous evidence [R903 FSPX soak](R903-FSPX-NATIVE-SOAK.md).