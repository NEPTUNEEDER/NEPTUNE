# R506 — persistent descriptor-table idle reclamation

2026-12-07. Owner-local Windows x86-64 experiment. This document records evidence from a private GPL-derived runtime. The public `main` does **not** ship this experimental title runtime or proprietary title files.

## Scope and preserved baselines

| Input | SHA-256 |
| --- | --- |
| Original R485 `crates/larp-gpu/src/draw.rs` | `daae692b8c033f3afcfd1ef14327b180bff315d40d37a37c1da9fd59b6ed4a95` |
| Gimzzy-Larp 2.0.0 `crates/larp-gpu/src/draw.rs` | `5f474f53daa7469ff4159cc694b72a0d59006460fe28237f20b61408664a870a` |
| R506 isolated cloned-source provenance | `0ff91df7799fdc7052ee17fca88fc0371266c4979bfccebb264565129b6f2761` (whitespace removed) |
| R506 final candidate `draw.rs` | `c944366338c6b17376f8d6e626f52ec09b54672e346208b9d7c30aa0b2e1d0fa` |
| Preserved R458 known-good `NEPTUNE.exe` | `cbb5b74bebbb0b8b8c83386254f18e6cb3d635ea30c3f9afb23d86470adf1466` |
| Original title executable | `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993` |

Original private R485 HEAD: `85036fc0e766f5608061cb437ff02b21189ef74d`, with existing local modifications not reset. The R506 source was cloned into a separate directory excluding `.git` and `target`. Its copy operation exited 0 and verified the initial source and Cargo hashes. Signed clone receipt `c09b23895b3e691dc8a49fb6` was independently verified.

## Specific defect and surgical change

The original `draw.rs` resets `persistent` descriptor copies with `b.made = false`, retaining the `Built.words` vector's capacity across list resets indefinitely. The Gimzzy 2.0.0 reference includes an idle counter and a 16-reset retention policy. R506 ported **only** this reclaim policy into the isolated clone, without importing an entire fork or changing pipeline workers, shader translation, host queue semantics, or the known-good runtime:

- `const IDLE_RESETS: u8 = 16`
- `Built.idle: u8`
- On `State::clear`, age each persistent copy, releasing a still-unused copy's allocations on its seventeenth reset
- Set `Built.idle = 0` whenever the copy is successfully rebuilt

No speculative global allocator, pool registry or background cleanup thread was added. The exact modified R506 `draw.rs` has SHA-256 `c944366338c6b17376f8d6e626f52ec09b54672e346208b9d7c30aa0b2e1d0fa`. The three surgical-edit receipts are `29cfef2bd329564c9b976cb4`, `15764520b858331f05b335b2`, `982d0a2e0ddb274d6191c68c`. All three signatures verified.

## Actual RED → GREEN evidence

A real Rust unit test builds a `State` with one persistent `Built.words` containing 1,024 entries. It checks that the capacity is retained for 16 resets and released after the seventeenth.

A first trial mistakenly supplied an exact test-name filter that selected **zero tests**, despite Cargo exit 0. It was rejected as invalid evidence; the runner filter was fixed and pinned.

The corrected pre-fix RED run printed:

```text
running 1 test
unused_persistent_tables_return_capacity_after_sixteen_resets ... FAILED
assertion failed: unused persistent copy was retained after 17 resets
left: 1024
right: 0
exit code 101
```

RED signed execution receipt: `2c1bd34ac17d494d1444ab5b`.

After three surgical edits, the same focused test reported **1 PASS, 0 FAIL**. A fresh full `larp-gpu` library run with `--locked --offline --features diagnostics` reported **16 PASS, 0 FAIL, 1 IGNORED**, including existing FastHeap, shader pipeline, UI and shadow-pool regressions. The ignored offline cache benchmark needs a separate private populated cache; it was not reported as passing.

GREEN signed execution receipt `f48b1f48fba04deb1dbd7d30` verified. Compiled candidate source SHA-256 rechecked unchanged. Original R485 draw-source hash rechecked unchanged.

## Native build boundary

A guarded isolated production-like `cargo build --locked --offline -p larp --profile diag --features diagnostics --jobs 2` was launched. GitHub CI is **not** evidence for this private binary. The build stderr actually reported:

```text
Finished `diag` profile [optimized + debuginfo] target(s) in 4m 40s
```

At a subsequent filesystem observation, the native output `E:\NEPTUNE-R506-IDLE-TARGET\diag\NEPTUNE.exe` existed with **20,429,824 bytes** and SHA-256 `109a0f786c949624c8c4f9e67e45842207cd203082f47d74db1c3ff094055a00`.

**Do not label this staged or gameplay-tested.** The long-running command transport returned an internal failure while its Windows child kept running. At the last observation, the intended isolated staged directory `E:\NEPTUNE-R506-IDLE-DESCRIPTOR-CANDIDATE` and output manifest were absent, and the PowerShell wrapper was still visible. The EXE's `--version` and library-copy verification had not returned an authenticated final verdict. **BUILD_BINARY_OBSERVED=PASS, STAGED_EXE=UNVERIFIED, BUILD_SCRIPT_COMPLETION=UNVERIFIED**. No second build command was submitted over the running child.

A later attempt to create a read-only wrapper-inspection script returned `CREATE_RENAME_NTSTATUS=c0000043`. The intended file and temporary file were absent on readback. There was no fallback write.

## Native test status

The prior R502 DRED-12 worker run ended after 417.849 seconds with `0x887A0005` GPU removal, despite requested DRED and 12 pipeline workers. The pending R505 diagnostic runner enables already-implemented `LARP_CARD_TIMES=1`, which can attribute GPU queue time and CPU/fence waits in aggregate, but **no R505 native run was launched in this experiment**. A screenshot of a rendered cutscene with an in-process input script is not causal player-controlled gameplay proof.

Before accepting R506 for gameplay, first obtain a staged executable with correct source, dependency and binary hashes, confirm no other compiler or title run owns the GPU, and perform bounded same-scene A/B testing against R488. Capture private bytes, RAM guard, VRAM, stutters, frame waits, pipeline wait/creation, title input response, hashes and process exit. Preserve raw evidence under private-evidence, not public GitHub.

`STABLE_30_FPS=FAIL`, `PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED`, `R506_NATIVE_SOAK=NOT_RUN`, `PRODUCTION_RELEASE=BLOCKED`.

No code, commercial title binary, copyrighted image, private game logs or compiled shaders are included in this public report. Original game and preserved production defaults were not changed; no scheduled tasks enabled.
