# R258 — Bounded Windows Error Reporting crash signature triage

Date: 2026-12-02 Asia/Bangkok
Project: NEPTUNEEDER/NEPTUNE, default main
Start main: dd2dbd78180c220f899851d6e271266c6c840b91fea2909dc97691b8af2f8117
Mode: INVESTIGATION → INTEGRATION
Windows: owner x86-64, PowerShell 5-compatible PowerShell scripts
External Victory execution: observed in R257, NOT executed in R258
NEPTUNE title entry: BLOCKED
GAMEPLAY/FPS/real-game soak: NOT TESTED
Production: BLOCKED
Estimated completion date: UNKNOWN

## Purpose and provenance

The R257 owner process observer recorded a separate user-launched ReVIctory
runtime session that terminated with Windows exit status 0xC0000409. That
does not prove why the external process exited. Its private crash record,
debugger stack and exception context had not been observed.

Windows Error Reporting already held owner-local records under
C:\ProgramData\Microsoft\Windows\WER\ReportArchive. R258 reads metadata
from the existing, unmodified Report.wer text only. The tool does NOT read
or upload .dmp data, execute title code, attach a debugger, alter registry,
launch or terminate processes, change graphics configuration, or write to
the owner's WER archive. It does not copy any private reports to Git.

Original source:
  tools/r258-wer-crash.ps1
  tests/r258-wer-crash.ps1
  .github/workflows/ci.yml
  tests/source-policy.ps1

Only independently written synthetic WER fixtures are committed.
The excluded upstream BCPack tables and disputed/DMCA-flagged VIctory
source are NOT imported. ReVIctory and NEPTUNE remain separate runtimes.

Microsoft public primary reference:
https://learn.microsoft.com/en-us/cpp/intrinsics/fastfail?view=msvc-170
https://learn.microsoft.com/en-us/shows/inside/c0000409

0xC0000409 reports Windows user-mode fail-fast. Observed exception
data=0000000000000007 is consistent with FAST_FAIL_FATAL_APP_EXIT.
This is NOT proof of stack buffer corruption, resource leak, shader
defect, driver failure, or title-specific service ABI failure.

## Exact owner WER reproduction

Command on original owner Windows:
  pwsh -NoProfile -NonInteractive -File ./tools/r258-wer-crash.ps1 -ReportRoot 'C:\ProgramData\Microsoft\Windows\WER\ReportArchive' -MaxReports 128

Read-only bounded inventory: most recent 128 matching directories
whose names begin AppCrash_victory; 127 structurally valid reports,
1 rejected, 17 distinct signatures. These counts are for the bounded
input window, not every historical crash or unique process.

Selected grouped signatures:
  82  victory_loader-b6e4819eda6b0e4a.exe + 0x00019a92
  15  victory_loader-9ff34b44fb74d23d.exe + 0x00027a95
   4  victory_loader-9ff34b44fb74d23d.exe + 0x00027bc5

All three selected groups have WER exception code c0000409 and data
0000000000000007. There were also two singleton groups for victory.exe,
a DIFFERENT executable identity. A WER file basename is not a verified
PE content hash; different names/versions are not interchangeable.

The 03:20–03:24 loader records are NOT attributed to the later R257
19:38 ReVIctory failure. No first-fault call stack is available from
the WER metadata alone. The recorded offset identifies a reporting
address relative to the fault module, not the root-cause instruction.
Do not assign a source function without matching binary+symbols+dmp.

## RED → GREEN root cause in the reader

RED #1 (commit 168c0b1):
  tests/r258-wer-crash.ps1 exit 1 R258_WER_IMPLEMENTATION_MISSING

Initial implementation grouped original small synthetic samples but
failed all real owner reports:
  R258_WER_NO_VALID_REPORTS

Observed first real Report.wer:
  file bytes: about 43216
  lines: 153
  largest line: 9211 characters
  lines longer than 4096: 2
  required Sig name/value pairs: 9

Root cause: initial parser incorrectly applied its 4096-character
identity-field guard to unrelated WER auxiliary text.

RED #2 (commit ea388b6):
  original synthetic WER file with 8192-char auxiliary line
  -> R258_WER_NO_VALID_REPORTS

GREEN (commit 8f28331):
  cap whole Report.wer at 65536 bytes; cap signed identity fields at
  4096 characters; skip only unrelated oversized auxiliary fields.
  Nonmatching/missing/duplicate Sig fields, malformed EventType,
  spoofed application paths, overlong identity fields, unknown
  versions and missing reports all fail closed or are rejected.
  No directory recursion; no follow of reparse-point roots/files.

  R258_NATIVE_WER_CONTRACT_PASS cases=9
  R258_VALID_REPORTS=127
  R258_REJECTED_REPORTS=1
  R258_DISTINCT_SIGNATURES=17
  R258_READONLY_REPORT_SCAN_PASS

The original synthetic integration test writes to a UNIQUE owner
temporary test directory, deletes only that temporary directory in
finally, and never touches the Windows WER archive.

## Native CI fail-open regression

RED #3 (commit f57dcc8):
  R258_WER_NATIVE_CI_FAIL_OPEN

R257 Windows CI step existed but the new WER test could be removed
without failing source policy. R258 adds a named mandatory Windows
native CI step that directly executes the synthetic test script and
checks the exact child exit and R258_NATIVE_WER_CONTRACT_PASS cases=9
marker. The existing PowerShell AST source-policy verifies the command
is top-level under the enabled step and missing child/witness throws.
Mutation coverage rejects removed step, removed command, removed
witness, removed throw and disabled step:

  R258_WER_NATIVE_CI_NEGATIVES_PASS cases=5
  R257_NATIVE_CI_NEGATIVES_PASS cases=5
  R211_POLICY_SELFTEST_PASS
  R211_TRACKED_TEXT_POLICY_PASS

The CI runner does NOT access owner GAME, WER reports, logs, dumps or
external VIctory. It only generates synthetic WER fixture files under
its own temporary directory.

Hosted PR/main exact-source CI: NOT TESTED at this document's first
commit; verify on final merged main SHA before declaring integration PASS.

## Divergence and remaining first-fault work

DIVERGENCE STATUS: BLOCKED
EVENT: archived owner external loader exception
SUBSYSTEM: Windows user-mode crash / failure attribution
EXPECTED: matching executable build identity + exception context +
  first-fault stack + deterministic reproduction
ACTUAL: bounded WER exception metadata, stable exact fault-offset
  clusters within loader basenames, no crash stack
FIRST DIFFERENCE: UNKNOWN
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tools/r258-wer-crash.ps1 -ReportRoot 'C:\ProgramData\Microsoft\Windows\WER\ReportArchive' -MaxReports 128
ARTIFACT: owner-local WER archive; sanitized aggregate only; not in Git
REGRESSION TEST: tests/r258-wer-crash.ps1 and tests/source-policy.ps1 -SelfTest

NEPTUNE's own title admitted instructions = 0. R257's overlay HUD
readings belong only to external ReVIctory, not verified GAME FPS.
Neither reader nor observer proves frames, gameplay or long-session
stability. The production source-provenance gate remains BLOCKED.

Rollback: reviewed revert of the R258 integration commit on an isolated
branch, followed by fresh exact-source Windows CI. Preserve R50, GAME,
reference trees, teammate worktrees, existing WER reports and dumps.
No forced pushes or WER cleanup.

NEXT SAFE ACTION: match the most frequently repeated loader WER
signature to the exact owner-authorized executable build and any
existing local crash dump/debug symbols, read-only, to identify the
first-fault stack without making an unverified gameplay claim.
