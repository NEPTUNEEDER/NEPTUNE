# R362 — Guest-facing GameInput returned Xbox A to title

2026-12-06 Asia/Bangkok. Stage: INVESTIGATION. Windows x86-64 native runtime, RTX 4060/D3D12. This is an original evidence report. Source is GPL-derived owner-local research; this public commit contains **no inherited code, game data, shader binaries, caches, logs or screenshots**.

## Source and controlled scope

- Isolated worktree: `D:\Projects\NEPTUNE\investigation\R362-GUEST-READING-WITNESS-20261206` on `investigation/r362-guest-reading-witness-20261206`.
- Locally committed checkpoint: `70e7e9e879f5a43d435b9f9b947669d449b5e225` — `Record guest-facing GameInput read witness`. Clean after commit. It is NOT published to NEPTUNE public main.
- One changed Rust file `crates/victory-hle/src/modules/gameinput.rs` SHA-256 `DE82D2CE91FFE8C0C212E22E96F615CCE1101C818ADB325B8ACDDB232CAFECC2`. Base `29adeb591b2d81efb91b888460cb4cc3ee39ab1d`, retaining the R361 host XInput injection path.
- The only new runtime behavior: opt-in `VICTORY_INPUT_WITNESS=1`, log once when a guest-facing `IGameInputReading::GetGamepadState` vtable call successfully copies a PadState containing Xbox A to a non-null title output pointer. Disabled unless explicitly requested. This does NOT synthesize additional input and does NOT alter actual button semantics.
- The added negative test `r362_guest_gamepad_vtable_copies_a_and_rejects_null_out` calls the exact vtable slot `0xb0`, verifies a null output cannot succeed, and verifies a non-null output receives the exact Xbox A bit.
- Original protected R356C runtime SHA-256 `4784F9001FF0568C1225AB1F811FA4158A187C1F9AE9CD58A2BDA447E2E82B16` and owner-authorized title SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993` unchanged.

## Build and native hardware acceptance

- Build runner `D:\Projects\NEPTUNE\tools\R362-GUEST-GAMEINPUT-COMPILE.ps1`, SHA-256 `06B7D9BDA9020DA10E2160D258714D331863E318B5E9508CAB62658B245F652D`.
- Focused R361 host mapping: **1 passed / 0 failed**.
- Focused R362 guest getter/null negative: **1 passed / 0 failed**.
- Full victory-hle library suite: **114 passed / 0 failed / 1 ignored**.
- Native diagnostics build: exit0; isolated `bin\R362\victory.exe` SHA-256 `9911D786A470FF58FCFEEAF1BC6AC42FD952E67408ED7BA128129284405D8D91`.
- Signed build execution receipt `d02dc5f6cf0a3797de9a4d28`, SHA-256 `2083106f05d3c23c2071fafb0975a494a00dad8f1ed9f9b104e83edd739511fa`; independently verified `signature_valid=true`.
- Native physical title runner `tools/R362-OWNER-GUEST-READING-WITNESS.ps1` SHA-256 `F3DE9258EBC7BD37AB9751F13A9751804B1DD35DC8A900A8737FFF70D318F2C5` kept the R360/R361B cooperative process, 12GiB private-memory, RAM and drive-space guards and identical 200ms `35:Enter` script.
- Signed native execution receipt `d0baa3b42982d92a13edcda1`, SHA-256 `26da4be7dedd3be378b3cb0afa75027557a994af4937541acb04c0e78c3b1e87` independently verified `signature_valid=true`.
- Owner-local title process PID `19360`, started `2026-12-06T09:44:11.6450448Z`, ended `2026-12-06T09:45:59.3961855Z`. `CLOSE_REASON=TIME_BOUND WM_CLOSE_ACCEPTED=1 EXIT_CODE=0`. No 12GiB private-memory guard breach in this bounded title run, but earlier R358/R359/R361B did breach. **Long-soak still FAIL/unproven.**
- At nominal sample 90.125, private memory was `7,018,012,672` bytes. Different graphics-streaming phases and startup timing prevent causal FPS/memory improvement claims.

## First proof across actual host and guest boundary

Same native run, raw UTC sequence:

```text
2026-12-06T09:44:47.061527Z
R361 scripted A applied to XInput pad state slot=0 added=4

2026-12-06T09:44:47.066950Z
R362 guest-facing GameInput GetGamepadState returned Xbox A buttons=4 sequence=2
```

Both log signatures were recorded **exactly once** with the opt-in witness setting, approximately 5.423 milliseconds apart. This proves the guest-facing HLE vtable getter executed and copied the gamepad A button state into the output buffer used by the authorized native title workload. It does **not** prove the title's logic reacted, accepted a menu action or entered the world.

The trace also saw one `GameInputCreate` call. Frame2048 selected GPU and backbuffer PNGs were captured privately, and a native window capture was made at 1834x1032. However `FOREGROUND_REQUESTED=0 FOREGROUND_VERIFIED=0` in R362; **no foreground compositor/window parity PASS**. Raw private evidence at:
- `D:\Projects\NEPTUNE\private-evidence\R362-GUEST-GAMEINPUT-COMPILE-20261206`
- `D:\Projects\NEPTUNE\private-evidence\R362-OWNER-GUEST-READING-WITNESS-20261206`

No gameplay screenshot, controlled interactive movement or matched no-input scene transition was captured. Therefore **gameplay remains NOT TESTED** despite proved output to the guest-facing input ABI.

## Distinguish GPU memory defect

R361B measured joint slot+list shadow ownership jump 0 at frame2499 to 562 windows / 2,529,165,312 bytes at frame2514, breaching 12GiB guard near sample85. R362 ended time-bound with no guard and late censuses reported zero joint slot+list windows. Because the runs differ in workload phase and sampling, this is not an A/B optimization result and cannot establish memory stability or a repaired root cause.

Source `descriptor/host.rs` explicitly keeps COM resource references in descriptor slots until replacement then retires the prior object; `shadow.rs` sweeps only after Arc, age and host-buffer reference gates. The current evidence cannot distinguish legitimately in-flight GPU state from a forgotten owner. Do not force-release windows to lower RAM.

## Outcome and next gate

- Signed Win64 build/tests: **PASS**.
- Native title boot, bounded guest-facing Xbox A getter: **PASS**.
- World rendering, gameplay interaction, full display parity and FPS: **UNKNOWN / NOT TESTED**.
- Long-session memory stability: **FAIL (prior reproducible guarded trials) / NOT TESTED for stable long duration**.
- Production: **BLOCKED**.

Rollback: return to pinned R356C or R361B native experimental artifacts, keeping R362 as separately named source/binary. Local source revert, if needed, is a normal `git revert 70e7e9e879f5a43d435b9f9b947669d449b5e225` on the isolated GPL worktree; no resets or force-push.

Next safe action: record a controlled title scene-transition witness with pre/post presented image and matched no-input control, while retaining RAM guards and proving descriptor/list reference lifetime before attempting long soak.
