# R239 — Dynamic planned-work quota without unsigned underflow

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base SHA-256 main: 541d3685abb9a31aef197383d9806a436edef82dba841905ea8bb05fb02b32c4
Classification: INVESTIGATION
Target: Windows x86-64, Rust 1.100.0
Owner worktree: D:\Projects\NEPTUNE\investigation\NEPTUNE-R239-DYNAMIC-BUDGET-20261202

## Boundary and intent

R235 originally accepted a fixed byte ceiling at construction.
R236 measured standalone DXGI process budgets; R237 replayed those
observations into synthetic CPU admission tests. The operating system can
change memory budgets, but no R235 entry point could change an existing
ledger limit while preserving pending fence-owned charges.

R239 adds `BudgetQueue::set_admission_limit(u64)` for *planned CPU host
work* and uses saturating headroom subtraction in `try_admit`.
This API neither queries DXGI nor creates any GPU resources. Callers
must provide an independently justified limit using the same accounting
ownership/units as their outstanding charges; blindly subtracting planned
charges from already-accounted process CurrentUsage would double count.

The owner may set the new limit to zero. This freezes new admissions
without retiring pending work. On shrink below used bytes, the ledger
temporarily exceeds its new ceiling until *observed* fence completion
reduces pending charges. Rejections do not modify the ledger. Historical
high-water bytes may remain above the new limit. Only the caller owns
synchronization and quota updates.

## Test-first evidence

- RED: `cargo test --locked --offline --test budget_reconfigure -- --test-threads=1`
  failed with `error[E0599]` (missing set_admission_limit), exit 101.
- GREEN: dedicated 3/3 Windows native tests passed. Included 2048
  deterministic admission/retirement events checked against an independent
  FIFO scalar oracle with changing ceilings; 850 rejected admissions.
- Existing R235 work_budget regressions: 5/5 PASS.
- Adversarial mutation: changed production
  `limit_bytes.saturating_sub(used_bytes)` back to raw subtraction.
  `quota_shrink_below_outstanding_never_underruns_or_evicts` panicked
  `attempt to subtract with overflow`, test exit 101.
  Restored correct source byte-for-byte: SHA-256
  `03ddd9deacce8929c6ac7da9dafd11f7ae7a897e1b9966b4172da830b342e028`.
  This confirms the regression test detects the defect mechanism.

DIVERGENCE STATUS: FAIL (raw subtraction negative control)
EVENT: 1
SUBSYSTEM: CPU planned-work byte admission
EXPECTED: reject new work after budget drops below outstanding charges;
  preserve the ledger until observed fence retirement
ACTUAL: old raw subtraction panics on an unsigned underflow
FIRST DIFFERENCE: src/work_budget.rs try_admit, available byte computation
REPRO COMMAND: cargo test --locked --offline --test budget_reconfigure quota_shrink_below_outstanding_never_underruns_or_evicts -- --exact --nocapture --test-threads=1
ARTIFACT: owner Windows negative test stdout/stderr, not game data
REGRESSION TEST: quota_shrink_below_outstanding_never_underruns_or_evicts

## Owner Windows verification

```powershell
cargo test --locked --offline --test budget_reconfigure -- --nocapture --test-threads=1
cargo test --locked --offline --test work_budget -- --nocapture --test-threads=1
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r237-dxgi-admission.ps1 -RepoRoot .
```

All these commands returned exit 0 on the owner Windows checkout after
restoring the correct source. Physical R237 replay reported:
LOCAL Budget=7537164288 CurrentUsage=0; NON_LOCAL Budget=16287750144
CurrentUsage=0; derived headroom matched in both cases. These are
standalone probe-process values, not renderer allocations.
R237_ENVIRONMENT_RESTORED and
R237_TWO_SEGMENT_CPU_ADMISSION_PASS gpu_allocations=0 were observed.

## Concurrent R237 admission gateway reconciliation

While R239 was under test, main independently advanced to
`2516c228ec43c2129928178878585bf1c2fb0d22674d7a9976c6348eb6fe0e4c`,
introducing `src/dxgi_admission.rs`, physical snapshot handoff tests, and
mandatory R237 hosted CI checks. These files were merged without edits or
dropped checks. The R239 addition is a different entry point: a caller-owned
planned host-work quota update directly on the existing `BudgetQueue`.
It does not replace `BudgetGate::admit` or query/validate DXGI itself.

On the combined source, the owner Windows full Rust suite, Rustfmt,
strict Clippy, build and R211/R237 source-policy tests all returned
exit 0. The newly introduced owner-only R237 handoff reported:
`R237_OWNER_DXGI_TO_RUST_GATE_PASS budget=7537164288 usage=0 outstanding=1048576 source=separate_probe_process`
and `R237_OWNER_LIVE_SAMPLE_HANDOFF_PASS source=separate_probe_process`.
The 1 MiB outstanding amount is synthetic CPU accounting, not allocated VRAM.

## Integration and limitations

GitHub PR #51 CI on exact source head `30b105cc0896603975d439c0e025e188d8ad7f722ff7c0b3f47b15636052e0b9`: run 46843880548, publication-policy job 143331108054 and windows-native job 143331253571 both SUCCESS; decoded Windows log contains all three R239 test PASS names, R236 DXGI and R231 exact-source markers, and all 17 listed Windows steps completed successfully. This is a prior exact-head proof before the independently merged main R237 documentation update f6ab102; final reconciled-head CI needs its own verification.\n\nCI runner will execute the new three tests via the existing mandatory
`cargo test --locked --offline -- --test-threads=1` step. PR exact-head
CI and independent code review are distinct gates and MUST be checked
after publishing; do not mark them PASS from owner-local results.

No resource mapping, DXGI budget notification, cross-process budget
ownership, GPU residency, shader translation, actual title execution,
frame presentation, FPS or long soak is demonstrated. Production
release and inherited-source provenance: BLOCKED.
Gameplay and long-session behavior: NOT TESTED.
Calendar deadline: UNKNOWN.

Rollback: revert R239's production/test/doc changes on its independent
investigation branch. Protected R50, GAME, dev, github-workspace,
reference notes and main remain untouched.
