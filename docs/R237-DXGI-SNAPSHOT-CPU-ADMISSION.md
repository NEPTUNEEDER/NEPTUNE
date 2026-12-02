# R237 — DXGI process snapshot to bounded CPU admission differential

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base main: 1388cb96c49065647fe89e13b75313cf3bb51b8039a1495b5e56683712018500
Reconciled main before publication: 09bffdafd5d5898f7c9a6f313abbd72c04effe904dc5b46baf178ed00f1fd210
Classification: INVESTIGATION
Target: Windows x86-64, Rust 1.100.0, NVIDIA RTX 4060 vendor=0x10de device=0x2882

## Boundary

This fixture is an original, dependency-free *CPU admission simulation*. It
does not attach to a renderer process, allocate or reserve GPU memory,
create D3D12 resources, submit commands, observe a physical GPU fence,
evict a resource, or run proprietary title code.

R236's standalone read-only C++ DXGI probe creates its own process.
`Budget`, `CurrentUsage`, `AvailableForReservation`, and
`CurrentReservation` are returned by DXGI for that process/adapter.
R237 obtains the source-bound probe output from the same checkout and
passes only these provider fields and derived headroom through process
environment variables to the single explicitly ignored Rust test.

The reference oracle computes:
  headroom = if CurrentUsage >= Budget then 0 else Budget - CurrentUsage
  over_budget = CurrentUsage > Budget

The test compares those independently computed values against the R236
reported headroom/overage. A planned synthetic charge exceeding headroom
is rejected by existing `BudgetQueue`; a rejected operation must leave
queue state unmodified. `AvailableForReservation` and
`CurrentReservation` are not additional free bytes, and are emitted as
raw fields without changing the charge calculation. Zero headroom
rejects queue construction. `u64::MAX` is covered by scalar tests.

## Source and ownership

- `tests/r237_dxgi_budget.rs` — two default synthetic unit tests plus one
  ignored real-snapshot differential, enabled only by the owner script
- `tests/r237-dxgi-admission.ps1` — runs R236 physical probe, validates two
  lines with anchored schema, exact PCI vendor/device, matching LUID and
  node, duplicate/missing groups, uint64 parse bounds, and environment
  restoration even on failure
- Existing `src/work_budget.rs` and `tests/r236-dxgi-budget.cpp`
  remain unchanged; no new dependencies and no GPU allocations

## Reproduction

From the exact checkout on the owner Windows machine:

```powershell
cargo test --locked --offline --test r237_dxgi_budget -- --nocapture --test-threads=1
pwsh -NoProfile -NonInteractive -File ./tests/r237-dxgi-admission.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
```

The default Rust test command executes only two synthetic tests;
`observed_dxgi_snapshot_matches_queue_admission_oracle` is ignored
unless the owner script explicitly selects it with `--ignored --exact`.
No CI runner is described as the user's physical RTX 4060.

## Observed owner Windows evidence

Initial test-first state:
  R237_SCALAR_HEADROOM_ORACLE_PASS cases=7
  R237_OVERCOMMIT_AND_ROLLBACK_PASS budget=100 usage=90 planned=11
  2 passed; 1 deliberately ignored

First owner hardware wrapper execution: FAIL,
`R237_UINT64_OVERFLOW field=8`. Direct .NET Match.Groups extraction
replaced ambiguous PowerShell automatic capture use. The next full
physical replay returned exit 0:

  R237_OBSERVED_SNAPSHOT_QUEUE_ORACLE_PASS group=local
    budget=7537164288 usage=0 headroom=7537164288 over_budget=false
  R237_OBSERVED_SNAPSHOT_QUEUE_ORACLE_PASS group=non_local
    budget=16287750144 usage=0 headroom=16287750144 over_budget=false
  R237_TWO_SEGMENT_CPU_ADMISSION_PASS gpu_allocations=0
  R237_ENVIRONMENT_RESTORED

Both segments originate from one exact PCI adapter / LUID query.
The sample has probe-process `CurrentUsage=0`; this does not mean
total VRAM is empty or that an actual renderer has these budgets.

Independent negative control: process environment was populated with
budget=100, usage=90, reported_headroom=9, rather than correct 10.
The Rust ignored test returned exit 101 with the first difference:

  assertion left == right failed: R237_HEADROOM_FIRST_DIFFERENCE
  left: 10
  right: 9
  R237_CORRUPTED_DXGI_SNAPSHOT_REJECTED

The first external harness tried merging native stderr into a
PowerShell pipeline under `ErrorActionPreference=Stop` and failed
before collecting evidence. A corrected `Start-Process` run captured
stdout/stderr and exit code separately. The false positive was not
claimed. Test-only scratch and all process environment overrides
were restored in `finally`.

Owner Windows: full Rust suite, strict Clippy, Rustfmt, build and
source-policy negatives passed; two existing R222 fixture tests
remain ignored by default and are covered by their separate R222
native Windows runner gate.

## Remaining verification gates and rollback

GitHub PR synthetic merge SHA / source parent, both required jobs,
and post-merge main Windows CI: NOT TESTED at document creation.
The physical owner script is not a GHA hardware benchmark.
No title boot, renderer FPS, GPU resident bytes, GPU memory admission,
GPU fence completion, eviction, shader translation or long soak.
Production inherited-source provenance: BLOCKED.
Completion ETA: UNKNOWN.

Rollback before merge: close the R237 PR and leave main unchanged.
After merge: reviewed targeted revert of its integration commit,
followed by exact-source Windows CI, without force-resetting main.
Preserve R50, GAME, refs, sibling worktrees and known-good artifacts.

NEXT SAFE ACTION: verify exact PR synthetic-merge source identity
and mandatory Windows regression jobs for R237.
