# R302 — Owner native GPU and DStorage failure boundary

Date: 2026-12-03 (Asia/Bangkok)
Phase: INVESTIGATION / scoped diagnostic integration
Destination: NEPTUNEEDER/NEPTUNE; default main
Initial exact main: 9a918326b921547e492012d851e4f5ed7930697c757f91a60a0b8f7c33bc895a
Owner native legacy source HEAD: a4d6749a553b1213c7818ca84860781833122ae7
Owner device: Windows x64, RTX 4060 (10de:2882)
No new title execution in R302; R301 owner launch is an earlier observation.

## Ground truth and first boundary

R301 had already launched historical 9-crate Victory-derived victory.exe
under --execute, observed a live native process and an FPSBox over a black
client area. Two private captures 118.662 seconds apart had zero changed
RGB pixels outside the HUD. Survival did NOT prove guest RIP, successful
DXGI Present or game FPS.

Read owner-private stderr only, not game memory, and compare against the
preserved legacy source. Raw stderr 24,888 bytes, 52 lines, SHA-256:
6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D.
No raw stderr, game strings, guest addresses, shaders, caches or PNGs
are checked into GitHub.

A missing data-path precondition is confirmed: in legacy
crates/victory-hle/src/modules/dstorage.rs, bcpack_tables() calls
load_bcpack_tables() through OnceLock. The latter requires a nonempty
VICTORY_BCPACK_TABLES_PATH and validates a separately provided file.
The exact warning emitted in the owner run corresponds to the
missing-path branch which returns E_NOTIMPL. The specific guest API
return was NOT independently captured. No BCPack texture decode success
or downstream frame effect is proved.

Other observations MUST NOT be promoted to a cause:
* legacy crates/victory-gpu/src/device.rs slots 0x1c8 and 0x218 emit
  E_NOTIMPL, but the source states a fallback to create_stream exists.
  Whether fallback output is correct here remains UNKNOWN.
* legacy descriptor/host.rs selects a 1,000,000-view host cap and clamps
  out-of-range shader indices to the null slot. A warning for 1,245,184
  requested views is not itself proof of an out-of-bounds GPU access.
* 14 texture reuploads suggest data changed after upload; which bytes
  or draws were affected is UNKNOWN.
* 2 host policy denials occurred; no policy was bypassed or widened.
* The original queue.rs has guest Present entry and host.present, but
  no per-frame success/failure witness in the private stderr.

## R302 new code and raw RED/GREEN

Original bounded PowerShell 5.1 classifier:
tools/r302-victory-faults.ps1
Original synthetic controls:
tests/r302-victory-faults.ps1

- Test-first 60ec152e: missing implementation RED exit1.
- Implementation ad104c5e: SHA-256 pin before/read-back; hash exact byte
  array parsed, strict UTF-8, reject NUL and unknown escape sequences,
  strip only ANSI SGR, cap input at 1 MiB, never output private lines.
- Test-first aaa617a7: forged logger prefix was incorrectly accepted.
  RED exit1 R302_FORGED_LOGGER_PREFIX_ACCEPTED.
- Fix 7c9df957: anchor all five warning classes to structured UTC
  timestamp, WARN severity and exact module prefix.
  GREEN Windows PowerShell 5.1 exit0, original six negatives plus
  forged-prefix negative and synthetic positive.
- CI integration uses the existing publication-policy/windows-native
  workflow, mandatory Windows PowerShell 5.1 execution, and four
  source-policy deletion mutants. Owner source-policy SelfTest and
  RepoRoot both observed exit0.

A replay of exactly the same privately SHA-pinned owner stderr returned:
R302_PSO_FALLBACK_WARNINGS=29
R302_DESCRIPTOR_CAP_WARNINGS=1
R302_TEXTURE_REFRESH_WARNINGS=14
R302_HOST_POLICY_WARNINGS=2
R302_BCPACK_TABLES_UNAVAILABLE=1
R302_DATA_PATH_STATUS=BLOCKED
R302_GUEST_PRESENT_STATUS=UNKNOWN

The classifier's PASS means authenticated-input digest checks and
deterministic category extraction succeeded. It does NOT authenticate
the original log producer or prove gaming compatibility. These warning
counts are sparse, log-level dependent, NOT total PSO/DStorage requests.

## Reference and legal boundary

Inspected owner-local ref/VIctory, ref/ReVIctory, ref/foxhound,
legacy github-workspace and dev (read-only). Some forks track a
77,982-byte bcpack-tables.bin; pristine local VIctory and legacy
github-workspace do not have that file. The forks' file digests were
identical but Git history alone cannot grant copyright or redistribution
rights. Historical docs/asset-policy.md in the legacy checkout
explicitly excludes BCPack table data from NEPTUNE source and releases;
original codec source is separate. No table file was used, copied,
committed, downloaded, decoded or passed into the runtime by R302.

Official public Xbox GDK notes identify BCPack as a console DirectStorage
BCn decompression mode, but provide no license for any fork's constant
tables:
https://learn.microsoft.com/en-us/xbox/gdk/docs/features/console/storage/directstorage/directstorage-overview

## Reproduce on Windows

    powershell.exe -NoLogo -NoProfile -NonInteractive -File ./tests/r302-victory-faults.ps1
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

The owner-private read-only replay requires an independently verified
expected raw stderr SHA-256, kept out of public CI:

    powershell.exe -NoLogo -NoProfile -NonInteractive -File ./tools/r302-victory-faults.ps1 -LogPath <owner-private-stderr> -ExpectedLogSha256 <verified-digest>

## Divergence record

DIVERGENCE STATUS: BLOCKED
EVENT: 2026-12-02T23:01:41.986Z owner stderr warning
SUBSYSTEM: DirectStorage BCPack decode admission
EXPECTED: a valid supported BCPack request should decode using a legally
 supplied and validated table set; no byte oracle exists for this title
ACTUAL: required table variable unset; inspected runtime branch returns
 E_NOTIMPL; guest-return trace absent
FIRST DIFFERENCE: load_bcpack_tables -> missing environment variable
REPRO COMMAND: owner-private R302 classifier with expected stderr hash
ARTIFACT: owner-private stderr, digest above
REGRESSION TEST: tests/r302-victory-faults.ps1 synthetic positive/negatives

## Remaining gates, rollback and ETA

Native owner window: PASS (R301). R302 log classification: PASS.
One BCPack data path: BLOCKED. Root cause of all-black content: UNKNOWN.
Actual guest graphics parity, measurable game FPS, gameplay and title
long soak: NOT TESTED. Production release: BLOCKED. Finish date: UNKNOWN.
No requirement for human Independent review is introduced.

Rollback: revert only resulting R302 squash commit on a fresh integration
branch and rerun both exact-head CI jobs. Leave R50, GAME, ref, dev,
historical checkout, private logs and existing releases unchanged.
Next safe action: obtain one bounded owner-local actual DStorage request
completion/return and DXGI Present event witness from source-backed
instrumentation, without publishing or executing unlicensed table data.
