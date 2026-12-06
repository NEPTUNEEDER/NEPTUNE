# R360A — Scripted GameInput A and held native window frame

**Date:** 2026-12-06 (Asia/Bangkok)  
**Stage:** Investigation  
**Evidence:** Authorized physical Windows x86-64 NVIDIA RTX 4060 title, native D3D12  
**Gameplay status:** UNKNOWN — the title's consumption of button A and world rendering were not proven.

## Pinned baseline

R360A continued the existing GPL-derived Victory backend, not a rewritten runtime.

- Owner GPL source commit: `eca6ec6181ef1a9ac4c363f06f2ef85ce53f6f7b`. Baseline relative to the original R356 code changed only `TASK-LEDGER.TXT`.
- Owner R360A ledger commit: `29adeb591b2d81efb91b888460cb4cc3ee39ab1d`.
- Diagnostic source: `crates/victory-hle/src/modules/gameinput.rs`, SHA-256 `21489D31DDD5721D5B9B484B92FAE57720235DB495A6F1CEFD465AE3FAD1C19F`.
- Binary: `D:/Projects/NEPTUNE/bin/R356C/victory.exe`, SHA-256 `4784F9001FF0568C1225AB1F811FA4158A187C1F9AE9CD58A2BDA447E2E82B16`.
- Private authorized title executable SHA-256 before and after: `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.

The diagnostic-only GameInput source maps keyboard virtual key `0x0D` (Enter) to Xbox pad button A. The title launcher configured `VICTORY_KEYS=35:Enter`, requesting one scripted key held for 200 ms, with host pad slot 0 injection if connected and fallback keyboard input otherwise. This is a **verified source/configuration statement**, not direct proof of guest consumption or an accepted game action. The native host had a connected Xbox 360 controller.

## Reproduction and signed receipt

Runner: `D:/Projects/NEPTUNE/tools/R360A-OWNER-SCRIPTED-A35.ps1`  
Runner SHA-256: `6B56CB5E5131969CEF15D9AD361BF6D82CBB23DAC27A2D9D84BDF775C1C470B7`.  
Signed script creation receipt: `164fc2e49c5127e7e1494fbb`.

```text
DEADBYTE MCP coding_command_run
root_id=projects
command_id=powershell_script
cwd=NEPTUNE
script_path=NEPTUNE/tools/R360A-OWNER-SCRIPTED-A35.ps1
script_sha256=6b56cb5e5131969cef15d9ad361bf6d82cbb23dac27a2d9d84bdf775c1c470b7
timeout_ms=240000
execution_nonce=360a360a360a360a360a360a360a360a
```

- Executed title process PID **344**.
- UTC start `2026-12-06T09:09:43.5853131Z`, end `2026-12-06T09:11:33.5778917Z`.
- Tool exit **0**, timed_out=false, elapsed **112,017.231 ms**.
- `CLOSE_REASON=TIME_BOUND WM_CLOSE_ACCEPTED=1 EXIT_CODE=0 INPUT_SHA256_UNCHANGED=PASS`.
- No private-memory, physical free RAM, or C:/D: free space guard triggered.
- Signed command receipt `df6b7dfd66207dbcfd0023ae`; receipt SHA-256 `ae6ca509a156d232d578151914ba8a2607d9e2c2a7f84185e49429b8540d35b1`; independently verified `signature_valid=true`.

This proves one bounded no-input-except-scripted-Enter title execution with cooperative termination, not arbitrary-duration soak stability.

## Same-frame first observable GPU and window evidence

Diagnostic settings:

```text
VICTORY_PRESENT_PLANE=1
VICTORY_BACKBUFFER_WITNESS=1
VICTORY_WINDOW_WITNESS_FRAME=2048
VICTORY_KEYS=35:Enter
```

The GPU selected source and swap-chain back-buffer PNGs for **frame 2048** were byte-identical:

```text
Frame2048 GPU source PNG SHA-256
EA1ACA0A70C5B4AE0B74053C2ECEAC32422185076D201C5C84DB155EE08FB89B

Frame2048 back buffer PNG SHA-256
EA1ACA0A70C5B4AE0B74053C2ECEAC32422185076D201C5C84DB155EE08FB89B

Both source and backbuffer dimensions 1920x1080
```

The native window was 1834×1032; its PID and foreground status were independently verified. The Present thread's explicit 1,500 ms hold yielded:

```text
09:10:54.503974 UTC  post-Present marker created
09:10:55.191618 UTC  external on-screen screenshot saved
09:10:56.005302 UTC  Present hold completed
frame=2048 before=2048 after=2048 concurrent_present=false
```

Thus the screenshot was saved **inside** the hold while the frame counter stayed unchanged. Screen capture sample: **3,176/3,182 nonblack pixels**, 663 distinct ARGB colors. The selected GPU source frame2048 sampled **3,255/3,256 nonblack pixels**, 738 distinct colors. No byte-for-byte source-to-window equality is claimed because scaling/composition and different dimensions intervene.

The second `PrintWindow` snapshot succeeded but was saved **after** the hold, at `09:10:56.1786491Z`; its pixels cannot be treated as independently proven exact-frame equality.

Private screenshot hashes, NOT republished:

- `window-screen.png` SHA-256 `765BA528385FB25586B4ED2651020AB6BB95180FEB757A34CF2BC7C717A353C4`
- `window-print.png` SHA-256 `944D0768F43AF538EEF254050D076E946A3FA87018EC4A7A7CCDED619EA33D36`

**Host raw-image read was denied by root read policy.** No alternate raw read, private screenshot publication, or authorization workaround was performed. Only previously authorized local aggregated pixel diagnostics and read-only log parsing were used; actual visual scene identity remains UNKNOWN.

## Before/after and no-scripted-input comparison

From coarsely sampled GPU source images (3,256 points):

| Frame | Nonblack | Distinct colors |
| --- | ---: | ---: |
| 768 | 3,253 | 5 |
| 1024 | 3,256 | 72 |
| 1536 | 3,255 | 697 |
| 2048 | 3,255 | 738 |

A prior **no-scripted-input** plane1 session at frame2048 had 731 distinct sampled colors and similar center/mean RGB. In a spatial 8,160-point comparison, 2,074 pixel samples differed and mean absolute difference was 14.102 RGB units per channel.

The comparison is not a matched timed A/B: shader scheduling, loading and frame progression can differ between runs. Thus the changes between frames and sessions do **not** prove that button A caused a menu transition, nor that a world gameplay scene was entered.

At shutdown host PSO counters were `MADE=222`, `LOADED=200`, `STARTED_EARLY=1494`, `abandoned=1072`. These include speculative workers and are not gameplay, FPS or completed draw-use proof.

## DIVERGENCE

```text
DIVERGENCE STATUS: UNKNOWN (guest input consumption / world gameplay)
EVENT: source/backbuffer/window frame 2048
SUBSYSTEM: GameInput scripted pad + GPU CopyResource + Present / DWM
EXPECTED: scripted Enter may map to pad A; guest should observe the button
ACTUAL: launch flag is active; native window visible during frame 2048;
        source and back-buffer PNGs are byte-identical
FIRST DIFFERENCE: GameInput scripted-button delivery not instrumented
REPRO COMMAND: R360A-OWNER-SCRIPTED-A35.ps1, exact sha256 above
ARTIFACT: owner-private R360A-OWNER-SCRIPTED-A35-20261206
REGRESSION TEST: NONE for guest consumption; frame 2048 temporal witness present
```

Private raw evidence:

```text
D:/Projects/NEPTUNE/private-evidence/R360A-OWNER-SCRIPTED-A35-20261206/
state.private.txt SHA256 449FC3C5134EB90508829F043DE9897608053132DA99DADE1DEF7B77BFBEBAB0
stdout.private.log SHA256 CEDDA54039A61CFBA6C1596CA3A95AE9EABFB58B6171B443B5B248891486B941
stderr.private.log SHA256 5C1A5C4345C9C691669448179E04CDCC6BC73FF5897D10CD152082637073ED71
```

## Rollback and next safe action

The input schedule and frame holds were opt-in diagnostics; none changed the protected title, original Victory release, main branch runtime, or cached assets. Revert the isolated launcher/environment variables to return to uninstrumented behavior. The source baseline is `6cb9e772` and the published original NEPTUNE code remains separate from GPL-derived work.

**Next safe action:** compile and test a diagnostics-only one-shot GameInput scripted-button witness in isolated R361, then run the same owner-native title with this witness and an input-off negative control. An attempted signed R361 build experienced an unknown-effect tool failure; its full test, executable delivery and title run must not be marked PASS before fresh readback.

Production ETA: UNKNOWN.
