# R1420–R1430 native gameplay and WC allocation checkpoint

2026-12-10. Experimental Windows D3D12 title runtime; source snapshot `E:/NEPTUNE-R1360-LAZY-CACHED-COMPUTE-CANDIDATE`, source manifest SHA-256 `553132647CE80DBDE2497E7BF7AFED737506770590AE67D6654ACAFB2EEC2CBA`. This snapshot is not a Git commit. No production source was merged. `NEPTUNE_LAZY_CACHED_COMPUTE=0`; speculative quad preload remained enabled. Hardware: Intel i5-12400F (6C/12T), NVIDIA RTX 4060 driver `32.0.16.2101`, Windows 11 Pro build `26300`. The original GAME and SARC0015 hashes were verified unchanged after both runs.

## R1420 release build and 575-second title run

- Build: `cargo build --release --locked --offline -p larp`; PASS. `NEPTUNE.exe` SHA-256 `8E5F521A1324B15398A58732F020519D638794F166EC2721165126B49F6594DB`.
- Native process PID 19084 ran **578.463 seconds**, closed cooperatively at `TIME_BOUND`, exit code 0. The native duration gate is PASS. The full runner is **FAIL**: it expected `NEPTUNE_MIP_TAP`, which this plain release build does not contain.
- Read-only verifier checked **32/32** capture PNG hashes, **14/14** Win32 memory-census hashes, **2/2** raw log hashes, EXE, GAME and original save hashes. Verified JSON SHA-256 `F12345F7E57E48AB3FAFF6D29796FFE34D0B16F219EC46F1929A11516A183DD6`; verifier SHA-256 `491AA4802B98498437DB10E82E5778316CC81E6BE0E0977EA9E4276D7C7BAF6E`. A deliberately wrong GAME hash was rejected.
- Captures show the character inside the house at T180, cycling outside at T320, and cycling on a road at T573. T320 PNG SHA-256 `3BD48A536E2025E581A43D82B5263DEBE21628D408A3229DE9B4B794B976912C`; T573 `71813239C67B2F44E4AA40E95C867939BB2D3B39DE6E9590E620FBDF3A5BC14C`. These establish native world rendering and scripted gameplay movement in this session; they do not establish full image parity or complete texture streaming.
- Last **rolling 60-second** report: mean 15.286 FPS, 1% low 3.402 FPS, 0.1% low 1.652 FPS, 762 frame intervals over 50 ms in that rolling window; 4,124 over 50 ms among 11,161 observed intervals in the full run. This is a frame-pacing **FAIL**. The T573 overlay showed about 9 FPS. This is not gameplay P50 FPS across the whole session.
- PSO identity tap logged **114** waits over 250 ms. Win32 census at T565 classified 7,256,895,488 committed bytes as host write-combined, across 136 allocations; at T20 it was 1,755,250,688 bytes across 22. Allocation class does not identify its owner or prove a leak.

## R1430 diagnostic WC trace

- GPU unit tests with `diagnostics,mip-tap`: **65 PASS, 0 FAIL, 1 IGNORED**. Native `diag` build PASS. `NEPTUNE.exe` SHA-256 `8E14A9818D1E76E9C3199D6E0732D9A268DCFAF4B4114A1A4033F3779D1254B0`.
- Native process PID 18540 ran **221.461 seconds**, then the bounded low-FPS guard closed it cooperatively; exit code 0. Host FPS was 2.8 for more than 30 seconds after the 180-second grace period. The 260-second duration gate is **FAIL**; runner full verification is **FAIL** because it still demanded a `NEPTUNE_MIP_TAP` line.
- `copystat` is compiled only with `diagnostics`; the short `NEPTUNE_MIP_TAP` info line is compiled only with `mip-tap` **without** `diagnostics`. Building with both does not emit that line. This is a verifier/configuration mismatch, not evidence that MIP streaming passed or failed.
- Verifier checked **8/8** PNGs, **7/7** memory-census samples, **2/2** logs, EXE, GAME and original save hashes. Verified JSON SHA-256 `C021891F5AAE4D21A08CF34137E1D673078F053726626D26FCCEE4B8EB74FE62`. T210 capture shows a rendered nighttime house while the overlay shows about 3 FPS; PNG SHA-256 `9C07BF021532EC830213A5DBC6AFF7E7659E05C8C02D47886C57ED3C646429E4`.
- **39** opt-in WC allocation snapshots: T20 census 1,751,162,880 bytes / 22 allocations; T200 5,867,483,136 bytes / 111; final snapshot 5,878,951,936 bytes / 111. Nine of the final top 16 allocation bases were absent from the early top 16. This supports new large allocations during world loading. The top-16 truncation prevents a complete lifetime accounting or a leak claim.
- **73** PSO waits over 250 ms overlap the world-entry slowdown; the last rolling frame report had 6.950 FPS, 1% low 0.237 FPS and 0.1% low 0.073 FPS. The longest rolling interval reached 13,742.9 ms. GPU workload, CPU submission, PSO waits and diagnostic overhead have not been separated causally.

## Status and next gate

Native execution, D3D12 world images and movement: **observed**. Stable FPS, 1%/0.1% lows, 575-second diagnostic soak, render parity, texture correctness and memory-lifetime explanation: **FAIL or UNVERIFIED** as stated above. R1420 and R1430 use different build features and did not traverse matched scenes, so they are **not an A/B performance comparison**. The next experiment should attribute newly appearing WC allocations to their creation and release calls with a bounded opt-in trace, while retaining the current guards and checking visual parity at matched world checkpoints. No PSO or texture work should be skipped without a first-use correctness test.

Rollback: retain the preserved R1350 runtime SHA-256 `24BBCAB00C84CE01E8AE4BEC6AADBB38BC1D55F2E2E0DCE8DA8E4763E189D86B`; disable opt-in traces and keep the original GAME, SARC0015, cache backups and all raw owner-private evidence. The experimental source has not been merged into production.

