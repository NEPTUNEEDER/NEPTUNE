# R302 — owner title GPU warning first difference

Date: 2026-12-03
Phase: INVESTIGATION / INTEGRATION
Repository: NEPTUNEEDER/NEPTUNE
Target: Windows x86-64 / PowerShell 5.1 + hosted Windows CI
Upstream source under investigation: owner-local legacy Victory-derived
NEPTUNE checkout HEAD a4d6749a553b1213c7818ca84860781833122ae7.
The public GitHub main crate is the small original neptune-pe, NOT this
historical full renderer.

## Reason

R301 observed a native title window and a surviving process for
206.129 seconds, but two owner-only 1818x993 window captures taken
118.662 seconds apart had zero changed RGB pixels outside the HUD mask.
That is evidence of no visible scene progress, NOT proof of absent
DXGI Presents or the cause of black output.

This milestone checks the first concrete warning categories in the
original owner's exact native stderr transcript. It does not copy or
publish title bytes, pointers, shader code, image data, or the log.

## Source inspection

The historical victory-gpu/src/device.rs at the pinned source HEAD
maps console device method slots 0x1c8 and 0x218 to unknown_pipeline.
That method writes a null COM output pointer, returns E_NOTIMPL, and
logs only early and power-of-two calls. This matters: warning record
counts are NOT total call counts.

The same historical source documents a possible fallback to
pipeline::create_stream. Another earlier workload reportedly built
pipelines on that fallback. Hence E_NOTIMPL at the two slots, even when
observed here, is NOT sufficient to prove that this particular game's
later frame has no valid pipeline. Never fake S_OK with a null object.

A distinct victory-hle/src/modules/dstorage.rs warning reports BCPack
table unavailability. Its real effect on this workload is UNKNOWN.
Do not import unlicensed BCPack tables or private decompression data.

## Owner-private observed R301 stderr and R302 classification

Original private log:
    D:\Projects\NEPTUNE\investigation\R297-EXEC-STDERR.private.log

Bytes: 24,888
SHA256:
    6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D

The new original read-only PowerShell classifier accepts that path and
mandatory digest. It separately verifies on-disk preimage, hashes the
exact byte array parsed, validates strict UTF-8, strips ANSI colors,
requires recognized UTC timestamps, bounds source size and line count,
and checks the disk hash again before printing any success marker.

Owner output (Windows PowerShell 5.1; exit 0):
    R302_PIPELINE_SLOT_0218_WARNINGS=13
    R302_PIPELINE_SLOT_01C8_WARNINGS=16
    R302_BCPACK_WARNINGS=1
    R302_FIRST_PIPELINE_TO_BCPACK_MS=16119
    R302_BLACK_FRAME_CAUSE=UNKNOWN
    R302_PRESENT_ROWS=NOT_TESTED
    R302_WARNINGS_AUDIT_PASS

16,119 milliseconds is the difference between log timestamps of the
first recognized warnings, NOT measured GPU wait, frame time, latency
or evidence that BCPack caused the black scene.
The 29 pipeline records are throttled warning lines, NOT 29 completed
or failed PSO creations and NOT all pipeline method invocations.

Owner audit stdout SHA256:
    F36E4BE754047D470F0CD87A1E4DAC366C508C16E2384795D2C6A3BC8D2EF27B

## Reproduction

Original synthetic tests, no GAME or Victory source required:

    powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tests\r302-title-warning-audit.ps1 -RepoRoot .

Only on the authorized owner's machine against the private unchanged log:

    powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\r302-title-warning-audit.ps1 -LogPath 'D:\Projects\NEPTUNE\investigation\R297-EXEC-STDERR.private.log' -ExpectedLogSha256 6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D

No title process is launched, queried or terminated by this tool.
Success means bounded byte-identity and warning classification ONLY.

## Test-first evidence

RED: synthetic test script on owner Windows PowerShell 5.1 exited 1
with R302_IMPLEMENTATION_MISSING before the audit tool existed.

First GREEN attempt: syntax, synthetic positive and six negatives
passed, then fixture creation failed because nul.txt is a reserved
Windows device name. Renamed the independent negative fixture to
embedded-nul.txt; this was a TEST defect, not a runtime GPU fix.

Final owner local PS5.1:
    R302_SYNTHETIC_POSITIVE_PASS
    R302_SYNTHETIC_NEGATIVES_PASS cases=8
    R302_WARNING_CONTRACT_PASS
    exit 0

Tests reject: wrong digest, missing file, zero bytes, unknown GPU
method slot, malformed timestamp, no relevant event, embedded NUL,
invalid UTF-8. The code cannot prove the log's external provenance
merely from its digest. The hosted required windows-native CI job directly runs the R302
synthetic tests on the exact PR head. The existing source-policy.ps1
baseline was preserved unchanged: its internal negative-test fixture
cannot be expanded with an extra required step without also updating
that fixture. The required native job is the execution gate here.

Final owner selftest stdout SHA256:
    D2F1D426DBA621D97A2F02ABE0DF11432BFBB951851A260B6571C72C2C6A59CC

## Attempted physical Present capture

An already running external victory.exe PID 15476, different executable
SHA256 CF701EA83B4D99E2E0075B92D100285F243D9C2E2EA05572170B42A59DF38DE9,
was observed with a game command and a foreground window. It was not
started by this R302 task. Before a bounded PresentMon 2.5.1 capture
could validate its exact process identity, Get-Process reported that
the PID no longer existed. PresentMon did NOT run and no frame CSV was
created. The failure was fail-closed, without force termination,
relaunch or touching external process ownership.

The known R297 runner SHA256 DE460C1F... differs from that external
runner. The processes/logs must not be conflated.

An R302 repeat-launch script was prepared privately with fresh output
names and exact original SHA pins, but was NOT run because a different
victory.exe appeared. No game file was altered.

## Verdict

R301 physical black window: FAIL for observed scene progress
R302 synthetic warning classifier: PASS on owner WinPS5.1
R302 private log classification: PASS on pinned bytes
PresentMon captured frame rows: NOT TESTED
Causal GPU first failure: UNKNOWN
Gameplay, renderer FPS and GPU title soak: NOT TESTED
Production release: BLOCKED
Completion date: UNKNOWN

## Rollback

Revert only this original tool/test/CI/docs PR on a new integration
branch, then rerun required CI. Keep owner R50, GAME, ref, dev,
all legacy worktrees and private evidence. Do not force push main
or redistribute historical Victory source.

## Next safe action

Capture real PresentMon frame-event rows for a verified, already
running, authorized title process and compare Present cadence with
the unchanged black client area. If the process is absent or ETW
permission is denied, report BLOCKED rather than invent FPS.
