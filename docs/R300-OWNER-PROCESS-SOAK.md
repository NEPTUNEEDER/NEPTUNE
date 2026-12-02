# R300 — Owner-safe process soak sampler

Date: 2026-12-03
Phase: INTEGRATION
Repository: NEPTUNEEDER/NEPTUNE, protected main
Target: Windows x86-64; owner physical PowerShell 5.1 and GitHub Windows runner

## Boundary

The existing owner-local legacy Victory-derived runtime
(`github-workspace`, source HEAD `a4d6749a553b1213c7818ca84860781833122ae7`)
can map and bind the owner title in **bind-only** mode. It is not
the small `neptune-pe` crate currently checked into GitHub main.
R298 did not enter guest code. R300 does not add guest execution.

The new **`tools/r300-process-soak.ps1`** observes one already-running
Windows PID for a requested bounded interval (1 to 300 seconds).
It does not launch, attach to, inject into, suspend, signal, terminate
or otherwise control the observed process.

This is separate from GPU instrumentation and separate from gameplay.
Process uptime, private memory or CPU usage alone cannot prove a
rendered frame, title progress or frame time.

## Measurement

CSV columns, recorded with monotonic elapsed time:

```text
utc,elapsed_ms,private_bytes,working_set_bytes,cpu_ms,threads,handles
```

The observer stores a SHA-256 of its own CSV, a private-memory
high-water mark, a working-set high-water mark and sample count.
It binds the observation to the **expected image name**,
**on-disk executable SHA-256**, and **initial process creation time**.
An optional externally recorded UTC start timestamp is compared
within 100 milliseconds. Each sample compares process start ticks
to catch PID reuse. The executable hash is rechecked at the end.

The on-disk SHA-256 is NOT an independent dump/hash of the already
mapped executable pages. Loaded-code integrity and guest execution
are not implied.

Identity, collision, missing parent directory, junction/reparse
parent, nonexistent PID, unexpected process name and invalid sample
intervals fail closed. The CSV is opened exclusively in
`FileMode.CreateNew`. There is no automatic restart, cleanup of
other files or process termination. Abrupt process exit records
`R300_PROCESS_EXITED_BEFORE_SOAK_END`, not PASS.

## Reproduction

The script only watches a preexisting process. Replace the example
PID, start timestamp and output path with values observed on the
owner machine. Keep the CSV PRIVATE and out of Git history.

```powershell
powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\r300-process-soak.ps1 `
  -ProcessId <observed-pid> `
  -ExpectedImageName victory `
  -ExpectedImageSha256 DE460C1F561D644FC45B01C5AE356B641CC1A2A3E01332A27589B588AC2709C3 `
  -ExpectedStartUtc <process-creation-UTC> `
  -OutputPath D:\Projects\NEPTUNE\investigation\R300-TITLE-SOAK.private.csv `
  -DurationSeconds 120 -SampleMilliseconds 1000
```

Do not invoke this from inside the GitHub Actions checkout against an
owner title. Hosted CI uses its own PowerShell PID as a harmless
native integration fixture.

## Owner-local evidence

The original test script was authored before the observer.
The first owner Windows 5.1 test failed with
`R300_RED_IMPLEMENTATION_MISSING`, exit 1.
After implementation, the same test on the Windows host produced:

```text
R300_NATIVE_PROCESS_POSITIVE_PASS samples=5
R300_PROCESS_NEGATIVES_PASS cases=6
R300_OBSERVER_TEST_PASS
EXIT 0
```

Positive = 1 second observing the current PowerShell process.
Negatives = existing output, wrong SHA, wrong executable name, absent
PID, illegal sampling interval, and nonexistent output parent.
Original signed owner receipt ID: `e0bf079b4819bc51ff2e50f6`.

An execution preflight of the owner-local `R297-GAME-LAUNCH.ps1`
revalidated its AST, exact runner hash, unchanged title hash, disk
guard and absence of concurrent title processes:
`R297_EXEC_PREFLIGHT_PASS`, signed receipt
`c7b7bb8d9c3e7aabf34f862c`.

Two unrelated, externally owned `victory.exe` PIDs were momentarily
visible during R300 inspection; both disappeared before exact process
internals could be captured. Their purpose and exit status remain
UNKNOWN. One Desktop Win+R input was confirmed injected, but the
subsequent text input was denied by the live pixel/foreground guard.
A fresh retry observed a different foreground and was stopped.
No owner game-launch command was delivered by this work.

## Hosted CI

`.github/workflows/ci.yml` runs
`tests/r300-process-soak.ps1` in Windows PowerShell 5.1.
Require all three exact positive/negative CI markers before merging.
This verifies process observation and fail-closed argument handling
but does not test GTA VI graphics, guest entry or title soak.

## Disk cleanup evidence

The earlier owner-created isolated Cargo build directory
`investigation/R297-VICTORY-TARGET/release/build` was already absent
at the next R299 surgical cleanup attempt. The cleanup command
failed pre-mutation with `PathNotFound`; no directory was deleted
by that command. A later read-only listing retained `victory.exe`
and its PDB. Do not attribute any free-space change to R299 without
an observed before/after of the same deletion.

## Invariants

- Never redistribute or check in game bytes, shader caches or private CSV.
- No runtime claims from compilation, mapping or OS process sampling.
- A process exit before the requested interval is not a successful soak.
- A success after 120 seconds is only **process liveness**, not gameplay.
- Protect GAME, R50, ref, dev, source worktrees and operator-owned tasks.
- Do not remove repo branch rules or skip existing mandatory CI.
- Production ETA UNKNOWN.

## Rollback

Use a fresh integration branch to revert only the R300 squash commit
once merged. Re-run exact-head `publication-policy` and `windows-native`.
Keep owner-only diagnostics and existing known-good checkpoints.
