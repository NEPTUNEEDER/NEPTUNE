# R307 — native PresentMon and 120-sample process evidence

Date: 2026-12-04 Asia/Bangkok
Phase: INVESTIGATION / INTEGRATION
Repository: NEPTUNEEDER/NEPTUNE
Source base: main 2bbc8cc9d38bab38d6e4abc3c7fdcfc9b5ad1fe6a139b0bd2712a9345bef0c80
Owner-only execution source: legacy Victory workspace a4d6749a553b1213c7818ca84860781833122ae7

## Boundary

The owner Windows x64 host had an already-running `victory.exe` process,
PID 3252, start UTC 2026-12-03T18:07:00.2850431Z, launched with
`--execute`. This investigation **did not launch or terminate** it.
Native executable SHA-256:
`DE460C1F561D644FC45B01C5AE356B641CC1A2A3E01332A27589B588AC2709C3`.
This is the historical nine-crate Victory-derived executable; it is NOT
the small original `neptune-pe` currently on public main.

The owner-private PresentMon CSV was already captured from this process.
Its bytes remain exclusively on the owner machine:

- File: `D:\Projects\NEPTUNE\investigation\R306-GUEST-PRESENTMON-3252.private.csv`
- Size: 105667 bytes
- SHA-256: `9BEC8007A45366F7658528EF1FA95CB0CC829578283A6C14DA242C73C2B6D19B`
- Application: victory.exe; PID: 3252
- Present runtime: DXGI
- Swapchains: 1
- Present mode: Hardware Composed: Independent Flip
- Valid presentation intervals: 357
- Mean: 33.332 ms; nearest-rank p50: 33.331 ms; p95: 33.877 ms; p99: 34.433 ms
- Minimum: 31.764 ms; maximum: 34.606 ms
- Reciprocal of mean interval: 30.001 Hz, **not** verified native game-render FPS

The separate already-collected owner process CSV has SHA-256
`9310575884910B3B813084F0804DC0770A677703D554CAC15DCE9BC4048B99C1`.
It contains 120 samples spanning 119984 ms. During this sampled interval:
private bytes grew by 90112 and working set grew by 196608 bytes.
This proves survival within the observation window only; it does not prove
absence of leaks under an unbounded soak.

Two already-captured nonforeground PrintWindow PNGs had SHA-256s
`59C3CCB78BB099F8F46D48E42752ABBE441B7B20FFF7A5DDBDF62ACD9FB9A32A`
and
`8E35EE0F166D4EE212D71F8656FCCB99898F5330CAA10FC8A5C57CCA7A25A631`.
Read-only local comparison reported 1718874 examined non-HUD pixels,
zero changed, both captures uniformly black in the examined region.
PrintWindow of an offscreen/nonforeground D3D window may omit GPU content.
This cannot establish what the physical monitor actually showed.

## Original verifier

`tools/r307-presentmon-evidence.ps1` uses Windows PowerShell 5.1,
no third-party library, no guest execution and no filesystem mutation.
It requires an expected input SHA-256, absolute CSV path and target PID.
It validates bounds, strict UTF-8, required unique columns, target process
identity, DXGI runtime, one hexadecimal swapchain address per row, and finite
positive presentation intervals. It accepts NA only by excluding that
individual interval, never by synthesizing a frame.
It reports nearest-rank percentiles and reciprocal mean interval.

Original script SHA-256:
`0b64f2e4c6c1e2f11d1bec6afafc140baf4adfedf9f04aafbdf20bad8eab83d1`.

Owner-native execution:

```powershell
powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\r307-presentmon-evidence.ps1 -SelfTest

powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\r307-presentmon-evidence.ps1 `
    -InputPath 'D:\Projects\NEPTUNE\investigation\R306-GUEST-PRESENTMON-3252.private.csv' `
    -ExpectedSha256 '9BEC8007A45366F7658528EF1FA95CB0CC829578283A6C14DA242C73C2B6D19B' `
    -TargetPid 3252
```

- Synthetic positive: PASS.
- Nine synthetic negatives (PID, NaN, negative/zero, invalid address,
  process mismatch, non-DXGI, missing samples and duplicate header): PASS.
- Actual owner CSV readback SHA-pinned and parsed: PASS.
- Forged zero SHA-256: rejected, exit code 1.
- Tool receipt IDs: `7b0a59fc73dd6b2c8f7b643e` (selftest),
  `0b65d83e7e753bbccb487cc0` (owner CSV),
  `017073d2e95be05c46d66a7d` (rejected wrong hash).
  Each independently returned `signature_valid=true`.
- Owner local source-policy selftest and RepoRoot PASS, `git diff --check` PASS.
- The GitHub `windows-native` job executes only `-SelfTest`. It does not
  access the owner's CSV, executable, assets, monitor or GPU.

## Divergence

DIVERGENCE STATUS: UNKNOWN
EVENT: first actual scene draw versus presented swapchain content
SUBSYSTEM: legacy GPU pipeline and frame presentation
EXPECTED: authored title scene produces nonzero changing visible pixels
ACTUAL: 357 observed DXGI Present intervals; offscreen PrintWindow captures
  contain only black pixels outside HUD
FIRST DIFFERENCE: UNKNOWN (guest GPU command stream and real swapchain
  backbuffer bytes not independently correlated)
REPRO COMMAND: PowerShell read-only verifier above
ARTIFACT: owner-private CSVs, PNGs, stderr, all SHA-256-bound above
REGRESSION TEST: R307 synthetic PresentMon selftest, 9 negatives

The legacy device's methods at slots 0x1c8 and 0x218 return E_NOTIMPL
and log throttled unknown-pipeline warnings. Original source commentary
claims normal creation later supplies the pipeline. These warnings alone
are NOT a demonstrated black-frame cause. No protected GAME content,
derived shader binaries, caches or owner-private logs are published.

## Outcome and rollback

PASS: owner process identity; 357 DXGI Present intervals; 120 process
samples; original verifier synthetic positives and nine negatives;
owner hash-pinned replay and hash-mismatch rejection.

FAIL: not established for scene output from PrintWindow alone.
UNKNOWN: actual visible scene, guest RIP and first bad graphics operation.
NOT TESTED: genuine playable title, native gameplay FPS, owner F1 HUD
integration, real title shader-precompile performance, release readiness.
Completion ETA: UNKNOWN.

Rollback: revert R307 commits only after checking exact main head,
without force-push. Keep GAME, R50, ref, legacy Victory checkout, the
owner-private evidence and unrelated branches untouched.

Next safe action: obtain first owner-redacted title GPU draw/PSO
creation plus exact DXGI Present/backbuffer evidence from the same
process interval, without forcing a second title launch.
