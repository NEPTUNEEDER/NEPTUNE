# R301 — Owner physical black-frame differential

Date: 2026-12-03 (Thailand)
Phase: INVESTIGATION
Source: legacy Victory-derived NEPTUNE checkout, HEAD
`a4d6749a553b1213c7818ca84860781833122ae7`
Repository: NEPTUNEEDER/NEPTUNE, default branch `main`

## Physical execution boundary

Owner machine DESKTOP-VI6B955, Windows x64, used the original
9-crate historical Victory-derived runtime, NOT the small `neptune-pe`
executable on current GitHub main.

A fresh release build `victory.exe`, 9,110,016 bytes, SHA256
`DE460C1F561D644FC45B01C5AE356B641CC1A2A3E01332A27589B588AC2709C3`,
was preserved from the previous R297 work. The owner-local PowerShell
launch script rechecked its own AST, the pinned original executable
and authorized title hashes, lack of colliding output paths, current
process absence, and D: budget. Owner preflight exit0, receipt
`a6087fbcc74db2e23e6a89d2`.

Separately from PR #172's process-observer tests, an interactive
owner Desktop operation injected Windows Run and executed the
SHA-pinned local PowerShell launcher with `--execute`.
The first guarded Enter action was denied as a stale desktop frame.
A second action on a fresh same-window frame was accepted.

The R297 private state file recorded EXECUTE=1 and CHILD_PID=16160.
An independent native Windows process listing observed `victory.exe`,
PID 16160, created 2026-12-02T23:01:23.960Z.
A foreground client-area window belonged to exactly the same PID.
This confirms actual native launcher execution and an actual window.
It does NOT independently identify a guest-code RIP or verify an ABI call.

## Native process observation

A private read-only sampling script observed PID 16160 20 times over
**206.129 seconds** (2026-12-02T23:02:49.676Z through
2026-12-02T23:06:15.805Z). All samples matched the expected native
process name and creation-time identity, with no exit reported.

```text
R300_SAMPLES=20
R300_WALL_SPAN_SECONDS=206.129
R300_EXITED=0
CPU_MS_FIRST=43922
CPU_MS_LAST=75469
WORKING_SET_BYTES_MIN=4759932928
WORKING_SET_BYTES_MAX=4804395008
PRIVATE_BYTES_MIN=6089695232
PRIVATE_BYTES_MAX=6103105536
THREADS_MIN=95
THREADS_MAX=98
HANDLES_MIN=1745
HANDLES_MAX=1756
```

Owner-private CSV:
`D:\Projects\NEPTUNE\investigation\R300-GUEST-PROCESS-SAMPLES.private.csv`
SHA256 `A5C8F502F0314ECF0EDC7BCEE8C4B8D8435E7E6EF1B946E0FD9A703E8A3499D2`.

This is a PASS for observed process survival, not for playable title
stability or frame production.

## Physical framebuffer observation

DEADBYTE Desktop `observe(preview=true)` returned
`terminal publication failed; outcome unknown`. The existing
Desktop action identity guard was not bypassed. An additional
owner-authorized Win32 GDI read-only capture was run locally, with
exact foreground process PID and start-time checks. It copied
ONLY the victory window's client area, not other desktop windows.
Two PNGs remain **OWNER-PRIVATE**; none was uploaded.

```text
CAPTURE A UTC=2026-12-02T23:05:22.0773469Z
CAPTURE A SHA256=C7C87302F738B3F3B785F51354C6BE802F1620D70940EDF346F1F65FB6AA247A
CAPTURE B UTC=2026-12-02T23:07:20.7393246Z
CAPTURE B SHA256=D0E3B7A2232C661A5231DD5CCC3BD8C2B5EB77E6B5B67C203466C5E703FCDE9F
CAPTURE SIZE=1818x993 RGB24
CAPTURE DELTA=118.662s
HUD EXCLUSION=upper-left 480x180
PIXELS EXAMINED OUTSIDE HUD=1718874
FIRST BLACK PIXELS=1718838
SECOND BLACK PIXELS=1718838
FIRST NONBLACK PIXELS=36
SECOND NONBLACK PIXELS=36
CHANGED RGB PIXELS OUTSIDE HUD=0
```

A distinct, owner-only C#/Win32 image differential rehashed BOTH
input PNG files and compared actual RGB bytes outside the HUD.
Exit0, owner coding receipt `515cebfd09f465e5f1ba1400`.
A physically captured old-school yellow FPSBox HUD displayed 30.0 FPS
and 33ms, with changing GPU percentage. These are numbers drawn in
an overlay, not independently validated Present events or game FPS.
The visual area remained nearly black; no scene progress was visible.

## First difference and status

```text
DIVERGENCE STATUS: FAIL
EVENT: owner capture A/B, 118.662 seconds apart
SUBSYSTEM: displayed content / presentation
EXPECTED: non-HUD game-scene pixels change during visual progress
ACTUAL: 0 RGB byte differences in 1,718,874 compared pixels
FIRST DIFFERENCE: no visible updating game-scene content outside HUD
REPRO COMMAND: owner-private R300-BLACK-FRAME-DIFFERENTIAL.ps1
ARTIFACT: owner-private PNG A/B and CSV (sha256 above)
REGRESSION TEST: owner full-byte RGB24 differential (PASS)
ROOT CAUSE: UNKNOWN
```

Do not infer that no DXGI Present occurred; a black swapchain may
still present, and an overlay may have its own independent update path.
Do not infer GPU memory exhaustion from VRAM figures displayed by HUD.
Candidate causes to falsify: no title-scene commands submitted; rejected
shader/PSO; zeroed or invalid resource contents; resource-state/descriptor
translation defect; or incomplete guest startup.

A read of active stdout/stderr through the native coding gateway was
denied `nt_open_component_refused` and was not overridden. A distinct
application log for the current process was located but measured zero bytes
at the time. This is an evidence gap, not a PASS or a claimed root cause.

## Protected state and rollback

No GAME binaries/assets/shaders/caches or PNG image bytes are in this
public repository. The full legacy Victory 9-crate source remains owner-local;
its earlier GPL/BCPack provenance issue blocks blind source migration.
Do not change R50, GAME, ref, dev or protected owner artifacts.

R299 independently reclaimed 339,800,064 bytes of generated R297 Cargo
build intermediates, with the executable, PDB, source and title hash checks
remaining unchanged. Receipt `1354476b9db780e40ffc87d6`.

Status:
- Owner Windows native launcher: PASS
- Process survival >=120 seconds: PASS
- Two client-area captures: PASS
- Visible changing title-scene pixels in this observation: FAIL
- Guest instruction RIP and HLE semantics: UNKNOWN
- Real renderer FPS, gameplay, long gameplay soak: NOT TESTED
- Production compatibility and ETA: UNKNOWN

Rollback: revert ONLY the R301 documentation integration on a clean
PR branch and rerun required CI. Keep local private original receipts.
Next safe action: obtain one bounded, redacted first title D3D12
Present/PSO/shader event from supported owner-local instrumentation to
identify the first missing/bad GPU command, without stopping the process.
