# R305 — title descriptor mirror first-use boundary

Date: 2026-12-03 UTC / 2026-12-04 Thailand
Classification: INVESTIGATION. Not a gameplay or performance proof.
Main baseline: `42dca5a97be177968db1a1b57f93d954a6e7f1e10d3e9a71982ca0b614cfada6`
Actual guest runtime source: owner clean `D:\Projects\NEPTUNE\github-workspace` revision `a4d6749a553b1213c7818ca84860781833122ae7`.
No inherited Victory source or game-derived binary is copied into this PR.

## Three distinct bounds

The R303 physical Windows RTX 4060 probe measured D3D12 shader-visible CBV/SRV/UAV heap admission:
- 1,000,000 descriptors: accepted (`0x00000000`)
- 1,000,001 descriptors: rejected (`0x80070057`)

This is a host device limit for the tested driver, not the usable title-visible range.

Legacy `crates/victory-gpu/src/descriptor/host.rs`:
- lines 1034–1084: portable host views `PORTABLE_VIEWS = 1_000_000` and null index `views-1`
- lines 1090–1098: reserved dynamic slots `DYNAMIC = 1 << 18 = 262,144`
- lines 1127–1156: when title count exceeds the cap, `fitted = null - extra` and descriptors beyond fitted are not mirrored
- lines 2438–2452: `HostHeap::mirror(index, handle, for_draw)` checks `index >= self.count`, and warns when the *global new index high-water* increases

Thus the pinned legacy host branch has:
```text
HOST_VIEWS=1000000
NULL_INDEX=999999
DYNAMIC_SLOTS=262144
TITLE_SLOTS=999999-262144=737855
TITLE_VALID_INDEX=0..737854
DYNAMIC_INDEX=737855..999998
NULL_INDEX=999999
GUEST_REQUEST=1245184
```

Do not confuse guest request count with actual descriptor accesses.
`for_draw=true` in a mirror warning means a title descriptor was mirrored for a draw-related path. It is **not** evidence that an ID3D12GraphicsCommandList was submitted or that Present succeeded.

## Original R305 diagnostic

`tools/r305-descriptor-mirror-evidence.ps1`, owner SHA-256
`1D17ACF19716403158232294A2AD38E734F6109BDE00714B20F95E34FC61E44F`

`tests/r305-descriptor-mirror-tests.ps1`, owner SHA-256
`A564E216F624D61279F9F356F99D8F2D0113819668069B0CD6B111695A113A8A`

Both are original PowerShell code. The analysis is **read-only** and accepts only a bounded, SHA-256-pinned UTF-8 owner log. It rejects reparse-point log files, oversized/empty logs, mutated source identity, forged module/timestamp/field values, invalid host and title bounds, non-increasing high-water, incorrect for_draw fields, altered log bytes and invalid UTF-8. Unrelated warnings are ignored, not interpreted as actions.

Test-first: owner native Windows PowerShell 5.1 RED:
```text
R305_RED_IMPLEMENTATION_MISSING
exit=1
receipt=8636d72da6924756538173aa verified Ed25519
```

GREEN owner native Windows PowerShell 5.1:
```text
R305_SYNTHETIC_POSITIVES_PASS cases=2
R305_SYNTHETIC_NEGATIVES_PASS cases=9
R305_OWNED_TEST_SCRATCH_CLEANED
exit=0
receipt=b95ec93bd5b5434f7ee4e97e verified Ed25519
```

The mandatory Windows CI step runs this synthetic test only; it is not a GPU title execution test.

## Historical native game log, exact readback

Historical R297 owner-native guest `--execute` previously ran in the physical Windows environment, survived 206.129 seconds, and showed a black frame outside HUD. This R305 turn **did not launch a new game process**.

Historical owner-private stderr path:
`D:\Projects\NEPTUNE\investigation\R297-EXEC-STDERR.private.log`
Expected SHA-256:
`6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D`

Owner native R305 execution receipt `d646057135b2bc5cdd9b7414`, signature verified:

```text
R305_LOG_SHA256=6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D
R305_HEAP_CAP=1000000 REQUEST=1245184 TITLE_SLOTS=737855
R305_OOB_MIRROR_HIGHWATER=0
R305_OOB_MIRROR_WARNINGS=0 FOR_DRAW=0
R305_VERDICT=UNKNOWN_NO_MIRROR_WARNING
R305_EXACT_BYTES_AND_POLICY_PASS
```

No first draw, GPU queue submission, shader-visible descriptor index, GPU fence or Present timestamp has been verified by this parser.
Absence of an emitted out-of-bounds mirror warning is **not proof** that shader code never calculated an out-of-bounds bindless index or that no other graphics defect exists.

## Process authority and blocker

Current DEADBYTE MCP v0.15.112 is online with coding standing grant.
Native title-launch script `R304-GAME-LAUNCH-INFO.ps1` was inspected and hash-checked against its original runner, game executable and binding receipt. Output paths were absent before the attempt and the D: free-space guard was met.

Both `process_session start` attempts under the bound `powershell` profile were denied:
`process arguments exceed profile bounds`. There is no new launched title, new gameplay observation or title soak receipt from this session. Do not relaunch the same effect through a different tool to evade this gate.

## Commands

Native synthetic controls:

```powershell
powershell.exe -NoProfile -NonInteractive -File .\tests\r305-descriptor-mirror-tests.ps1
```

Native read-only historical first-hop classification (owner path only):

```powershell
powershell.exe -NoProfile -NonInteractive -File .\tools\r305-descriptor-mirror-evidence.ps1 -LogPath "D:\Projects\NEPTUNE\investigation\R297-EXEC-STDERR.private.log" -ExpectedLogSha256 6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D
```

## Verdict

- Source-derived title-slot geometry: PASS
- Synthetic parser positive and 9 negative checks: PASS
- Historical SHA-pinned log classified: PASS
- Current guest title execution: BLOCKED (process profile argument bounds)
- First *actual* out-of-bounds mirror event: UNKNOWN
- First native GPU submit/Present and gameplay FPS: NOT TESTED
- Production runtime/gameplay: BLOCKED

Next safe action: obtain a process launch profile that explicitly accepts the unmodified SHA-pinned owner title launcher, then record first host descriptor mirror/queue/Present events with bounded metadata and preserved private artifacts. Do not rewrite the runtime, copy unauthorized GDK data, infer FPS, or override access policy.

Rollback: revert only the R305 branch merge; tests/tools/docs are independent of protected R50 and game files.
