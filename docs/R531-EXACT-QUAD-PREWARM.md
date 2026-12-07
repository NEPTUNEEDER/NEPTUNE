# R531 Exact quad prewarm experimental patch

Date: 2026-12-07. Windows x86-64 native LARP-based runtime. The Rust LARP source is separate from this repository's victory backend. This patch is distributed here for review; it is NOT applied automatically by CI.

## Exact source

- Source HEAD 85036fc0e766f5608061cb437ff02b21189ef74d; original source at D:\Projects\NEPTUNE\ref\larp.
- Isolated candidate E:\NEPTUNE-R531-EXACT-QUAD-CANDIDATE; ten modified R506 source files were frozen with exact SHA-256 checks before applying this change.
- New patch applies to crates/larp-gpu/src/pipeline/make.rs only.
- Baseline make.rs SHA-256 7662ee254d7cbdf3b51506bda39bbe25e85b7d91a54ede8a5fbf946e3d6851ec.
- New make.rs SHA-256 d057255063248aed3dcada669446a2f211e5552663a3b7538f0841e4c0032056.
- Reviewable Git patch patches/R531-EXACT-QUAD-WARM.patch; source patch SHA-256 ccac52431aae9d57bb2cdc33af288d4a94d6c770543b4fdc751b46ed98a02e2e.

## Behavior

- LARP_PRELOAD_EXACT_QUADS=1 makes the preloader enqueue quad-mask PSO variants only for recorded exact parent pipeline keys in quad-pipelines.txt.
- Unset/zero retains R506's target-set-wide prewarming behavior.
- New previously unseen masked variants still compile on demand. This opt-in might trade shorter preload for a first-use hitch. A source assertion is not proof of a native performance improvement.
- Inspired by reviewed Gimzzy Larp 2.0.0 used-variant technique. Its own change notes report FPS NOT MEASURED. GPL-3.0-or-later attribution and original LICENSE remain preserved.

## Observed Windows checks

- Source isolation script R531-FREEZE-SOURCE.ps1 passed. Signed command receipt c50210bd2794dd5481a720b9.
- cargo test --locked --offline -p larp-gpu --lib r531_exact_quad -- --test-threads=1: 1 passed, 0 failed, 19 filtered. Signed receipt b6e1f02232ad2fb954e09b75.
- git diff --check -- crates/larp-gpu/src/pipeline/make.rs: PASS, 5 hunks, 3687 bytes. Signed receipt 3dbc0233201c3aeffa730bf0.
- cargo build --release --locked --offline -p larp: exit 0 in 194.362s. PE x86-64 checked. Signed receipt d789c00109ae334d74ba477e.
- Built executable E:\NEPTUNE-R531-TARGET\release\NEPTUNE.exe, 15,188,992 bytes, SHA-256 c7f1f0dc0d5f2c6dd674d5c0c86442f66d3fde2fad69159bda8bd1a91599e08b.
- Staged experimental runtime E:\NEPTUNE-R531-EXACT-QUAD-RUNTIME with D3D12 DLLs SHA-pinned and fresh PROVENANCE.TXT SHA-256 03107d71782ad18a664a141e6f10cf319ba3dc0e190848363c1c65d9126eac66. Signed receipt acd486eabbc984ade2c7edfb.
- cargo fmt --all -- --check returned 1, including format drift in untouched larp-tracy. No repo-wide formatting was performed; it is not a PASS.
- R535 native runner self-test 7/7 passed, signed receipt b0df5ee678af3c1615f33096; native game outcome NOT VERIFIED at report creation.

## Native gates

Run no duplicate game process. Pin game, EXE, runtime DLL, shader and source hashes. Keep minimum 8 GiB free RAM / 20 GiB process private memory guard. Test 1664x936 and capture PSO backlog, dropped draws, graphics queue, timing windows and screenshot hashes; test rollback by unsetting LARP_PRELOAD_EXACT_QUADS. This does not establish player-controlled gameplay from a cinematic screenshot.

No production activation, driver mutation, scheduled tasks or original game writes. Stable heavy-world 30 FPS unverified for R531. Do not merge or promote without real native measurements.
