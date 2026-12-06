# R368F–R368I — Warm-cache provenance and Win32 cooperative close

Date: 2026-12-06 Asia/Bangkok. Classification: INVESTIGATION. Evidence-only original text. The isolated LARP executable and its inherited GPL source remain local. No game binaries, shaders, caches, captures, account data or Microsoft DLLs are committed.

## Fixed identities and comparison boundary

- Authorised title input SHA-256: `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.
- Isolated LARP F5 local Git commit: `b892cbfd60a10c037b3f9ba633c2f136db2e0423`.
- Native x86-64 EXE SHA-256: `F118310FD4DB51FD9448AA56504F013A89F968F8B2F71948A08231EA5FF5DA47`.
- App-local, Authenticode-verified Microsoft Direct3D Agility SDK 1.620.2: x64 `D3D12Core.dll` SHA-256 `70A6D47D335B4A15180544C01A35B84474522A369DC582D85FE057313A3AEAA0`, `d3d12SDKLayers.dll` SHA-256 `3140822F550003D322B0A0681E0C40AF7364C561296A1D7EEB96B3258C9CD32D`.
- Tests use `series-s`, `--stream-budget 2000`, 12 GiB private-memory guard, no scripted game input, bounded private evidence directories and unchanged local title file. This does not establish gameplay, legal-screen acceptance, full shader parity, GPU ownership or sustained FPS.

### Reproducible warm shader and pipeline cache staging

The R368E owner-private cold cache was copied to a *new* E: path by `robocopy /E /R:1 /W:1 /NFL /NDL /NJH /NJS /NP /XJ`. Source is preserved as read-only evidence:

```text
SOURCE D:\Projects\NEPTUNE\private-evidence\R368E-LARP-F5-AGILITY-240S-20261206\cache
TARGET E:\NEPTUNE-R368-LARP-F5-RUNTIME\warm-cache-r368f
SOURCE FILES = DEST FILES = 52886
SOURCE BYTES = DEST BYTES = 777587340
ROBOCOPY_EXIT = 1 (files copied, not an error)
```

Two critical files were checked again after copying and across subsequent runs:
- `pipelines\created-pipelines.bin` SHA-256 `6AC73D27F335833950E7A4B97EE12666F90A20AC21D1D85D9B72793B0259F708`.
- `pipelines\created-shaders.bin` SHA-256 `D1B2DA93EF93A869E15A40766E55347CBAC0214A4E132F81038CE85A8C09685D`.

Count and byte parity plus these hashes establish an accurate initial warm seed. They do not establish that warm cache improves timing or memory usage; other cached files can be updated during runtime. The title cache remains owner-private, not a Git artifact.

## Defect A — Wrong Win32 close message

Source `crates/larp-hle/src/modules/lifecycle.rs` lines 166–176 explicitly hooks `WM_SYSCOMMAND` when `(wParam & 0xFFF0) == SC_CLOSE` and calls `end_title("window closed", ...)`. Lines 303–307 show the title suspend route saves pipeline cache before `TerminateProcess(GetCurrentProcess(),0)`. This is a cooperative *title-layer* shutdown path; it is not a license to force-kill an unrelated process.

R368E harness previously sent `PostMessage(hwnd,WM_CLOSE,0,0)` directly. That message is not intercepted by the LARP handler and was forwarded to the title's original window procedure. R368E thus ended after 240.079 seconds with `WM_CLOSE_ACCEPTED=1` but `COOPERATIVE_CLOSE_TIMEOUT`, not a native exit receipt.

The isolated follow-up harness uses exactly `PostMessage(hwnd,WM_SYSCOMMAND,SC_CLOSE,0)`, with a previously verified `HWND`, PID, process creation time and executable hash. It does not call `TerminateProcess` or `Stop-Process`.

## R368F — 45-second SC_CLOSE positive, exit-witness negative

Pinned runner `tools/R368F-OWNER-LARP-WARM-SCCLOSE-45S.ps1` SHA-256 `2A2E2EDDA625261381EB93D34BA695B9555B1DED130E4319348AA6C67BB9482A`. Native PID16588, `OBSERVED_WALL_S=45.048`. `SC_CLOSE_ACCEPTED=1`; independent process census confirmed process absent. No private memory sample crossed guard; input hashes were post-run checked unchanged. However `Start-Process`'s managed `ExitCode` was observed null after the shutdown path, giving `CHILD_EXIT_CODE_UNKNOWN` and wrapper exit110; this is a **harness exit-witness failure**, not a proven nonzero native exit.

- Raw local state SHA-256 `73161C7197EC9F5BD3D3E576779A696398CBD9D5B4908C87223C8FA669591D41`.
- Signed coding command receipt ID `5b90013a62aac67781213a7e`, signature verified true, result **observed_failure**, exit110.

## R368G — 240-second memory observation, UINT32 test-harness failure

A second pinned script `tools/R368G-OWNER-LARP-WARM-SCCLOSE-240S.ps1`, SHA-256 `9723DE4EA8914C2DCF7050665900D42D27F6B6BD40BA59E3FC5F2591B90A911B`, reused the same EXE and warm cache with the unchanged 12 GiB guard. Native PID15068, `OBSERVED_WALL_S=240.052`, approximately 48 private-memory samples, sampled peak **9,916,493,824 bytes (9.24 GiB)** at wall207.544. No memory-guard hit was recorded. `SC_CLOSE_ACCEPTED=1`, and later process census showed no LARP process.

The newly introduced Win32 exit-code witness had a *new harness defect* before it could call `GetExitCodeProcess`: PowerShell 5.1 interpreted literal `0xffffffff` as signed `-1`, so assigning `[uint32]$nativeRaw = 0xffffffff` threw `Cannot convert value "-1" to type "System.UInt32"`. This exact negative behavior was reproduced by an independent synthetic PowerShell command; `[uint32]::MaxValue` and `[uint32]0` were valid controls.

- Raw local state SHA-256 `4C73C7C4A5F9BA88695C82C6C44D292F924B6C88BE910A533C53B94A8ADF1250`.
- Signed command receipt ID `144c2f40b7bcd7860e3fb0ee`, signature verified true, result **observed_failure**, exit110.
- The process was not observed crashing; this is a **240s bounded-memory observation PASS**, but **not a full 240s clean-shutdown PASS**. No final post-run input-hash confirmation was emitted by this failed wrapper.

## R368H — Independent signed Win32 exit regression PASS

Two synthetic native-process controls first ran `cmd.exe` with exit code 17. The expected 17 was observed both through `System.Diagnostics.Process.ExitCode` and Win32 `GetExitCodeProcess`, including with redirected stdout/stderr. The PowerShell UInt32 sentinel negative case was separately reproduced.

New pinned runner `tools/R368H-OWNER-LARP-WARM-EXITWITNESS-45S.ps1` SHA-256 `E969F18F088383B7A9952A2258A87799797D55EB3483A28C786345C765E3AB8E` initializes `[uint32]$nativeRaw=0`, refreshes the process and queries the retained native handle.

```text
NATIVE_PID=15080
OBSERVED_WALL_S=45.054
SC_CLOSE_ACCEPTED=1
WIN32_EXIT_QUERY=1
HAS_EXITED=1
NATIVE_EXIT_CODE=0
INPUT_SHA256_UNCHANGED=PASS
CODING_EXIT_CODE=0
TIMED_OUT=false
SIGNED_COMMAND_RECEIPT=ceddcf069f97864e7e38aba3
SIGNATURE_VALID=true
```

- Raw local state SHA-256 `F803417710DADEDD6E888A0A612D91C911DCAC41BA2460A5E015D3D109BC0C71`.
- Signed command receipt SHA-256 `76E2E856BB9037D68459B15EBCDF2FB060424556851DAC28F9868046D2A6D087`.
- Command script write receipt `f827184f66cc2060e1745293` independently verified.
- Live process census after run was empty for LARP. No forced termination was requested.
- **PASS:** bounded 45-second native process, owner-handle close semantics, Win32 native exit code0 and signed execution chain. **NOT TESTED:** full 240-second clean-shutdown confirmation with the repaired witness.

## R368I — Concurrent-owner prestart denial, not a title failure

The 240-second follow-up with the corrected Win32 exit witness was prepared at `tools/R368I-OWNER-LARP-WARM-EXITWITNESS-240S.ps1` SHA-256 `E2BEA077D9A7ECEC7629E2014CA95FB4DEE004C3A134AA4C05B8E7B884251084`, syntax parse PASS, write receipt `8ae722a19027b06862d83b2e` verified true.

Attempted signed coding command receipt `a0a61c24305da7d9a8f62e04` independently verified signature valid but reports `PRESTART_DENIED=CONCURRENT_RUNTIME`, exit110. No R368I output directory was created and **no title run was started**. The competing process was PID16884, owned by a separate `R371-OWNER-LARP-WARM-SCCLOSE-540S.ps1` experiment, using the same pinned EXE. It was not stopped or altered. Do not misclassify this as an R368I soak failure.

## Differential and remaining gates

```text
DIVERGENCE STATUS: FAIL (R368E shutdown before repair)
EVENT: cooperative title close after time bound
SUBSYSTEM: native Win32 host lifecycle
EXPECTED: WM_SYSCOMMAND/SC_CLOSE -> end_title -> cache save -> native exit0
ACTUAL BEFORE: WM_CLOSE posted, owner child did not exit within 25s
FIRST DIFFERENCE: WM_CLOSE (0x0010) vs WM_SYSCOMMAND (0x0112) / SC_CLOSE (0xF060)
REGRESSION: R368H exact-source native 45s signed PASS
R368G 240s MEMORY OBSERVATION: PASS (sampled)
R368G 240s COMPLETE CLEAN SHUTDOWN: NOT TESTED (harness cast failure)
R368I 240s RETEST: BLOCKED before launch due concurrent R371
F5 IN-GAME KEY CAUSALITY: UNKNOWN
ACCOUNT PICKER -> WORLD GAMEPLAY: NOT TESTED
SUSTAINED FPS/P99: NOT TESTED
PRODUCTION: BLOCKED
```

The R368E title screenshot and pipeline progress are documented separately in `docs/R368D-R368E-LARP-AGILITY-SHUTDOWN.md`. Runtime cache prewarming does not imply renderer correctness, nor does a native exit0 imply world gameplay.

Rollback: discard only the isolated R368F–I runner scripts or E: warm-cache copy if independently proven expendable; preserve the owner-private receipts and cold-cache baseline. This report is revertible via a normal Git commit; no original runtime source, protected checkpoint or game data was altered.

Next safe action: observe the concurrently running R371 session's own completion, memory guard and signed receipt without ownership interference. When that session is no longer active, a separate exact-source 240-second Win32 exit-code run may proceed if still needed. No manual process termination and no automatic account/legal interaction.
