# R363 — Guarded 240-second native title attempt

Snapshot: 2026-12-06 Asia/Bangkok. Stage: INVESTIGATION. Native Win64 / RTX 4060 / D3D12. Evidence report only; no proprietary title bytes, shaders, caches, screenshots, logs, or GPL-derived implementation is published.

## Immutable inputs and reproduction

- Original GPL-derived Victory diagnostic runtime in isolated local worktree `investigation/R362-GUEST-READING-WITNESS-20261206`, committed clean at `70e7e9e879f5a43d435b9f9b947669d449b5e225`. No Rust source change between R362 and R363.
- Pinned R362 native executable `D:\Projects\NEPTUNE\bin\R362\victory.exe` SHA-256 `9911D786A470FF58FCFEEAF1BC6AC42FD952E67408ED7BA128129284405D8D91`.
- Owner-authorized game `D:\Projects\NEPTUNE\GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe` SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`, checked unchanged after test.
- Standalone `D:\Projects\NEPTUNE\tools\R363-OWNER-GUEST-READING-240S.ps1` SHA-256 `64F6B2D274D3271EBBC597A98AD6399C4906CA698D46A1CFDD184E2A40CD8A4E` created with signed coding write receipt `ce009eb94323c967109a084d`, signature independently verified.
- The R363 wrapper is a strictly scoped copy of R362: only output path, exact source commit after local commit, source-cleanity precondition, nominal loop count from 760 to 1920 (125ms samples) and prestart diagnostic label changed. It keeps the original 12 GiB private-memory guard, physical free-RAM guard, C/D free-space guard, hash preconditions, process owner/busy checks, cooperative WM_CLOSE, Series S/Present-plane configuration, one `VICTORY_KEYS=35:Enter` 200ms diagnostics input and exactly-once host/guest witness counters.
- Test performed on the native owner machine; no automated Terms & Policies agreement acceptance was attempted. Earlier R360A independently observed a real **Terms & Policies** game UI, not open-world gameplay.

## Physical execution and result

Signed `coding_command_run` invoked `powershell_script` with 600,000ms host budget and nonce `363a363a363a363a363a363a363a363a`.

- Signed action receipt `942aae4408aebbcd21ca53ea`, SHA-256 `9e906ef216726392262277579902687689b78a3a1d6ead70c542a39e1ed1c93c`; independently recomputed/verified by DEADBYTE signed coding receipt verifier `signature_valid=true`.
- Native PID `15632`, state start `2026-12-06T09:54:58.1511593Z`, end `2026-12-06T09:58:16.7315529Z`; host tool run elapsed `200,502.27ms`.
- `SAMPLE_SECOND=170.125 PRIVATE_BYTES=10,544,697,344` then `SAMPLE_SECOND=175.125 PRIVATE_BYTES=15,710,371,840`, a rise of **5,165,674,496 bytes between adjacent five-second nominal labels**. Nominal sample labels are 125ms sample-count values and not exact wall-clock timestamp intervals. The observed peak exceeds the 12 GiB guard threshold `12,884,901,888` bytes.
- `CLOSE_REASON=RESOURCE_GUARD WM_CLOSE_ACCEPTED=1 EXIT_CODE=0`. The process closed cooperatively and the game file SHA-256 remained unchanged. **240-second long-soak FAIL** despite native exit0 and signed tool success.
- `HOST_PAD_WITNESS_COUNT=1` and `GUEST_GAMEPAD_READ_WITNESS_COUNT=1`. These confirm the bounded title again read Xbox A from the guest-facing HLE `GetGamepadState` vtable after host XInput slot0 injection. They do **not** prove a menu agreement was accepted or world gameplay reached.
- The native window was captured at 1834x1032 with `PRINT_WINDOW=1` and `WINDOW_WITNESS_SEEN=1`, but `FOREGROUND_REQUESTED=0 FOREGROUND_VERIFIED=0`, so there is **no foreground display parity PASS**.

## Earliest observed GPU ownership difference

The raw log contained 36 `window retention census` samples; after stripping ANSI log formatting and parsing exact numeric fields, 35 samples reported zero `slot_and_list_count`. The final sample:

```text
frame=5030
slot_and_list_count=585
slot_and_list_bytes=2629828608
```

This is the first **sampled** transition in R363 from zero to simultaneous descriptor-slot and command-list references. It is associated with the private-memory burst, not proof that these 585 windows are leaked, nor evidence of their individual GPU fence completion state.

For contrast, R361B reported 18 census samples, only two positive; first positive frame2357 had 2 windows / 8,388,608 bytes, and peak frame2514 had 562 windows / 2,529,165,312 bytes near its own memory guard breach. R362 95-second run had 20 census samples, all with zero jointly held windows, and ended by time limit with 7,018,012,672 private bytes at nominal sample90.125. These title execution runs differ in rendering/streaming phases and do not provide a controlled FPS or memory-optimization comparison.

Raw owner-private R363 artifacts:
`D:\Projects\NEPTUNE\private-evidence\R363-OWNER-GUEST-READING-240S-20261206`

R363 raw stderr SHA-256 `C11D0CCD21A5991707E36C7DEB6670DE99CD4B6188D30A8E7AA919968428B6AE`.

## Failure protocol, regression, rollback, next action

```text
DIVERGENCE STATUS: FAIL
EVENT: frame 5030 sampled ownership jump
SUBSYSTEM: GPU shadow window / descriptor and command-list reference lifetime
EXPECTED: within bounded process-private memory while preserving live GPU objects
ACTUAL: 585 jointly held windows / 2,629,828,608 bytes near 15,710,371,840 private bytes
FIRST DIFFERENCE: first nonzero slot_and_list_count in the sampled retention census
REPRO COMMAND: pinned local R363 PowerShell script through DEADBYTE coding_command_run
ARTIFACT: private-evidence/R363-OWNER-GUEST-READING-240S-20261206
REGRESSION TEST: R361 idle-window helper 2 PASS, but no full fence/descriptor lifetime regression yet
```

Root cause **UNKNOWN**: the ownership census does not distinguish delayed legitimate in-flight references from an actual release defect. Do not force-drop COM/Arc references or extend resource limits. Existing R361 synthetic tests only validate an Arc/reclaim helper, not physical fence retirement.

Production is **BLOCKED**. Native bounded title execution and host/guest input bit delivery **PASS**. World gameplay, displayed-frame parity, title acceptance of legal terms, sustained FPS, and long-session stability have no PASS.

Rollback: R363 does not mutate R362/R356C or GAME. Re-run pinned R362 short test or preserved R356C native baseline in a separate output directory. Public report changes are reversible by normal Git revert; no force-push.

Next safe action: prove exactly which descriptor-slot / command-list owner remains alive after GPU fence completion using synthetic negative and boundary tests, then reproduce R363 with unchanged guard. Release ETA **UNKNOWN** until RAM stability and user-authorized world gameplay pass.
