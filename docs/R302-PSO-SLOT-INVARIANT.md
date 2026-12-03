# R302 slot invariant — reject unexpected native pipeline method identities

Date: 2026-12-03
Phase: INTEGRATION, strict parser boundary
Repository: NEPTUNEEDER/NEPTUNE
Baseline: main 6960cf6e5b9f6c74b4ae3c47d332d27e0582a6d33c14b75dc68f72c00153912d
Changed: tools/r302-blackframe-first-hop.ps1 and one Windows CI marker
Protected: GAME, R50, ref, dev, original owner private log, other developers' historical work

## Defect and source basis

The existing original R302 first-hop diagnostic recognizes
"pipeline creation method ... not implemented" warnings and extracts a
device method slot via the pattern slot=0x[0-9a-f]{1,4}. Before this
change it accepted ANY hex slot as a valid recognized pipeline warning.
A mutated synthetic warning slot=0x3f8 was therefore silently admitted.

The pinned historical native source at
D:\Projects\NEPTUNE\github-workspace
HEAD a4d6749a553b1213c7818ca84860781833122ae7
maps its two unknown pipeline methods to device.rs:
    device method f[57] => 0x1c8
    device method f[67] => 0x218
The original owner runtime warning record has only those two slots.
The current rule does not claim future native source revisions cannot
add a new method. A new undocumented slot requires renewed inspection
instead of being misclassified as a known R302 warning.

## Test first, failure before fix

New synthetic mutation:
    ($base -creplace 'slot=0x1c8','slot=0x3f8')

Before the implementation the owner Windows PowerShell 5.1 command
reported:
    R302_RED_EXIT=1
    R302_BAD_TRACE_ACCEPTED index=1
    R302_UNKNOWN_SLOT_TEST_RED_CONFIRMED
Owner stdout SHA256:
    7CB31C83545BEEBA1D5A20150A674E0711F57D45FB8E3B278DE2C94B605E5B45

This is a genuine parser rejection defect. It does NOT show a GPU or
title runtime defect.

## Focused fix

The one existing R302 tool now derives slotKey and rejects it unless it
equals 0x1c8 or 0x218. No new library, dependency, process control,
shader translation, GPU mutation or game data. The CI assertion expects
seven synthetic negative controls rather than six.

Owner PowerShell 5.1 after the fix:
    R302_SLOT_AST_PASS
    R302_SYNTHETIC_POSITIVE_PASS
    R302_SYNTHETIC_NEGATIVES_PASS cases=7
    R302_SLOT_SEVEN_NEGATIVES_WINDOWS_PS51_PASS
    exit=0

Owner GREEN stdout SHA256:
    9CE09EF68A5159E8732D9FCCE1730525EECC4AB90DADAB8F48E2C84FA9EC6961

The fixed diagnostic also replayed the original owner-private,
unchanged 24,888-byte stderr SHA256
6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D.
Read-only classification remained identical to the prior owner record:
    R302_WARNINGS=51
    R302_PSO_UNIMPLEMENTED=29 SLOTS=0x1c8,0x218
    R302_DESCRIPTOR_CAPPED=1 REQUEST=1245184 HOST_LIMIT=1000000
    R302_BCPACK_UNAVAILABLE=1
    R302_TEXTURE_REUPLOAD=14
    R302_HOST_POLICY_REFUSAL=2
    R302_CPU_INSTRUCTION_EMULATION=4
    R302_FIRST_HOP_CLASSIFICATION_PASS
    exit=0

Owner 51-warning replay stdout SHA256:
    3F7D9CC1446B6836AB007B25EACBA948AE3830BC5BF1503CE53057255C5ED304

## Reproduce

Safe synthetic test on Windows PowerShell 5.1, from repository root:

    powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\r302-blackframe-first-hop.ps1 -SelfTest

The optional owner-only replay uses
-LogPath <owner-private-log> -ExpectedLogSha256 <independently pinned hash>.
Do not upload private log data, title binaries or graphics captures.

Exact final-head hosted publication-policy and windows-native jobs must
pass before integration. Local PASS cannot be substituted for those.

## Causal limits

A recognised warning is not a PSO creation count. Historical
device.rs explicitly mentions a create_stream fallback, so current
black-frame root cause UNKNOWN. The 1,245,184 descriptor request versus
1,000,000 host bound is a distinct observed warning, not independent
hardware admission proof. The physical descriptor experiment failed
before execution (MSVC C1060).

Owner R301 native window survival PASS, visible progress FAIL.
Original game frames, PresentMon rows, renderer FPS and gameplay NOT
TESTED in this change. Title production readiness BLOCKED. ETA UNKNOWN.

## Rollback

On regression, revert only the merge commit for this scoped
integration on a new branch and rerun required GitHub Windows checks.
No force update to main. Preserve the old R302 main baseline, GAME,
R50, ref, dev, the historical Victory checkout and private evidence.

## Next safe action

Record one supported, bounded D3D12/Present event from the correct
authenticated running owner title, then correlate it with the
first validated descriptor/PSO warning. If no process, do not invent
FPS or relaunch a foreign process.
