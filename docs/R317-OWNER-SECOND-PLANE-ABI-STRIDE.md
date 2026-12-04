# R317 — PresentX second-plane stride and owner-native differential

Date: 2026-12-04. Phase: INVESTIGATION.
Public repository: NEPTUNEEDER/NEPTUNE, default `main`.
Owner-local GPL Victory worktree: `D:\Projects\NEPTUNE\investigation\R315-PRESENT-PLANE-20261204`.

## First divergence

R316 treated a `#[repr(C)] Plane` prefix as a full array element. The prefix is 0x18 bytes: u64 token, u32 count, pointer at +0x10. The complete Xbox PresentX plane record is 0x48 bytes on x64. R316 incorrectly calculated plane[1] = base + 0x18, reading bytes within plane[0], and reported implausible `Some(1650451136)`. It refused that resource via `ExcessiveResourceCount`.

R317 changes **only the diagnostic reader** to calculate `base + index * 0x48` then copy **0x18 bytes** through Win32 `ReadProcessMemory`. It guards count (1..8), index, pointer addition, null pointers, copied byte count, resource count (1..64), and failed Windows reads. It does not traverse guest resource objects, mutate guest memory, allocate host resources, change `Host::present`, or switch planes.

Local commits:
- `a61ab45e4a3a98952534345641d1530aa7f1cc97` — bounded read regression
- `69eead5a0443e566a62b06cbac2554ec0517dfbd` — R316 diagnostic-only Win32 reader
- `bed9155703963888f018832860e5cd0cdd5591fe` — R317 test-first full-stride fixture
- `10b188e330b7515932de291294266cd98b361ab4` — correct 0x48 stride

## Native Windows RED and GREEN

The test has two 0x48-byte fixtures, first-plane tail filled with `0xA5`, second-plane token 20 and a separate pointer. With old 0x18 stride:

```text
test queue::tests::second_plane_copy_is_bounded_and_rejects_bad_guest_addresses FAILED
left  = 11936128518282651045 = 0xA5A5A5A5A5A5A5A5
right = 20
exit 101
RED stdout SHA256 FCCBF7CCFAF5AE13479EA5076E46941A8D0E933CE5F3D4FAE0458EFDA1EBD109
```

Corrected 0x48 stride: focused **PASS 1/1 exit0**; stdout SHA256
`13AEF1BCC7EE96387F9A55B326B8AC54693E98061840A57B913A942F7ECAC92E`.
Complete Windows x64 victory-gpu diagnostics: **296 passed / 0 failed / 34 ignored**; stdout SHA256
`50F5F96DEEAD421401EEE21E8F684F0139243F50F9998453D2390093D5600A9E`.
Native `victory.exe`: **22,368,768 bytes**, SHA256
`82185021209065621857B77181218E208B0204B8E13BCCD2AE4D114B9E3B4226`.

```powershell
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 second_plane_copy_is_bounded_and_rejects_bad_guest_addresses -- --test-threads=1
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 -- --test-threads=1
cargo build -p victory --features diagnostics --locked --offline --jobs 1
```

`git diff --check` PASS. Whole-workspace `cargo fmt --all -- --check` remains FAIL from unrelated existing formatting differences. Do not call it green.

## Two physical Windows x64 owner game runs

**R316 pre-fix, 07:22:34–07:23:27 UTC**: exit0 cooperative WM_CLOSE, 37 first and second plane trace events, second count implausible and rejected. Private stderr SHA256
`757BE228A9A2A2A1E817B7286EE2B592AE804A3DDE49BB690D5A2A4F7FB6DC94`.

**R317 corrected, 07:34:56.488–07:35:49.177 UTC**: Windows x64 RTX 4060, process PID12820, bounded owner private launcher SHA256
`976D5D40D477578183BA0B88AB39C5B12FF3AF51D14967E2E9D9717E94488E73`,
source commit `10b188e3`, runner SHA256 `82185021209065621857B77181218E208B0204B8E13BCCD2AE4D114B9E3B4226`, game SHA256
`E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993` unchanged after execution.
Cooperative WM_CLOSE accepted, exit0, no forced termination.

- R315 first-plane events **37**
- R316 second-plane events **37**
- `second_count=Some(1)` in **37/37**
- `second_status=ReadableResource` in **37/37**
- first-plane and second-plane opaque resource IDs **different in 37/37 matching frames**
- missing IDs **0**, malformed/duplicate events **0**
- R317 private stderr SHA256 `A345F4D44607707C536EFCBDA3461F03777C7499022352AB3F6E44288D550B03`.

Opaque resource identities were compared only in the owner process and never published. All raw game output and screenshots remain private.

## Current boundary

```text
DIVERGENCE STATUS: PASS (incorrect diagnostic stride reproduced/fixed)
EVENT: 37 owner sampled Present calls
SUBSYSTEM: Xbox PresentX plane array -> guest resource pointer
FIRST DIFFERENCE: base + 0x18 instead of base + 0x48
ACTUAL R317: plane[1] has 1 readable resource, distinct from selected plane[0]
REGRESSION: second_plane_copy_is_bounded_and_rejects_bad_guest_addresses
```

**UNKNOWN**: second-plane resource format, pixels, scene ownership, compositor semantics, exact reason the selected source remains black.
**NOT TESTED**: R317 rendered gameplay, FPS, visual parity, cross-hardware, long-session stability.
**BLOCKED**: production release and public integration of inherited GPL source pending full provenance/rights. Public `main` still builds the original `neptune-pe`, not the title runtime. Separate R319 120-second owner test already observed black selected-source captures; this finding does not turn those into gameplay.
ETA **UNKNOWN**.

Rollback: revert local `10b188e3` to restore the previous diagnostic stride, or isolate a clean worktree at `69eead5a`. Preserve R50, GAME, dev, original receipts and protected executables. Never hard-reset public main.

Next safe action: non-allocating, read-only host resource descriptor metadata for verified second-plane pointers. Do not switch the active plane until content semantics are proved.

## Follow-up owner 120-second bounded soak (same exact source and binary)

Owner local script `D:\Projects\NEPTUNE\investigation\R317-OWNER-STRIDE-SOAK-LAUNCH.ps1`, SHA256 `347A5C7B602A3967675B01B6C93DF1FF9B00FC522D20A7450BC6AD725D5ACD1B`.
It changes only the time-bound loop from 50 to 120 seconds, retains the original source, game, binary, RAM/disk, process-ownership guards and cooperative WM_CLOSE.

Owner Windows x64 RTX4060 title execution:
- PID `19840`, 2026-12-04T07:38:42.8822852Z to `07:40:46.9468603Z`, approximately 124.06 seconds including launch/stop
- exact source `10b188e330b7515932de291294266cd98b361ab4`, runner SHA256 `82185021209065621857B77181218E208B0204B8E13BCCD2AE4D114B9E3B4226`, unchanged game input SHA256
- cooperative WM_CLOSE accepted, exit0, no force
- **38/38** first-plane and **38/38** second-plane sampled events, no duplicate/malformed entries
- **38/38** second-plane count `Some(1)`, `ReadableResource`; **38/38** per-process hashed second-resource IDs distinct from first-plane IDs
- **24** sampled private-memory values, peak **5,956,923,392 bytes**
- samples at seconds 21 and later: 20 samples, last-minus-first private-memory delta **-6,750,208 bytes**; not proof that long-term leaks cannot occur
- private stderr SHA256 `C0693FDB271127EF8CBBD5EB177F56EE3CCCCCD4DB15A522797705AA2CF22651`; private log stays owner-local at `D:\Projects\NEPTUNE\investigation\R317-OWNER-STRIDE-SOAK-20261204`.

Bounded 120-second process and repeated second-plane metadata are **PASS**. Playable gameplay, scene color in second plane, frame parity, FPS performance, and indefinite stability remain **NOT TESTED/UNKNOWN**. This does not establish that the second resource should be presented.
