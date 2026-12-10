# R1150 — R1145 wait-all PSO negative result and GPU removal evidence

Owner-local Windows x86-64 / NVIDIA RTX 4060 / D3D12, observed December 10, 2026 Thailand. A docs-only failure report. No original game/save content, screenshots, executables, logs or hardware profile are uploaded. Preserve source and run artifacts.

## Experiment and independent scope

Reuse the **exact same** existing NEPTUNE.exe as R1130 and R1118, SHA-256 `809fa61bb126d6026e0da79c4fb16743a2ed46ff9e762a438879009b321755a3`. Original title `game_scarlett_master.exe`, SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`. Original SARC0015 source Data SHA-256 `67b259c7193159aeb0044a6b1ce918b878fa62918ece24cad369fc9d5511eb4e`; Header SHA-256 `e6123c837689dcfa49935e57a9d85911c03da970256a01bd125d12f024612f10`; both unchanged. Original SARC copied to a **new isolated game save**. R1145 save-stage signed Ed25519 receipt `8e06e82060e1fce990b9e9e4`; stage provenance file SHA-256 `8be12c72399d9375e57483d1f4f32da29583038ca17dfb606935b4cb75e49aa3`.

Reuse R1130 exact scripted input file SHA-256 `5abe8bc221e491908eb85affb56d328e66dcead2ccb741231fcbf200c5429d66`. Derived runner `E:\NEPTUNE-R1145-PSO-WAITALL-STICKS-NATIVE-575S.ps1`, SHA-256 `f190d9dd8a05e6a14a9228b2d79839e31301aa66edefccf2ac7ee63fc2d83476`. Independent line-by-line comparison with R1130 runner (442 lines): **all 45 differences explainable** by round-specific names, isolated output/save paths, provenance and the **only behavioral policy change**:

- R1130: `$env:LARP_PIPELINE_WAIT_MS='8'`
- R1145: `Remove-Item Env:\LARP_PIPELINE_WAIT_MS -ErrorAction SilentlyContinue`

Existing GPU `crates/larp-gpu/src/pipeline/make.rs` SHA-256 `9bf1ad4aaf7bfc65e68423225b33cc615278a3b3e4e7f90775fed1947fef2b57` uses first-frame 8-ms deadline before `waits_for_all()`; removing the override selects the watchdog-fed wait path, which native log confirmed `on=true`, and the budget opt-in message was absent. No new compiler, PSO scheduler, governor, shader translation or renderer code patch.

Runner selftest **10/10 PASS**, signed receipt `33fa6a6a10ef4bbd873da7d4` Ed25519 verified.

## Actual native execution and failure

R1145 native process PID **6056** launched the original game with above binary and isolated SARC. Native process operated on real Windows/RTX4060. Checkpoint240 captured an outdoor character/bicycle/road; checkpoint330 captured **player riding bicycle in heavy street scene** (sunlight, vehicles, shadows and minimap), so native 3D game rendering is OBSERVED.

The remote launcher invocation returned an **internal connector error after spawn**; separate Win32 PID/state reconciliation established actual execution. No duplicate launch. Later real game process **exited at 449.059 seconds**, negative native exit code `-2005270523`, unsigned HRESULT `0x887A0005` (`DXGI_ERROR_DEVICE_REMOVED`). Unlike R1130, the run did **not** reach cooperative 575-second TIME_BOUND close. Only **11** valid Win32 census checkpoints; 22 captured screenshot checkpoints. **LONG_SOAK=FAIL**. Device removal occurred at approx `2026-12-09T20:15:18Z`.

Raw native stderr records `host GPU device removed after 1 submissions sent ahead of 21 lists`, sampled graphics/compute queue submission, pipeline keys and command lists, but **breadcrumbs (done/count, list) []**. Thus exact responsible GPU operation cannot be identified. Later resource creation attempts failed with `0x887A0005`; these are consequences of lost device and not proof of the initiating instruction. Reference: [Microsoft DXGI errors](https://learn.microsoft.com/en-us/windows/win32/direct3ddxgi/dxgi-error) and [DRED diagnosis](https://learn.microsoft.com/en-us/windows/win32/direct3d12/use-dred). Do not confuse a recorded pipeline key in an in-flight list with the guilty shader.

Windows System event query in the corresponding local time interval returned `No events were found`; no independent TDR event detail. DRED automatic breadcrumb list was empty in this run. No GPU profile/driver/registry settings modified.

## PSO draw-drop comparison and the limits

| Evidence | R1130 8-ms first-frame override | R1145 wait-all override unset |
| --- | ---: | ---: |
| Native execution time | 578.181 sec | 449.059 sec |
| Native exit code | 0 | -2005270523 / 0x887A0005 |
| Host report windows | 110 | 86 |
| Report windows with nonzero PSO dropped draws | 3 | 0 |
| 575-second soak | PASS | **FAIL** |
| Win32 census evidence | 14 | 11 |
| Screenshot evidence | 31 | 22 |
| NVIDIA default-512-MiB shader heap advisory | YES | YES |
| Actual PSO refusal messages | 0 | 0 |

The runtime's NVIDIA shader-heap advisory is present in **both** a passing and a failing run; it does **not** establish that shader heap capacity caused device removal. The program advises changing a global NVIDIA profile to 2048 MiB, but **no profile mutation was made**. It must not be called a verified fix without exact read-back, scope and proof.

In the first 300-second report windows: R1130 FPS-window P50=30.0 / draws-per-frame-window P50=19 versus R1145 FPS-window P50=20.3 / draws-per-frame-window P50=1321. Workload is significantly different; not a valid matched A/B for FPS or stalls.

In draw-density strata from available host reports, `draws >=6000` had R1130 FPS-window P50=15.5, R1145=15.8, R1130 nonzero PSO-drop report windows=2, R1145=0. These are **report-window samples with unmatched scenes and different durations**, not proof of improved average or tail frame time. R1145 ended due to GPU removal. The wait-all policy remains **experimental and not accepted**.

## R1150 independent read-only verification

`E:\NEPTUNE-R1150-R1145-DEVICE-REMOVAL-READONLY-AUDIT.ps1` SHA-256 `93d67fcbf1ff57fb6b0dcb1cca3669db660739fba963d48ad37a7c441b592421`. Eight negative/positive parser selftests **8/8 PASS**; pinned artifact audit exit0, verified **14** core files, **22/22 R1145 original screenshot hashes**, **11/11 R1145 memory census hashes**, original GAME/EXE/SARC and input, original R1130 baseline state/log/stdout, exact failed exit, partial duration, null breadcrumbs, 86 R1145 host report windows, 110 R1130 host report windows, 0 versus 3 nonzero drop report windows and shader-heap warning in both. Audit success denotes *integrity of failure evidence*, **not rendering correctness or successful soak**.

Signed R1150 receipt ID `796a069bec0d96df34d0b32d`, receipt SHA-256 `b13f7d13fe8180d31696ff36acb118e9716b477ce53614a17e016035190bfc6e`. Ed25519 signature independently verified valid.

R1145 state SHA-256 `4d41fa3980b2e3450c9f4c7cdd9d0bffe302d663520e9b5ad8c1b7bb0ec4fe73`; stderr SHA-256 `d75365b2252286d3597ef117c59bc69cda9713cd28f80574a0164623b2a848dd`; stdout SHA-256 `c9bd2bfb903e4a4403e860e60678dce8d975bd4b4b8631f37eb9a9788b421952`.

## Status and safe next boundary

```text
R1130_NATIVE_575S=PASS
R1130_IN_WORLD_RENDERING=OBSERVED
R1145_WORLD_BICYCLE_RENDERING=OBSERVED
R1145_REPORTED_PSO_DROPS=0_OF_86_WINDOWS
R1145_GPU_DEVICE_REMOVAL=OBSERVED_0X887A0005
R1145_575S_SOAK=FAIL
R1150_SIGNED_EVIDENCE_INTEGRITY=PASS
R1145_ROOT_CAUSE=UNVERIFIED
R1145_DRED_BREADCRUMBS=EMPTY
R1145_STABLE_30FPS=FAIL
RENDER_REFERENCE_PIXEL_PARITY=UNVERIFIED
PRODUCTION_RELEASE=BLOCKED
```

No production runtime default changed. Restore/reuse the known-good R1130 environment with its 8-ms override for native soak if needed, without deleting R1145 evidence, upgrading the NVIDIA driver/profile blindly, or merging unverified source. Investigate GPU device-removed reason and queue history before another wait-all candidate. PR stays docs-only draft and unmerged.
