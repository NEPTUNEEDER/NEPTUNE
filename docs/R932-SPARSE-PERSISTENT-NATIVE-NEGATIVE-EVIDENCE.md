# R931–R937 sparse persistent-table experiment and negative native evidence

Recorded 2026-12-09. Windows x86-64, owner-local RTX 4060, 32 GiB RAM. This is **private experimental title-runtime evidence**, not a modification to public `neptune-pe` production code. Only descriptions and receipt identifiers appear in this public file; no game bytes, screenshots, executable, shader specimens, private log, or local path secrets are uploaded.

## Scope

Inherited the R910 FSPX + R886 GameInput-instrumented source. Inspected [upstream leak discussion #566](https://github.com/larpcity/larp/issues/566) and candidate patches [#795](https://github.com/larpcity/larp/pull/795) and [#826](https://github.com/larpcity/larp/pull/826). The R910 base already included placed-view descriptor normalization and the smaller shape-number TLS cache. **No redundant upstream patch or speculative compiler-worker framework was copied.**

The single R925 delta in the isolated owner-private source was `crates/larp-gpu/src/draw.rs`:

- Replace dense `State::persistent: Vec<Box<Built>>` indexed by persistent-table ID with existing `host::FastMap<u32, Box<Built>>`. Allocate only encountered IDs through the entry API.
- Preserve existing per-`Built` 16-idle-reset reclaim policy, host descriptor lifetimes, GPU fences, texture residency, render settings, and all other source.
- Retain both old reset tests, adjusted to map API; add negative/boundary test using persistent IDs `17` and `u32::MAX - 1`, confirming two entries rather than a giant dense vector.
- DO NOT copy or enable naive `LARP_OWNERLESS_VIEWS` cap. [Upstream #3237](https://github.com/larpcity/larp/issues/3237) documents lost high-quality textures on revisiting areas when still-referenced ownerless descriptor records are dropped. The fix must preserve correct descriptor recreation.

The R930 first GPU build **failed at Rust E0594** because two adapted tests attempted mutable indexing into a HashMap. This was kept as negative test evidence, not silently erased. The R931 retry corrected those two test accesses through `get_mut`; code source after edit was SHA-256 `451808c82c65477b2e24bf98ec241282fdf5161495833e8af7c98472778cb3ba`. Original R910 `draw.rs` remained SHA-256 `8f5d97605513e26d56fecd0511a3188e08e71fd2a457f3731523f6650b9f7483`.

R931 `cargo --locked --offline` tests on the owner-local Windows machine:
| Suite | Passed | Failed | Ignored |
| --- | ---: | ---: | ---: |
| HLE | 53 | 0 | 3 |
| FSPX shader | 2 | 0 | 1 |
| GPU/mip-tap including sparse-ID boundary test | 47 | 0 | 1 |
| **Total** | **102** | **0** | **5** |

R931 isolated native executable SHA-256 `b39b10880d9e42718009cb201809ea69703539d5d539002477408ad2d0e01b85`, **15,203,328 bytes**. Original R911 native EXE SHA-256 `3a7e7d73602641e66bb9b70e99f7182709e6d434ed8e715637941b2fc9a962ee` remained intact; original game EXE SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993` unchanged.

R931 compilation/test signed receipt `6c3816834669eac586971330`, SHA-256 `fe95cf607b4ddf291ae50fc7c2c55f0501cb44bd0add934033df076fe63757fa`; receipt signature independently verified.

## R932 real native game launch

Launched R931 native executable as Windows PID 13516 against unchanged original game under the owner-local `D:` path. The R932 runner derived from previous R912 native run, using same Series S profile, 1664×936, 30 FPS cap, 2500 MB streaming budget, GameInput script, preloader exact quads **off**, 4 subrender workers and 8 ms pipeline wait. Same 8 GiB host-free-RAM minimum and 20 GiB private-memory stop guard.

Runner script SHA-256 `fe5138b22763d995f6034215fbd8a6ab458c5daa8e13c2773a7e5d11a7916747`, self-test **10/10 PASS**, native execution signed receipt `beedccba0d2cba105ba27640`. The command tool status `passed` means *the fail-closed runner exited 0*, not that gameplay or soak passed.

Terminal state:
```text
OBSERVED_WALL_S=134.918
CLOSE_REASON=RESOURCE_GUARD SC_CLOSE_ACCEPTED=1
WIN32_EXIT_QUERY=1 HAS_EXITED=1 NATIVE_EXIT_CODE=0
DIAGNOSTIC_SOAK_VERDICT=RESOURCE_GUARD
GAME_INPUT_SHA256_UNCHANGED=PASS
```

Last Win32 sample, approximately 131.664s: free physical memory **8,223,804 KiB**, below stop threshold **8,388,608 KiB**; process private memory **17,525,751,808 bytes** below 20 GiB limit. Therefore **575-second soak FAIL**, not a normal 575s exit. Script applied **one** scheduled synthetic host GameInput step (first at 130s); 25 interval reports recorded **2,971 guest slot-0 API reads**. These do **not** demonstrate a causal input-to-actor-motion witness.

Original outputs: 4 hash-pinned PNG frames at 30/80/105/125s, 5 hash-pinned Win32 memory census snapshots (20/45/70/95/120s), and two hash-pinned native logs. R935 visual audit inspected actual offline derivatives without modifying original screenshots. The 105s frame showed broken aqua-colored geometry/objects with pipeline overlay; 125s frame showed black screen with performance overlay reporting 30 FPS. **Rendered image correctness FAIL in this test; 30 FPS does not mean correct gameplay.** This is an observed run state, not proof the sparse map caused the corruption.

R937 independent read-only verifier **exit 0**:
```text
R937_CAPTURE_SHA_PASS=4
R937_CENSUS_SHA_PASS=5
R937_LOG_SHA_PASS=2
R937_PIN_SHA_PASS=5
R937_INPUT_STEPS=1
R937_GUEST_REPORTS=25
R937_GUEST_SLOT0_READS=2971
R937_FINAL_READONLY_VERIFICATION=PASS
```

R937 receipt `c34a8e80a90d4d6b75bc2048`, SHA-256 `6f5513204bdb223000d509cc82ae11b06ec9091dfc07086c7256a6c907621f1f`, independently verified Ed25519 signature. An earlier large-regex R934 verifier did **not** finish under timeout and was **not counted as PASS**; the faster R937 independently rechecked source artifacts.

## Why the same-wall-time memory comparison was misleading

R933 re-parsed original timestamps after stripping ANSI escapes and independently validated original log hashes; first naive parser produced zero matches, so the corrected script required ≥10 FPS windows as a negative control. Signed R933 receipt `57f1554a69bcc52e99942806`, SHA-256 `3e36cc0273b0192eba6335e2a82d86d689783012aff4f841f0054428a58dfd2f`, verified.

| Run | Preload releases input | First ≥1000 draws/window | First ≥3000 draws/window | Full runtime outcome |
| --- | ---: | ---: | ---: | --- |
| **R912 original R911 EXE, exact-quad off** | 48.343s | **161.579s** | **213.778s** | 578.496s PASS |
| **R920 original R911 EXE, exact-quad on** | 42.186s | **87.194s** | **107.671s** | 556.576s RESOURCE_GUARD |
| **R932 sparse-map R931 EXE, exact-quad off** | 50.481s | **97.336s** | **117.894s** | 134.918s RESOURCE_GUARD |

R912 was **not yet in the first ≥1000-draw scene at wall second 95**, whereas R920 and R932 were. Therefore comparing their raw 95s allocations is **not a valid scene-matched A/B test**.

R932 samples: at 70s **9,725,493,248** process-private bytes and **1,908,383,744** write-combined committed bytes; at 95s **15,800,434,688** private and **5,934,456,832** write-combined. R920 at 95s **15,800,410,112** private and **6,084,431,872** write-combined. A near-identical process-private total at 95s across R932 and R920 does **not** establish equivalence; scene sequence, shader cache and GPU completion are uncontrolled.

R936 additionally SHA-verified and visually inspected **six older baseline frames**. At 105/125s R920 showed populated cutscenes while R932 was loading/broken/black; the scenes are not aligned. R912 had menu/warning screens at 105/125s. R936 signed receipt `3971786d67d871069462fca4` signature independently verified. R935 signed derivative receipt `8e558400e47089f6eabd8ade` signature valid. No source binary or capture uploaded.

The independent R925 read-only acceptance of the successful R912 baseline confirmed **31 original PNG SHA-256, 6 census SHA-256, 2 log SHA-256, 111 FPS reporting windows**, heavy ≥3000-draw median FPS **19.5** (55 windows), 64 missing-draw/zero active compiling windows, 3 compute PSO refusals. R912 signed audit receipt `64a87054495a7a2501fc53fc` signature valid. Successful 575-second soak does **not** prove stable 30 FPS or causal player control.

## Verdict and next narrow change

- R931 isolated build/regression tests: **PASS**.
- Sparse persistent IDs avoid dense unbounded ID-index array in tests: **PASS, boundary-specific**.
- R932 actual game execution with original title file: **OBSERVED**.
- R932 native 575-second soak: **FAIL, RESOURCE_GUARD**.
- R932 captured image correctness: **FAIL**.
- User-controlled player-motion receipt: **UNVERIFIED**.
- 30 FPS heavy scene and shader/texture parity: **NOT PROVEN**.
- Production release: **BLOCKED**.

**Next diagnostic**: align an exact reproducible gameplay stage across source versions and capture raw live allocation lifetime by class and allocation call site, plus GPU fence retirement and streaming texture miss rate per frame. No heap/PSO reclamation while still in use, no ownerless descriptor eviction that destroys texture fidelity, no broad rebrand of compatibility-sensitive `LARP_*` environment variables, no deletion across C/D/E and no merge to public `main`. Preserve R910, R911 and R912 known-good snapshots.

Doctrine: **REDUCE / REUSE / RECYCLE; correctness before performance; evidence before claims.**