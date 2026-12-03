# R302 — Owner black-frame first-hop warning classification

Date: 2026-12-03 (Thailand)
Phase: INVESTIGATION / original read-only diagnostic
Baseline main: `9a918326b921547e492012d851e4f5ed7930697c757f91a60a0b8f7c33bc895a`
Target: Windows x64, owner RTX 4060
Owner source: `D:\Projects\NEPTUNE\github-workspace`, historical `a4d6749a`.
Protected: GAME, R50, ref, dev and private evidence. No changes to these paths.

## Why this work exists

R301 reported a real Victory-derived native `--execute` run with a
black client area and an independently sampled 206.129-second live
process. Its HUD value is NOT title FPS.

A fresh read of the preserved owner-only `R297-EXEC-STDERR.private.log`
made the first actual runtime warnings available for classification.
`victory.exe` was not running when inspected in this session.
The owner-private log remains outside GitHub; no program, game,
shader or proprietary source bytes were copied into this repository.

## Source-bound observer

`tools/r302-blackframe-first-hop.ps1` accepts a source file, exact
independently supplied expected SHA-256 and fails closed on:
absent/oversize/reparse input, hash mismatch, a different in-memory byte
snapshot, invalid UTF-8, a changed file during read, malformed fields,
contradictory descriptor counts or unknown warning classes.

It removes terminal ANSI color metadata and prints only fixed bounded
warning class counts, slot numbers and the first warning timestamp.
It does not execute the log as commands or show title paths, GPU
addresses, pipeline blobs, game data, or shaders.
This is a diagnostic classifier, not GPU command translation.

## Test-first owner Windows evidence

RED commit `31c20e18f3c251215a4ca9166165db5f53f2249cd13dcf19dbc3bbf03f562245`.
Owner PowerShell 5.1 test file SHA256
`C1892D87F2D12CF1C25B7AD403C0B118CE6838BFFE9A0ACC88348A3DA94ADB46`:
exit 1, missing `Assert-R302Triage`. Receipt `3d0b1d32601474c765b0a3ed`.

GREEN commit `4e4379176dd25c8199320e62876fbd1ce73d5dbd281a9dd601dc493b975b2159`.
Owner test file SHA256
`17D6D0CA6F39E8A8C44382C501CFF886A1C6876955604012BB618E232FB1391C`:
exit 0, `R302_SYNTHETIC_POSITIVE_PASS`,
`R302_SYNTHETIC_NEGATIVES_PASS cases=6`.
Receipt `a912ef9e9faa3b753b883c6d`.

The same GREEN artifact read owner-private log SHA256
`6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D`;
exit 0, receipt `0b2cda103a7af4a9f508c855`:

```text
R302_WARNINGS=51
R302_PSO_UNIMPLEMENTED=29 SLOTS=0x1c8,0x218
R302_DESCRIPTOR_CAPPED=1 REQUEST=1245184 HOST_LIMIT=1000000
R302_BCPACK_UNAVAILABLE=1
R302_TEXTURE_REUPLOAD=14
R302_HOST_POLICY_REFUSAL=2
R302_CPU_INSTRUCTION_EMULATION=4
R302_FIRST_WARNING_UTC=2026-12-02T23:01:24.309931Z
R302_GUEST_RIP=UNKNOWN
R302_GAMEPLAY_FPS=NOT_TESTED
R302_FIRST_HOP_CLASSIFICATION_PASS
```

The 51 known native warning records sum to exactly:
29 pipeline creation warnings + 1 view heap cap + 1 missing BCPack
+ 14 texture reuploads + 2 host DLL policy denials
+ 4 CPU instruction emulation reports.

## GPU source correlation

In historical owner source `crates/victory-gpu/src/device.rs`
lines 349–362, pipeline slots `0x1c8` and `0x218`
are implemented as `E_NOTIMPL` returning null; source comments
claim fallback to `create_stream` and cite previously observed
pipelines. This is code inspection, NOT independent proof of current
gameplay or proof that these warnings caused the black frame.

In `crates/victory-gpu/src/descriptor/host.rs` lines 1038–1084,
the loader tests a 2^21 shader-visible host heap; otherwise picks
the portable ~1,000,000-view bound. Lines 1141–1149 explicitly
truncate requests that do not fit and let out-of-range reads
hit a null slot. The current owner warning requests 1,245,184.
Whether the truncated slots are used by the black scene is UNKNOWN.

In `crates/victory-hle/src/modules/dstorage.rs` lines 1113–1138,
BCPack requests fail closed unless `VICTORY_BCPACK_TABLES_PATH`
names an independently authorized, valid local table file.
This owner's log shows the path was unset. The inherited table
provenance remains unresolved as described in the preserved
historical `docs/R90-BCPACK-PROVENANCE.md`.
Do NOT restore bundled table bytes from Git history or publish
the file under a different license.

Microsoft Direct3D 12 documents hardware-dependent shader-visible
heap capacity and possible GPU idle waits on heap switching. A
single title-side descriptor count is not an FPS measurement.

## Unsuccessful separate physical heap-size experiment

The owner wrote original scratch source
`D:\Projects\NEPTUNE\investigation\R302-D3D12-DESCRIPTOR-CAPACITY.cpp`
(SHA256 `7F379044872C1D24BA3C00EB438ED0E8CA0298CBDCCE83C325A3AF4D4621BE87`)
to compare actual RTX 4060 heap admissions at counts
1,000,000 / 1,245,184 / 1,507,328 / 2,097,152.
A bounded MSVC build failed before native GPU execution:
`c1xx C1060 compiler is out of heap space`, followed by the
PowerShell host reporting `800705af`. The unique temporary
build directory was removed; the source and hashes remain private.
Subsequent memory observation showed ~19 GiB free physical memory and
~21 GiB commit headroom, so machine-wide exhaustion is NOT proven.
Possible tool-process memory limits remain unverified.
**Hardware heap thresholds: NOT TESTED.** No actual capacity or
performance claim is made.

## Reproduction and contracts

Owner-local, outside the public repository:

```powershell
powershell.exe -NoProfile -NonInteractive -File "D:\Projects\NEPTUNE\investigation\R302-BLACKFRAME-FIRST-HOP.ps1" -SelfTest
powershell.exe -NoProfile -NonInteractive -File "D:\Projects\NEPTUNE\investigation\R302-BLACKFRAME-FIRST-HOP.ps1" -LogPath "D:\Projects\NEPTUNE\investigation\R297-EXEC-STDERR.private.log" -ExpectedLogSha256 "6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D"
```

Hosted Windows CI runs the same synthetic tests without title files.
Only exact-head `publication-policy` and `windows-native` CI
may establish integration readiness. A synthetic pass does not
prove hardware behavior.

## DIVERGENCE

```text
DIVERGENCE STATUS: FAIL
EVENT: earliest owner warning 2026-12-02T23:01:24.309931Z
SUBSYSTEM: host service policy, then GPU pipeline creation
EXPECTED: all required guest services/pipelines/resources usable
ACTUAL: host policy refusal, unimplemented pipeline slots,
        descriptor cap, missing BCPack and redundant uploads
FIRST DIFFERENCE: host DLL policy refusal; first GPU warning at
                  23:01:25.867534Z in pipeline creation
REPRO COMMAND: exact SHA-pinned owner stderr triage above
ARTIFACT: private R297 stderr, exact SHA-256 retained
REGRESSION TEST: R302 synthetic warning parser positive and 6 negatives
ROOT CAUSE OF BLACK SCENE: UNKNOWN
```

## Rollback and next step

Revert only R302 source/docs/CI on its own GitHub merge commit.
Leave R50, original legacy source, GAME, ref, dev, private log and
unrelated worktrees untouched. Test output has no gameplay receipt.

**Next safe action:** instrument or collect ONE authorized, bounded,
redacted title D3D12 submission/PSO/descriptor event just before the
first non-HUD Present to discriminate pipeline fallback from resource
index truncation and missing decompression. Do not boost heap size
or import third-party code before that proof.

Production readiness: BLOCKED. Fixed calendar ETA: UNKNOWN.
