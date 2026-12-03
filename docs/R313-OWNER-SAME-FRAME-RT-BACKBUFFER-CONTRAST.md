# R313 — Physical same-frame D3D12 target versus final readback

Date: 2026-12-04 Thailand. Phase: INVESTIGATION.
Initial public main: `f1cacd1dc30391e1bfaba8b3360908409de440489c2f046b0eeffe7d28c28166`.
Authorized owner PC: Windows 11 x64, Intel i5-12400F, RTX 4060.
Original legacy Victory source `a4d6749a553b1213c7818ca84860781833122ae7`.
GAME executable SHA256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.
Protected diagnostics runner SHA256 `F3FC34D6794236BD13BD84DEB58BBEA2056CF6ECA34207D583039993372810C8`.
No proprietary data, title screenshot, asset, shader binary, GPU address or GDK file in this repository.

## R314 correction — the PNG is source texture, not swapchain backbuffer

Physical owner source inspection after R313 established the exact hook:
`host.rs:10649` copies `texture` into `back` via D3D12 `CopyResource`, but
`host.rs:10654–10656` calls `capture::read_back(..., texture)`,
which copies **the pre-Present source `texture`** into the PNG READBACK
buffer; it does **not** copy the swapchain `back` texture.
`host.rs:10684` then calls DXGI Present. Thus R313
`frame-2367.png` black is a **black source texture/readback** finding,
not a measured black swapchain backbuffer. The two nonblack RGBA8
stage resources are not proven to be the intended presented texture.
The first missing command may be a dropped writer, wrong guest-to-host
output surface mapping, aliasing or source-readback defect. R314
[exact source call-chain, file SHA identities and residual uncertainty](R314-PRESENT-SOURCE-TEXTURE-PROVENANCE.md)
overrides any loose use of the word "backbuffer" elsewhere in this R313
record.

## Why R313 exists

R308/R309 previously established an all-black native GPU backbuffer/readback image; R310 had colored *intermediate* stage textures, but those were not from the same game process as R308. R311 warm-cache shot was partial and had no `done`; it did not establish an apples-to-apples differential. Therefore a new authorized single-run experiment enabled the existing Victory stage snapshots **and** existing final GPU readback in the same process, without rewriting the actual guest runtime.

## Owner-native run and containment

Private launcher `D:\Projects\NEPTUNE\investigation\R313-CORRELATED-SHOT.ps1`, SHA256 `C397DCBD8F0AC1F46950A3131943E99AC068FA8CCB1205AF96221CBE705238B2`; original standalone PowerShell derived from hash-pinned R310 launcher. It checks clean tracked legacy source SHA, protected runner SHA, game SHA, no concurrent title/build, minimum free disk C/D, new private output path. Sets the existing `VICTORY_SHOT` and `VICTORY_CAPTURE` hooks together:
```text
VICTORY_SHOT_AT=2
VICTORY_SHOT_MB=96
VICTORY_SHOT_MAX=1
VICTORY_CAPTURE_WORLD=1
VICTORY_CAPTURE_WORLD_EVERY=64
VICTORY_CAPTURE_FRAMES=2,6,16,64,256,1024,4096
```
All paths in `D:\Projects\NEPTUNE\investigation\R313-CORRELATED-SHOT-20261204` remain private.

The owner-authorized DEADBYTE process-session ran the **actual** supplied title with `--execute` (NOT a synthetic fixture), session `ef8b5c55d5fdbec9706c977e5f1d0079e623c2483cc31f340ee5515ead74db5e`; title PID 3944; start UTC `2026-12-03T19:18:37.1764123Z`; natural exit0 UTC `19:22:56.9646890Z`, process session terminal `verified_stop`. Source, runner, GAME hashes unchanged after run. Do not call this an authenticated gameplay success.

### First physically observed same-frame difference

R313 stage shot `shot-2367-192004`:
- `done` exists, `info.txt` says `frame=2367`, `ended=complete`, `draws_and_dispatches=2392`, `pictures_saved=21`, `pictures_failed=0`, `pictures_missing=0`, `read_back_mb=22`
- Private `snaps.txt` SHA256 `0BFC67506E4E1ECCBDD58100CCB033002EBFFB8A8FEDBCADC89F7DA7BDE619E4`
- 21 real D3D12 per-resource snapshot PNGs: **12 with nonblack RGB, 9 all black**
- Two snapshots at 1280×720 in DXGI_FORMAT value **28** (`R8G8B8A8_UNORM`), recorded by Victory at resource transition `0x4 (RENDER_TARGET) -> 0x800 (COPY_SOURCE)`, contained **nonblack pixels in 100% of 921,600 pixels**. In owner-only `snaps.txt` their source-reported mean RGB are `255,4,84` and `128,0,248`. These colors can represent fallback/debug outputs; **not a recognized scene**.
- Owner-native final GPU readback **frame-2367.png** (same frame number, same process) was opaque RGB black over the full 960×540 image, **0 nonblack pixels**, exact SHA256 `1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3`
- Additional sampled final captures 2352, 2371, 2395, 2429 were also all black with the same SHA.
- Recorded stage event log SHA256 `93F603FEFFC124DF77A183453A0B0BB67EB0624D0601F18FF52EC68C04D6768C`, exact pinned R312 source-bound parser replay exit0 signed receipt `810ffdf2f312a68f4eca37a8`. Event rows6012, DROPPED2233 (2010 queued by first use, 19 claimed by builder, 203 disabled RT builder, 1 refused). 1 Present marker. These are **shot-scoped pipeline readiness samples**, not renderer FPS.

R313 final and intermediate evidence now share owner process, frame ID, source and captured graphics hook. The first wrong *command/texture linkage* remains UNKNOWN. It is possible that source textures contain debug/fallback colors or are unrelated passes, so a nonblack render target does not prove a nonblack scene SHOULD appear in the swapchain.

## Original fail-closed verifier and tests

Owner original `tools/r313-stage-final-contrast.ps1` source SHA256:
`A09EB74FDC10D8F4826AD703C25E852E1579EF2082D9D5D87D05E41BBDEDC00A`
Owner original `tests/r313-stage-final-tests.ps1` source SHA256:
`77BDD1E631310F3C304EF31EE611D8C2F8C3D705801BFD0FA6FEFD73007E90C5`

Implementation accepts exact SHA-pinned owner `snaps.txt` and one exact final PNG, checks stage directory completion markers and source-frame identity, bounded stage metadata row counts/inventory, UTF-8, 15-column tab metadata, no reparse, GDI+ full decoded RGB pixels, per-input hash before/after decoding, aggregate snapshot-set SHA digest without leaking GPU IDs, fixed metadata format 28 `RENDER_TARGET -> COPY_SOURCE`. Rejects nonblack final output for the strict black/colored differential category.

Test-first native Windows PowerShell:
- RED implementation absent, exit1 `R313_RED_IMPLEMENTATION_MISSING`, signed receipt `74b20790c535779603ea1f60`
- First GREEN attempt failed due to PowerShell test-fixture array expression joining frame/ended rows incorrectly, receipt `ef7e28a3d784bb1603d94b6d`. Defect was corrected, no negative test removed
- GREEN synthetic positive 1 and negative 6, scratch removed exit0, receipt `5667fd42b7ae9c02b6ad08f9`
- Exact owner 21-stage + final frame2367 replay, exit0, receipt `2787f6064427545be919a282`
- All four receipts independently verified `ok=true, signature_valid=true`
- GitHub CI executes only the synthetic Windows PowerShell regression, never downloads or publishes game screenshots.

Exact owner re-run, only under owner authorized filesystem:

```powershell
powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tests\r313-stage-final-tests.ps1
powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\r313-stage-final-contrast.ps1 -ShotDir 'D:\Projects\NEPTUNE\investigation\R313-CORRELATED-SHOT-20261204\shot\shot-2367-192004' -FramePath 'D:\Projects\NEPTUNE\investigation\R313-CORRELATED-SHOT-20261204\capture\frame-2367.png' -ExpectedSnapsSha256 0BFC67506E4E1ECCBDD58100CCB033002EBFFB8A8FEDBCADC89F7DA7BDE619E4 -ExpectedFrameSha256 1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3 -ExpectedFrameNumber 2367 -ExpectedSnapshotCount 21
```

Output:
```text
R313_SNAPSHOT_SET_SHA256=4AC62A79452D7E94F153C292BC2B4F102EFCC16BA06A96C15189EEBFF9E4FEDB
R313_STAGE_IMAGES=21
R313_STAGE_NONBLACK=12
R313_STAGE_BLACK=9
R313_FORMAT28_RT_TRANSITIONS=2
R313_FORMAT28_FULL_NONBLACK=2
R313_FINAL_NONBLACK=0
R313_VERDICT=NONBLACK_RT_BLACK_FINAL_SAME_FRAME
R313_NATIVE_READBACK_DIFFERENTIAL_PASS
```

## First-divergence gate

```text
DIVERGENCE STATUS: UNKNOWN
EVENT: R313 frame 2367
SUBSYSTEM: RENDER_TARGET resources -> selected Host::present(source texture) -> source READBACK; separate CopyResource to backbuffer
EXPECTED: correct title-authored final scene output (no validated console reference)
ACTUAL: 2 fully nonblack RGBA8 render targets but black captured final backbuffer
FIRST DIFFERENCE: UNKNOWN, which texture is semantically scene color not proven
REPRO COMMAND: exact pinned R313 command above
ARTIFACT: owner-private R313-CORRELATED-SHOT-20261204, hashed only
REGRESSION TEST: tests/r313-stage-final-tests.ps1
```

Hardware stage/output contrast PASS. **Gameplay NOT TESTED**. Title compatibility / stable 60 FPS NOT TESTED. Actual render parity UNKNOWN. Production BLOCKED. Completion ETA UNKNOWN.

Next safe action: match the two RGBA8 render targets at frame2367 to the final compositing pass descriptor tables, command list submissions, PSO readiness and resource state transitions, using only source-bound owner-private event IDs. Identify the first missing or wrongly mapped operation, then add a minimal negative regression before patching Victory code.

Rollback: revert only this R313 squash commit. The historical R50, GAME, source `dev` and legacy `github-workspace` are preserved; do not erase private capture to improve disk space without separate owner-local receipts.
