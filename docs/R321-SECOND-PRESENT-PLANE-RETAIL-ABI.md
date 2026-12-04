# R321 — Secondary Present plane ABI read-only diagnostic

Date: 2026-12-04 Asia/Bangkok. Classification: INVESTIGATION.
Public baseline: `NEPTUNEEDER/NEPTUNE main` at
`d4b59ffcd601e8a50d017191cef88e88e8bdcaed9338a31880ee078d8a54f381`.
This documentation contains no title bytes, proprietary logs, source snapshots,
inherited GPL code, credentials, or shader cache.

## Actual source and the first discovered defect

The owner-local legacy GPL-3.0-or-later investigation worktree is
`D:\Projects\NEPTUNE\investigation\R321-PRESENT-PLANE-METADATA-20261204`.
Branch `investigation/r321-present-plane-metadata-20261204`.
Base `3a17fd395c91ccfcd76fe8e323cc1a388a271983`.
Initial source commit `a928071c98d2c220fa878aa2d54c710865d10fde`;
corrective commit `b6dec653e4e3655e844a248d725537da97e90a66`.
Final `crates/victory-gpu/src/queue.rs` SHA-256
`D812C9A50A51F75C18EDD7FCAD1CD1436C845D6BF7D29865BFA1874BA7DE8DE6`.

Original `queue::present_now` selects the first resource of the first
guest Present plane and passes it to `host.present`. It does not inspect
or compose the second plane. The R315 physical title evidence identified
two present planes; R319's physical 124.289-second title run found twelve
identical all-black GPU pre-Present source captures.

The first R321 implementation treated the array as packed
`Plane` prefixes (24 bytes each). **This was incorrect.**
Owner-local independent reference inspection showed the retail PresentX
plane descriptor has a **72-byte stride**, including additional fields
after the 24-byte prefix. Source locations:
- `ref/VIctory-NVIDIA/crates/victory-gpu/src/queue.rs:710-729`
- `ref/foxhound/crates/victory-gpu/src/queue.rs:698-717`
- `ref/ReVIctory/crates/victory-gpu/src/queue.rs:690-709`

Corrective local commit `b6dec653` replaces unchecked prefix-stride
indexing with the actual 72-byte retail struct, compile-time size
assertion, bounded guest byte reads via existing `host::read_into`,
and conservative `None` for absent/unreadable metadata.
The diagnostic logs second-plane D3D12 width, height and DXGI format
at power-of-two frame intervals. It **does not** modify plane selection,
resource states, D3D12 queue, Present, shaders or original pixels.
A non-null fabricated pointer may still be invalid as a guest object;
the helper only supplies a candidate and the existing host-resource
lookup must accept it. The log does not prove plane[1] is a playable scene.

## Native Windows source test

```powershell
$env:CARGO_TARGET_DIR = 'C:\Users\DEADBYTE\AppData\Local\NEPTUNE\r313-victory-target-20261204'
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 2 present_plane_metadata_rejects_missing_and_empty_secondary_plane -- --test-threads=1
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 2 -- --test-threads=4
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 -- --test-threads=1
```

- Initial test-only RED: exit 101, E0425 helper not defined;
  private stderr SHA256 `0CAEC258238AB478BB676AA09B4ABED66CBFD9C9583103B6BE2ADEA04F1A3AAB`.
  This does not prove wrong-stride behavior on hardware.
- Corrected Win64 focused synthetic ABI test: PASS, 1/1, exit 0,
  stdout SHA256 `381F917A41256FCDD6221E077C43857AF8DAE04764EBC0D8299C18A3F3E3830D`.
  Tests primary/secondary lookup, 72-byte stride, out-of-range,
  null plane array, zero resource count, and null resource array.
- Full native four-thread `victory-gpu` suite: **FAIL**,
  process exit `0xC0000005` (`STATUS_ACCESS_VIOLATION`).
  Private stdout SHA256
  `DA3D7300366D06CE3CC442C98C5573E7D07143851A93F1B56B5CBF043132A66B`.
  Test-process terminated before summary; no assertion about which
  concurrent test caused the process crash.
- Full native serial `victory-gpu` suite: **PASS**,
  297 passed / 0 failed / 34 ignored, exit 0, 19.03 seconds.
  Private stdout SHA256
  `6B796A7AC59BA725EB7896C1ED9DF57EB5C9AF1D025DF345041EE6D574990164`.
  Serial PASS does not erase four-thread FAIL.
- Signed DEADBYTE source-write receipts
  `7a5680d781221b394280d8b4`,
  `6fc8b9c386d08185e52e5a36`,
  `ada27353a127d30291c124ba`,
  `0aa1fd96c8073c99bf6a176c`,
  `bf53ea02f6bbe2283c2d225b`, and
  `4f611b63accf31207f7b9aaf` verified with
  `signature_valid=true`, `ok=true`.

A separate owner title executable was running while some commands
were attempted; preflight rejected concurrent Cargo and no force-close
or cross-process interference was performed.

## Divergence

DIVERGENCE STATUS: UNKNOWN
EVENT: Guest PresentX call with two planes
SUBSYSTEM: console Present descriptor ABI / host compositor
EXPECTED: second-plane metadata read at retail stride 72 and
  unreadable pointers handled conservatively
ACTUAL: original compositor reads plane[0] only; corrected local
  diagnostics can read plane[1] metadata but no owner title test yet
FIRST DIFFERENCE: diagnostic helper's original 24-byte array stride;
  actual first wrong scene writer remains UNKNOWN
REPRO COMMAND: focused/native full-suite commands above
ARTIFACT: owner-private SHA-pinned native test logs
REGRESSION TEST: present_plane_metadata_rejects_missing_and_empty_secondary_plane

## Verdict and rollback

- Retail Present descriptor layout test: PASS, native Windows.
- Full serial GPU tests: PASS.
- Full parallel GPU tests: FAIL (access violation).
- Owner R321 title run, plane[1] metadata and scene image: NOT TESTED.
- Durable gameplay/performance claim: BLOCKED.
- Public `main` remains the original `neptune-pe` synthetic research
  executable, not the inherited GPL legacy game runtime.
- Production readiness and ETA: BLOCKED / UNKNOWN.

Rollback inherited code only in its local branch: revert
`b6dec653e4e3655e844a248d725537da97e90a66` then
`a928071c98d2c220fa878aa2d54c710865d10fde`.
Public documentation can be reverted by exact PR squash after merge.
Do not overwrite, remove or publish GAME, R50, protected original
artifacts, original `dev` changes or GPL derivative runtime binaries.

Next safe action: reproduce the four-thread access violation on the
unmodified R319 legacy baseline, then repeat on R321 to identify
whether the failure is preexisting, guest-pointer dependent, or an
independent parallel WARP test defect. Only after that gate should
the new native diagnostic binary be launched against the owner title.
