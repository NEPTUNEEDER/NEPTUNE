# R303 — Native PSO warning call-counter high-water

Date: 2026-12-03 (Asia/Bangkok)
Phase: INVESTIGATION
Base: main `1ae10939ee65d50248b871eab4833b07bb73197810faae5150c444668edd1f25`
Legacy runner: original owner-held Victory-derived 9-crate workspace.
This change is to the EXISTING main R302 classifier, NOT a fork or new runtime.

## Invariant

The legacy `crates/victory-gpu/src/device.rs` uses separate
`AtomicU32` counters for vtable slots `0x1c8` and `0x218`.
It only logs the first four warnings and subsequent power-of-two
attempt counters. Therefore a count of WARN rows is NOT an
approximation of how many attempts occurred. The last/largest
`calls` value for a slot is a **lower bound on method calls** for
the observed process (assuming the logged counters are faithful).

The existing `tools/r302-blackframe-first-hop.ps1` validated the
unsigned `calls` field but immediately discarded it, retaining only
the unique slot name. R303 changes that one scalar state field
to retain the maximum `calls` per slot. The parser still limits
the number of slots to sixteen and admits only 1..999,999,999.
Output is sorted and redacted; never print guest addresses,
descriptors, shader binaries or entire log lines.

```text
R303_PSO_CALL_HIGHWATER=0x1c8:16384,0x218:2048
```

This line is **NOT** successful pipeline creations, GPU command
throughput, presentation FPS, or black-frame causality.
The original historical source explicitly says these unsupported
methods return `E_NOTIMPL` and the title normally falls back to
`create_stream`; that fallback has not been proven correct
for the owner R297 run.

## Actual owner test-first evidence

Owner PowerShell 5.1 RED tested the new contract before implementation:
- RED result: exit 1, strict PowerShell error
  `PropertyNotFoundStrict: PsoCallHighwater`
- RED action receipt `d046b914ee33a66da77ebdd5`.

The final source was executed from a fresh private owner script,
using independent `execution_nonce` for each test:
- Synthetic selftest exit 0, marker
  `R303_SYNTHETIC_PSO_CALL_HIGHWATER_PASS`
- Synthetic out-of-order counters:
  0x1c8 calls 1,64,8 => max 64;
  0x218 calls 1,2048,16 => max 2048
- Existing R302 six negative cases PASS;
  R303 forged BCPack module guard PASS
- GREEN action receipt `71eb0d9bde305657d1cf59c2`.
- Real owner-private R297 stderr replay exit 0; 
  observed max 0x1c8:16384,0x218:2048.
- Owner real-log action receipt `d915110d3058e6691308f516`.
- All three selected execution receipts independently verified:
  `ok=true`, `signature_valid=true`.

The owner-private file is 24,888 bytes,
SHA-256 `6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D`.
No private log bytes or game data are committed to GitHub.

## Reproduce without the owner title

```powershell
powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\r302-blackframe-first-hop.ps1 -SelfTest
```

A separate owner-only optional read-only replay needs the exact
user-held log and independently checked digest:

```powershell
powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\r302-blackframe-first-hop.ps1 `
  -LogPath 'D:\Projects\NEPTUNE\investigation\R297-EXEC-STDERR.private.log' `
  -ExpectedLogSha256 '6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D'
```

CI uses synthetic data only. Release still requires exact-head
native Windows CI and publication policy. No physical GPU
Present, independent FPS, game scene or extended gameplay
soak is established by this analyzer.

## Protection and rollback

No runtime ABI, GPU command path, shader translation, cache,
GAME/ref/dev, R50 checkpoint, historical crate or proprietary asset
is changed. CI tests existing parser and the new high-water invariant.

Rollback: revert only the R303 squash commit after verifying
the exact current main revision; never reset, force-push or
delete work from other team members.

Status: parser high-water PASS on owner PowerShell 5.1.
Production: BLOCKED. Gameplay and DXGI Present: NOT TESTED.
Next safe action: pin a physical host Present/submit event on the
already authorized owner process to identify the first
causal rendering divergence.
