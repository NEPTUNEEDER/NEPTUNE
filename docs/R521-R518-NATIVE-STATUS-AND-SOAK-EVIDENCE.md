# R518–R521 native execution and GPU bottleneck evidence

Date: 2026-12-07. Owner-local Windows x86-64 / RTX 4060, original title held under `D:\Projects\NEPTUNE\GAME`. Source baseline R506 candidate at `85036fc0e766f5608061cb437ff02b21189ef74d` has nine pre-existing dirty files. The only Rust edit in this round is the R518 status-panel hitches tone and its test.

This document contains no title files, screenshots, executable binaries, private logs, or copied proprietary game assets. All measurements below are **owner-local observed**, not GitHub CI or production release evidence.

## Immutable inputs / candidate

- Original title `game_scarlett_master.exe` SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`, verified after tests.
- Preserved R506 native runtime `E:\NEPTUNE-R506-PERSISTENT-VIEW-RECLAIM-RUNTIME\NEPTUNE.exe`, SHA-256 `87A97057A5F06ED349CF7B6141854C5EE7B0D419773CE6D50222580DAA4B3CDE`, unchanged after tests.
- R518 candidate `E:\NEPTUNE-R518-STATUS-CANDIDATE\NEPTUNE.exe`, SHA-256 `D8052496567B26F1B815FF6797111F3019FF242B87402857AEF65BC81725DB7C`, 15,203,328 bytes. New EXE observed on disk after a remote build command timed out in its result channel, and `NEPTUNE.exe --version` exited 0. The Cargo build's command receipt was **not** obtained, so do not claim a fully attested build gate.
- R518 staging copied five runtime dependency files and independently checked each copy's SHA-256 against R506, keeping R506 untouched.

## R518 minimal UI source patch

Changed only `crates/larp-gpu/src/overlay/perf.rs` in the local R506 candidate. Original file SHA-256 `22ECF42114D14C9E584236F369B1F5E0D9D4F5E1EB4C535321ED08A2C5C2A05A`; patched SHA-256 `D59C55A25BFDFFF98137A79621E0B5BCD7F33044F45E27D5F83A607773D5116B`.

The existing heading is `NEPTUNE STATUS` (no slash); existing compact square UI is preserved. Only `STUTTERS 50MS` changes: count 0 displays as `Tone::Dim`; any positive count uses `Tone::Fixed`. Added regression `r518_zero_stutters_are_quiet_and_real_hitches_stand_out`.

- RED: exact new test failed exit 101, observed `Fixed` where `Dim` required.
- GREEN: `cargo test -p larp-gpu --lib --locked --offline -- --test-threads=1` => 18 passed, 0 failed, 1 ignored. Signed edit receipts `32be0c975f6f14918f3ed0bf` and `d92aac4cf9143c1df45cf90c` independently verified.
- `git diff --check` exited 0. **Full-workspace `cargo fmt --all -- --check` exited 1** and reported 62,741 pre-existing/broader formatting diff lines, including unrelated `apps/larp/build.rs`. No blanket formatting PASS is claimed.
- Reproducible source patch: `patches/R518-NEPTUNE-STATUS-QUIET-ZERO.patch` in this PR, GitHub file readback exact. Local copy SHA-256 `3DB9AC2444BA8F88AEA2A4403579E92E091DB0665A7994509B34A99A02551D5D`, write receipt `068ed27f4da73afb7423fec7` verified. `git apply --check` against R485 preimage exit 0; `git apply --reverse --check` against R518 candidate exit 0. These checks **do not mutate** either source tree.

This UI patch is **not** a GPU performance optimization; no performance benefit is claimed.

## R515 1920x1080 575-second attempt on R506

Runner SHA-256 `095EEC21F9E7AD5D5B4A886F08DD9A7CAC756DC3BB8739994DA6DEE4FA308346`. Remote command channel returned an internal error while running; independent Win32 PID and state file confirm the title executed and exited cooperatively. State SHA-256 `564E5F1367991DC33523B9F5CE00719FB413162DD95D5214B552D668FA4C8D32`, stderr SHA-256 `EFF75A19BC4BDD265B9CD5A01F54AE48F1AD456C42F89F8B74805E7EDBA51983`.

```text
OBSERVED_WALL_S=354.414
CLOSE_REASON=RESOURCE_GUARD SC_CLOSE_ACCEPTED=1
HAS_EXITED=1 NATIVE_EXIT_CODE=0
SOAK_VERDICT=RESOURCE_GUARD
```

At 349.926 s, private bytes 19,453,394,944 and free physical RAM 8,140,656 KiB breached the 8,388,608 KiB free-RAM guard. Across 67 five-second FPS summary windows, 36 had at least 2,000 draws/frame and zero pending pipeline creations; 30 of those 36 reported under 25 FPS. Their lower-median FPS was 23.1, frame time 42.8 ms, CPU preparation 8.8 ms. Win32 PrintWindow captures reached checkpoint 345, and screenshots showed native cinematics, not proven player-controlled gameplay.

**R515 stability: FAIL_GUARD, not a completed long soak.**

## R520 isolated R518 candidate, 185-second diagnostic

Runner `D:\Projects\NEPTUNE\private-evidence\R520-R518-CARDTIMES-185S.ps1` SHA-256 `241B171D21D3CC64DADC3891D90E36FF7710B95D9D817604D926C02CF679E461`; signed runner file-write receipt `89a2e8c57e8cad1cc645bbc9` verified. PowerShell parse PASS and seven verdict self-tests PASS, self-test signed execution `ddf5a61dd189928fe6b03581` verified.

Actual R520 native execution reported `R520_DRED12_NATIVE_SOAK_185S_PASS`, command exit 0, no timeout; signed execution receipt `3cf5845c1011d0ae45787a51` (receipt SHA-256 `180BBA90F3B8FD4E44E622C24DBDC9A19B708A9F9DCE28FDB6159693DFB9849F`) independently verified `signature_valid=true`.

```text
OBSERVED_WALL_S=186.842
CLOSE_REASON=TIME_BOUND SC_CLOSE_ACCEPTED=1
HAS_EXITED=1 NATIVE_EXIT_CODE=0
SOAK_VERDICT=PASS
```

State SHA-256 `98F8275DE3F1C3E49EA8D3DAC5520B52ECD7C636161541026B2E78F8946188C9`; stderr SHA-256 `23750F3791458305139D68141C4811A83F8A6A99EED9751E42A697EDB62A6381`. Peak sampled private memory 8.73 GiB; this is **not** a reduction proven against R516 because R520 remained in onboarding screens (Navigation Experience and Photosensitivity Warning), with *zero* of 35 five-second log windows reaching 2,000 draws/frame. Five screenshot checkpoints succeeded; two requested checkpoints (80 and 105) failed `WINDOW_SIZE_INVALID` due transient 160x28 window handle. R520 is a **menu/onboarding soak PASS only**, not a heavy-world or stable-30 FPS result.

## R521 575-second candidate test and observed failure

Runner `D:\Projects\NEPTUNE\private-evidence\R521-R518-CARDTIMES-575S.ps1`, SHA-256 `638B3A91F6A29CBA47CEC10EBCA4330E87936363F42C0BD81AC0A285AF1CA5B6`; signed write receipt `7ac794d689f35c46e3ac0ba9` verified; AST parse PASS and seven verdict self-tests PASS. Preflight had no concurrent game/compiler and >10 GiB free physical RAM. The remote native command result channel failed internally, so **there is no signed native execution receipt** for R521. Independently, Win32 process PID 7176 showed the exact staged R518 EXE running, and the hash-pinned state and logs demonstrate what happened. Do not substitute this observation for a signed command receipt.

```text
OBSERVED_WALL_S=494.895
CLOSE_REASON=RESOURCE_GUARD SC_CLOSE_ACCEPTED=1
HAS_EXITED=1 NATIVE_EXIT_CODE=0
SOAK_VERDICT=RESOURCE_GUARD
```

State SHA-256 `B331D3A0D5F6D4DC62EF14AB13534B4D06597011A072C1CD2B2C8F31046872E3`. Stdout SHA-256 `7EA92DC3EB561BD1C140AE6D4B99A8E65C151B20B7E163260948BCDD8A70F769`. Stderr SHA-256 `C6B2D1E545E55B63160BE1332FDAEE4C8441C432D0A6AE0096C344A30755E0BA` (1,170,994 bytes, read and SHA-verified locally through authorized Host because the bounded coding reader cannot return a whole file of that size). Original title, R506 and R518 executable hashes verified unchanged post-run; no NEPTUNE process left.

At 491.009 s, R521 had 19,612,119,040 private bytes; free physical 8,370,516 KiB, below 8,388,608 KiB guard. 98 memory samples, peak private bytes 19,753,521,152, 25 captured screenshots with SHA-256 plus six transient capture failures. Screens at t450 and 465 show rendered cinematic scenes; t480 shows a lighthouse coastal scene. **These are not player-controlled gameplay receipts.** The final actual GPU-removal search only matched the start-up NVIDIA shader-heap advisor, not a device removal during this run. This does not prove the R513 shutdown failure is permanently fixed.

95 five-second FPS/graphics-queue telemetry windows parsed and aligned. Filter: 2,000+ draws/frame, pending host pipeline count zero; 32 heavy-draw windows. Lower-median of those windows:

| Metric | Observed |
| --- | ---: |
| FPS | 22.6 |
| Frame time | 43.6 ms |
| CPU preparation | 8.5 ms |
| Graphics queue elapsed (includes idle) | 35.38 ms |
| Inter-list gaps | 9.919 ms |
| Of those gaps, submission not yet sent | 7.518 ms |

The GPU timeline categories overlap; do not add medians. Workloads differ across R516, R515 and R521, so relative performance claims are **unverified**. More shader compilation alone cannot guarantee 30 FPS because many heavy windows have pending pipelines zero.

**R521 stability: FAIL_GUARD at 494.895 s. R521 native process execution: OBSERVED. Signed command outcome: UNAVAILABLE.**

## Next correctness gates

1. Establish reproducible in-world camera/character-control transitions; timestamp/receipt of GameInput delivery alone is not proof player controlled the scene. Keep screenshots and game bytes local.
2. Profile exact same scene by frame ID, CPU submission lock time, `Blocked`, `Sweep`, command list batching, GPU busy, fence/copy wait and residency. Remove proven work only; preserve D3D12 ordering and no skipped draws.
3. Separate the R513 `0x887A0005` device-removal-on-shutdown (first failure ~0.22 s after cooperative SC_CLOSE) from R515/R521 system-wide free-RAM guard. A leak is not proven merely by increasing private bytes; R515 at 345 s used **less private memory** than R513 at 345 s even while system free RAM was markedly lower.
4. Keep driver shader heap unchanged without owner authorization, and keep guards/scheduled tasks unchanged.
5. Do not promote source patch, staged candidate or pipeline settings to production until repeatable native gameplay, 575 s clean exit, native frame-time gate and independent fresh verification pass.

Final gates: `R518_UI_TEST=PASS`, `R520_185S_MENU_SOAK=PASS`, `R515_575S=FAIL_RESOURCE_GUARD`, `R521_575S=FAIL_RESOURCE_GUARD`, `R513_575S=FAIL_DEVICE_REMOVED`, `STABLE_HEAVY_30FPS=FAIL`, `PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED`, `PRODUCTION_RELEASE=BLOCKED`.
