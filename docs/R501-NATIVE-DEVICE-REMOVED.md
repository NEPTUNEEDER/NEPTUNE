# R501 native preload-worker experiment — device removed

Date: 2026-12-07. **Owner-local experimental GPL-derived runtime only.** No commercial game, private screenshots, logs, shaders, keys or derived source are published here.

## Objective

Test whether reducing pipeline preload workers from 12 to 8 improves long-session stability or frame pacing without changing R488 executable, original title bytes, input script, compiled DXIL manifest, 30 FPS cap or 2500 MB streaming budget.

This is **not** a fully controlled same-scene A/B test: both runs use a shared shader cache, and captured scenes differ.

## Native evidence

| Field | Exact observation |
| --- | --- |
| R488 runtime executable SHA-256 | `1c33b30f48ec1f8c65ed7648981839ca83d0652031e0e122b12d06cf31fb4f9e` |
| Original game executable SHA-256 | `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993` |
| R501 worker threads | **8** |
| Native process ID | 15740 |
| Requested run duration | 540 s |
| Observed wall duration | **451.294 s** |
| Native exit | `-2005270523` = `0x887A0005` |
| Strict soak verdict | `NATIVE_EXIT_NONZERO` |
| R501 final state SHA-256 | `19f2518926c3e32252fa5b1a18186062ac50a1dd00bd02e09f9db87788919150` |
| R501 stderr SHA-256 | `61a66095e9ff5f101b616155918b8058f2f6d275b5fe046981668ebe85650286` |
| R501 crash log SHA-256 | `6c50b8c30b8a5c0ccb929d67729a1a319a8ddaf00096a2f6df0d9e85c33864a6` |

Native stderr measured 32,100,674 bytes. Crash log reports **DXGI_ERROR_DEVICE_REMOVED** after one GPU submission and one command list in flight, without DRED breadcrumbs; there are insufficient data to identify the particular GPU instruction/resource responsible.

The process produced identity-bound native window PNG captures. At checkpoint 375 seconds, direct image inspection found a fully colored indoor dialogue scene and an in-game `NEPTUNE STATUS` overlay reading approximately **21 FPS**, frame time **48.2 ms**, 1% low **6 FPS**, GPU busy **51%**. This is scene rendering evidence, NOT causal player-controlled gameplay evidence. The binary's SHA-256 was reported unchanged by the strict runner.

The remote long-running command transport returned an internal failure, so a **signed long-running command receipt was not returned**. Final state, independent process observation, SHA-pinned raw logs and postmortem analysis support the reported native crash. This separation is deliberate.

## Postmortem frame pacing

A fresh Windows PowerShell parser verified the exact native state, stderr and crash log before measuring 86 Present/FPS logging windows. It retained 54 **high-draw windows** (more than 500 draws/frame, zero pipelines pending); this filter does NOT establish world gameplay.

| Metric | R494 — 12 workers | R501 — 8 workers |
| --- | ---: | ---: |
| Process lifetime | 543.377 s, clean exit | 451.294 s, device removed |
| High-draw FPS P50 | 16.8 | **15.9** |
| Median across windows of Present P95 | 79.3 ms | **81.3 ms** |
| High-draw windows sampled | 75 | 54 |
| High-draw windows with Present P95 above 50 ms | 75 | **54** |
| Worst reported longest Present gap | 10,109.1 ms | **2,381.9 ms** |

Different scene and cache states prevent attributing the differences to worker count. **Reducing preload workers to eight has not demonstrated improved frame pacing or native stability.**

## GPU driver hypothesis — read-only check

A separate signed local query `NEPTUNE.exe nv-profile` reported **both NEPTUNE.exe and larp.exe have no NVIDIA shader-heap profile**, therefore the NVIDIA driver is using the source-described default **512 MiB shader heap**. LARP's own docs identify this as a possible cause of `0x887A0005` with many pipelines and advise 1024 MiB for 8 GB GPU systems.

This is a **hypothesis, not verified causal attribution**. The driver setting was NOT changed. It is a persistent system-level setting requiring deliberate approval, a before-value record and rollback.

## Audit and restoration

- Strict R501 runner SHA-256 `c97ec94004ecc398bc2168fa9ba9d9d43bfc14bd335f269c854e9a32186780af`; file-write receipt `8cf4b8aa90f96f6a78a89409`
- Runner verdict self-test: 7/7 cases PASS, signed run receipt `a42a557b1a3d8a335d80e3c1`
- R501 postmortem audit script SHA-256 `e7df9cd317328c2efc1de80bb21c4737442b7df4cf67de60f26cc543a77b4170`
- Audit self-test: 4 valid fixtures, one invalid ignored; signed run receipt `7b8ecaaa5a91d923dc5817ea`
- Postmortem audit: exit0; signed execution receipt `94cc81a2708e1896898c0bcc`, signature independently verified
- Preserved R458 known-good executable SHA-256 `cbb5b74bebbb0b8b8c83386254f18e6cb3d635ea30c3f9afb23d86470adf1466`
- No changes to scheduled tasks, production activation, game or known-good executable

**Long soak FAIL · Stable 30 FPS FAIL · Player-controlled gameplay UNVERIFIED · Production release BLOCKED.**

Next: capture D3D12 DRED fault/residency evidence before changing multiple performance knobs. For any performance claim, correlate frame IDs with PSO creation, streaming retries, CPU submission and GPU fences, and compare like-for-like scenes.
