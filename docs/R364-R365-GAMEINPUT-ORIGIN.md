# R364–R365 — negative control and native GameInput A provenance

Snapshot: 2026-12-06 Asia/Bangkok. Stage: INVESTIGATION. This file contains original summary evidence from an owner-authorized Windows x86-64, RTX 4060, D3D12 experiment. It does not contain game bytes, screenshots, shader cache, proprietary exports, or inherited GPLv3 source.

## R364 no-script control — FAIL

Source and executable stayed at R362, with the same Series S title configuration, offline cache and process-memory guard. The owner-only runner `tools/R364-OWNER-NO-INPUT-CONTROL-120S.ps1` was SHA-256 `CC30FD74895AEADA4704209E384644926C1086C9CDF9085D576478BB7B298E78`. It changed only the bounded run configuration from R363: empty `VICTORY_KEYS`, no scripted key event, nominal maximum 120 s, independent evidence directory. Input executable SHA-256 remained `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.

- Title process PID1416 started at UTC 10:05:35.969.
- `HOST_PAD_WITNESS_COUNT=0`, but the guest-facing getter still logged **Xbox A** at UTC 10:05:58.897615 with `buttons=4 sequence=2`, `GUEST_GAMEPAD_READ_WITNESS_COUNT=1`.
- The original script expected zero guest A events, so the wrapper returned exit110 with `ERROR=GUEST_A_WITNESS_UNEXPECTED`. **This is a meaningful falsifying control**, not a gameplay or renderer success.
- Memory private bytes reached `15,215,677,440` at nominal sample70.125 (over the 12 GiB guard), causing cooperative WM_CLOSE; native child exited 0. The title input SHA-256 remained unchanged.
- Raw stderr SHA-256 `802874CCF74C70270835961F461C64FDEC5346BC9E39BD9DC8BC2F800CE57570`.
- The first R364 trace alone did **not** discriminate whether A came from a physical XInput device or keyboard fallback. It proves `VICTORY_KEYS` is not necessary for a guest A observation in this test environment.

## R365 source — isolated and locally committed

An isolated worktree, `D:\Projects\NEPTUNE\investigation\R365-GAMEPAD-ORIGIN-20261206`, branched from R362 commit `70e7e9e879f5a43d435b9f9b947669d449b5e225`. Local commit `adfd81bd08d4cec2fa65496aa53016a83b2ab96e` touches only `crates/victory-hle/src/modules/gameinput.rs`, source SHA-256 `ACB876B5CA54E73DDC24CEC92AFDF769E81B07C7BB2D57A78A53441346012AAF`.

Diagnostics changes only:
- Before OR-ing scripted XInput pad bits, record `raw_buttons`; separately record `scripted_buttons` and effective delivered bits.
- Label Xbox A origin: `none`, `physical`, `scripted`, `both`. Include slot index in host log.
- Include `device_index` in the existing guest-facing GameInput A getter witness; host slots 0..3 and keyboard fallback index 4 remain distinct.
- Preserve native input mapping, ABI and effective button values.

Verification:
- One RED compile diagnostic: Rust E0425 missing `a_origin` was observed before implementation. The PowerShell wrapper reported a contradictory `RED_EXIT=0` despite compiler error stderr; **RED exit-code receipt is not complete**.
- Focused test `r365_a_origin_distinguishes_raw_controller_and_scripted_button` passed 1/1 after implementation.
- Full `victory-hle` diagnostics library tests passed 115/115 with one ignored.
- `git diff --check` passed, local commit created, source worktree clean. `cargo fmt --all -- --check` generated pre-existing unrelated formatting differences across the inherited repository; full formatting gate is not PASS.
- Pinned native executable build: `cargo build --profile diag -p victory --features diagnostics --locked --offline --jobs 2`. Host invocation returned `DOWNSTREAM_TIMEOUT` after dispatch and was **not replayed**. An independent disk/log observation later found `Finished diag profile [optimized + debuginfo] target(s) in 2m 30s`, a native PE32+ AMD64 file and successful `--version`.
- New isolated executable SHA-256 `DFC80370060772A8AFA39A5F92925D86006A36F06D9A141F9BFD82B9BDEE283F`; original R356C/R362/game inputs untouched. A missing signed Host-build receipt must not be fabricated.

## R365 physical title execution — origin proven

Owner-only runner `tools/R365-OWNER-A-ORIGIN-120S.ps1` SHA-256 `5E325C15A6B89C2B9CCA3336165053360ABE90DE59CF8DE2B8495465BD08C670`. Game title SHA unchanged, `VICTORY_KEYS` empty, `VICTORY_INPUT_WITNESS=1`, same 12 GiB guard.

Exact observed paired events:
```text
HOST 2026-12-06T10:15:07.825942Z
R365 GameInput host A origin slot=0 raw_buttons=4 scripted_buttons=0 delivered_buttons=4 origin="physical"

GUEST 2026-12-06T10:15:07.831153Z
R362 guest-facing GameInput GetGamepadState returned Xbox A buttons=4 sequence=2 device_index=0
```

Host raw XInput slot0 supplied the A value observed on **this** R365 run. No scripted A or guest fallback pad device index4 was observed. The source of raw host input (physical controller, input shim or other producer) is UNKNOWN; slot0 is an input index, not proof of hardware identity. The paired log timestamps differ by about 5.21 ms, but this is **not** a repeatable input-latency benchmark. R364's source is still uninstrumented and cannot itself prove the same origin retrospectively.

R365 observed native window witness and foreground owner verification both 1, but **did not establish legal-screen acceptance, input-caused title menu reaction, world gameplay or FPS**.

Native soak remained FAIL: at nominal sample90.125 private memory was 11,234,410,496 bytes; at sample95.125 it jumped to 15,124,176,896 bytes and triggered the 12 GiB guard. Window census at frame2302 showed `slot_and_list_count=590`, `slot_and_list_bytes=2,684,354,560`; frame2309 showed 577 / 2,571,108,352. At shutdown 1,082 pipeline jobs were abandoned. WM_CLOSE accepted, native exit0, protected game SHA unchanged. Native stderr SHA-256 `A87B22EE21045ABB4B139222E26184A195055A55A00C40EA64ED09416CB259CF`.

## Verdict and next gate

- **PASS:** source-level A-origin classifier, diagnostics focused + full HLE tests, native PE32+ build readback, physical R365 XInput-to-guest getter correlation, authorized bounded process and clean close.
- **FAIL:** R364 negative control rejected earlier causal attribution; R364 and R365 resource-guard long-soak tests.
- **UNKNOWN / NOT TESTED:** input-caused scene transition, interactive gameplay, native rendered FPS, shader translation parity and long-session stability. Root cause of GPU shadow retention remains UNKNOWN.
- **BLOCKED:** production title compatibility and release.

The previous R362 observation of scripted button application and guest receipt is true as two separate events; the claim that the script **caused** the guest A event was not proven and is now explicitly controlled by R364/R365 evidence.

Protected private raw artifacts remain in `D:\Projects\NEPTUNE\private-evidence\R364-OWNER-NO-INPUT-CONTROL-120S-20261206` and `...\R365-OWNER-A-ORIGIN-120S-20261206`. The original no-input/physical input title binaries, R50 and private asset files must remain unmodified. Rollback of the diagnostics code: revert local `adfd81bd08d4cec2fa65496aa53016a83b2ab96e` on the isolated worktree (without changing public main). This public report may be reverted by a normal Git commit.

Next safe action: instrument or reproduce the first *fence-completed* shadow reference that descriptor slots and command lists fail to release. Use synthetic negative control before changing memory ownership. Do not raise the memory guard, bypass the legal UI or report gameplay success.
