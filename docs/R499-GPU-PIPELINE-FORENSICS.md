# R499 - GPU-failure and pipeline-stall source audit

Date 2026-12-07. Read-only owner-local Windows x86-64 investigation of a private GPL-derived experimental runtime. Public `main` does **not** provide the title runtime.

## Exact observed inputs

| Item | SHA-256 |
| --- | --- |
| R498 final native state | `3ffa94166170d7e696f221ea9fe5f83e129403b7bf21ce7f608548a96a3b8274` |
| R498 native stderr | `fe7c9c7764def452bfc78f4253a50174b3ede1d131f54b7f4fa475a1ba41b82e` |
| Original game executable | `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993` |
| Source `crates/larp-gpu/src/host.rs` | `7eea6c2e1e6a66115934168d4b89e8b55e83c9a90c71e36863ffb8e0cffd20a6` |
| R499 private forensic report | `037a80766dc77a28d76946333505ee9e6c6b8498ef9b09803f4b75cf99e230a0` |

Private source HEAD: `85036fc0e766f5608061cb437ff02b21189ef74d`. The source had **nine existing tracked modifications** and one existing untracked document. This audit did not modify that source, the original game, or the R458 known-good executable.

## Finding - DRED is already implemented

The existing `larp-gpu/src/host.rs` checks `LARP_D3D12_DRED` in `dred_on()` (line 2196). When the environment variable is present, its host initialization attempts `D3D12GetDebugInterface` to enable automatic breadcrumbs and GPU page-fault capture (lines 1438-1450) **before** `D3D12CreateDevice`. During failure, `removal_data()` attempts `GetPageFaultAllocationOutput1` and `GetAutoBreadcrumbsOutput` (around lines 9095-9140).

The R498 native log reports `DXGI_ERROR_DEVICE_REMOVED` (`0x887A0005`), while the attempted breadcrumb query reports `0x887A0004` (unsupported). The previous strict runner did not explicitly set `LARP_D3D12_DRED`. An inherited environment value was not recorded, so the actual DRED enablement on that run is **unverified**. Do not interpret a failed DRED query alone as proof of the underlying GPU fault mechanism.

The next diagnostic runner adds `LARP_D3D12_DRED=1` explicitly and keeps the rest of its runtime configuration fixed. This is an **instrumentation experiment**, not a claimed fix for FPS or device removal.

## Log census - not causal profiling

A streaming scan of 166,569 stderr lines in the failing R498 run found lines matching the following broad, overlapping regex categories:

| Search category | Matching lines |
| --- | ---: |
| Pipeline | 586 |
| GPU device/removal | 384 |
| Stall/wait | 1,510 |
| Memory/budget | 2,632 |
| Input | 262 |

Counts include repeated reporting, broad keyword matches and failure cascades. They are **not** numbers of unique faults, new pipelines, stalled frames or confirmed root causes. The device-removed tail includes failed upload buffer attempts after removal, which must not be assumed to have caused removal.

## Controlled-test boundary

An independent concurrent test named R501 uses the same R488 executable with 8 preload workers, while the older R498 test used 12. **Different GameInput scripts** and a mutable shared pipeline cache mean these are not controlled same-scene A/B runs. A faster process lifetime or higher average FPS is not enough to attribute any improvement to worker count.

R502 diagnostic-runner script was saved separately and its 7-case verdict self-test passed. At the time of this document, **its native soak had not been launched** because an existing R501 process owned the GPU. Do not publish a native gameplay or stability verdict for R502 without its final state, process identity, hashes, frame pacing and exit status.

## Next evidence gate

Run R502 alone after the existing GPU process exits. Require native state and crash-log evidence. Compare same-scene input and GPU/CPU frame timestamps; preserve the original binary, source known-good and raw receipt bytes. If device-removal diagnostics remain unsupported, record the precise HRESULT and capture queue/fence/resource lifetime through existing native instrumentation rather than adding a duplicate DRED implementation.

**STABLE_30_FPS=FAIL. PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED. PRODUCTION_RELEASE=BLOCKED.**

This public report contains no proprietary game bytes, images, logs, caches or private runtime source.
