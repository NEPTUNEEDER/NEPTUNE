# R378–R381 — NEPTUNE native branding, preloader drain, memory and input forensics

**Recorded 2026-12-06 · Windows x86-64 / RTX 4060 · Investigation only · public original-source repository documentation**

This is an original evidence report for owner-local, license-segregated experiments. Public `main` still builds an original `neptune-pe` reader and synthetic fixtures. It **does not** build or ship this title runtime. The experimental runtime is inherited from GPL-3.0-or-later LARP sources and must retain GPL licensing, provenance and notices; a name change does not relicense inherited code. No game, shader payload, cache blob, proprietary key, executable, source derivative or screenshot is published here.

## Falsifiable questions

1. Does the **NEPTUNE**-named native AMD64 executable run on the real Windows host and exit cooperatively?
2. Does the 83k+ offline pipeline preloader eventually release its input hold without bypassing the full gate?
3. Can the runtime survive a 12 GiB private-memory guard for a nine-minute run on the exact owner hardware?
4. Does replacing a high-frequency FPS title-bar setter with a static branded title enable authoritative, targeted F5 input through Windows Desktop? A unit test is not enough.
5. Is world gameplay actually rendered and controllable? Remains **UNKNOWN** until a visual and causal input witness.

## Checkpoints and scoped worktrees

| Investigation | Exact commit | Scope / result |
| --- | --- | --- |
| R377 local GPL worktree | `97540fded756fa67c82621181b9c2ba685d11141` | Exe/CLI `NEPTUNE`, native window FPS caption `Americas \| NEPTUNE …`, settings title. GPL notices retained |
| R378 | R377 source | Production-independent, owner-local native execution test; no source changes |
| R379 input branch, separate | `d2ae76fb531d40703e14e5bc84c6a768e59fc91d` | Opt-in diagnostics-only GameInput key timeline; no physical input synthesis; not yet a verified gameplay run |
| R380 static title | `c5af7eeb955be274c1428b01b0703cfb17e9d513` | Fix title-bar mutation per FPS interval; 2 focused tests PASS, GPU crate 10 PASS/1 ignored |
| R381 diagnostic integration | `85036fc0e766f5608061cb437ff02b21189ef74d` | Local-only clean cherry-pick of two R379 commits onto R380; physical game run **NOT TESTED** |

The R380 worktree is `D:\Projects\NEPTUNE\investigation\R380-STABLE-WINDOW-CAPTION-20261206`; R381 resides in its own new worktree `R381-NATIVE-POST-PRELOAD-INPUT-20261206`. These names are local ownership boundaries, not paths in public `main`.

## Evidence from real Windows native execution

**R375: failure control.** Even with accumulated persistent PSO cache, an earlier 540-second configuration reached **13,627,334,656 private committed bytes** at wall 248.373 seconds and was stopped by its 12 GiB resource guard at 248.461 seconds. Cooperative Win32 exit code 0 does not turn a guard-triggered soak into PASS. Private state stored locally under `private-evidence/R375-OWNER-WARM-GAMEPLAY-540S-20261206`.

**R376: stability control.** An isolated run from earlier candidate completed **300.065 seconds**, cooperative SC_CLOSE exit0. Keyboard Escape was **not sent** because `GetForegroundWindow` did not establish host window ownership. No player/world interaction was proven. Locally `private-evidence/R376-OWNER-WORLD-300S-20261206`.

**R378 native executable.** Rust/Windows build produced `E:\NEPTUNE-R378-BRAND-TARGET\diag\NEPTUNE.exe`, **20,532,736 bytes**, SHA-256 `65A0AE359DC748F2AE14098A77CCCF91E0C3CC883D29DD99613114BEF0DAACAC`. Inspected bytes showed DOS MZ `4D5A`, NT PE `00004550`, AMD64 `8664` and PE32+ `020B`. Actual command `NEPTUNE.exe --version` yielded `NEPTUNE 0.1.0`, exit0. A signed separate CLI smoke-test receipt `184d8802e930309f92d9405a` is retained on the host. Build initiating transport returned an internal error, so no signed R378 build-completion receipt was issued; independent file/CLI checks are explicitly separate evidence.

Signed isolated R378 staging receipt `bc3ba6f5f619023cdafaff09` copied the exact binary, Microsoft D3D12 Agility files and a SHA-verified warm PSO cache into a separate E: runtime; protected R375 inputs were preserved.

**R378 owner-local live title run.** Native Windows `NEPTUNE.exe` PID17544 ran **541.704 seconds**, with 107 process-private samples and **peak 9,266,409,472 bytes (~8.63 GiB)**. It finished by cooperative `SC_CLOSE`, native exit0, no resource guard, game input SHA unchanged. Exact local harness: `tools/R378-OWNER-NEPTUNE-540S.ps1`, SHA-256 `FAF08AC7BF130933AAE1DAF41DC39D5342B68C6B7E4D0AFFF2562BA062888DCF`. The tool that initiated the prolonged run returned an internal error while the process remained active; post-exit raw state and screenshots were observed independently. **No signed run completion receipt** for R378. Local state SHA-256 `C8ACC917F3EAB09F18DC6408ECDD5131D0010D9FA874949C8738314EFD419396`.

The native pipeline log proved eventual full gate completion at **2026-12-06 13:52:23.698357 UTC**: `pipelines: every queued one is made, the title gets its input`, with `made=90575`. Earlier listed batch `listed=83522`. The evidence proves the current full pipeline gate can drain; it **does not** prove an interactive scene, shader parity, or a shorter loading time.

R378 owner-private PrintWindow capture at wall 450 seconds is SHA-256 `1012C62CBFD1179C38019663E7057BEFDB138AE99ABED663F927EF05AA044D7E`. It shows the `NEPTUNE STATUS` overlay, `NEPTUNE Settings`, FPS telemetry and `ACCOUNT PICKER` against a blank background; **not world gameplay**.

**Desktop authority boundary.** Read-only desktop observation showed foreground PID17544 and a live 1920x1080 frame. A guarded F5 key chord was denied by Desktop with `desktop foreground window changed before action`. No key was injected. The original window caption includes changing FPS, which may invalidate an exact title/frame binding. This is a hypothesis, **not a confirmed defect root cause**. A separate experiment to make the caption stable is needed; do not circumvent the Desktop gate with an unowned Win32 key-synthesis fallback.

## R380 static native caption, verified on source and binary

Changed solely `crates/larp-gpu/src/host.rs` under a separate GPL investigation worktree. The original game title is retained and `NEPTUNE` appended once. Empty/Unicode/already-branded window names are handled. An HWND is branded only on first view, rather than on every FPS update. Frame timing remains in HUD and logs. No shader, GPU memory, renderer, fence or pipeline behavior is modified.

- Local source commit `c5af7eeb955be274c1428b01b0703cfb17e9d513`; local Git signed coding receipt `b51f3d1eca92ac1f2d764f3a`.
- Focused regression **2 passed**, full `larp-gpu --lib --features diagnostics` **10 passed, 0 failed, 1 ignored**. Signed test receipt `c0bf43a24bf4f1be9b277cf5`, Ed25519 signature independently verified true.
- Exact Rust native build task `a4a395b53f955d12cb726dc462fff5920f342d6644be918705281c094ece01d8` completed with signed task receipt, 1 action receipt verified, exit0.
- R380 native AMD64/PE32+ EXE `NEPTUNE.exe` **20,734,976 bytes**, SHA-256 `4B0D8D47BD4C5FA8C80B0E5CC43F5FB16F69D5DDAE17CC2DABB46BBC00A288E0`. Actual `--version` exited0 with `NEPTUNE 0.1.0`. Signed build action receipt `906109d94eacc2ba8bd11885`, signature valid.
- Runtime stage `E:\NEPTUNE-R380-CAPTION-RUNTIME`, signed stage receipt `5688c9b7d0705b602eb6ec56`, preserved prior R378 runtime and identical seed cache index hashes.
- R380 owner-local 540s **planned** run completed early on the 12 GiB resource guard at wall 297.131s. The exact hash-pinned harness was `tools/R380-OWNER-NEPTUNE-540S.ps1` (SHA-256 `DAE0E58D288E35FC23555B6445A7549D4D683B8CB1D19F5BEFB0D3943D335F3C`). The signed action receipt and failure verdict are recorded below.
- One early process-owned Win32 screenshot at wall ~150 seconds showed the static title `Americas | NEPTUNE`, confirming branding works in a physical Windows process. It still showed Account Picker and no world.

## R380 actual hardware run — post-preload memory guard failure

The R380 task now has a **verified Ed25519 signed task receipt**: task `117d8830b2be97fc25971abd69f2b1dd18f4b67faea967d2c99d82167de140c5`, action receipt `d85a35b39fb1e42c6dc39831`, task SHA-256 `4c1eab41f6e746bb53800f9fd3404cd01a54132e88baa0ba91f65ec7f3738f3c`. The script completed (exit 0) and the native process exited through SC_CLOSE exit 0; **the actual long soak FAILED** because the resource guard stopped execution.

- Windows `NEPTUNE.exe` PID6188, source `c5af7ee`, EXE SHA-256 `4B0D8D47BD4C5FA8C80B0E5CC43F5FB16F69D5DDAE17CC2DABB46BBC00A288E0`, sampled 57 times.
- `CLOSE_REASON=RESOURCE_GUARD`; `OBSERVED_WALL_S=297.131`; `SC_CLOSE_ACCEPTED=1`, native exit0, title input file SHA unchanged.
- Sampled peak private bytes **13,455,773,696** (~12.53 GiB), exceeding unchanged 12 GiB guard at 283.254 seconds. Last observed process had higher private memory before closure, but that was not part of the recorded periodic-sample peak; do not mix metrics.
- Native GPU pipeline trace: `2026-12-06T14:05:49.879593Z` `pipelines: every queued one is made, the title gets its input made=90575`. Input hold actually cleared before the private-memory spike.
- Win32 `PrintWindow` capture at ~151.8 seconds SHA-256 `302D22FE0D0683E970A2FD284A12698AFAE109C0FD56119BD1D88A7C0CE299E2` visibly shows title `Americas | NEPTUNE` (static without frame-per-second text), the NEPTUNE status HUD and Account Picker. This is **native static-caption success**, not world rendering.
- State SHA-256 and log hashes are owner-local at `private-evidence/R380-OWNER-NEPTUNE-540S-20261206`; no logs or images published here.

### Important correction to the stability oracle

For a meaningful gameplay soak, track **elapsed time after the input gate releases**, not only time since the process started. Raw controls from the owner host:

| Run | First sample above 9 GiB | First above 12 GiB | Pipeline gate released | Outcome |
| --- | ---: | ---: | --- | --- |
| R375 | 238.223s | 248.373s | yes | FAIL guard at 248.461s |
| R378 | never in 107 samples | never | yes, near final 110s | PASS process survival 541.704s only |
| R380 | 273.110s | 283.254s | yes, before burst | FAIL guard at 297.131s |

The process-survival PASS in R378 covers relatively little time after the pipeline gate was cleared. It must **not** be called proven post-load memory stability. Further runs must log both wall time and time since first observed gate release and must stop safely at the same resource threshold.

GPU diagnostic log from R380 reports many managed buffer/list and upload/streaming objects, and a `shaders touched pages that had no copy` warning; none identifies the unique allocation owner responsible for the multi-GiB private-memory growth. A caption optimization's effect on RAM is **UNKNOWN**; no allocation root cause is established.

## R381 — Opted-in GameInput HLE after observed preloader completion

Local GPL-derived worktree: `investigation/R381-NATIVE-POST-PRELOAD-INPUT-20261206`, commit `85036fc0e766f5608061cb437ff02b21189ef74d`. Two R379 input changes were cherry-picked onto the independently verified R380 caption commit with no conflicts. This implementation is local-only and not part of the public original `main`. The diagnostics-only flag `NEPTUNE_TEST_INPUT=after-preload` gates synthetic **host GameInput keyboard values**, not global Win32 OS input. The code requires one observed true `holding_input()`, subsequent false, no physical keys, and releases ESC (if Settings is open) followed by ENTER using a bounded timeline. This does not override window/desktop authority.

Native build/test script `tools/R381-VERIFY-BUILD-INPUT.ps1` (SHA-256 `6E5EDBFF1C310551DCEE48FCA5066AA360B263CE70DC3C4FFD9FA2282C6B5FDF`) enforced the focused R379 diagnostic timing regression and the full HLE diagnostics library suite, then built the native Windows AMD64 PE32+ `NEPTUNE.exe` with CLI `NEPTUNE 0.1.0`. The signed task succeeded with exit0, task ID `ad760128e41b7558cbe435ea284e663bc64c91f7dbe7fc281450a70a3aac5bee`, action receipt `f6596e3cced2a40767cf79a8`, task receipt SHA-256 `19E7CD5981F46A929EF0D99B2AEEC929BDCC0F5CA4D2919F484D14AC6077C059`, Ed25519 signatures verified. Native EXE **20,736,512 bytes**, SHA-256 `0B043FDBFE76B3CDA489D9C276641B1B60D3E28909BACFC118848C18EC4844A9`. Stored separately at `E:\NEPTUNE-R381-INPUT-RUNTIME`, preserving R380 and earlier binaries.

Actual owner R381 run `private-evidence/R381-OWNER-AFTER-GATE-240S-20261206` ended **FAIL** at wall **160.678s** because resource guard triggered, sampled peak private memory **12,944,547,840 bytes**. Cooperative SC_CLOSE exit0 and immutable game input verified, but no gameplay. GameInput logs proved host-level input delivery:

```text
14:21:21.521436Z   preloader released; made=90577
14:21:22.610464Z   host GameInput ESC   virtual_key=27 elapsed_ms=1000
14:21:25.615589Z   host GameInput ENTER virtual_key=13 elapsed_ms=4005
```

Signed R381 native run task `cfbba50e6e41729e1b4eb9aaacd2d50875d09c3ea97c5e2e1f9392ecdc4103d5`, action `73e81578945a4ee02af67669`, task Ed25519 signature valid. The initial log search that missed the host-input lines was wrong; corrected after inspecting the exact module diagnostic marker. These are host-side HLE signals; **guest-side GameInput GetGamepadState return-value causality remains UNVERIFIED**.

## R382 — First real nonblank title screen after diagnostic ENTER

Same byte-identical R381 executable (SHA-256 `0B043FDBFE76B3CDA489D9C276641B1B60D3E28909BACFC118848C18EC4844A9`), isolated 101,610-file prior cache snapshot copied to `E:\NEPTUNE-R382-CAPTURE-RUNTIME`, no old cache or protected asset overwritten. Exact harness `tools/R382-OWNER-POST-ENTER-150S.ps1`, SHA-256 `8F51946390F5CE44A8E99D46E0EE382281F275A0B8ECB3AFB9C0DDA34ACC1CC0`. Its goal was narrow: capture native title UI before/during/after the opt-in host Enter, not claim stable world gameplay.

- Native process PID **17788**. Pipeline gate fully released at **2026-12-06T14:27:41.498740Z** (`made=90577`), diagnostic ENTER injected into HLE host GameInput at **14:27:45.507264Z** (`virtual_key=13 elapsed_ms=4004`). The framework also logged `GameInputCreate: called` at 14:26:04.589977Z and registered device callbacks, proving the title requested its HLE GameInput device.
- A process-owned `PrintWindow` capture at wall **106.705s** (UTC around14:27:48Z, shortly after ENTER) showed the game's **PHOTOSENSITIVITY HEALTH WARNING** with nonblank purple/pink 3D architectural backdrop, original game text and NEPTUNE HUD. That is the first verified native **title UI and background rendering** after a host-side diagnostic Enter. It is **not an interactive world or gameplay proof**. The temporal association is strong; no direct guest COM return-value witness was recorded.
- Screenshot `checkpoint-105.png`, **1,433,371 bytes**, SHA-256 `ED68DD1F40FD324BFD7D393AE1017064AE1EBD11FDE2A654F4B763C1A1B11098`. Read as six 240,000-byte pages from actual Windows disk under stable file-version identity `b7d5822437ee9d5615cfbfadfa09ecdce6f06d3f1870d7f458db26f26685594b`. No image bytes/derived assets uploaded to public GitHub.
- Later Win32 captures at wall **116.835, 126.963, 137.120s** showed black/blank loading screen with a visible spinner and NEPTUNE HUD, still no world. At 137.120s HUD showed increased streaming/residency indicators (streamed textures 807 MiB, geometry pieces 520 MiB, VRAM shown ~2.5 GiB). This is **correlation**, not proof of allocation ownership.
- The run crossed the unchanged 12 GiB private-memory guard at **142.136s** with sampled private committed memory **13,769,121,792 bytes** (~12.82 GiB), so **soak FAIL**. Cooperative SC_CLOSE exit0 at observed wall **154.401s**, game input binary unchanged; no other title process survived. Exit0 belongs to controlled shutdown, not compatibility.
- R382 signed native run task `a322b018c8ecf69293675aef1bce37a48902f070b01ec2004b3f707bc123493d`, signed action receipt `86cf2c129641aa5b9a9819b4`, task SHA-256 `b61f2681d5035e9e56dcb05ff8e519f7dd5aee4d28b7e91e5757965b12a97a03`. Independently verified `signature_valid=true` for task and action. Exact owner-local state SHA-256 `0FCA72B9CE4C1F7E4A0BC168C7C2CECC0288FB50C794E7F21BB9621A6161814A`.
- The capture at wall105 is a **title UI screen**, not player control, world geometry parity or sustained FPS. The frame telemetry around 30 FPS includes loading/overlay frames, so no meaningful gameplay benchmark was measured.

### Practical first divergence and next safe experiment

```text
STATUS          FAIL  resource-guarded native soak; gameplay NOT TESTED
SUBSYSTEM       Post-preloader title input + GPU streaming/memory
REFERENCE       Existing title-owned UI and scene state, no reference differential capture yet
ACTUAL          HOST ENTER -> photosensitivity screen -> spinner -> RAM guard
FIRST VERIFIED  Title health-warning frame at 106.705s following gate and host Enter
MEMORY          R382 13,769,121,792 B private sample at 142.136s; R380 similar burst
UNRESOLVED      Guest GetGamepadState return witness; allocation owner; world frame
REPRO           tools/R382-OWNER-POST-ENTER-150S.ps1
ARTIFACT        private-evidence/R382-OWNER-POST-ENTER-150S-20261206 (owner only)
REGRESSION      R379 timing tests PASS in R381 signed test/build task
```

**NEXT SAFE ACTION:** instrument the first post-preload allocation/residency transition with sampled host private bytes, resource creation owner, committed GPU heap bytes, fence ownership, and failed/blocked streaming operation **without changing existing fence/lifetime policies or memory guards**. Capture one positive title-side GameInput reading and the first world frame only after a bounded GPU memory reproduction is understood. A fresh native run must use its own copy-on-write cache/known-good EXE and retain the 12 GiB resource guard. Never trade a completed test task for a false gameplay claim.

