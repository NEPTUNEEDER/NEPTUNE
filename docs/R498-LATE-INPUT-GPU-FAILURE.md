# R498 - late camera-input probe and GPU failure

Date: 2026-12-07. Owner-local native Windows x86-64 research only. **Not part of public `main`.**

## Input and artifact identity

- R488 candidate EXE SHA-256: `1c33b30f48ec1f8c65ed7648981839ca83d0652031e0e122b12d06cf31fb4f9e`
- Original title EXE SHA-256: `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`
- R494 late-input script SHA-256: `c9430b78f269e082928da30880dc8e7b63ea16abba5dd6d00bb116c3a7b077af`
- Native state SHA-256: `3ffa94166170d7e696f221ea9fe5f83e129403b7bf21ce7f608548a96a3b8274`

This R494 **575-second probe** is different from the earlier [R494 strict 540-second run](R494-NATIVE-SOAK-PERFORMANCE.md), which survived 543.377 seconds. The same source candidate does not guarantee repeatable stability.

## Native outcome

| Metric | Observed |
| --- | --- |
| Requested lifetime | 575 seconds |
| Observed lifetime | 545.353 seconds |
| Process exit | `-2005270523` / `0x887A0005` |
| Native failure | `DXGI_ERROR_DEVICE_REMOVED` |
| Peak private memory | 20,427,694,080 bytes |
| Requested soak verdict | **FAIL** |
| Stable 30 FPS | **FAIL** |

Native crash log reports device removal after one submission sent ahead of 32 command lists. DRED breadcrumbs were unavailable (the DRED interface query reported `0x887A0004`). The process exited before time-bound close. The 20 GiB private-memory guard was not exceeded.

## Input experiment

The script requested a right-stick value of X = 0.75 at 535 seconds, released at 543 seconds. Four owned-window PNG captures were independently rehashed at 525, 530, 535 and 540 seconds.

A fixed RGB sampling region (X 400–1700, Y 180–1000, every 16 pixels) produced:

| Capture pair | Mean absolute channel difference |
| --- | ---: |
| 525 to 530 s, before right-stick input | 13.4957 |
| 535 to 540 s, during right-stick input | 29.3158 |

Visual inspection shows the camera framing changing from another character to the room's sink and cabinet while the right-stick script was active. This is **consistent with** a camera response, but there is **no same-scene no-input control**; cutscene camera motion remains a plausible alternative. Image difference is not a direct camera-pose or controller-state measurement.

`CAUSAL_CAMERA_RESPONSE=UNVERIFIED`  
`PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED`

## Verification

An owner-local, read-only PowerShell audit rehashed the executable, title, input script, final state, both logs, crash log and the four PNG captures, and checked the native exit and private-memory guard.

- Audit script SHA-256: `74b18dbc59aaa3bbaa2927978f0438314cd91c3fe44c7cd0b04918a3995fd49a`
- Audit report SHA-256: `44f8bc4f8011703b3403f8a8c2fb1c0f75e594ac0cec50898a832b2822945084`
- Signed audit execution receipt ID: `c7c383c9a89690cf14cc11f4`
- Execution result: exit code 0; report scope only. The preceding native game run failed.

Raw commercial-title captures, shader caches and private logs remain on the owner's machine. The signed audit receipt does not establish causal gameplay control or hardware stability.

Next: produce a same-scene no-input negative control and capture frame-ID-aligned GameInput dispatch, CPU submission, GPU queue/fence state, DRED and resource residency before more shader/preloader tuning.
