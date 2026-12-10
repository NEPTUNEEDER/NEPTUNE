# R1310–R1330 native PSO worker concurrency experiment

2026-12-10 Thailand / Windows x86-64 / RTX 4060 / D3D12.

**Evidence, not a fix claim.** Built on the existing R1310 runtime and its 575-second native runner, with no new shader translator, governor, game copy, preloader, framework, or production source mutation.

## Targeted question

R1310, using automatic preload workers (nine observed), logged `PipelineWait` and several `PipelineMake` workers during its frame-4051 stall. At the first 1-second watchdog event: a recording thread was in `PipelineWait` for ~803ms while multiple worker/title threads made PSOs. The 3s and 9s reports were subsequent samples, **not a continuous 9-second proof of any one wait**. The GPU was not doing 9s of shader work: a nearby queue reporting window had ~2.04ms of graphics execution per frame and a maximal unsent-submission gap of ~1527ms, also from reporting-window data.

The source `crates/larp-gpu/src/pipeline/make.rs` already has `LARP_PIPELINE_WAIT_MS=8` first-frame wait budget, existing `PipelineWait` / `PipelineMake` observers, and a preload-worker environment override. The experiment therefore changes **only** the existing preload-worker count from automatic nine to explicit four. The source, binary, existing diagnostic/trace paths, graphics correctness rules, and resource guards remain unchanged. An 8ms wait budget must not be misrepresented as a universal wait timeout; later pipeline waits may still follow the pre-existing wait-for-all policy.

## Exact native identity

- Executable `E:\NEPTUNE-R1310-PRESENT-WATCH-RUNTIME\NEPTUNE.exe` SHA-256 `3DA23612FFEF578CF96C8F7DE42031F0AF8470CCE48335195DD6C66B40BAA687`.
- Game `D:\Projects\NEPTUNE\GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe` SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.
- Original SARC0015 Save Game Data SHA-256 `67B259C7193159AEB0044A6B1CE918B878FA62918ECE24CAD369FC9D5511EB4E`; Save Game Header SHA-256 `E6123C837689DCFA49935E57A9D85911C03DA970256A01BD125D12F024612F10`. Both verified unchanged after R1330.
- R1330 uses an **isolated v1 copy of the supplied original SARC0015**, not New Game. Stage script `E:\NEPTUNE-R1330-ISOLATED-SARC0015-STAGE.ps1` SHA-256 `F8A47446E9C01B0B2F8D1001DED157F4EDD6A27FA2235EF8E89E1237AD4FCFE5`; isolated import provenance SHA-256 `536A45C769E3A806B8C730BFBD4B965086DEB041D8DFFAC9F5F84485BD0F2328`.
- R1330 runner `E:\NEPTUNE-R1330-NATIVE-WORKERS4-575S.ps1` SHA-256 `D20EFFE3E64BC4815870101755BFA55F13F4024C68CDFB6AA71E6C5068503DC0`, soak-verdict selftest **10/10 PASS**. Logs independently show **four pipeline workers started**.
- **Runner invocation error boundary:** the remote coding command initially returned `tool failed internally`. A later Win32 observation found the actual runner PID 2768 and native PID 9424 continuing, so the command was **not retried**. Native shutdown and output files were observed and separately verified. The original runner-call terminal receipt / runner process exit code is **UNVERIFIED**, not a PASS.

## Direct native comparison

| Measured output | R1310 automatic 9 workers | R1330 explicit 4 workers |
| --- | ---: | ---: |
| Native PID | 9380 | 9424 |
| Native runtime | 342.857s | 399.184s |
| Native exit | 0 | 0 |
| Closing reason | RESOURCE_GUARD | RESOURCE_GUARD |
| 575s soak | **FAIL** | **FAIL** |
| State-pinned Win32 PNG SHA-256 | 13/13 | 19/19 |
| State-pinned Win32 memory census SHA-256 | 9/9 | 10/10 |
| State-pinned stdout/stderr SHA-256 | 2/2 | 2/2 |
| FPS P50, reporting windows | 19.3 (64 windows) | 18.9 (76 windows) |
| CPU prepare P95 | 22.7 ms | 22.7 ms |
| D3D12 graphics queue P50 | 28.65 ms | 29.10 ms |
| D3D12 graphics queue P95 | 39.92 ms | 38.59 ms |
| D3D12 compute queue P95 | 5.02 ms | 5.29 ms |
| MIP missing/frame P95 | 57.62 | 23.53 |
| Pipeline-drop reporting windows | 5 | 0 |
| Present watchdog events >=1000ms | 4 | 1 |
| Stall watchdog events >=3s | 2 | 0 |
| Observed re-demand cache-cap matches | 3728 | 4415 |
| Re-demand bounded history lost | 1602 | 2069 |
| Last rolling 60s FPS | 16.163 | 15.814 |
| Last rolling 1% low | 4.937 FPS | 4.503 FPS |
| Last rolling 0.1% low | 2.128 FPS | 2.265 FPS |
| Observed inter-present stutters >=50ms | 2096/7066 | 3121/8512 |

R1330 was **56.327s longer** and recorded fewer long-stall watchdog events and fewer pipeline-drop reporting windows, but its median host FPS was slightly lower, and frame-time consistency was still poor. The run was not a fully controlled A/B: runtime duration, cache state, scene timelines, system memory headroom and in-world orientation may differ. Do **not** assign those changes causally to preload-worker count.

R1310 minimum observed free RAM: `8,309,020 KiB`. R1330 minimum observed free RAM: `8,336,888 KiB`. Both eventually crossed `8,388,608 KiB` memory guard and closed cooperatively. R1330 peak observed private bytes `17,537,376,256`.

## Independent verification

R1310 original `E:\NEPTUNE-R1320-R1310-FORENSIC-VERIFY.ps1` was rerun against its exact pinned state SHA-256 `31CB7787033DF4E2A171BC6CFF05706C961799B1F6C2A62EF7552085A84DA9D6` and returned exit 0.

R1330 derived checker reuses the same verified forensic contract with new file/PID/SARC/hash preconditions and a positive check of observed `workers=4`. Verifier:
`E:\NEPTUNE-R1340-R1330-FORENSIC-VERIFY.ps1` SHA-256 `1EBA7DEEC791E16DC821E25C8579C2450C2834FE6CCA9EF4CE86BA06B9A4831C`. Command exit **0**, coding receipt `3eba9ec9e7be9ef41b5741b6` signature verified. Native state SHA-256 `564B2E49558C1618A444FFE66ACA9AC16BF5D6D1E1976EEC24CDD927D7B3B5B4`. Stdout SHA-256 `3EE824328B22CA3EF484FBF721A2E759B38F618625B2174A45699CAE3114C8D6`; stderr SHA-256 `9C19252C6A116CAF58F382DF174DE810211F9048B6759E38C4F022BF8E74BF17`.

Read-only Win32 comparison:
`E:\NEPTUNE-R1341-R1310-R1330-SCENE-COMPARE-20261210\R1310-R1330-T210-T300-T330.jpg`, SHA-256 `1A4904D8EAF17AFE6CF469DE0C8367E20C2C9ABA3D15B01E468DA726587F5242`; provenance SHA-256 `C2376804F98A6AB46D53206133B81F82DD1C8D3B33DBD27A2FCC310C7D92D896`. T210 is roughly the same nighttime waterfront deck; T330 is around the same building door; T300 vantage points diverge. **Matched save and script do not imply matched world state, camera or light.** Purple/yellow vegetation fringe repair remains **UNVERIFIED** and renderer parity not established.

Signed private owner-machine receipt (not uploaded):
`D:\Projects\NEPTUNE\private-evidence\NEPTUNE-GAMEPLAY-RECEIPT-R1330-20261210.TXT` SHA-256 `1EB2E8491C95176C64666ECD5C10262EF74B5D11307A0B1FC806E075013D6018`; Ed25519 coding-write receipt `e6355b9df082580f9d47a6e4`, signature verified, exact file hash read back.

## Engineering outcome and gate

- Keep nine-worker existing default until properly controlled matched-state testing proves an alternative, **not** because nine is proven optimal.
- The first defensible next test is a matched-scene/pipeline-cache controlled A/B of two worker counts with identical resource policies, native images, GPU timestamps and event timing; isolate driver/runtime memory effects. Do not shortcut waits for lasting work or drop draw/dispatch solely to improve FPS.
- The R1310 frame-4051 PSO `PipelineMake` / `PipelineWait` evidence identifies a suspect path, not confirmed complete root cause. A small bounded slow-wait hash and queue-depth diagnostic may be appropriate in an isolated candidate; no new precompiler or governor framework.
- Wave64 compute refusals **0 observed in these runs** does not prove every Wave64 PSO supported.
- No production source mutation, no broad LARP environment/API rename, no GitHub main merge. Preserve original binaries, saves, build, and known-good rollback.
- **Native gameplay OBSERVED; 575s SOAK FAIL; stable 30 FPS FAIL; image parity UNVERIFIED; input-to-actor causality UNVERIFIED; production release BLOCKED.**
