# R312 — Source-bound GPU draw/dispatch drop diagnostics

Date: 2026-12-04 Asia/Bangkok. PHASE: INVESTIGATION.
Base main: `ffdb16033400aca7c276511f92c0108ab65bf2cda9438f28b82496755ad05bba`.
Legacy Victory source revision: `a4d6749a553b1213c7818ca84860781833122ae7`.
Target: owner Windows 11 x64, i5-12400F, RTX 4060, D3D12.
No inherited third-party source, proprietary executable, game assets, title shader hashes or GPU memory addresses are copied into this GitHub repository.

## Observed exact legacy owner title runs

R310: original hash-pinned diagnostics Victory `--execute`, source as above, runner SHA256 `F3FC34D6794236BD13BD84DEB58BBEA2056CF6ECA34207D583039993372810C8`, title executable SHA256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`. Launched under authorized DEADBYTE MCP process_session `0deeeac7e4f8356277f615701c6faa003fd9f28b07a0ac125bcafbe6c4767aa4`, title PID15508, UTC 19:00:31.913–19:03:37.354 on 2026-12-03, natural exit0 and verified_stop. One completed `VICTORY_SHOT_AT=2` shot at frame2880, `VICTORY_SHOT_MB=96`, `VICTORY_SHOT_MAX=1`, `done` present. Private `events.txt` exactly 1,984,950 bytes, SHA256 `88FD8A2DE481479FFBEA5DBF05FB9073C3DE54F2A54332CD267A966ED33C6B12`, 6,265 sequential event rows.

**R310 completed shot has 30 native per-render-target D3D12 `snap-*.png`: 20 contain nonzero RGB and 10 are fully black.** Owner GDI+ decoded all pixels. In particular one 1280×720 texture contained **495,841 nonblack pixels** of 921,600. This establishes actual intermediate nonblack GPU render target content in R310. A different earlier R308 run produced fourteen identical, opaque black 960×540 final GPU readback frames (7,257,600 all black pixels) per R309 evidence. **These are DIFFERENT physical runs; never claim a first specific broken transition without same-run pairing.**

R311: original launcher copied 850 R310 cache files totaling 183,358,120 logical bytes to a distinct directory with per-file exact SHA checks, leaving R310 cache untouched. Same runner/source/title SHA, `VICTORY_SHOT_AT=2`, `MB=96`, `MAX=1`. Owner process_session `a816fcaf2c82b1998c31e583513372faa952ca87fa82ddafb9d8a80e33b25396`, title PID13496, UTC 19:08:16.214–19:11:45.291, natural exit0 and verified_stop. Its private shot folder `shot-2431-190945` has `events.txt` hash `EABDB066C21E4022B34010DBBD81C8ADF7032A121E2F3581DD879879C31EBF0F` and 452 snapshot PNGs, **but the `done` marker and `info.txt` are absent after the process exited. The R311 shot is INCOMPLETE**; do not use as a successful stage-level diagnostic or warm-cache win. Its recorded first world-frame offset also differs (frame2431 vs2880) and the captured event count differs.

## Original source semantics and exact events

Legacy source `crates/victory-gpu/src/pipeline.rs:591-618` logs a `DROPPED` event when a title draw/dispatch fails to obtain a host pipeline. Source `pipeline/make.rs:135-182` decodes pending stages. `pipeline/make.rs:187-220` has per-frame wait budget default 500 ms and queues pending pipelines on first use. These logged reason labels reflect queue state *at observation time*; the worker can finish immediately afterward, and a dropped event does not by itself establish scene-critical output loss. No arbitrary shader identities are exposed by this verifier.

Original `tools/r312-shot-drop-events.ps1`, SHA-256
`E74964BF9068D38FE10D2BD36F3820361ABEF6BE734DD94DC9C03A65DF466DB5`, checks owner file SHA before read, in-memory SHA, strict UTF-8, exact tab-separated five-column monotonic event numbers and allowlisted drop reasons, post-read SHA. It prints only aggregate counts. Test source `tests/r312-shot-drop-events-tests.ps1` SHA256 `1004C9F21F5AD1367E1B433BDDD62701B0D6FB02E78D3E3A31C78FAEED0B955F`. RED missing implementation exit1 receipt `305d99901410cb9a22599aba`. First implementation's synthetic negative exposed a test-generation defect `R312_NEGATIVE_ACCEPTED`, exit1 receipt `12ec7002edc6a947bc30b6e8`. Corrected the PowerShell `-replace` precedence and generated a genuinely mutated duplicate-sequence negative; GREEN positive 1, negative5 exit0 receipt `7acce94c7cef3350a627edd6`. No checks were weakened or removed. All three latest receipts verified Ed25519 and later exact replay receipts separately checked. Windows CI runs synthetic controls only, not game/title data.

### Exact owner private read-only replay

```powershell
powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tests\r312-shot-drop-events-tests.ps1
powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\r312-shot-drop-events.ps1 -InputPath 'D:\Projects\NEPTUNE\investigation\R310-OWNER-SHOT-20261204\shot\shot-2880-190219\events.txt' -ExpectedSha256 88FD8A2DE481479FFBEA5DBF05FB9073C3DE54F2A54332CD267A966ED33C6B12
```

Owner R310 output (signed native receipt `d7602ac1945b90c3dbb8ba83`, independently verified signature valid):

```text
R312_ROWS=6265
R312_DROPPED_TOTAL=3917
R312_DROPPED_QUEUED_FIRST_USE=3699
R312_DROPPED_BUILDER_CLAIMED=74
R312_DROPPED_RT_BUILDER_OFF=143
R312_DROPPED_REFUSED=1
R312_FIRST_DROP_EVENT=69
R312_PRESENT_EVENTS=1
R312_EXACT_BYTES_AND_SOURCE_REASON_PASS
```

R311 private `events.txt` exact replay hash `EABDB066C21E4022B34010DBBD81C8ADF7032A121E2F3581DD879879C31EBF0F`, parser signed receipt `eaa78d9342f7f53f416c69f3`:

```text
R312_ROWS=9172
R312_DROPPED_TOTAL=4727
R312_DROPPED_QUEUED_FIRST_USE=4012
R312_DROPPED_BUILDER_CLAIMED=21
R312_DROPPED_RT_BUILDER_OFF=691
R312_DROPPED_REFUSED=3
R312_FIRST_DROP_EVENT=2633
R312_PRESENT_EVENTS=1
R312_EXACT_BYTES_AND_SOURCE_REASON_PASS
```

The R311 event file parses successfully but its enclosing shot lacks a completion marker. **A parsed event log is not proof of a complete shot.** A single differently aligned frame and non-matching event totals cannot establish that warm cache improved or harmed speed. Do not interpret total drops as full-run totals; these are shot-scoped.

## Repro, rollback, acceptance

R310 script: owner-private `D:\Projects\NEPTUNE\investigation\R310-OWNER-SHOT.ps1` pinned SHA256 `3A7B33AEBD5B3B42F01DAF5C7FAA8D7F2F9F8E78FD9D92A5BDABBD40B5777129`. R311 private launcher SHA256 `96E44EB1AA3B3C3FFB63884E7A738E2C66A8A56529E1DEE2D1D445C9C8FF0701`. Both were actually run on owner machine and naturally exited0. Don't rerun without observing process ownership, disk/memory guards and output absence; no process force kill.

DIVERGENCE STATUS: UNKNOWN
EVENT: first missing scene-critical GPU render pass/pipeline
SUBSYSTEM: pipeline worker readiness / per-pass resource -> output backbuffer
EXPECTED: correct authored scene where trusted oracle available, unknown here
ACTUAL: R310 had 20 nonblack intermediate textures and 3917 dropped draw/dispatch ops, whereas previous separate R308 full final readback was all black
FIRST DIFFERENCE: UNKNOWN, cross-run observation only
REGRESSION TEST: tests/r312-shot-drop-events-tests.ps1
ARTIFACT: exact owner-private R310/R311 metadata and hashes above, no private files uploaded

PASS: source-bound event parser 1 positive, 5 negative; exact owner readbacks; 2 native game processes naturally exited; R310 completed frame shot.
FAIL: R311 stage snapshot completion marker absent.
UNKNOWN: first broken scene-critical pipeline or copy, gameplay pixels / game FPS / parity.
NOT TESTED: controlled matched warm-cache performance, actual gameplay.
Production READY: BLOCKED.
ETA: UNKNOWN.

**NEXT SAFE ACTION:** capture a completed, bounded warm-cache VICTORY_SHOT on a frame with comparable world draw counts, verify its `done` receipt and match event windows, then compare pipeline readiness and actual per-pass pixel outputs. Do not enable shader-precompile fast paths, FPSGen, F1 HUD or optimize until exact scene correctness is understood.

Rollback: revert only R312 squash commit after readback; preserve prior R50, GAME, legacy `dev`, `github-workspace`, and private owner evidence unchanged.
