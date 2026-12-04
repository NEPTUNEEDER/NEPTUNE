# R324 Owner-native paired Present reproducibility

Date: 2026-12-04 UTC

## Scope

Evidence-only native Windows execution of the existing R323-instrumented legacy Victory runtime. No engine source, proprietary game file, private capture, memory address, shader binary or game-derived artifact is committed to this repository.

## Exact baseline

- Owner-local legacy source commit: `68b04865e76d107dd398604ba246f52ea6d2e2c8`
- Existing native `victory.exe` SHA-256: `C40FD2DF044FFC5DB3026256FCC5009BC8BC40378578613475BCE5AB435D171A`
- Input game executable was checked by a private hash-pinned launcher before and after execution, and remained unchanged.
- Owner PC: Windows x64 / RTX 4060.
- Launcher: `investigation/R324-OWNER-REPEAT-PRESENT-LAUNCH.ps1`, private; SHA-256 `DC165067C7A9CD934E79F99F2889DD37D445236638F269C30498234C37A5A53F`.
- Previous R323 native run, not simulated.

## Fresh R324 execution

The owner launcher was run through the locally authorized DEADBYTE MCP coding plane with `powershell_script` and a pinned script digest. Process lifetime and output were checked locally.

```text
START_UTC=2026-12-04T09:13:50.4182627Z
END_UTC=2026-12-04T09:15:54.2678053Z
EXIT_CODE=0
CLOSE_REASON=TIME_BOUND
WM_CLOSE_ACCEPTED=1
INPUT_SHA256_UNCHANGED=PASS

R315_FIRST_PLANE_RECORDS=38
R316_SECOND_PLANE_RECORDS=38
R322_SECOND_RESOURCE_SHAPES=38
R323_FIRST_RESOURCE_SHAPES=38

FIRST_TEXTURE_1920x1080_RGBA8=38/38
SECOND_TEXTURE_3840x2160_RGBA8=38/38
```

R324 private stdout SHA-256: `E9ED142C7CCC59D7D5D36848FC52BD44D07BB85449C1FE00156F1EEB25D6FD24`.
R324 private stderr SHA-256: `23F1C231F2E358602AE630BA324D963CE967842D4BF19DED215FFABB09FAD9DA`.

Signed execution receipt:

```text
receipt_id=ae960a7aa85e34b5e2bef48e
receipt_sha256=b849dca6791bedbbd9566de15067e1539fedc0eb54db8807424f4322fbcc1854
receipt_signature_valid=true
execution_exit_code=0
```

## Disk recovery and integrity

The isolated R315 worktree's generated `target/debug/incremental` build cache was deleted after checking no cargo, rustc or victory processes were active. No source, runner or protected artifact was removed.

```text
GENERATED_CACHE_PURGED_BYTES=957694435
D_FREE_BEFORE_BYTES=3715731456
D_FREE_AFTER_BYTES=4665077760
EXISTING_NATIVE_EXE_SHA256_UNCHANGED=PASS
```

## Findings and limits

The two Present planes still report distinct-sized Texture2D resources in 38 matched frame records on a second native Windows run. The existing host renderer selects the first plane for `host.present(...)`; this experiment does not read pixels from the second plane, prove its intended role, change the compositor, or establish gameplay. A successful bounded process exit is not long-session or concurrent GPU safety. The R321 parallel `STATUS_ACCESS_VIOLATION` remains unresolved.

`GAMEPLAY=UNKNOWN`
`SECOND_PLANE_PIXEL_CONTENT=NOT TESTED`
`R321_PARALLEL_REGRESSION=FAIL`
`PRODUCTION=BLOCKED`
`PLAYABLE_ETA=UNKNOWN`

## Next safe action

Design a read-only, explicit-fence, bounded second-plane pixel readback on an isolated branch, gated by resource ownership/state, with a synthetic negative test before native execution. No immediate renderer plane switch.

## Rollback

Public: revert this evidence-only documentation commit. Owner-local: R315 source remains at `68b04865`, existing runner hash unchanged; restoring deleted incremental compiler cache is unnecessary because Cargo regenerates it when next built.
