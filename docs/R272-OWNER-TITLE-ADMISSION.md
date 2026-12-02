# R272 — Owner title admission and host-resource evidence

Date: 2026-12-02
Source under test: 880381da32c9326d49a20967806c782538735a1f92ea2698265e085116c23a52
Documentation branch base: afbc0dbe6fedc3e291590f5d7bdbb6a6f2160655de5f1f332011f677939d215c
Classification: INVESTIGATION, documentation only

## Goal

Test the existing neptune-pe.exe against an owner-local title, bound to
the exact locally compiled source, without executing any guest code.
Preserve R50 and all inherited source and evidence.

## Owner Windows execution

A fresh offline native x86-64 Cargo build completed from the source SHA above.
neptune-pe.exe SHA-256:
7BA56B373100BB6D2A25FD6A84FA4A63AEB7FA4727DA7E0E31D536BD515A39BB

- title-import-admission.ps1: exit 0, read-only PE32+ checks PASS
- first-uncovered: exit 0
- probe-first-gap-host: exit 0
- probe-first-gap-apiset: exit 0
- run-verified: exit 2, R247_UNSUPPORTED_TITLE_NO_EXECUTION
- owner-local input SHA-256 before/after: identical
- guest ABI verified: 0; guest imports bound: 0; guest executed: 0

The first uncovered import has a public Win32 host export candidate,
but no verified guest ABI or guest IAT binding. A matching export name
does not establish Xbox-to-Windows semantic compatibility. No title
bytes, symbol names, keys, executable or game-derived cache are included
in this repository. Raw local paths and original input digest stay local.

## Host resource boundary

Before the test, C: free was 1,554,329,600 bytes. After read-only title
admission, C: free was 268,431,360 bytes. Another observation returned
243,728,384 bytes free. Windows pagefile allocation was observed at
5,881 MiB, compared to an earlier 4,880 MiB sample. This correlation
does not independently prove which process caused the growth.

A subsequent new PowerShell startup failed before script execution:

```text
Starting the CLR failed with HRESULT 8007000e.
```

This was a host resource failure, not a verified title-loader failure.
No unowned process was killed; no pagefile setting was modified; no
protected data was deleted. Further GPU builds and title soak were
stopped. No screenshot, gameplay or FPS samples exist.

### Later owner-machine recovery observation

A new native `cmd.exe` observation reported C: free 6,019,256,320 bytes,
D: free 4,710,916,096 bytes and no `leonida_sm.exe` task by name.
A subsequent Windows PowerShell/CIM sample succeeded, reporting
22,601,044 KiB free physical memory, C: pagefile allocated 4,880 MiB
and current pagefile usage 144 MiB. The earlier resource failure did
not reproduce during this metadata-only sample.

This proves available memory/disk at the sampled times only. It does
not establish what released the resources, a stable long-soak envelope,
or permission to run an unsupported guest image. No cleanup or process
termination was performed in this R272 continuation.

## Reproduction on an authorized local title

```powershell
cargo build --locked --offline --jobs 2
pwsh -NoProfile -NonInteractive -File ./tools/title-import-admission.ps1 -RepoRoot . -CliPath ./target/debug/neptune-pe.exe -TargetFile <authorized-local-title>
./target/debug/neptune-pe.exe first-uncovered <authorized-local-title>
./target/debug/neptune-pe.exe probe-first-gap-host <authorized-local-title>
./target/debug/neptune-pe.exe probe-first-gap-apiset <authorized-local-title>
./target/debug/neptune-pe.exe run-verified <authorized-local-title>
```

The first four commands are metadata inspection only. The final
command intentionally returns 2 for an unreviewed title. Do not treat
a successful metadata inspection as a boot gate.

## Verdict

- Fresh owner-local native CLI build: PASS
- Read-only title metadata admission: PASS
- Correct rejection of unsupported title: PASS
- Guest ABI / title boot: BLOCKED
- Gameplay, rendering, native renderer FPS, title long soak: NOT TESTED
- Host launch failure at the earlier snapshot: FAIL
- Later free-RAM and disk recovery snapshot: PASS
- Sustained host memory/pagefile readiness for long soak: UNKNOWN
- Cause of pagefile growth: UNKNOWN
- Production release / ETA: BLOCKED / UNKNOWN

Next safe action: establish stable host RAM/pagefile/disk headroom
without terminating processes not owned by this task, then validate
one original synthetic guest ABI/service boundary in isolation.

Rollback: revert the R272 documentation commit(s). No guest or runtime
source changed in this milestone.
