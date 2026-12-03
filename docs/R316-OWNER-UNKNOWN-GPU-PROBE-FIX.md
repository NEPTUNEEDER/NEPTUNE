# R316 — owner-native GPU probe unknown-state correction

Snapshot: 2026-12-04 Asia/Bangkok. Phase: INVESTIGATION.
Public repository: NEPTUNEEDER/NEPTUNE, initial `main` SHA
`80495ce5c5530ee098634d6cfef870cf32966750cabaf394617be97b31ddf8f9`.
Owner hardware: Windows 11 x64, Intel i5-12400F, NVIDIA RTX 4060.
Legacy Victory original source HEAD:
`a4d6749a553b1213c7818ca84860781833122ae7`.
Derived local source lives in an isolated GPL-3 investigation worktree,
**not** in the original public `neptune-pe` crate. The public main executable
remains a small synthetic PE/Win64/D3D12 fixture, not the game launcher.

## Defect: an absent GPU readback was fabricated as nonblack

Exact original source:
`crates/victory-gpu/src/queue.rs:1432-1461` previously maintained
`Mutex<(bool,u64,u64)>` and set `shown.unwrap_or(false)`, so an absent
probe `None` counted as a confirmed nonblack previous sample.
The R313 local change preserved `Option<bool>` and introduced a test
that only permits warning on `Some(false) -> Some(true)`. It passed
293/0/34 Rust tests but physical title logs still reported 132 warnings.

Source-bound investigation found the second bug in original
`crates/victory-gpu/src/host.rs:10693`:
```rust
return Some(probe.is_some_and(|b| crate::capture::black(&b)));
```
`probe=None` is forcibly converted to `Some(false)`. At
`host.rs:10658`, a present slot already in flight intentionally skips
the probe and uses `None`; `capture::probe` can also fail or refuse a
format. Thus the original warning was not a reliable claim of a
nonblack-to-black pixel transition.

The exact local fix keeps a testable classifier in
`crates/victory-gpu/src/capture.rs`:
```rust
pub(crate) fn probe_black(probe: Option<ID3D12Resource>) -> Option<bool> {
    probe.map(|b| black(&b))
}
```
and changes the host return to `crate::capture::probe_black(probe)`.
No shader, draw, PSO, Present, CopyResource or guest ABI behavior changed.

### Local source and code provenance

Local legacy worktree:
`D:\Projects\NEPTUNE\investigation\R313-VICTORY-BLACK-TRANSITION-20261204`.
Branch `investigation/r313-black-transition-20261204` based on exact
legacy `a4d6749a`. Local commits (NOT pushed into original neptune-pe):
- `a0f0bc3d10802d65aaefa17eb6345e93f45372fe` test queue Option transition; initial RED missing helper
- `ae5add682d4918441d3dcd52509196fa14d93cec` preserve queue known-sample state, focused GREEN and full Rust 293 PASS / 34 ignored
- `7b89406b5dc3e40400c0f780a18174a9b9d0a771` reproduce host boundary classifier's **actual failed assertion**: expected `None`, got `Some(false)`
- `8b6bb98f7b6cd6d71d948b506ec50860c574679b` fix to `probe.map` and use it at host boundary

Post-fix source hashes:
```text
host.rs    CA7DC56C4EA5B5662D857F6B3551474AC81BAA6AE94962C82B0AC9C7D209C47F
capture.rs 5072BAD0C98312BABBEC6553192814A34A5D9DF7840D4731A980CB3ED31DF6C3
queue.rs   F4C35FB373C0C36CF37A15586E8F9E069225CB663634502C9C11B9E2BF1D443B
```
`host.rs` is 524,237 bytes, below its policy limit 524,288 bytes by
51 bytes.

## Fresh Windows RED/GREEN and native build

Actual Windows 11 Rust 1.100.0 / Cargo offline:
```powershell
$env:CARGO_TARGET_DIR='C:\Users\DEADBYTE\AppData\Local\NEPTUNE\r313-victory-target-20261204'
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 absent_readback_probe_remains_unknown -- --test-threads=1
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1
```
RED: exit101 with failed assertion `left: Some(false), right: None`.
Private stderr SHA256
`5E17B473C59D9A307DC2FD8FB5F3764FCD343525FF535BCEDF8E3BB8C275AFB9`.
GREEN: identical focused test exit0, 1 passed.
Private green stdout SHA256
`559BC2EF511EE452FC42BBF65623616F1CC44E634A32DA7E96E961721E884B89`.
Full native GPU suite: exit0, 294 passed, 0 failed, 34 ignored;
private stdout SHA256
`A255DA939DD9C832B23E627B4825E172FC887C28A1150021BD62CAA5EA09DBB2`.
`git diff --check` passed.
`cargo fmt --all -- --check` **FAIL at baseline** from 2,314 pre-existing formatting differences in original legacy source. No whole-repo format rewrite.
Tests are physical native Windows Rust, not actual title gameplay.

New isolated `diag` binary, source HEAD `8b6bb98f`, built with:
```powershell
cargo build --profile diag -p victory --features diagnostics --locked --offline --jobs 2
```
with target folder on C:. A fresh replay build with the same inputs
finished exit0, generated exact SHA256
`8C1F0B5A89DA3569CCA4CDCF7057456E7393E93A5DE170939268748AB0394ACD`,
10,979,328 bytes, smoke `neptune 0.1.0`. The earlier
PowerShell 5.1 pipeline-based replay invocation returned
`NativeCommandError` when Cargo printed success to stderr; a separate
`Start-Process` replay read exact exit0 and identical binary SHA.
Never treat the failed adapter call as a failed compiler build.

## Owner native physical execution and warning comparison

Previous R313 owner run using prior derived runner SHA
`B6F5A4D86E332E15606D2D5C37FA4FB13852704BDC61E0F2839E6CF8D2B0AECA`:
PID8060, UTC 19:35:45–19:43:10 on 2026-12-03, process session
`7140138db95cf0f3e4a6e750a055b665808f9aea5fbced2e38fc32aed94889e5`.
After around 7m25s a verified owner-window `WM_CLOSE` was posted due to
memory pressure; cooperative exit0, no force termination.
Peak process-private 18,010,554,368 bytes. 136 source-readback PNGs:
134 identical all-black, 2 images at frames816/832 at SHA256
`19FF07C478DE5B89FCA75DA3751B82AE1D7A360C743A6A8609A787CBF73C15F9`
with 512,349 nonblack / 518,400 pixels (first pixel RGB63,63,63).
136 images contain no independently verified game scene. Same process
frame1917 had complete shot (3 nonblack R32_FLOAT intermediate snapshots)
and fully black present-source PNG.
Source `host.rs` calls `capture::read_back(..., texture)`, not `&back`.
R313 stderr had 132 diagnostic
`a black frame after a frame that was not` warnings. R313 stderr
SHA256 `A1A62B5F8AD30D6D59295F2F6E2C706630F621DDAA2385BE19C2EEE5EA2D9224`.
R313 verified no input source/game/protected runner mutation.

**R316 new owner-native short physical title run** used exact new
SHA-pinned binary, owner game and protected release hashes, separate
temporary cache/data and bounded source capture. Owner-private launcher
`investigation/R316-OWNER-SHORT-PROBE-LAUNCH.ps1`
SHA256 `2AD3C5B82275DCD944B07FAC0D89E10070482FCE03218FAC255620A3E296423A`,
signed write receipt `ec8417b3c8ac8443f3b2701e` independently verified.
It checked no concurrent native title/compiler, disk/RAM guards,
strict process ownership and executable identity. Actual
`victory.exe --execute` child PID18780, owner process session
`7aaeda5b9300c463a02da6fdfe7ca06be2765d2e36672446a82a37da10ba9d4c`,
start UTC 2026-12-03T19:53:08.4050319Z, end
2026-12-03T19:54:01.3495165Z. Time bound requested a verified
owner-window `WM_CLOSE`, not a force kill; natural runtime shutdown
handling produced exit0 and verified_stop, process gone afterward.
Process peak memory 6,021,353,472 bytes.

Observed exact BINARY and game SHA readback PASS.
Private R316 stderr SHA256
`E0E1985D7AF74A9362E52281ADF729107AB67ABD332F35E8B85DF296B1CC2E7F`.
No fatal device-removed or panic strings observed.
**R316 had ZERO `a black frame after a frame that was not` warnings
versus R313's 132.** R316 logged 11 frame-presented markers and captured
11 source PNGs (frames1..1024 powers of two), all black SHA
`1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3`.
Only the warning path improved. No colored scene or playable gameplay.

The two runs are not equal workloads: R313 ran over seven minutes with
world capture plus per-target shot, R316 lasted 53s without the per-target
shot or world capture. The native Rust RED/GREEN isolates the semantic
defect; the hardware comparison corroborates this particular run
but is **not** an equal-exposure benchmark, shader correctness proof or
performance improvement. R316 success does not prove every possible
`Map`/D3D12 readback failure case is accounted for: existing
`capture::black` still returns `false` on `ID3D12Resource::Map` failure,
which is a separate fail-open diagnostics defect requiring an isolated test.

## Status and next gate

PASS: R316 actual owner-native title execution, bounded cooperative
shutdown, protected input hashes unchanged, source-pinned all-black
present-source PNG identification, original-source RED/GREEN and 294/0/34
GPU tests, unchanged binary on replay, signed owner-process status.

UNKNOWN: first wrongly selected or missing GPU source writer, genuine
scene content, causality of the intermediate target colors.
NOT TESTED: playable title, gameplay frame timing/FPS, native main
`neptune-pe` ability to launch the game, matched-configuration
head-to-head warning/overhead reduction, long-duration new-binary
memory/VRAM stability, cross-vendor parity.
BLOCKED: production compatibility / release.
ETA: UNKNOWN.

DIVERGENCE STATUS: UNKNOWN
EVENT: R313 frame1917, plus native R316 absent-probe contract test
SUBSYSTEM: host D3D12 probe/classification -> Queue black warning
EXPECTED: `None` remains unmeasured, and a scene-authored present
source where an independently verified oracle exists
ACTUAL: prior host fabricated `Some(false)`; repaired test passes.
A genuinely correct final scene is not observed.
FIRST DIFFERENCE: diagnostic `host.rs:10693` for probe None;
first incorrect scene GPU operation UNKNOWN.
ARTIFACT: owner-private R313/R316 captures, log hashes above.
REGRESSION TEST: `capture::tests::absent_readback_probe_remains_unknown`
and `queue::tests::black_transition_requires_two_successive_known_samples`.

**Next safe action:** add a negative test that injects
`ID3D12Resource::Map` failure into the existing capture classifier
and requires UNKNOWN instead of `Some(false)`, then change only that
diagnostics branch. Do not optimize, claim gameplay or add FPSGen.

Rollback: Local legacy source branch can revert only the R316 commits
`8b6bb98f` and `7b89406b` (with clean indexed commit
verification), preserving the previous R313 base
`ae5add68`. Public documentation may be reverted by a targeted
main PR after its own readback. Neither path deletes private evidence,
R50, GAME, old `dev` working tree or protected release.
