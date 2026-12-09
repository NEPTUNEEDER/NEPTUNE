# R1240–R1260 native alias-sharing and MIP re-demand evidence

2026-12-10, Thailand. Windows x86-64, D3D12, RTX 4060. **No production patch and no render-fix claim.**

Two physical native runs used `E:\NEPTUNE-R1235-WAVE64-LDS-RUNTIME\NEPTUNE.exe`, SHA-256 `AC487CD460DFF29F496FC0F17BE7952A6E25415CFA90BD14907DAF871E0767BB`, original title SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`, and separate isolated copies of SARC0015.

| Native evidence | R1240 default alias | R1260 alias-off and GPU readback |
| --- | ---: | ---: |
| Native PID | 6684 | 5356 |
| Wall time | 175.552 s | 155.651 s |
| Native exit | 0, RESOURCE_GUARD | 0, RESOURCE_GUARD |
| Required 575-second soak | **FAIL** | **FAIL** |
| Memory census samples | 6 | 6 |
| Win32 captures | 6 | 5 |
| D3D12 GPU readback PNG | not configured | 134 |
| Re-demand reports | 98 | 85 |
| Latest cumulative re-demand, cache-cap | 615 | 649 |
| Latest cumulative re-demand, reserve-pressure | 0 | 14 |
| Missing-budget re-demand | 0 | 0 |

R1260 runner was `E:\NEPTUNE-R1260-ALIAS-OFF-PREPRESENT-575S.ps1`, SHA-256 `E9DCEB17AEAED7FCB2A76AA7E7279F9B392D7DDD35C1FE03EE07B4918F5EC3E4`. The script returned **exit 1** due to `R1260_MEMCENSUS_LATE_COVERAGE_FAIL`: the *native process* cooperatively exited with code 0 after a RAM resource guard, but the required number of late census samples could not exist. Neither test is a long-soak PASS.

R1240 stderr SHA-256: `94379F0DAEC8C378D6CB4BDFDE07ECFDCBBC8825734B8CC5F8467DBCA62275C04`. R1260 stderr SHA-256: `4BB8E6700AA44CA05D092FDEC661D9215E0C2DC3F797A11BCC57491E28DFC946`.

R1260 postrun hash verification: Win32 PNG 5/5, memory census 6/6, stdout and stderr 2/2. All 134 GPU-copy files have valid PNG signatures and their postrun SHA-256 values were computed; they were not pinned at capture time. Their combined size was 128,937,959 bytes.

## Memory evidence, not causality

`crates/larp-gpu/src/cardmem.rs` already implements `LARP_ALIAS_SHARE=0|1` and `poolheap.rs` bypasses alias placement on 0. R1240 hostmem reported **503 MB alias pool, shared**. R1260 hostmem did not report that pool. Latest unmatched hostmem samples:

| Reported MB | R1240 | R1260 |
| --- | ---: | ---: |
| DXGI own GPU memory in use | 5391 | 5886 |
| DXGI GPU budget | 6934 | 6952 |
| Host texture objects | 785 | 1501 |
| Host-layer card memory | 4948 | 5445 |

The **+495 MB** GPU-use difference is real in these sampled windows but **not a causal estimate**: the sessions had different camera positions, duration, streaming history and capture settings. Do not default to alias-off on a memory-constrained card without a matched A/B and allocation-pressure evidence.

Re-demand events are requests for previously evicted texture names, **not verified disk reads**. R1260 latest cumulative cache-cap events = 649 and reserve-pressure events = 14; no counter overflow at the latest sample.

## Frame pacing (unmatched reporting windows)

| Metric | R1240 | R1260 |
| --- | ---: | ---: |
| Host windows | 31 | 29 |
| Host FPS P50 | 29.9 | 20.0 |
| Heavy windows ≥6000 draws | 4 | 2 |
| Heavy FPS P50 | 9.6 | 7.0 |
| Prep P95 | 21.2 ms | 26.4 ms |
| Graphics queue P95 | 42.31 ms | 37.52 ms |
| Missing MIP/frame P50 | 2.59 | 1.90 |
| Missing MIP/frame P95 | 117.13 | 65.44 |
| Pipeline-drop windows | 3 | 1 |
| Observed inter-present ≥50ms | 547/3850 | 879/3285 |
| Last rolling 60s 1% low | 0.518 FPS | 3.748 FPS |
| Last rolling 60s 0.1% low | 0.108 FPS | 2.416 FPS |

These are windows rather than entire gameplay frame distributions, with mismatched scenes. **No measured FPS improvement or regression from alias toggle is established.**

## Visual evidence and limitation

Source `crates/larp-gpu/src/capture.rs` already uses `CopyTextureRegion` into D3D12 readback resources. R1260 saved 134 PNGs from this path. A read-only three-panel image at `E:\NEPTUNE-R1261-READONLY-PIXEL-FORENSICS-20261210\R1240-R1260-PIXEL-TRIPTYCH.jpg`, SHA-256 `C3AB31501797BF64CFB5E2BC2146C56B2838DABAD85A7E1E4AFACF439F96AAA5`, compares R1240 T145 (indoors), R1260 T145 (night outdoor dock), and R1260 GPU frame 3207 (near outdoor dock; file time 2.618 seconds before screenshot). The user reports the fringe sometimes appears magenta in daytime, yellow at night and appears absent in the latest run. This remains **user visual observation, not matched-scene proof of the fix**.

## Save provenance and next experiment

Original `Save Game Data` SHA-256 `67B259C7193159AEB0044A6B1CE918B878FA62918ECE24CAD369FC9D5511EB4E`; original `Save Game Header` SHA-256 `E6123C837689DCFA49935E57A9D85911C03DA970256A01BD125D12F024612F10`; both verified unchanged after native runs.

Existing `crates/larp-hle/src/modules/xgamesave.rs` selects the highest committed `vN` container version and atomically commits updates. Isolated R1210 has postrun `v6`; R1240 and R1260 have postrun `v2`. Replaying a **hash-pinned copy** of a progressed isolated snapshot may reach foliage shoreline sooner. This is a candidate test, not yet physically verified.

The next discriminating test is alias-on vs alias-off with identical exact save snapshot, camera/light/render size, fixed input, D3D12 readback frames, GPU budget telemetry and separate stutter collection. Keep the memory guard. Do not replace the shader compiler, invent a new governor, or enable alias-off in production based on current evidence.

Private receipt (not uploaded): `D:\Projects\NEPTUNE\private-evidence\NEPTUNE-GAMEPLAY-RECEIPT-R1260-20261210.TXT` SHA-256 `E1882E75760C0518366297E8362EDF00FB2E2833700B2F56B056EB9DA7E8BE5C`, Ed25519 coding-write receipt ID `7b287331a6714e38de350612` signature valid.

**Native game observed | 575s soak FAIL | files checked PASS | purple fringe fix UNVERIFIED | gameplay control causality UNVERIFIED | stable 30 FPS FAIL | release BLOCKED**.
