# R303 — Bind BCPack warning to the DStorage logger source

Date: 2026-12-03 Asia/Bangkok
Class: INTEGRATION (read-only diagnostic correctness)
Base: 6960cf6e5b9f6c74b4ae3c47d332d27e0582a6d33c14b75dc68f72c00153912d
Source: tools/r302-blackframe-first-hop.ps1
No new GAME execution, source migration or proprietary data.

## First observed difference

The already merged R302 classifier checked the UTC timestamp and WARN
severity but counted ANY line containing 'BCPack requests fail:' as a
DStorage event. A correctly time-stamped warning from an unrelated module
could therefore forge this specific cause, despite pinned log bytes.
An SHA256 only proves which bytes were inspected; it cannot prove that
an arbitrary module's message is a DStorage failure.

Test-first R303 on owner Windows PowerShell 5.1:
- commit ec9accda052ecbba1ee644271730c34cc62be0ccd77dc9435a50ae8ac742615d
- input: original synthetic R302 transcript plus one forged timestamped
  unrelated::module warning containing 'BCPack requests fail:'
- RED: exit 1, R303_FORGED_BCPACK_MODULE_ACCEPTED

Fix:
- commit d408e6c1abd8c744ef443cd5193d18935fe21378245f38760e09e33218bec93f
- require the text after the already validated UTC WARN header to start
  with the exact, case-sensitive source
  'victory_hle::modules::dstorage: dstorage: BCPack requests fail:'
- reject wrong module with R303_BCPACK_LOGGER_MODULE_MISMATCH.
- no new tool, dependency, parser architecture, privilege or guest hook.

Fresh owner PowerShell 5.1 GREEN:
R303_FORGED_BCPACK_MODULE_NEGATIVE_PASS
R302_SYNTHETIC_POSITIVE_PASS
R302_SYNTHETIC_NEGATIVES_PASS cases=6
EXIT 0

Owner-private real log rechecked by SHA-256:
6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D
EXIT 0, 51 known warnings, 29 PSO fallbacks, 1 descriptor cap,
14 texture reuploads, 2 host-policy denials, 4 CPU instruction
emulations, and 1 matching BCPack table path warning.
R302_FIRST_HOP_CLASSIFICATION_PASS
No original log, title, shader dump or table bytes were uploaded.

## Limits

The legacy source, examined separately, does return E_NOTIMPL for BCPack
requests when VICTORY_BCPACK_TABLES_PATH is unset. Source provenance of
historical table data remains unresolved; do not copy or load a fork's
bcpack-tables.bin merely because its Git object is tracked there.
The classifier is a source-shape contract for known structured warnings,
not a cryptographic attestation of the log producer.
It is not proof of a particular guest DirectStorage return code, the
first missing draw, or the all-black image root cause.

R301 live owner window/process survival PASS, visual scene progress FAIL.
Real GAME FPS, gameplay long-soak, renderer parity NOT TESTED.
Production: BLOCKED. Calendar ETA: UNKNOWN.

Reproduction:
    powershell.exe -NoLogo -NoProfile -NonInteractive -File ./tools/r302-blackframe-first-hop.ps1 -SelfTest

This existing mandatory Windows CI step runs the same complete selftest.
The R303 negative executes before the older R302 positive marker, so
removing the fix yields a nonzero PowerShell exit even if CI only checks
the existing R302 marker. Hosted exact final HEAD windows-native and
publication-policy both must be observed SUCCESS before integration.

Rollback: revert only the R303 squash commit on a new branch and rerun
the above selftest plus exact-source hosted CI. Preserve main history,
R50, GAME, ref, dev, and owner-only evidence.
Next safe action: instrument one authorized bounded native DirectStorage
request result and first DXGI Present/PSO event on the physical host to
identify the first divergence without using unlicensed BCPack tables.
