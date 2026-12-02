# R275 — runtime checkout identity in native integration tests

Date: 2026-12-03 Asia/Bangkok
Class: INTEGRATION / test harness correctness
Current source correction commit:
a87f78c0863fa20fa0ef70f84321fe4327225cae5fb9ed7277e7b8b7d6ae0c1e
Previous source:
072ddde7ecc8e66510519533cccc51a5959f7d7926932203c3455fb74f70f53f
Target: owner Windows x86-64, Rust offline, physical RTX 4060 D3D12
Protected: existing default main 85d8d45, owner R50 and GAME,
ref, dev and all other team worktrees

## Root cause and first difference

The existing R274 regression caught env!("CARGO_MANIFEST_DIR")
inside tests/r273_dispatch_identity.rs: shared Cargo output could
run an executable compiled for a DIFFERENT checkout. An audit
of the current tracked Rust integration tests found the same
compile-time absolute root in tests/cli.rs (2 uses),
tests/title_preflight.rs (3 uses) and
tests/title_import_admission.rs (3 uses).
None of the production src/ Rust files used this macro.

Wrote a new controlled negative FIRST in title_preflight.
The negative launches the same native test executable with only
its working directory changed to a newly created owner TEMP
directory. Pre-fix the child incorrectly returned exit0:
native_pe_read_only_preflight_has_a_bound_success_witness ... ok.
The parent failed with R275_FOREIGN_CHECKOUT_FALSE_PASS.
This RED establishes the source-identity defect from actual execution,
not static suspicion.

Three small test-local source_root() functions now resolve
std::env::current_dir() during execution and require checked-in
Cargo.toml plus the corresponding tracked test/script path.
All compile-time CARGO_MANIFEST_DIR test references were removed.
Two more controlled off-checkout child negatives prove the CLI and
title-import harnesses reject wrong cwd with distinct marker.
Each negative uses only its own temporary directory and cleans it.
No production runtime, PE loader, GPU implementation or GAME bytes
were changed. All changes retain existing license/provenance.

## Exact red/green reproduction

On owner host:
```powershell
$repo = 'D:\Projects\NEPTUNE\integration\NEPTUNE-R271-DXIL-PREWARM-20261202'
$env:CARGO_TARGET_DIR = Join-Path $env:TEMP 'NEPTUNE-R274-ISOLATED-CARGO-20261203'
$env:CARGO_INCREMENTAL = '0'
Set-Location -LiteralPath $repo
cargo test --locked --offline --test title_preflight -- --nocapture --test-threads=1
cargo test --locked --offline --test title_import_admission -- --nocapture --test-threads=1
cargo test --locked --offline --test cli -- --nocapture --test-threads=1
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File .\tests\r271-precompile-cache.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File .\tests\r259-dxil-compute.ps1 -RepoRoot . -ProbeHardware
```

Raw owner evidence location:
%TEMP%\NEPTUNE-R275-20261203
Pre-fix RED:
RED-title-preflight.out / RED-title-preflight.err
RED stdout SHA256: 039C6FEEA7C8717E3F71274BA24FC23ED9AE2BCA70855FAB84D76C4EB525B361
RED stderr SHA256: CDA7067B1DD6694A15FB4A60E2D977CEEE8CE1A589D52C50E6F94B3303DA4253
Failure: original test child incorrectly PASS, outer test FAIL.
Correction code commit a87f78c.
Post-fix tests:
GREEN2-title_preflight.out SHA256
0A6D1825E6774CFC00AD88DF16B1DCD857712FBAA0777EA36DE735DBEF317E2D
GREEN2-title_import_admission.out SHA256
1F17BF8F7D874095967E7CF9110DAD11749224FAA382FBBD996210C1F56E2CAB
GREEN2-cli.out SHA256
402768FF548C9BFE457AB47E7CCF5AE11210A39A92E123D631844630EF4FF11F
Observed: preflight 5/5, title-import 5/5, CLI 9/9.
Witnesses: R275_TITLE_PREFLIGHT_FOREIGN_CWD_REJECTED,
R275_TITLE_IMPORT_FOREIGN_CWD_REJECTED,
R275_CLI_FOREIGN_CWD_REJECTED.

A *deliberately dirty* source run of R273 CI identity previously
exited 101, R214_TRACKED_SOURCE_MODIFIED. That is the correct
fail-closed behavior, not a failed CPU or shader runtime.
After committing the surgical source fix on a clean worktree,
fresh full owner tests passed 228/0/5 across 31 harnesses.
Full Rust raw stdout SHA256:
BE8E3653FDCC71BF333B8F3A4566404E60EAB8836978443A3E351240D75C8F8F
Source-policy, rustfmt, Clippy and offline build exit0.

Original R271 bounded source-keyed synthetic DXIL cache controls
passed: 2 HIT/MISS, no rewrite, 3 invalidations, 4 negative cases.
FULL-shader-precompile.out SHA256:
EF33D8838B95F423F04EDAB7C0B511CB6916108F445649053779A7523064FE1D
Owner RTX4060 physical D3D12 compute passed PSO, fence completion
value1, GPU scalar oracle readback 256/256 words (original R259).
FULL-rtx4060-native.out SHA256:
EFAE00B396B3E55D35790E524DD56057B4BC4E4CCC88298CEB7FCFEE79D1DAC1
This synthetic GPU test does not imply game shader translation.

## Owner GAME admission on a87f78c

The previously authorized private GAME input retained its expected
owner-only SHA256 before/after read-only probing. First-gap API-set
exit0: module1, thunk0, host KERNEL32 provider/export present;
guest ABI verified=0, guest bound=0, guest executed=0.
Two consecutive run-verified attempts exited 2 with
R247_UNSUPPORTED_TITLE_NO_EXECUTION. Binary payload and private
import names were not copied into Git. GAME boot BLOCKED,
gameplay/rendering/FPS/title soak NOT TESTED.

## Reference custody

Confirmed read-only owner-local presence of ref/VIctory-NVIDIA,
ref/foxhound, ref/ReVIctory, ref/mr Hydrate notes, and
Victory-Diagnostics-Windows/Victory Diagnostics.
Their existence, matching LICENSE-file digests or diagnostic EXEs
is not permission to transplant unreviewed code, nor proof of title
runtime compatibility. No external backend or proprietary material
integrated in this change. Current Cargo package declares
GPL-3.0-only; inherited-source publication gate remains in
docs/SOURCE-PROVENANCE-GATE.md.

## Integration and limitations

Default main must remain protected. PR #131 currently lacks required
pull_request check contexts (publication-policy and windows-native).
Exact-source workflow_dispatch passing does not satisfy GitHub's
required PR status checks. See docs/R274-PR-CHECK-ADMISSION.md and
https://github.com/NEPTUNEEDER/NEPTUNE/issues/136.
Do not weaken ruleset or bypass standard squash merge.
Owner test artifacts, source code and synthetic GPU checks
do NOT establish GAME gameplay. Timeline ETA UNKNOWN.

Rollback: retain original main and R50. Revert only R275
test-root correction after reproducing a concrete regression and
validating the replacement on the owner machine. Never reset or
delete other owner/team worktrees or private GAME.
