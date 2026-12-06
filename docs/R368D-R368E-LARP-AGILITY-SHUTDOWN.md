# R368D–R368E — LARP Agility boundary and incomplete shutdown

Date: 2026-12-06 (Asia/Bangkok). Stage: INVESTIGATION. Windows x86-64 / native RTX 4060 / Series S profile / same owner-provided local title executable. This note records only observed test metadata, not any proprietary game bytes, shader/cache outputs, captures, or inherited GPL source.

## Provenance

LARP GPLv3-derived isolated worktree HEAD `b892cbfd60a10c037b3f9ba633c2f136db2e0423` (F5 settings-menu alias), protected native executable SHA-256 `F118310FD4DB51FD9448AA56504F013A89F968F8B2F71948A08231EA5FF5DA47`. Owner-provided local title input SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`. No game or original checkpoint was changed by these test runs.

Both runs used a native title launch in `series-s` profile with `--stream-budget 2000 --execute` and no scripted input, distinct evidence roots, and a 12 GiB private-memory guard.

## R368D — FAIL before startup

Evidence root: `D:\Projects\NEPTUNE\private-evidence\R368D-LARP-F5-NATIVE-240S-20261206`. The pinned executable launched PID1204 but exited at observed wall time `1.343` seconds, with native exit code 0 despite a title-level fatal error. The host reported no usable D3D12 device for DLSS or FSR. The first immediately observable failure was:

```text
root signature: the console's flags dropped flags=0x3000000
D3D12 XDXR Error:
Unexpected internal Failure: D3D12SerializeVersionedRootSignature(&desc, &pRootSignatureBlob, nullptr)
larp: unhandled exception 0xe06d7363 at KERNELBASE.dll+0xc569a
```

`crates/larp-gpu/src/root.rs` calls the System32 D3D12 serializer after masking high console flag bits. Source inspection alone does not establish whether this particular failure came from an invalid root description, a mismatched serialization environment or a host API problem. The logged HRESULT/serializer diagnostic was not yet available in R368D.

## R368E — 240 seconds title survival, FAIL cooperative close

A separate run reused the **exact same native larp.exe digest** from an isolated runtime staging path `E:\NEPTUNE-R368-LARP-F5-RUNTIME\larp.exe`. That is an environment/runtime packaging comparison, not evidence for a newly compiled source-code fix. Its private evidence root is `D:\Projects\NEPTUNE\private-evidence\R368E-LARP-F5-AGILITY-240S-20261206`.

- Native PID17504 started UTC 11:23:23.791. Window process ownership was checked at `WALL_S=15.252`: 1834x1032 native window, `PRINT_WINDOW=1` and `WINDOW_PID=17504`. Private capture `capture/window-print.png` SHA-256 `1054C765279DF7ED5DD0120FBD531726A081D46E8C7CAE45E3686EFCBC950122`. No public image upload.
- At wall-time 95.994 s, private memory was `7,471,747,072` bytes. At 156.645 s, `8,102,273,024` bytes. At 212.423 s, `8,635,265,024` bytes. At 237.633 s, `8,496,996,352` bytes. These are samples, not a complete peak or leak-bound proof.
- The sampled process survived the requested time bound: `OBSERVED_WALL_S=240.079`. No sample showed the 12 GiB private-memory guard being crossed.
- The R368D fatal `D3D12SerializeVersionedRootSignature` title-level error was absent in the R368E stderr file at the check points. This **does not prove** that serializer translation is correct for all root signatures.
- At the time bound the owner wrapper posted a cooperative `WM_CLOSE` to a verified window, recorded `CLOSE_REASON=TIME_BOUND WM_CLOSE_ACCEPTED=1`, but ended with `ERROR=COOPERATIVE_CLOSE_TIMEOUT`. No normal `NATIVE_EXIT_CODE`, final log-hash receipt or clean shutdown witness was recorded in the owner state file.
- The native process remained visible immediately after the timeout but was later absent from an independent machine process listing. **How it eventually exited is unknown**. Do not infer graceful shutdown or an exit code from absence.
- Physical foreground display parity, legal-screen acceptance, user-input-caused menu transition, world gameplay and frame-rate distribution remain unverified. The captured native window proves owned window rendering only.

## Classification

`PASS` — R368E owner-bound title launch, native window ownership, survival to 240.079 s without *sampled* RAM guard hit, SHA-pinned executable reused, protected title input unchanged at last verified check.

`FAIL` — R368D root serializer title-level failure; R368E cooperative-shutdown contract.

`UNKNOWN` — R368D serializer root cause; R368E process eventual exit mechanism; allocation ownership, GPU fence retirement, complete peak memory, input-dependent gameplay.

`NOT TESTED` — world gameplay with verified input and independent visual scene transition; stable FPS and 1% low; sustained run beyond this fixed time window.

`BLOCKED` — production compatibility and release certification.

## Source-only follow-up

An isolated and unbuilt R369 investigation worktree at `D:\Projects\NEPTUNE\investigation\R369-LARP-ROOT-HRESULT-20261206`, based on `b892cbfd...`, added diagnostics-only logging to `crates/larp-gpu/src/root.rs`: returned HRESULT, version, parameter/sampler counts and input/normalized flags. New file SHA-256 `A488599F451B46161227CE27DE54059FFC5F6ED11C7244255452B5CBE65E1F0C`. Two signed coding edit receipts were independently verified and `git diff --check` passed, but **no cargo build, unit test, live title run or source commit was observed for this R369 change**. Do not infer behavioral correctness.

## Rollback and next safe action

The public evidence note and related README/timeline changes may be reverted with Git. Keep LARP source changes isolated under inherited GPLv3; do not import or relabel them into the separate original public main runtime. The local protected R50/R356/R362/R365 native executables, original GAME and R368E runtime staging remain unchanged.

Next safe action: instrument the owner-linked native shutdown path to explain why `WM_CLOSE` was accepted but the runtime failed to exit within the grace period. Use synthetic window/process fixtures before any change to memory lifetime or production execution semantics. No forced termination or legal-UI automation.
