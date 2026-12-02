# R299 - Parsed bind transcript byte identity

Date: 2026-12-03
Class: INTEGRATION / evidence integrity
Baseline: `e5778af9ce161a8a12561a312bc70e7bf8dbd561a731df30d02ff1b38a4ca104`
Changed source: `tools/r298-legacy-bind-evidence.ps1`

## Defect

The R298 verifier hashed the path, opened and read it separately, then
hashed the path again. It did not hash the exact byte array passed into
`Assert-R298Binding`. A transient different read between identical pre-
and posthash observations could be parsed and reported against the wrong
SHA-256. This is a verifier integrity defect, NOT a title-runtime fix.

## Fix

After `ReadAllBytes`, `Assert-R299PinnedBytes` hashes the exact captured
byte array and requires equality to both the before-read disk SHA-256 and
the caller-supplied expected SHA-256. The existing strict UTF-8 decode,
bind-only marker checks, bounded parser, and final disk readback checks
remain. The helper rejects zero-length or greater than 1 MiB snapshots.
No game code, assets, or upstream Victory source are copied.

## RED and GREEN on owner Windows PowerShell 5.1

The test-first commit `d67acb411ab5d74d53db3925d43c05e486ca119c6e1e0a468177d080ceb2defa`
added the new test before its implementation.

`powershell_script -SelfTest` on SHA-256
`0DE864A429DCE552916E7C27F8084C3946970E034C01CF76BE1377384D1A3E72`
observed exit 1, missing `Assert-R299PinnedBytes`.
Coding receipt ID: `74cf4ef67939573897793353`.

Fix commit `0a373954f926504dd8b53211b5614204b334aac35a105ea8ea5661c01d3c4a4b`.
Same self-test on script SHA-256
`586C9DD1DA63EAB9FB0BFBD1564BFB9F808BC7DC53FD1C53DBA07A8D4C2DEB7A`
observed exit 0:

```text
R299_PINNED_READ_NEGATIVES_PASS cases=2
R298_SYNTHETIC_BIND_NEGATIVES_PASS cases=6
R298_SYNTHETIC_BIND_POSITIVE_PASS
```

Coding receipt ID `a9b7e82bbdfb0175eb09aac7`.
Negative 1 changes bytes between nominal before/after hashes.
Negative 2 supplies a mismatched before hash.

## Real private transcript replay

The SHA-pinned original owner-private R297 bind-only transcript remains
private. The fixed R299 verifier was invoked with its original expected
SHA-256 and returned exit 0:

```text
R298_IMAGES=5
R298_HLE_BINDINGS=134
R298_HOST_BINDINGS=718
R298_TITLE_BINDINGS=72
R298_MISSING_BINDINGS=0
R298_GUEST_EXECUTED=0
R298_GAMEPLAY_STATUS=NOT_TESTED
R298_LEGACY_BIND_ONLY_PASS
```

Expected transcript SHA-256:
`71074FA22BA2237D53DC28C503E8028E8127CD821D14F709EF90D06D57CA62D4`
Coding receipt ID `6e88b8a32c2b75765be2e57f`.

In the same owner session the unchanged SHA-pinned native
`victory.exe` ran `--help` and a fresh bind-only `run` against the
unchanged owner title: exit 0, 5 images, HLE 134, host 718, title 72,
missing 0, one `not executing` marker. Runner and title SHA-256
matched pre-test digests afterward. No `--execute` was passed.

## Gate and limitations

The DEADBYTE process-session tool denied both `local_d` and
`projects` as outside the active process root grant. An unrestricted
game launch is NOT claimed. A bounded Host execution has a kill-on-close
job and is unsuitable for an unbounded gameplay/long-soak claim.
No authorizations were broadened; no other route was used to evade
either denial. GAME entry, rendering, FPS, and title soak are NOT TESTED.
Production readiness is BLOCKED. No completion date is justified.

This change only prevents one form of transcript/parser identity drift.
It cannot independently prove authenticity of the original log, title
legitimacy, Win64 ABI correctness, or game execution.

## Reproduction

Owner-local preflight and exact command inputs are captured in the signed
coding action receipts. Self-test:

```powershell
powershell.exe -NoProfile -NonInteractive -File tools/r298-legacy-bind-evidence.ps1 -SelfTest
```

Owner-private transcript replay must remain on the owner machine with
`-LogPath` and `-ExpectedLogSha256` supplied independently.

Require exact final PR HEAD `publication-policy` and
`windows-native` GitHub Actions SUCCESS before merge.

Rollback: revert only the R299 squash commit on a fresh branch and
rerun source-policy, Windows PowerShell 5.1, and the native CI gate.
Preserve GAME, ref, dev, R50, historical worktrees and private logs.
