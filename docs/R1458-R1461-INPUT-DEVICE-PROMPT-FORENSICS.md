# R1458–R1461 — Native input-device prompt switching

Date: 2026-12-10 Thailand. Owner-local Windows x64 / D3D12. **Experimental source candidate only.** This is not a release approval or a claim that gameplay rendering, Focus visual effect, mouse latency, 575-second in-world gameplay, or adaptive prompt repaint passes.

## Observed defect and smallest intervention

R1458 physically ran NEPTUNE for 212.968s (native exit 0) with an existing title-paced mouse input option. The original hook served the UI icon movie multiple times (15 requests), including after startup, but `STYLE: OnceLock<Style>` was chosen once on startup. `apps/larp/src/run.rs` also skipped the hook entirely in auto mode unless a PlayStation device was detected. This explains why a UI movie reload alone could not select today's active input source.

R1459 opt-in `NEPTUNE_PROMPTS_FOLLOW_DEVICE=1` (only in `LARP_PROMPTS=auto` or unset) made the existing hook choose among immutable **keyboard key-cap / original Xbox / PlayStation** movie buffers. Buffers are deliberately kept alive for the title process lifetime. Previously issued movie pointers are never rewritten or freed on a device switch. Forced `LARP_PROMPTS=keys`, `playstation`, or `xbox` remain unchanged. GameInput was initially wired to XInput's `Packets::read` and mouse/keyboard activity.

R1459 test: native process PID **8172**, wall **213.038s**, cooperative TIME_BOUND, native exit code 0. Four scripted Focus input steps were logged at frames 4200 and 4260, icon movie had been requested 15 times, **but there were zero active-style-change events**. The missing event was explained by source inspection: the scripted and PlayStation HID paths reach `State::poll` without entering the physical XInput `Packets::read`.

R1460 added one `source_pad: Option<PadState>` field to the preexisting `Slot` and compares actual source pad transitions **before keyboard fallback merges** in `State::poll`. A held, unchanged pad does not steal active input from mouse/keyboard. This reuses the existing GameInput state; no new threads, dynamic allocations per poll, input framework, shader compiler, renderer change, or governor. The opt-in prompt load trace now reports the selected style number when the title actually requests an icon movie.

## Reproducible source patch

Portable four-file unified diff archived on this draft branch: [R1460-INPUT-DEVICE-PROMPTS.patch](../patches/R1460-INPUT-DEVICE-PROMPTS.patch).

Patch owner-local SHA-256: `C82142FCB0F9DB887EF94330ADB536F815446929E8022120497C3076B6872B1E`, 19,689 bytes.

**Applicability boundary:** the patch targets the full local R1360 source tree with `apps/larp`, `crates/larp-game` and `crates/larp-hle`. This GitHub repository's current default/draft branch has a different minimal `src/` layout. The patch is an archive for an exact source snapshot, **not applied to GitHub main and not claimed to compile in the current GitHub tree**.

Owner-local baseline: `E:\NEPTUNE-R1459-PROMPT-DYNAMIC-BASELINE-20261210`. The original R1458 source preimages were hash-pinned; the patch was generated from them to the current experimental candidate. Verification used `git apply --check`, then `git apply` in an **isolated scratch copy** of those four files. The resulting SHA-256 matched the current candidate in **4/4** files:

| Relative path | Patched SHA-256 |
| --- | --- |
| `apps/larp/src/run.rs` | `CD1D7A5CE02BA73204974E61B18197F236066ED36FFCD9F5E14911A54929E89F` |
| `crates/larp-game/src/prompts/hook.rs` | `479D8AFF5D28AE37EFE54F5722663171A0614F97E72A86C2901EC13CAC200599` |
| `crates/larp-hle/src/modules/gameinput.rs` | `D2CC8B0CEB245C5BB3FFF61DFFCF020D817BC9E6218AE063688373B384592CF7` |
| `crates/larp-hle/src/modules/gameinput/mouse.rs` | `F0DC23EE407ED4252C0C81E47E17303091C9222711B24A58F17E03D35086A430` |

R1459 source state was independently backed up before the R1460 edit at `E:\NEPTUNE-R1460-PROMPT-INPUT-BASELINE-20261210`.

## Windows build and unit evidence

- `cargo test --locked --offline -p larp-game --lib -- --test-threads=1`: **62 passed / 0 failed**. Real icon-movie fixture tests switching KeyCaps → stock Xbox → PlayStation → KeyCaps, including old pointer stability.
- `cargo test --locked --offline -p larp-hle --lib -- --test-threads=1`: **60 passed / 0 failed / 3 ignored**. Includes scripted/HID down-edge and unchanged-held-pad rejection, mouse title-paced and script-isolation regression cases.
- `cargo build --release --locked --offline -p larp`: **exit 0** (non-fatal warnings in preexisting code). R1460 compiled EXE SHA-256: `CDBDB823874725430DD4EE7E11E49D80C2AEACFB0336631E1D6F188BA1992236`; 15,234,048 bytes.
- R1459 exe remains untouched: `0951B9DA316AAC3A5C93182667049A92F2E0B7A340BE27C05C45B099DA1A3BDB`.
- R1460 runner self-test **10/10 passed** and staged a **new isolated SARC0015 v1 save copy**. Original GAME and save were never modified.

## R1460 native execution and evidence

R1460 original GAME (owner-local) SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`. Original SARC0015 `Save Game Data` SHA-256 `67B259C7193159AEB0044A6B1CE918B878FA62918ECE24CAD369FC9D5511EB4E`, `Save Game Header` SHA-256 `E6123C837689DCFA49935E57A9D85911C03DA970256A01BD125D12F024612F10`. All three checked before/after.

- Executable: `E:\NEPTUNE-R1460-AUTO-PROMPTS-RUNTIME\NEPTUNE.exe`, **actual Win32 PID 8**.
- Native elapsed wall **211.800s**, `TIME_BOUND`, cooperative `SC_CLOSE`, **native exit 0**; 210s diagnostic duration PASS. **575s world soak NOT RUN**.
- Native screenshot SHA-256 checks **16/16**, `MEMCENSUS.exe` files **7/7**, stdout/stderr **2/2**.
- The exact scripted simultaneous analog-stick click (in-game Focus command, not desktop window focus) was observed: frame **4200** `down LEFT_STICK` and `down RIGHT_STICK`; frame **4260** both released. Host input script slot0 was isolated for the run.
- New live witness logged **`prompts: active device style changed old=0 new=1`**, immediately following scripted pad down at wall ≈144.135s, and a later **`old=1 new=0`** event. Thus device-source selection is observed bidirectionally. The log does not prove all physical keyboard/mouse/gamepad combinations.
- All **5** `prompts: icon movie load served` records were `style=0` early in startup. **No new icon-movie request occurred after the input-driven style changes**. Therefore the UI **did not demonstrate a visible icon repaint**. A style variable changing is not an on-screen prompt change. Forcing a stale UI object pointer to a different binary buffer would be unsafe; don't do it.
- Native screenshots were visually inspected. T165: account picker on dark background. T180 and T185: fullscreen loading artwork. T190: logo. T200: copyright menu; T205: photosensitivity warning. **World gameplay was not observed in the inspected R1460 run**. The on-screen ≈30 FPS and last rolling 60s FPS 29.999, 1% low 26.06, 0.1% low 20.47, stutters >50ms 1 are **menu/loading figures**, not an in-world FPS improvement or acceptance.

Raw integrity targets:
`E:\NEPTUNE-R1460-AUTO-PROMPTS-210S-20261210\state.private.txt` SHA-256 `D53E84733236B0D7E5D31B1C85396AC64B7ED1E3E065E082F59FD403A8672113`; stdout `8E6D67432973B611B16301B226E34BB052F408ADA4E069B3F3BF3AF656265AC1`; stderr `A3DBB3A71EEB8481549A2C83798EFF30BEF0C8392AA6E9249F97CA632C318F49`.

New strict evidence checker `E:\NEPTUNE-R1360-LAZY-CACHED-COMPUTE-CANDIDATE\R1461-VERIFY-R1460-PROMPTS.ps1` SHA-256 `B1E09D6F5694158DD2F7C57E1416EBFF1A9A35BD5A86AC0657983FEC0AC49F74`. It validated executable/source/game/save SHA pins, process identity and terminal status, all screenshot/census/log hashes, and exact input/style events. PASS created owner-local `R1461-verified-native-evidence.json` SHA-256 `95B91AFC8B184E5EFED2A386F183DAA828292E07D54D03A9EAA2E4C0A66437A2`. **Negative test** supplied an all-zero state digest and failed with **exit 1, `SHA256_MISMATCH`**. The JSON is local evidence, **not a cryptographically signed host receipt**.

The remote host tool returned a `CONCURRENT_COMPILER_OR_GAME` error on a duplicate attempt while the native R1460 game process was already running. We investigated process identity and files, did not relaunch a second instance, and independently observed the existing native process exit. Do not conflate the transport error with native game failure.

## Acceptance and next isolated work

**PASS (observed):** binary compiled, 122 unit tests, source patch independently reapplicable with 4/4 exact SHA outputs, native 210s process lifecycle and original-file integrity, scripted Focus button delivery, device selection from keyboard → gamepad → keyboard, immutable movie pointer retention demonstrated in unit fixture.

**FAIL / NOT VERIFIED:** visible prompt switching during world gameplay, input-to-present mouse latency, controls per real HID/XInput device, character Focus effect correctness, yellow/purple foliage outlines, focus-induced full-frame green blocks, Wave64 compute general coverage, stable 30 FPS, and a 575s **in-world** gameplay soak. *Do not enable R1460 prompt mode by default or merge this into a production branch.*

The smallest safe follow-on is to instrument the **title's UI icon movie reload lifecycle**, find the actual invalidation/reload entry point with source evidence, and force a safe reload (not an in-place pointer rewrite) only when supported. World entry must be visually confirmed before measuring Focus or FPS. No new input or shader framework; preserve all known-good binaries, caches and original game/save.
