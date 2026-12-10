# R943 Native Windows 575-Second Soak and Visual Game-World Evidence

Date: 2026-12-09. Scope: owner's **private**, local Windows x64 game compatibility experiment. Public `main` remains the separate `neptune-pe` synthetic PE fixture runtime; **no private commercial game artifacts, PNGs, shaders, logs, or executables are published here**. This report does not claim production release.

## Exact native run and authenticity boundary

- Original game executable SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993` unchanged.
- R942 local `NEPTUNE.exe` SHA-256 `51e03cd88c11bccc72dab79c5b8a70986fbdfd883c6b2d79f105d31dffc7c7f0`. Previous R911 known-good SHA-256 `3a7e7d73602641e66bb9b70e99f7182709e6d434ed8e715637941b2fc9a962ee` unchanged.
- R943 hash-pinned native runner SHA-256 `1d5ef288d5795db23e51930e74209b1bfcfd21f530f185d55bc374f07c806a5d`. The connected tool returned an **internal error after launching the child process**; therefore **no signed launcher receipt exists**. No retry was made while its live process was running.
- Independent Windows machine observation confirmed `NEPTUNE.exe` PID **4532**, creation `2026-12-09T15:43:30.661Z`. The original runner state later recorded `OBSERVED_WALL_S=578.608`, `CLOSE_REASON=TIME_BOUND`, `SC_CLOSE_ACCEPTED=1`, `NATIVE_EXIT_CODE=0`, and `DIAGNOSTIC_SOAK_VERDICT=PASS`. Subsequent process observation found no NEPTUNE process.
- Raw R943 state SHA-256 `5c911d950c25c71a769d10562488d5b9dc30cf7f388d035bd0d24297d806f060`. Read-only R946 replay checked **31/31 original PNG capture hashes, 6/6 Win32 memory census hashes, 2/2 stdout/stderr hashes, and 4/4 executable/game/source pins** against that state; `exit 0`. R946 Ed25519-signed receipt ID `d116842f4e65e46ac2ce0866`, receipt SHA-256 `529ca8787d170e4e2c2959ee68a25685ecab5cc92a0698e2dc61bbec5f031d8f`, signature independently verified.
- R947 independently checked three raw PNG hashes, produced three *owner-local* 960×540 JPEG inspection derivatives without modifying originals, `exit 0`; Ed25519 receipt `42545a24ca404d93a6e995dc`, SHA-256 `1320a19a25e786a7febc1c87ea997fbc37cb671a141d1642eb3413f388d43439`, signature valid. Owner-local plain-text gameplay evidence manifest `NEPTUNE-GAMEPLAY-RECEIPT-R943.TXT` has final SHA-256 `e475438c79c9d6ab4f132465a670c30c766183237baed76755e1329b9fec4768`, with signed final text-edit receipt `3766f691229ed91c361fc56e`.

## Observed 3D scenes and limits

Private capture frames were opened and visually inspected. Their original bytes were verified by independent SHA-256 comparison:

| Wall checkpoint | Raw PNG SHA-256 | Visually observed |
|---|---|---|
| 270 s | `06285ce6dd7924ada90615bc209c503d3fab2b2c0d51a6879a48fd540a9ce18e` | Third-person character in a prison building |
| 400 s | `4f6c716b0e7371a46d6dab6530fccb833079384b4bbd952bb14b2c715c8a0e46` | Third-person character beside a gated interior |
| 535 s | `09f84c95714077b091d053d1985fe5cf04009e5c64d182bb4629ff60c6d9f999` | Outdoor city street, character, minimap, two wanted stars, `Lose the cops` mission prompt |

This proves visually rendered game-world progression beyond the intro and menu. R946 read **111 guest GameInput reporting windows**, of which **82 contained gamepad state changes**. The captures do **not** contain a frame-linked input-to-guest-read-to-actor-position causal witness; **player-controlled actor motion remains UNVERIFIED**. Full shader/render fidelity parity with the original title is also UNVERIFIED. The JPEG derivatives are for human inspection only, not original evidence and not published.

## FPS, stutter, and shader results

R946 parsed 111 real native FPS reports using normal numeric median of the completed stderr log:

| Workload | Reporting windows | Median FPS |
|---|---:|---:|
| All reported windows | 111 | **24.3** |
| ≥1,000 draws/frame | 65 | **20.7** |
| ≥3,000 draws/frame | 46 | **18.6** |

- **50** windows reported dropped draws with zero pipelines concurrently compiling; precompilation alone cannot explain all missing output.
- **383** mip reports; maximum observed `missing/frame=205.07`. Actual texture fidelity during travel is not proven correct.
- **3** D3D12 compute PSO refusals with `0x80070057`; shader coverage/host PSO compatibility remains incomplete.
- Game capture overlays also showed low FPS in populated scenes; screenshots at one instant are not reliable whole-run FPS evidence.
- This is a warm-cache, scene-varying run. It is **not a matched-scene A/B** against R880 or R940, and is **not evidence of FPS improvement**. **Stable 30 FPS FAIL**.

## Falsified instrumentation assumption and reused allocator evidence

R941 changed the private source `crates/larp-gpu/src/copystat.rs` (SHA-256 `cd8696f1f16cc02a4ce7fc6aebfe8f3ce9a9123a3000e0ad1c77c391b5ccb731`) to optionally report write-combined `AllocationBase` when `NEPTUNE_TRACE_WC=1`. R942 release compiled with `--features mip-tap` **without** `diagnostics`; `copystat` is gated by `#[cfg(feature = "diagnostics")]`. Consequently the new R941 diagnostic code was *not compiled into the R942 EXE*. `WC_ALLOC_TRACE_LINES=0` is an expected instrumentation failure, **not evidence that all allocations were freed**.

Instead, **REUSE the existing R860 Win32 `MEMCENSUS.exe` sidecar** which already reports `WC_TOP base=...` identity information without modifying the running process. Six independently hashed snapshots between 20 and 145 seconds found 22 write-combined-class allocations; committed bytes stayed at **1,753,817,088** from marks 20–120s, and **1,753,833,472** at 145s. The top 12 entries covered approximately **87.3%** of that class and retained the same bases over all six snapshots. The process private memory subsequently grew to **19,197,300,736 bytes** at 572.247s; **no allocation census was taken after 145s**. Attribution of this late growth is UNVERIFIED. R945's attempted standalone late census stopped at a process-identity precondition without recording a sample. Do not conflate total private usage, write-combined allocations and GPU VRAM into one ownership claim.

## Engineering decision

1. **REDUCE** speculative work only when it demonstrably does not affect render correctness. Do not equate 30 FPS with a frame containing just 1–3 draws.
2. **REUSE** R860's existing Win32 `WC_TOP` allocation identities: next native runner should sample them past 145s (for example 200/300/400/500s) in the same reproducible workload. No second memory telemetry subsystem is justified.
3. **RECYCLE** resources only after identifying the real owner and its GPU fence/lifetime contract. Do not force-release allocations, invalidate views, reduce requested texture fidelity, or blind-copy forks in pursuit of synthetic FPS.
4. Track upstream issues [performance/VRAM growth #3285](https://github.com/larpcity/larp/issues/3285) and [ownerless-view low-resolution return #3237](https://github.com/larpcity/larp/issues/3237) as hypotheses, **not fixes imported or verified on NEPTUNE**. Local reference sources under `D:\Projects\NEPTUNE\ref` include upstream larp, larp-amd, Gimzzy-Larp 2/3 and OceanDrive.
5. Runtime display already uses `NEPTUNE`. Compatibility environment variable names prefixed `LARP_` remain as upstream implementation interfaces; mass renaming without a proved migration does not improve FPS.
6. No deletion across C:, D: or E: was performed: the game, reference code, original evidence and protected known-good executables remain intact. Broad deletion with no exact inventory/rollback would destroy evidence.

```text
R943_WINDOWS_NATIVE_LAUNCH=OBSERVED
R943_575_SECOND_SOAK=PASS
R943_3D_GAME_WORLD_VISUAL=OBSERVED
R943_PLAYER_INPUT_CAUSED_ACTOR_MOTION=UNVERIFIED
R943_FPS_30_STABLE=FAIL
R943_RENDER_PARITY=UNVERIFIED
R941_WRITE_COMBINE_TRACE=NOT_COMPILED
R946_HASH_VERIFICATION=PASS
R947_VISUAL_DERIVATIVE_VERIFICATION=PASS
PRODUCTION_RELEASE=BLOCKED
```

**NEPTUNE OPTIMIZATION DOCTRINE**

```text
01 REDUCE WHAT MUST NOT EXIST
02 REUSE WHAT ALREADY EXISTS
03 RECYCLE WHAT IS NO LONGER USED
EXECUTE ONLY WHAT MUST BE EXECUTED
CORRECTNESS BEFORE PERFORMANCE
EVIDENCE BEFORE CLAIMS
```
