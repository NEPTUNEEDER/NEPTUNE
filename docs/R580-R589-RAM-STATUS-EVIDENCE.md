# R580 RAM status overlay

Experimental source patch and native evidence. Not a production release.

## Source

- Source root at test: `E:\NEPTUNE-R553-GOVERNOR-CANDIDATE`
- Source HEAD: `85036fc0e766f5608061cb437ff02b21189ef74d` with pre-existing local modifications. The patch applies to the **pinned local source preimage**, not directly to NEPTUNEEDER main.
- Patch: `patches/R580-RAM-STATUS.patch`
- Published canonical LF patch SHA-256: `9be8ef944b60789486a278e9431efbafe46b36369ec9b7bfd4273ff15f08b726`, 3,847 bytes
- Original owner-local CRLF patch SHA-256: `e5121740c38f69a9eba14f1cf4d5835cc8115346845afa607f8b18016d9e429a`, 3,921 bytes
- R611 independently proved that the LF patch applies to both exact pinned source preimages and reverses to the original SHA-256 bytes. Signed receipt: `88db08a9035d09578cde276b`. The line-ending change fixes the `R236_NONCANONICAL_INDEX_EOL` check without changing test or source policy.
- Original `host.rs` SHA-256: `7eea6c2e1e6a66115934168d4b89e8b55e83c9a90c71e36863ffb8e0cffd20a6`
- Revised `host.rs` SHA-256: `ef262cc67e7d36d2ea60c18985b319b0682878c2a915e9a3dae6ce276d12c42a`
- Original `overlay/perf.rs` SHA-256: `d59c55a25bfdfff98137a79621e0b5bcd7f33044f45e27d5f83a607773d5116b`
- Revised `overlay/perf.rs` SHA-256: `2d9b28de7ba51a02e76e517648c1e40ce5e9ebc2a6b403ada994bba95f8d16d0`

## Behavior

- F9 title remains `NEPTUNE STATUS`. The single ambiguous `RAM` line becomes `RAM RESIDENT` and `RAM COMMIT`.
- The existing Windows `host::private_bytes()` method is callable in non-diagnostics builds; no allocator, governor or UI framework was added.
- A zero query value renders `UNKNOWN` instead of a misleading zero. Resident measurement may fall back to commit on older Windows/Wine; it must not be used as a portable promise of private resident bytes there.
- The R585 patch was applied and reversed against hash-pinned original source copies; both directions and exact final file hashes passed.

## RED / GREEN / native

- R578 targeted RED: compiled, one test failed as intended because `RAM RESIDENT` did not exist. Cargo test exit 101, log SHA-256 `725f80e224e809a876a3c438286785e0ea2fb95757c4308965647313e4f49594`.
- R580 targeted GREEN: 4 passed, 0 failed, 22 filtered out. Log SHA-256 `2ede9f47160fb92767426905af551029c29080d44ccd3f8ac611974f9ed9e09e`.
- R580 native AMD64 release build PASS, EXE SHA-256 `5262613cf0a1375abb63673f313060455488572d30c12c56f3a8f2aecb714738` (15,194,112 bytes). Signed coding receipt `9a7372dd5d8eb881d6ea2a39`.
- R581 standalone experimental stage and complete provenance PASS: manifest SHA-256 `9f800311c3e2ca9da83736069b25076462cd70148d3530da345538bc9ea90552`.
- R584 real game 1664x936 diagnostic 152.963 s, native exit 0. Not a 575 s soak. Hash-checked screenshot at 145 s visibly showed `RAM RESIDENT 8.4 GB` and `RAM COMMIT 15.0 GB`. Three `VirtualQueryEx` region scans completed; allocation **owner** remains unverified.
- R583 X-skip input probe ran 196.154 s and stopped on `RESOURCE_GUARD`, despite native exit 0. Peak sampled private committed memory 17,742,450,688 bytes; sampled free RAM reached 8,332,392 KiB. State SHA-256 `9a1bf9cc213aca507ab45d8198a4bc37e817a3d4b28f680fe16dca532dab48be`.
- R589 raw input log: A at 130/155 seconds, X down at 160 s and up at 164 s. Checkpoint 145/165/180 images remain cinematic. Player-controlled gameplay **UNVERIFIED**. The image combined from those checkpoints was read back and hash-verified (`fcce2cff4b57b04ce177972d49c4c835682164d4cd9b6ca194eb7a4ecaa0a5c9`). R589 script itself timed out after writing its output: do not mark that command PASS.
- Existing 29 malformed/missing DXIL warnings persisted in R583.

## Gates

`NATIVE_RENDERING=OBSERVED`
`OVERLAY_LABELS=VERIFIED_IN_NATIVE_CAPTURE`
`PERFORMANCE_IMPROVEMENT=UNVERIFIED`
`STABLE_30_FPS=FAIL`
`LONG_575S_SOAK=FAIL`
`PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED`
`PRODUCTION_RELEASE=BLOCKED`

No original game assets or screenshots distributed. No main branch merge, driver changes, production defaults, or Scheduled Tasks.
