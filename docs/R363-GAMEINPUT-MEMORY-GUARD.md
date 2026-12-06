# R363 owner native guest GameInput soak

Date 2026-12-06 UTC. Stage INVESTIGATION.

Verdict: **FAIL long-soak memory guard**. Native title execution PASS. GameInput host-to-guest getter witness PASS. Gameplay, input effect on scenes, correct frame parity, FPS uplift, and production stability remain UNKNOWN or NOT TESTED.

## Exact baseline

- Historical GPL-derived Victory source commit: `70e7e9e879f5a43d435b9f9b947669d449b5e225`, separate from original public `main` PE32+ fixture project.
- Owner's original unchanged title SHA256: `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.
- Runner: `D:\Projects\NEPTUNE\tools\R363-OWNER-GUEST-READING-240S.ps1`, SHA256 `64F6B2D274D3271EBBC597A98AD6399C4906CA698D46A1CFDD184E2A40CD8A4E`.
- R363 state reports native executable SHA256 `9911D786A470FF58FCFEEAF1BC6AC42FD952E67408ED7BA128129284405D8D91`. This is the R362/R363 native diagnostics EXE, not `main` executable.
- Scripted key: `35:Enter` mapped by owner diagnostics configuration to Xbox A. One script event only. Physical workload; not an automated gameplay playthrough.
- Private evidence root: `D:\Projects\NEPTUNE\private-evidence\R363-OWNER-GUEST-READING-240S-20261206`. No game asset, screenshot, shader cache, or GPL-derived source is published in this report.

## Physical host observations

```text
START_UTC=2026-12-06T09:54:58.1511593Z
SOURCE_COMMIT=70e7e9e879f5a43d435b9f9b947669d449b5e225
PID=15632
SCRIPTED_KEYS=35:Enter
WITNESS_FRAME=2048
2026-12-06T09:55:33.573738Z R361 scripted A applied to XInput pad state slot=0 added=4
2026-12-06T09:55:33.606833Z R362 guest-facing GameInput GetGamepadState returned Xbox A buttons=4 sequence=2
SAMPLE_SECOND=170.125 PRIVATE_BYTES=10544697344
SAMPLE_SECOND=175.125 PRIVATE_BYTES=15710371840
WINDOW_WITNESS_SEEN=1
CLOSE_REASON=RESOURCE_GUARD WM_CLOSE_ACCEPTED=1
EXIT_CODE=0 END_UTC=2026-12-06T09:58:16.7315529Z
INPUT_SHA256_UNCHANGED=PASS
HOST_PAD_WITNESS_COUNT=1
GUEST_GAMEPAD_READ_WITNESS_COUNT=1
```

The `SAMPLE_SECOND` values are the runner's **nominal polling ticks**; do not interpret as exact wall time. Wall timestamps put the native session at about **198.58 seconds**, shorter than 240 s because the memory guard fired. Process private bytes reached **15,710,371,840**; the 12 GiB guard was exceeded. Cooperative `WM_CLOSE` returned accepted and process exit0. **Long-soak stability FAIL** irrespective of exit0.

Input event timestamps differ by approximately **33.095 ms**. This is host-to-guest getter observation, NOT proof that the game consumed the button, changed scene, or reached world gameplay. The window hold `frame=2048 before=2048 after=2048 held_ms=1500 concurrent_present=false` was recorded, but no gameplay or source-to-window pixel equivalence is claimed here.

## Closed raw artifact hash anchors

```text
state.private.txt  SHA256 1006B919DA8A506B89EC470B6DDD996971328347446486F580166603690BC252
stderr.private.log SHA256 C11D0CCD21A5991707E36C7DEB6670DE99CD4B6188D30A8E7AA919968428B6AE
stdout.private.log SHA256 EB17B504A1BFF37014F2738EC20071DE7E54924B3ABC464DB9F4D2B287397138
capture/frame-2048.png SHA256 41AEF4A425C81BA3149AAC80F7643D296C5CAAE17375FF3DE88B2B8A5D739340
```

Both signed witness counts are from the recorded state; the two event messages were independently found inside the completed stderr log. No signed `coding_command_run` receipt was freshly verified for R363 in this evidence-only update. `WINDOW_WITNESS_SEEN=1` is not frame correctness.

## Divergence and next action

```text
DIVERGENCE STATUS: FAIL
EVENT: nominal sample 175.125
SUBSYSTEM: resource ownership / process-private memory stability
EXPECTED: sustain a bounded 240 s owner run below the memory guard
ACTUAL: 15,710,371,840 private bytes; resource guard stopped run
FIRST DIFFERENCE: allocation retention owner UNKNOWN
REPRO COMMAND: owner-only tools/R363-OWNER-GUEST-READING-240S.ps1
ARTIFACT: private-evidence/R363-OWNER-GUEST-READING-240S-20261206
REGRESSION TEST: NONE for title memory surge
```

GPU backend still requires ownership and fence-bound lifetime tracing; the last R358 census had a coincident multi-GB `slot_and_list` window-retention jump, not yet proven as a leak. R363 does not test an allocation fix or an FPS optimization. Do not strip COM/Arc references to reduce RAM without a completed-fence/last-owner negative test.

Source, game, binaries and R50 remain protected. This document is a **separate public evidence-only change** and is revertible without modifying the isolated GPL investigation checkout. Release ETA UNKNOWN.
