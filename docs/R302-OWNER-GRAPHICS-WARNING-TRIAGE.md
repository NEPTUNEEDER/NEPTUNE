# R302 — First logged graphics gaps in the owner physical title run

Date: 2026-12-03 (Asia/Bangkok)
Phase: INVESTIGATION, not a playable release
Repository: NEPTUNEEDER/NEPTUNE; parent checkpoint R301
Owner target: DESKTOP-VI6B955, Windows x86-64, historical 9-crate
Victory-derived runtime at source HEAD
`a4d6749a553b1213c7818ca84860781833122ae7`.

## Evidence identity and scope

R297's existing owner-authorized `--execute` launch produced a real
Win32 process and a black client area, with R301 physical images and
pixel-level comparison. The previous R301 report did not have
read access to stderr while the process was live.

The original owner-private stderr later became readable. It was
inspected without uploading its raw text, guest addresses, captured
buffers, title filenames or images.

```text
OWNER_LOG=investigation/R297-EXEC-STDERR.private.log
SIZE_BYTES=24888
SHA256=6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D
SOURCE_DEVICE_SHA256=8ACFB0FE310FACBD07A223D053C99D98C1E58E05F6F3D6A3561E9D8DA05D939F
SOURCE_DESCRIPTOR_HOST_SHA256=084FC7403ADAA963C38C772F4923B41A015F209E6678D01DCCC91ED19C4CB7CC
SOURCE_GPU_QUEUE_SHA256=B65500A94D7A3F82EF1611730F13938DBBE288AD90ED2DEF07D709E5FFBE11D1
```

Current-main `neptune-pe` is still a bounded original
PE32+/Win64 fixture runtime; these historical source paths are
owner-local and not part of main:
`crates/victory-gpu/src/device.rs`,
`crates/victory-gpu/src/descriptor/host.rs`,
`crates/victory-gpu/src/queue.rs`,
`apps/victory/src/run.rs`.

## Read-only log classifier implemented

`tools/r302-graphics-log-triage.ps1` uses PowerShell 5.1 and original
code. It pins the SHA-256 of the **exact byte array parsed**, rejects
invalid UTF-8, paths that are not absolute, non-.log extensions,
reparse files, missing inputs and logs larger than 2 MiB, then
rechecks the file hash after reading. It emits only known categorical
counters, without copying raw memory addresses or guest inputs.

```powershell
powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\r302-graphics-log-triage.ps1 `
  -InputFile 'D:\Projects\NEPTUNE\investigation\R297-EXEC-STDERR.private.log' `
  -ExpectedSha256 '6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D'
```

Original owner-machine observations, exit code 0:

```text
R302_LOG_ADMISSION_PASS
R302_WARNINGS=51
R302_GPU_PIPELINE_UNSUPPORTED=29
R302_PIPELINE_SLOT_0X218=13
R302_PIPELINE_SLOT_0X1C8=16
R302_DESCRIPTOR_CAPPED=1
R302_BCPACK_MISSING=1
R302_CONSOLE_OPCODE_EMULATED=4
R302_HOST_POLICY_DLL_REFUSED=2
R302_FIRST_GPU_GAP=PIPELINE_UNSUPPORTED
R302_TITLE_PRESENT_VERDICT=NOT_TESTED
```

A single 24,888-byte warning log is NOT a count of every runtime call.
The 29 pipeline log lines include exponential sampling of repeated
calls; the observed number of calls is potentially much larger.
Do not interpret the summary counts as distinct PSOs or unsuccessful
fallback attempts.

Owner-local test-first RED returned
`R302_RED_ANALYZER_ABSENT`, exit 1, signed receipt
`ef6c91a52ac322c55a3daa9e`.
After writing the analyzer, an identical test request initially returned
the **deduplicated previous RED result**: fresh execution required the
documented `execution_nonce`, not a code change.
Fresh synthetic GREEN returned:
`R302_SYNTHETIC_POSITIVE_PASS`,
`R302_NEGATIVE_CASES_PASS count=6`, exit 0,
signed receipt `bf767cebec8413818179a59c`.
Fresh real-log replay exit 0, receipt
`71dfa9ff16d8dedf746b49de`.
All three selected coding action receipts were independently checked:
`signature_valid=true` and `ok=true`.
GitHub CI tests synthetic data only, NEVER private title logs.

## Source interpretation (hypotheses are not causes)

1. The first *logged* GPU gap is a call to an unimplemented
   console pipeline creation method, vtable byte offset `0x218`
   (followed by `0x1c8`). BUT exact historical source
   `device.rs:349-362` states the title retries with ordinary
   `create_stream` and that previous runs created mesh/pixel
   pipelines by this fallback. These warnings **alone do not prove**
   missing final pipelines or the black-frame root cause.
   The function returns `E_NOTIMPL` and clears the output pointer;
   faking `S_OK` would risk handing back an invalid object.

2. `descriptor/host.rs:1098-1149` has `DYNAMIC=1<<18`
   (262,144 reserved dynamic slots). The observed title heap
   requested 1,245,184 entries, but the host heap cap was
   1,000,000. The source calculates
   `fitted = null - extra = 999,999 - 262,144 = 737,855`
   and maps out-of-range title accesses to a null descriptor.
   This is a **known semantic coverage gap** for indices above
   `737,854` if the title actually uses them; logging the
   allocation request does not prove which out-of-range indices
   were read by a draw.

3. The DirectStorage log explicitly states BCPack requests failed
   because required tables were not configured. This is a
   real service failure, not measured throughput. Proprietary or
   leaked BCPack tables are NOT acquired, bundled or published.
   Exact asset impact remains UNKNOWN.

4. Four logged console instruction fallback categories indicate
   actual runtime CPU emulation paths during title execution.
   These do not establish a correctly executed title frame.

5. `queue.rs:1299-1427` advances its internal FRAMES counter
   in `present_now` before the conditional path which resolves
   a host resource and calls `host.present`; the function
   returns `S_OK` even when that condition does not hold.
   Thus a counting HUD/frame event is not sufficient evidence
   of successful host presentation. Verify successful
   resource lookup, attempted host Present, return value and
   independently measured DXGI events before FPS claims.

The FIRST GPU gap is first only in this WARN log, not the first
incorrect GPU event compared against a valid Xbox oracle. It is
possible that the actual first failure happened earlier and
was not logged at WARN level.

## Differential and missing proof

```text
DIVERGENCE STATUS: UNKNOWN
EVENT: R297 log first GPU warning, 2026-12-02T23:01:25.867Z
SUBSYSTEM: console PSO + descriptor translation
EXPECTED: valid pipeline and shader-visible descriptor semantics
ACTUAL: method returns E_NOTIMPL with documented fallback;
        host heap truncates guest descriptor coverage
FIRST DIFFERENCE: exact first wrong GPU event UNKNOWN
REPRO COMMAND: PowerShell analyzer above
ARTIFACT: owner-private WARN log (SHA-256 above)
REGRESSION TEST: tests/r302-graphics-log-triage.ps1
```

No authorized reference trace has been aligned to the host call
sequence. FPS and visual gameplay remain NOT TESTED. R301's black
client-area differential remains FAIL for the captured pixels.

The user-provided `ref/mr Hydrate notes{,A1,A2}` and
`Victory-Diagnostics-Windows/Victory Diagnostics` were inventoried
and consulted as external/secondary investigation material.
The latter contains a separately licensed PresentMon 2.5.1 binary;
native policy refused an attempted stat/hash of that executable with
`hash_byte_budget`. **No alternate tool was used to bypass it**.
No user-provided notes/GDK/BCPack leaks were copied into the repository.

## Reproduction, validation, rollback

```powershell
powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tests\r302-graphics-log-triage.ps1
```

The synthetic test creates one original positive fixture and rejects
six negatives (wrong SHA-256, missing file, wrong extension, invalid
UTF-8, oversized file, mutated bytes after pinning). The native CI
must additionally run Rust formatting, Clippy, workspace tests,
native executable build and all earlier source-policy gates.

Rollback: revert only the R302 PR's commits; preserve the R50
checkpoint, `D:\Projects\NEPTUNE\GAME`, `ref`, `dev`,
legacy Victory executable and all owner-private evidence.

NEXT SAFE ACTION: collect *authorized, redacted, first real host
Present attempt* with resource mapping and HRESULT, or a real
per-process DXGI Present trace, before changing shader precompile,
device vtables or descriptor allocation policy.
Production readiness: BLOCKED. Gameplay / title FPS: NOT TESTED.
Completion ETA: UNKNOWN.
