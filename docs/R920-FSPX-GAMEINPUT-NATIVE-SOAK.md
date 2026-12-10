# R920 FSPX + GameInput native experiment

2026-12-09. Evidence from owner-local Windows x86-64 machine with RTX 4060. **Private experimental research, not a public playable compatibility runtime.** Public `main` remains the independent bounded `neptune-pe` fixture project.

## Exact scope and original binary pins

R910 reused existing R896 FSPX/ACCC source and ported exactly two prior R886 GameInput telemetry files, not an additional input framework: `crates/larp-hle/src/modules/gameinput/script.rs` and `stats.rs`. Existing `mip-tap` feature emits one host input-step event and one periodic guest GameInput-reading report. The runtime was compiled into an isolated `E:` test directory; **no original game data or R879/R902 known-good EXE was changed**.

| Artifact | SHA-256 |
| --- | --- |
| Original local game EXE (not uploaded) | `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993` |
| R879 known-good native EXE | `a24768607949409614fa0071bcb769afd5885c2e3c22eaec1d644eeed54b2d98` |
| R911 staged native `NEPTUNE.exe` | `3a7e7d73602641e66bb9b70e99f7182709e6d434ed8e715637941b2fc9a962ee` |
| R911 provenance manifest | `7ad18a03de258054b736c297eff3980a57c517c6a8d1d118bf5940a3d4a369a7` |
| R920 native 575-second runner | `7af7da660afd10023c5d45bac7de7d8aa2bd5ccff1b0996fab4e160405ca8534` |
| R923 final independent verifier | `5c2b809a80bbde8b8ecb2f7e13ef615c73f2be74bbac8dd95e222de51b2a4413` |
| R924 six-point memory comparison | `48a45aef29a4e36d2724233e794c14da2486623a6ae0d1e687c1269ae0cc67d3` |

R911 `cargo --locked --offline` testing actually finished: HLE 53 pass, 3 ignored; FSPX shader tests 2 pass, 1 ignored; GPU/mip-tap tests 46 pass, 1 ignored. **101 pass, 0 fail, 5 ignored**. The ignored private shader-specimen test is not an acceptance pass. The new native EXE was observed staged, 15,212,032 bytes.

## Actual Windows native run

R920 test launched the R911 EXE as Windows PID 14700 on the owner's machine at 2026-12-09 09:23:48 UTC against the original game executable under the owner's `D:` directory. Exact-quad preloader remained enabled; `1664x936`, Series S emulation profile, 30 FPS cap, 2500 MB texture streaming budget, 4 subrender workers and 8 ms pipeline wait. The command connector returned an **internal error after the native child was already created**, so its own signed launcher receipt was unavailable. The process and recorded output were independently observed and never silently relaunched.

Terminal state, verified from original state and log files:

```text
CLOSE_REASON=RESOURCE_GUARD SC_CLOSE_ACCEPTED=1
OBSERVED_WALL_S=556.576
WIN32_EXIT_QUERY=1 HAS_EXITED=1 NATIVE_EXIT_CODE=0
DIAGNOSTIC_SOAK_VERDICT=RESOURCE_GUARD
R920_SCRIPT_STEPS_APPLIED=23 GUEST_REPORTS=106
R920_HOST_INPUT_WITNESS=1 R920_GUEST_INPUT_WITNESS=1
R920_PLAYER_POSITION_CAUSAL_WITNESS=0
```

The **575-second soak FAILED**. Reason was a fail-closed *host free physical RAM threshold*: the last sampled `FreePhysicalMemory` was **8,372,208 KiB**, below the protected **8,388,608 KiB (8 GiB)** threshold. Process private usage at this point **19,153,887,232 bytes** was below the separate **21,474,836,480-byte (20 GiB)** threshold. The game voluntarily closed with Win32 exit 0 after the guard, not a successful timeout soak. No change to those guard thresholds was made to force a pass.

## Input and scene witnesses

`NEPTUNE_TEST_INPUT_STEP_APPLIED` was observed for all 23 scheduled synthetic controller steps, including an X down at elapsed 160.004s (frame 4049) and X up at 164.003s (frame 4169). `NEPTUNE_TEST_GUEST_INPUT_READING_WITNESS` was emitted over **106 reporting intervals**; **104** intervals recorded positive slot-0 API reads, with **11,822** recorded slot-0 read calls summed across disjoint intervals. The end `guest_pad_readings=11822` is cumulative. The R920 runner's `GUEST_PAD_READS_SUM=649700` is a **sum of cumulative observations and is not a valid count of distinct reads**. Independent R923 checker uses actual slot-0 reporting interval values and the last cumulative snapshot, not that invalid sum.

Across all 23 scripted steps, R923 found later guest-read/slot-state-change report samples within 200 frames. This is a **temporal correlation of host and guest observations**, *not a proof* of a specific state value read by guest, actor position changed due to the command, manual human control, or correct gameplay physics.

Independent R921 SHA-pinned three original PNG captures before and after making small offline JPEG derivatives; visual inspection of frames at 240s (cell with background pipeline compilation overlay), 270s (prisoner and guard by a gate) and 300s (populated indoor scene) confirmed 3D rendering. The original native run retained 29 screenshots total. No private imagery was uploaded.

## R923 signed independent evidence verdict

R923 completed **exit 0** after two earlier verifier attempts identified and fixed (a PowerShell string-generation parser defect and a mismatch between cumulative-positive and per-interval-positive counter semantics). The passed final verifier independently rehashed **29/29** original PNGs, **6/6** memory census outputs and **2/2** stdout/stderr logs, and rechecked R879/R911/game EXE SHA-256. It verified physical terminal/guard conditions, exact-quad mode (`quad_mask_variants=367`), 23 applied script steps and 106 guest report intervals.

R923 *signed read-only audit* receipt ID `654b30923dbeb75db4981c54`, receipt SHA-256 `6ccb7c57fe3a9f1c890f0e00ed7eedf5131fd2737d267f18e15b83b51a479b28`, independently rechecked Ed25519 signature **valid**. A valid verification receipt does **not** turn the underlying resource-guard game soak into PASS.

| Performance metric, R920 | Observed |
| --- | ---: |
| FPS reporting windows | 106 |
| All reported FPS median | 21.6 |
| >=1000 draws/frame scene windows | 81, median 20.4 FPS |
| >=3000 draws/frame heavy windows | 58, median 19.7 FPS |
| Heavy reporting-window average frame-time P95 | 65.8 ms (NOT per-frame P95) |
| Windows with dropped draws and zero active compilations | 60 |
| Mip telemetry reports | 463 |
| Largest average mip misses per frame in a report span | 238 |
| Compute PSO refusals | 3 |

**Stable 30 FPS FAIL. Missing draws FAIL. Complete translation FAIL. Human player-controlled gameplay UNVERIFIED. Image and dynamic texture parity UNVERIFIED. Production release BLOCKED.**

## R924 source-pinned memory census differential

R924 read only the six matching 20/45/70/95/120/145 second memory snapshots from R905 and R920, rehashed **12/12 original census files**, and checked both terminal state verdicts. It observed R920 `host_writecombine` committed bytes grow **1,986,125,824 → 6,084,431,872** between 70 and 95 seconds (**+4,098,306,048 bytes**); the same category in R905 remained **1,741,266,944** bytes at both points. The first scheduled synthetic input command was not until 130 seconds.

At 145 seconds, R920 private usage was **16,656,162,816** bytes vs R905 **8,546,086,912** (+8,110,075,904). `host_writecombine` was **6,501,257,216** vs **1,893,703,680** (+4,607,553,536), accounting for **56.81%** of the private-usage difference by magnitude; remaining differences include host large allocations, guest private and host heap segments. These runs are **not scene- or cache-matched**; this is classification, not causal isolation of the responsible subsystem.

R924 signed independent read-only correlation receipt `92d0d8226326a656120a41cc` SHA-256 `a3ee2e247e2ec25846c78f6c5a0023e4bd3782e772ea7c4527ce114475da8e62`, Ed25519 signature verified.

## Engineering boundary

Preserve original game and all known-good executables. The next targeted change is to measure the creator and lifetime of growing write-combine allocations across the 70–95s transition while correlating frame ID, streaming, allocation pool, GPU completed fences and shader pipeline status. Do not blindly free active or in-flight resources and do not disable the protective 8 GiB host-free memory guard. R905's previous 578.583s successful soak is not a performance/control baseline for R920 without scene matching.

Doctrine: REDUCE redundant preloads, REUSE existing DXGI-budget/cache/retirement controls, RECYCLE only GPU-fence-completed unreferenced resources. **Do not add a large new governor framework.** No unrelated production source rebrand, deployment, drive-wide deletion or merge to `main` in this experiment.

See [R905 exact-quad soak](R905-EXACT-QUADS-NATIVE-SOAK.md), [R903 FSPX soak](R903-FSPX-NATIVE-SOAK.md), and [R880 baseline](R880-PLACED-VIEW-KEY-NATIVE-SOAK.md).