# R364-R365 — GameInput origin and native title memory guard

2026-12-06 Asia/Bangkok. Stage: INVESTIGATION. This is original evidence-only documentation. No proprietary title bytes, screenshots, cache blobs, or GPL-derived source are published.

## Inputs and provenance

R364 used the pinned R362 GPL-derived local diagnostics binary (SHA-256 `9911D786A470FF58FCFEEAF1BC6AC42FD952E67408ED7BA128129284405D8D91`) with `VICTORY_KEYS=`. It recorded `HOST_PAD_WITNESS_COUNT=0` but `GUEST_GAMEPAD_READ_WITNESS_COUNT=1`; wrapper verdict `GUEST_A_WITNESS_UNEXPECTED`. Private memory reached 15,215,677,440 bytes at nominal sample70.125. Guard issued cooperative WM_CLOSE (accepted=1); native exit0 does not make the test PASS.

R365 isolated GPL-derived local worktree `D:\Projects\NEPTUNE\investigation\R365-GAMEPAD-ORIGIN-20261206` is clean at commit `adfd81bd08d4cec2fa65496aa53016a83b2ab96e`. Diagnostics-only source adds `none/physical/scripted/both` host A attribution and guest `device_index` logging. `crates/victory-hle/src/modules/gameinput.rs` SHA-256 `ACB876B5CA54E73DDC24CEC92AFDF769E81B07C7BB2D57A78A53441346012AAF`. Focused attribution test passed, with six assertions. Full diagnostics HLE suite: **115 passed, 0 failed, 1 ignored**. This does not prove input device identity, graphics correctness or gameplay.

An existing diagnostic native build completed and yielded `D:\Projects\NEPTUNE\bin\R365\victory.exe` SHA-256 `DFC80370060772A8AFA39A5F92925D86006A36F06D9A141F9BFD82B9BDEE283F`. A separate fresh rebuild requested during this investigation was rejected by the concurrency guard because the title was already running. No new build is claimed from that attempt.

## Owner-native title run R365

The owner-authorized game binary remained local. The pre-existing owner runner started PID11916 at `2026-12-06T10:14:57.1877680Z` and finished at `2026-12-06T10:16:51.2102486Z`. Parameters: `series-s --execute`, warm pipeline cache, no scripted keys, 12 GiB private-memory guard.

Host input at UTC10:15:07.825942:
```text
R365 GameInput host A origin
slot=0 raw_buttons=4 scripted_buttons=0 delivered_buttons=4 origin="physical"
```

Guest input at UTC10:15:07.831153:
```text
R362 guest-facing GameInput GetGamepadState returned Xbox A
buttons=4 sequence=2 device_index=0
```

This establishes that the unexpected R364 A bit originated from the raw host XInput path, **not** the scripted injection. It does not identify whether a human, physical device or Windows input adapter produced the raw bit.

The native wrapper captured a game-owned foreground 1834x1032 window (`PRINT_WINDOW=1 FOREGROUND_VERIFIED=1`). A separate DEADBYTE desktop read at UTC10:16:14.783Z confirmed the active window belonged to PID11916. Title bar momentarily displayed `30 fps 33.3 ms/frame 3 draws/frame` — not sustained FPS evidence. World gameplay was not verified; owner-facing Terms & Policies remains a potential interaction gate and was not accepted automatically.

Private memory: `11,234,410,496` bytes at nominal sample90.125, then `15,124,176,896` bytes at nominal sample95.125. Resource guard fired; `WM_CLOSE_ACCEPTED=1 EXIT_CODE=0`. **120-second soak FAIL.** Nominal sample labels are not wall-clock elapsed durations.

After ANSI removal, the R365 stderr contains 19 window-retention censuses, 3 with joint descriptor-slot/list references. First positive at frame1589: 2 windows / 8,388,608 bytes. Frame2302: 590 windows / 2,684,354,560 bytes. Last frame2309: 577 windows / 2,571,108,352 bytes. These are sampled references. The allocation owner and GPU fence-completion eligibility are UNKNOWN; they cannot yet be called leaks.

## Reproduction and raw evidence

- Local owner harness `D:\Projects\NEPTUNE\tools\R365-OWNER-A-ORIGIN-120S.ps1` SHA-256 `5e325c15a6b89c2b9cca3336165053360abe90de59cf8de2b8495465bd08c670`. It has source/binary/game hash checks, output-collision and resource guards, and cooperative closure.
- Raw local run: `D:\Projects\NEPTUNE\private-evidence\R365-OWNER-A-ORIGIN-120S-20261206`.
- State SHA-256 `8ea71dcb40b0b58da2e3088034621abba48d52d787e6617b7a9c85bf5b06a1e9`.
- Stderr SHA-256 `A87B22EE21045ABB4B139222E26184A195055A55A00C40EA64ED09416CB259CF`.
- Local R364 state SHA-256 `97a7470cb2b4625e888ed60b7cdcd63679d75a58351204fa01c276d07a43b46a`.
- The R365 wrapper reported `INPUT_SHA256_UNCHANGED=PASS`. No independently signed R365 game-run execution receipt was verified by this report.

## Divergence and next gate

```text
DIVERGENCE STATUS: FAIL
EVENT: nominal sample95.125; GPU census frame2302
SUBSYSTEM: process-private memory / GPU reference lifetime
EXPECTED: resources retire only after GPU fence completion and memory remains bounded
ACTUAL: 15,124,176,896 private bytes; 590 jointly held windows
FIRST DIFFERENCE: first observed nonzero joint-reference sample frame1589
ROOT CAUSE: UNKNOWN
REGRESSION TEST: R365 input-origin focused PASS; physical GPU lifetime NONE
GAMEPLAY: UNKNOWN
PRODUCTION: BLOCKED
```

Next action: correlate individual descriptor/list owners with submission fence and completed fence. Reproduce retirement eligibility with positive and negative physical GPU lifetime tests before reclaiming anything. Do not force-release references before GPU completion. Preserve known-good R50/R356C/R362/R365, game and private artifacts. Rollback this report via ordinary Git revert.
