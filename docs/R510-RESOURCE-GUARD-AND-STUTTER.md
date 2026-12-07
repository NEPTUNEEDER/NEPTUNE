# R510 native 575 s probe — resource guard and frame pacing

Date: 2026-12-07. Research evidence from an owner-local Windows machine. **Not gameplay completion, not a production release.**

## Goal and isolation

Run the experimental R506 native runtime against the owner's unchanged locally held title for 575 seconds. Attempt repeated GameInput slot-0 `A` presses between seconds 540 and 568 to advance beyond a copyright page previously captured at R508 checkpoint 535. Independently capture 3D scene images bound to the actual native window and measure frame pacing.

No title binary, source worktree, known-good runtime, production activation, NVIDIA DRS driver profile or Scheduled Task was modified.

## Exact native outcome

| Item | Observed |
| --- | --- |
| Experimental executable SHA-256 | `87a97057a5f06ed349cf7b6141854c5ee7b0d419773ce6d50222580daa4b3cde` |
| Original title executable SHA-256 | `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993` |
| Title launcher PID | 4376 |
| Preloader workers | 12 |
| DRED requested | yes |
| Precompiled shader manifest entries | 154 |
| Stream memory budget | 2500 MB |
| Scheduled duration | 575 s |
| Observed duration | **400.900 s** |
| Windows process exit code | 0, after cooperative `SC_CLOSE` |
| Strict verdict | **RESOURCE_GUARD (FAIL)** |
| Last free RAM | **8,017,852 KiB** |
| Guard threshold for free RAM | 8,388,608 KiB (8 GiB) |
| Last recorded private memory | 19,746,897,920 bytes |
| Final state SHA-256 | `4d99fc6bfaee7f4debb2ba83cdcd40ed1b8ca1a131a2f9dea1fa8646c863432b` |
| Complete stderr SHA-256 | `4533269120fdc68815f65c47710161055f9a62cb8e950fa3ad030e6651abaf03` |
| Original title unchanged | Verified by pinned SHA-256 readback |

The remote long command returned an **internal transport error**. The native process was observed independently running PID 4376 and then absent, while the strict runner wrote its completed exit code, resource guard classification and log digests. **No successful long-command execution receipt is claimed.** The exit code 0 is **not** a successful soak: the test explicitly requested 575 seconds but ended at 400.900 seconds. The target 540-second threshold also failed.

The stop was specifically **low available RAM**, not the 20 GiB private-bytes condition. The runner correctly refused to allow memory pressure to exceed its guard.

## Scene and frame evidence

Native Win32 `PrintWindow` capture at checkpoint 240 s showed a fully colored 3D character close-up within a vehicle. The HUD reported about 25 FPS, 40.5 ms, GPU busy 93%, with long-tail stutter. Checkpoint 330 s showed an indoor dialogue scene and 25 FPS but GPU busy 59%, 1% low 1 FPS and 0.1% low 0 FPS. These are **rendered cutscene/dialogue witnesses, not independently demonstrated player-controlled gameplay**.

The owner-supplied screenshot from another interval displayed 5 FPS, 190.6 ms, GPU busy 27%. Its capture does **not** establish the same frame, scene or run as R510. CPU submission, pipeline compilation, GPU fence waits and streaming remain candidate bottlenecks; no sole root cause is proven.

The R510 input script had late `A` presses beginning at 540 seconds. **None could be reached because the resource guard stopped the process at 400.900 seconds.** Therefore menu transition after the copyright page, camera response and player-controlled movement remain **UNVERIFIED**.

## Raw-log performance audit

The postmortem used a SHA-checked full stderr, a SHA-checked final state, and a negative/valid parser self-test. It paired 72 Present/FPS window records by timestamps. Of those, 51 high-draw windows had more than 500 draws/frame and zero pending pipelines. High-draw filtering is only a workload proxy, not a world/gameplay classifier.

| Window-level metric | R510 |
| --- | ---: |
| High-draw FPS P50 | **25.3** |
| Median across windows of Present P95 | **59.3 ms** |
| P95 across windows of Present P95 | **1,237.3 ms** |
| High-draw windows with Present P95 over 50 ms | **44/51** |
| High-draw windows with longest gap over 500 ms | 16/51 |
| High-draw windows with longest gap over 1000 ms | **12/51** |
| Worst reported longest Present gap | **3,194.5 ms** |
| Worst observed window FPS | **0.4 FPS** at 4,444 draws/frame |

A window at 2026-12-07T10:33:35.426667Z reported **0.4 FPS**, 4,444 draws/frame, Present median 2,228.4 ms and P95/longest 3,194.5 ms. This is a genuine recorded hitch window, not a claim that every frame ran at that speed. A second nearby window reported 0.8 FPS, 2,980 draws/frame and a longest gap 2,668.9 ms.

**Different scenes, workloads, cache states and run durations prevent assigning FPS differences to R506 vs older candidates.** The current title workload is not stable at 30 FPS despite a capped, light copyright menu reaching 30 FPS in a previous run.

## Evidence and rollback boundary

- R510 verdict runner: `D:\Projects\NEPTUNE\private-evidence\R510-COPYRIGHT-ADVANCE-R506-DRED12-575S.ps1`
  - SHA-256 `63f074e6ab464134dacba2b4870b79b664d4d6da89f21f0bfad2e3abdd6b2fde`
  - Signed file-write receipt `fafafe3e9141cd6363eb69c7`
  - Signed 7/7 verdict self-test receipt `e9517fb428f88f376077493e`
- Input script SHA-256 `cad0135833e26853b088c6b4fb9692b560491f2f52970df86137861c52f88dde` and signed file-write receipt `ef13f9207e11d4af33072e49`
- R510 local state SHA-256 `4d99fc6bfaee7f4debb2ba83cdcd40ed1b8ca1a131a2f9dea1fa8646c863432b`
- Read-only performance audit `R510-RESOURCE-GUARD-PRESENT-AUDIT.ps1`, SHA-256 `d36398069cb612f586defd32dd2a3bb3c90672d20c89b5a97452429aebdcc76c`
  - Parser self-test: 4 valid fixtures and 1 invalid ignored
  - Signed execution receipt `7d7b3a47f550b7e7c4e1aaee`; independently verified signature
- Preserved R458 known-good executable, original title and candidate R506 executable. No release promotion or driver-profile change.

## R511 / R512 185-second A/B/A follow-up

The same R506 native executable (`87a97057…b3cde`), title SHA, 12 preload workers, 2500 MB stream budget, compiled shader manifest, DRED, input script and 30 FPS cap were retained. Only `LARP_PIPELINE_WAIT_MS` was changed: R510 unset → R511 `8` → R512 explicitly unset. R511 and R512 were short, strict 185 s probes; **neither is a 540 s soak**.

| Metric — first 185 seconds only | R510 unset | R511 8 ms | R512 unset |
| --- | ---: | ---: | ---: |
| Timing windows | 32 | 35 | 35 |
| High-draw windows (>500 draws, zero pending) | 12 | 12 | 22 |
| High-draw FPS P50 | 18.9 | 25.4 | 24.7 |
| High-draw window FPS P05 | 0.4 | 21.4 | 19.6 |
| Median across windows of Present P95 | 56.6 ms | 53.7 ms | 55.5 ms |
| Worst longest Present gap | 3,194.5 ms | 87.3 ms | 184.6 ms |
| Windows with longest Present gap >500 ms | 7 | 0 | 0 |
| Windows with longest Present gap >1000 ms | 5 | 0 | 0 |

Windows were parsed from the exact-hash stderr files and paired by adjacent timestamps at ≤2.5 seconds. R510 first-185 measurements are a subset of the failed 400.900 s run, not a separate cold-cache control. R511 and R512 had no >500 ms high-draw gaps despite the wait setting being removed again in R512. The high-draw sample count differs, so **this A/B/A experiment does not prove the wait knob caused the improvement**; progressive shader/driver cache warming or different scene sequencing may explain it. Do **not** enable `LARP_PIPELINE_WAIT_MS=8` as the production default based on these data.

### Exact local evidence

- R511 strict native probe: observed **188.159 s**, exit 0, strict `PASS` at 185 s target; final state SHA-256 `b2cc90cd6bd915a9907b6b587fbacebc66e5de2033dc7113021498f8f5029ba2`; stderr SHA-256 `f7da9114e629b1609b8eb25ab600026c99a854ca9ea31dcb4bb771e38d88dad2`. Signed command receipt `4757926e91715ac334f63a6f`, signature verified.
- R512 strict native control: observed **188.114 s**, exit 0, strict `PASS` at 185 s target; final state SHA-256 `ca458b26b420133a5a251242c3873cdca4842cce209109ffd21d62b8c8054b69`; stderr SHA-256 `671aa2f75f87e6b282ae9a04330c1e8b2e20e1f74377bb5e0fea4674c7ad601d`. Signed command receipt `b368cb2b5860b959e96ffc5d`, signature verified.
- R511 runner SHA-256 `6c17a584f4352a934d8db653df9c6e2d29287c535f0ac219761327ab37a85084`, signed 7/7 self-test `8e2ebbd3b3ea71c681ec3021`
- R512 runner SHA-256 `d02de9a75cfc0ef1c343c10ed451b2c331d21b7d4bd6058a5b984bad4801ae8e`, signed 7/7 self-test `f7e3664b364df8e4b695c45a`

The upstream LARP source already includes disk-backed release of unasked graphics PSOs in this R506 baseline, so importing that subsystem again is redundant. Upstream newer hot drawn-pipeline retention is **not** merged; the RAM guard failure is a reason to measure resident allocations before increasing retained PSOs.

## Next engineering gate

First isolate the owner of increasing private bytes and low available RAM under the **same cinematic/world workload**; capture allocation source and retention using a bounded, no-restart probe. Correlate frame ID and timestamps across title-thread pipeline creation, D3D12 submission, host GPU fence waits, stream requests and resource residency. Do not change all controls at once.

After fixing the proven failure, run controlled A/B, 540+ second soak, and player-input-versus-visual-response witness. Compare same scenes and starting cache conditions. Preserve the original game and R458 known-good.

**Verdicts: native 3D scene rendering PASS; R510 long soak FAIL; stable 30 FPS FAIL; player-controlled gameplay UNVERIFIED; production release BLOCKED.**
