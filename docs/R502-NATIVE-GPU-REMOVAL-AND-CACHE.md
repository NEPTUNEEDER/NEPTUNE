# R502 GPU removal and R505 cache evidence

2026-12-07. Owner-local native Windows x86-64 test. **Experimental candidate only.**

## Native run identity

- Executable SHA-256: `1c33b30f48ec1f8c65ed7648981839ca83d0652031e0e122b12d06cf31fb4f9e` (R488 staged candidate)
- Original title SHA-256: `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`
- R502 base: R494 guarded runner, preload workers **12**, `LARP_D3D12_DRED=1`, FPS cap 30, stream budget 2500 MB, original 154-shader replacement manifest and existing shared shader cache
- The game input script is an **attempted pad-input probe**. Camera/player response was not established. Captured video frames include credits. **No player-controlled gameplay claim.**

R502 native PID **13884** exited before the requested soak duration.

| Property | Observed |
| --- | --- |
| Target duration | 540.0 s |
| Observed wall | **417.849 s** |
| Native exit | `-2005270523` / `0x887A0005` |
| Verdict | **FAIL** `NATIVE_EXIT_NONZERO` |
| Final state SHA-256 | `3399296c213adb80dfab214b81704aec2f5f9ce6c507e66af92724bb6b83985a` |
| Stderr SHA-256 | `fa368f13169f3080d565da5844894312032e7e4d4e17999ec675ecae808ac5dc` |
| Crash log SHA-256 | `b3b041f13c951f1bd367901d2ed4bef6030e80d4d235c6e14fea555df4fa7882` |

The crash log reports **GPU device removed** after one submitted command list and `breadcrumbs (done/count, list) []`. DRED was requested and the log exposed an empty breadcrumbs list. The specific faulting command/resource remains **unidentified**.

The guarded runner returned exit 1 on the native crash. Its signed coding-command receipt `d0eb00d393f6e6ee05d785fa` verified. The durable coding task reached **failed** with exit mismatch, not succeeded. `coding_task_verify` did not issue a complete-task success receipt. This report does not reinterpret a signed command receipt as functional success.

## Measured frame pacing

R502 closed-log Windows audit verified the exact state, stderr and crash-log hashes before parsing.

| High-draw timing metric | R502 |
| --- | ---: |
| Present and FPS windows | 77 each |
| High-draw windows (draws/frame >500 and pipeline pending=0) | 54 |
| High-draw FPS P50 | **5.8 FPS** |
| Median across windows of Present P95 | **204.8 ms** |
| High-draw windows with Present P95 >50 ms | **53/54** |
| Largest longest-Present-gap observation | **3065.4 ms** |
| GPU busy in actual 300-second screenshot | about **26%** |

High-draw is NOT an established gameplay or free-roam classification. The screenshot at 300 seconds was still an animated credits screen. DRED instrumentation, shared cache and scene differences prevent comparison against R501 (8 workers, 15.9 high-draw FPS P50) as a controlled preload-worker benchmark.

R502 postmortem parser SHA-256 `a0339253947ea50825348ce73a9b32b162cab2a553d0efa16ca150db998030ae`. Signed postmortem execution receipt `65ed8742ec868712f642188b` was verified.

## R503 NVIDIA profile attempt

A read-only `NEPTUNE.exe nv-profile` check on the owner Windows host proved both `NEPTUNE.exe` and `larp.exe` had no assigned NVIDIA shader-heap profile, leaving the driver-described **512 MiB** default.

A guarded **Administrator** attempt to set **1024 MiB** returned:

```text
NvAPI_DRS_SaveSettings failed (-175)
```

NVIDIA defines `-175` as `NVAPI_ACCESS_DENIED`. Signed attempt receipt `2c523d313e5d642419f2516d` confirms the failed action, not a successful change. Post-failure readback again showed both executables at **default 512 MiB**; signed readback receipt `2707255b448981ad631adb6f`. Do not report 1024 MiB as applied.

The NVIDIA `C:\ProgramData\NVIDIA Corporation\Drs` directory and its `nvdrsdb0.bin`, `nvdrsdb1.bin` files were observed to exist. A read-only elevated ACL inspection observed broad Administrators and Everyone permissions. The directory-missing hypothesis does **not** match this machine. No driver database, ACL or lock file was edited or deleted. The NVAPI denial reason beyond its access-denied status remains unresolved.

## R505 compiled pipeline cache

Exact-path read-only inventory under `E:\NEPTUNE-R394-UX-FRESH-RUNTIME\cache\pipelines`:

| Item | Observation |
| --- | ---: |
| Cached pipeline blobs | **83,912 files** |
| Compiled blob bytes | **3,838,139,892 bytes** |
| Blob directory fanout | **256** |
| `created-pipelines.bin` | **51,749,998 bytes** |
| `created-shaders.bin` | **197,513,860 bytes** |
| Blobs below 64 KiB | **64,601** |
| Blobs at least 1 MiB | **5** |

Inventory script SHA-256 `b7f4964cfc3df50cbf557a16f94dbaaa7b7f3e6a108ab09c78f4e1b3df72f886`; signed execution receipt `48e165d7b44adbff9163c3be`, verified. Native R502 logs contained cached D3D12 pipeline creation operations taking several to tens of milliseconds: existing compiled blobs do not eliminate host pipeline-object creation cost. **Do not throw away the 3.84 GB known-good cache or assert that another unmeasured precompile pass improves FPS.**

## State and next bound

- R458 known-good SHA-256 `cbb5b74bebbb0b8b8c83386254f18e6cb3d635ea30c3f9afb23d86470adf1466` freshly rechecked
- Original game SHA-256 freshly rechecked
- No change to production activation, scheduled tasks, game binary, known-good, or runtime source
- No optimized EXE was built in this experiment
- Stable 30 FPS **FAIL**
- 540-second native soak **FAIL**
- Player-controlled gameplay **UNVERIFIED**
- Production release **BLOCKED**

Next action: resolve NVIDIA DRS access-denied through supported, non-destructive owner diagnostics. Independently correlate the same in-game frame IDs with title-thread PSO creation, CPU command submission, GPU fence waits and DirectStorage queue time. Require like-for-like scene tests before attributing FPS differences to a scheduling change. Keep the existing `NEPTUNE STATUS` visual baseline, then make only targeted readability edits.
