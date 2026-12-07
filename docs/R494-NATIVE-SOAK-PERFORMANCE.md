# R494 guarded native long-soak and frame-pacing audit

Date 2026-12-07. This records an **owner-local GPL-derived experimental runtime**, not a feature present in public `main`.

## Exact evidence boundary

- Candidate executable SHA-256: `1c33b30f48ec1f8c65ed7648981839ca83d0652031e0e122b12d06cf31fb4f9e`
- Original title executable SHA-256: `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`
- Preserved R458 known-good executable SHA-256: `cbb5b74bebbb0b8b8c83386254f18e6cb3d635ea30c3f9afb23d86470adf1466`
- Strict R494 runner SHA-256: `cb6a1c450b9f119b9d77f0f01392ba54e714c79401b08882ff8077194d29fae5`
- Original 65,169,481-byte native stderr SHA-256: `220d3187fa811b485129b2b3753630038eaa70a14db76b8404e19993810e72e3`
- Final native run state SHA-256: `695e28a25cce39e57ccb10af59fcfcc738fdc82a881499bf5b9c8b803614436c`

## Native run

An existing owner-local game executable was launched through the R494 strict runner on physical Windows x86-64 / RTX 4060; PID 6488 was observed independently. The run produced owned-window captures and raw logs. Exact execution-command tool call returned an **internal error**, so its signed 540-second command receipt was **not returned**. State, process observation, screenshot hashes and independent postrun analysis remain available in the owner's private workspace.

Native state readback after exit:

```text
CLOSE_REASON=TIME_BOUND SC_CLOSE_ACCEPTED=1
OBSERVED_WALL_S=543.377
WIN32_EXIT_QUERY=1 HAS_EXITED=1 NATIVE_EXIT_CODE=0
GAME_INPUT_SHA256_UNCHANGED=PASS
SOAK_VERDICT=PASS
```

Strict verdict self-test: 7/7 cases PASS (premature zero/nonzero exit, native access violation, device removal, resource guard, genuine time-bound clean exit). A separate present-log analyzer self-test parsed 4 valid synthetic fixtures and rejected 1 invalid. **Process survival at 540 seconds PASS.** This does **not** prove gameplay, image parity or frame pacing.

## Native performance — R494

An exact-hash postrun analyzer parsed 102 FPS windows and 102 Present windows. It retained 75 high-draw windows with more than 500 draws per frame and no pending pipelines. **This filter does not prove world gameplay**:

| Metric | Observed |
| --- | ---: |
| High-draw-window FPS P50 | 16.8 FPS |
| Median across windows of Present P95 | 79.3 ms |
| P95 across windows of Present P95 | 216.9 ms |
| Worst reported longest Present gap | 10,109.1 ms |
| High-draw windows with Present P95 above 50 ms | 75 of 75 |
| Windows with longest gap above 500 ms | 13 |
| Windows with longest gap above 1000 ms | 9 |

**Native image witness:** private PNG checkpoint 125 shows a loading spinner, checkpoint 375 shows stylized illustrated content, and checkpoint 400 visibly displays a Quality Assurance credits sequence. Thus the high-draw filter must not be called a world gameplay classifier. Private images remain unpublished.

**STABLE_30FPS=FAIL. PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED.** Metrics are per logging window, not per-frame tracing. Previous runs are not matched same-scene A/B controls and do not prove optimization.

## Reproducibility receipts

- Strict-runner write `f14a44a8064edab38f625b1c` signed and verified
- Strict-runner self-test `62421f89d3de98dfe7cf1e75` exit zero, 7/7 cases
- Postrun audit write `4f7e571d8446b7ed13067691` signed and verified
- Postrun audit self-test `64765b927fc80ad12eb6167a` signed and verified
- Postrun audit execution `5bb65e71619b432612bae56a` signed and verified
- Private evidence record `R497-OWNER-NATIVE-EVIDENCE-20261207.TXT` SHA-256 `e7d972fdcdd0aacd1e042b898927e228cb7160c93b4b9be7ad094ebee3565406` and signed write receipt `a039037cd84165eb9a27efde`

A signed operation receipt is not evidence of a correct game image, actual player movement, or production readiness. Raw game files, GPL-derived experimental code, title screenshots and private logs are deliberately not published.

## Remaining blockers

The separate R493 repetition exited with `0xC0000005` after 179.535 s. Original on-disk PE inspection found an explicit null-address store at the crash RVA, suggesting a deliberate fatal path; loaded-image parity and the earlier cause are unverified. A different R496 3000 MB streaming experiment failed with GPU device removal `0x887A0005` after 409.436 s. No causal comparison has yet established that streaming budget or FastHeap caused either failure.

Next experiment requires frame-ID-aligned CPU submission, GPU fence, shader creation and streaming telemetry under the same controlled scene. Preserve known-good R458 and never accept a shell exit zero as native soak proof.
