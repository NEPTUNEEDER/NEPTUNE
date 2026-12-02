# R237 — Original dynamic DXGI budget observation into bounded planned work

Date: 2026-12-02
Classification: INVESTIGATION, not a GPU residency manager
Canonical: NEPTUNEEDER/NEPTUNE
Exact baseline main: `45b617f54fea4bf9ec69ab6e41f4b7609083ea6cfee01e4931f57ddfb3b0160c`
Scope: original CPU-side `BudgetQueue` + caller-provided `DXGI_QUERY_VIDEO_MEMORY_INFO` fields.

## Source and boundary

`src/dxgi_admission.rs`: a single `BudgetGate` owns one existing
R235 `BudgetQueue`, an exact adapter `(vendor,device,LUID,node)`,
one `Local` or `NonLocal` group and one caller-chosen safety margin.
It adds no allocations, threads, worker pool, COM pointers, timer,
reservations, texture/resource handles, D3D12 calls or dependencies.

Admit only when all of these are true:
- sample's adapter/node and group match the configured target;
- the planned charge and submitted fence are nonzero;
- `bytes <= max(0, Budget - CurrentUsage - safety_margin - pending_planned_bytes)`;
- R235 `try_admit` independently accepts its static planned-byte
  capacity, slot count and monotonic external fence.

All arithmetic is `u64` saturating/subtraction; no over-commit due
to wraparound. An over-budget OS observation, zero budget,
large reservation hints, a shrink while work is outstanding,
adapter/segment mismatch or exhaustion must not alter ledger state.
A shrink denies **new** work. Existing charges still retire only when
the owner supplies an observed non-regressing completion fence.
This is planned *host work accounting*. The apparent headroom can
double-count the same bytes if `CurrentUsage` already includes them;
it fails closed but cannot claim accurate residency accounting.
`AvailableForReservation` and `CurrentReservation` are recorded
inputs, **not** free space and never used to expand capacity.

The caller must supply a fresh in-process DXGI observation.
`BudgetGate` cannot cryptographically prove that observation is from
the same process or is recent. It is **not** a scheduler or live
allocator. R236's original read-only COM executable is a **separate
probe process**. The owner-local handoff only demonstrates that
actual OS fields reach a safe Rust calculation; the probe's
`CurrentUsage` is not a rendering process's usage.

Microsoft:
- https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/ns-dxgi1_4-dxgi_query_video_memory_info
- https://learn.microsoft.com/en-us/windows/win32/direct3d12/residency

## Test-first receipts

1. `tests/dxgi_admission.rs` came first: native owner Windows
   `cargo test --locked --offline --test dxgi_admission` returned
   **exit 101**, Rust `E0432 unresolved import neptune_pe::dxgi_admission`.
   RED commit `34d0c37f0c689e05945fe8db5c0d0c20cb7b9ec7ae8edfefe1f95b3ad2cdf447`.
2. Minimal original Rust admission wrapper plus public module export
   brought 7 focused tests GREEN. First `cargo fmt --check`
   returned nonzero and printed exact changes; applied `cargo fmt`
   to only this worktree, reran `fmt --check`, strict
   `cargo clippy --all-targets --locked --offline -- -D warnings`
   and all 7 tests, exit 0. Implementation commit
   `f90ef7901e4d4129379204b7d6647a6f2826b5488773fb7f04b11ab872ba2209`.
3. Source policy added exact R237 named step/command before the
   workflow: real policy **RED exit 1**
   `R211_NATIVE_CI_INCOMPLETE`. SelfTest rejects 4 mutants:
   removed step, removed command, displaced command, disabled step.
   Commit `1a074861da381f9423c3efc7af6e84024c804c78659338733c96d6f3388685a8`.
4. Workflow `windows-native` now runs the original 7 tests by
   exact cargo command, requires all seven test markers and checks
   process exit. Source-policy selftest and actual workflow
   restored GREEN. CI wiring commit
   `2f39a94ce19ed51a8543f1eb22e88793ae15ff43076427a1676c17eaac562b1d`.
5. Separate `tests/dxgi_live_sample.rs` is explicitly `#[ignore]`
   in ordinary test suites. Running it manually without fresh
   owner env produced **exit 101** and
   `R237_REQUIRED_OWNER_ENV_MISSING`.
   `tests/r237-owner-dxgi-handoff.ps1` then spawned original
   read-only R236 MSVC/DXGI probe, parsed exact group/vendor/LUID,
   transported raw values as process environment into the ignored
   test, and ran a 1 MiB **synthetic planned charge** against
   the observed Local budget. The real owner-local run emitted:
   ```text
   R237_OWNER_DXGI_TO_RUST_GATE_PASS budget=7537164288 usage=0 outstanding=1048576 source=separate_probe_process
   R237_OWNER_LIVE_SAMPLE_HANDOFF_PASS source=separate_probe_process
   ```
   No GPU resource was allocated. This is *not* game process
   usage or a live rendering workload.
   Commit `27d14cfdd03dd48961b19852ad226217bebf162520f0c08b8d6e5b6a012effc9`.

Seven deterministic integration tests: dynamic shrink/no mutation;
wrong vendor-LUID-node/segment; zero, overage, equality, `u64::MAX`;
unrelated reservation hint fields; R235 slot/fence backpressure;
4096-event independent scalar FIFO oracle; and prior R236 *recorded*
physical-number fixture. The 4096-event oracle recomputes a scalar
budget and outstanding vector without calling `BudgetGate` logic
to calculate expected results, compares first differing event and
reject-state invariants. It is not a physical GPU benchmark.

## Repro

```powershell
cargo test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1
pwsh -NoProfile -NonInteractive -File ./tests/r237-owner-dxgi-handoff.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
```

The explicitly ignored physical owner test is not a default
`cargo test` PASS. It requires the shell handoff.
`--ignored` without input must fail rather than invent data.

## Provenance and diagnostics references

Read-only inventoried the original owner-local Victory Diagnostics
folder and three mr Hydrate notes folders; inspected its README and
the PresentMon component notice. None of those files, bundled EXEs,
assets, copyrighted game material or claims were copied into source.
The external notes include unverified and potentially restricted
claims; this original work does not depend on them. The diagnostics
README correctly warns that a capture of another local/streaming
process cannot establish game FPS or GPU performance, which is also
the boundary used here.

## Review gates and limitations

- Owner Windows original 7-test synthetic model and live probe-process
  handoff: PASS, bounded to tested evidence.
- Source-policy mandatory CI command RED/GREEN and 4 negative mutants:
  PASS owner-local.
- Original PR #49 source head
  `03218b4b5bd97991008a48f08c58ebc4d7dd58e7131bac05e46d628859c068af`
  GitHub Actions https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46842786509
  completed SUCCESS both publication-policy and windows-native.
  Decoded native raw logs checked R214 source binding, R236 LF,
  R222 Win32 DLL/TLS, R230/R233/R234 Win64 synthetic work, R235
  queue, R236 native DXGI selftest, all seven R237 original differential
  markers and `R237_DYNAMIC_BUDGET_CI_PASS`.
  Publication policy executed
  `R237_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4`.
  Required markers missing: 0.
- Squash-merged into default `main`
  `2516c228ec43c2129928178878585bf1c2fb0d22674d7a9976c6348eb6fe0e4c`.
  Independent exact-main Windows Actions
  https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46843198158
  completed SUCCESS both jobs. Decoded logs independently verified the
  same mandatory R211/R214/R217/R222/R230-R237 markers: missing=0.
  GitHub Windows runners are not owner physical RTX4060 witnesses.
- The concurrently merged main R237 snapshot oracle
  (`tests/r237_dxgi_budget.rs`, `tests/r237-dxgi-admission.ps1`)
  was preserved through non-force two-parent source reconciliation
  commit `03218b4b5bd97991008a48f08c58ebc4d7dd58e7131bac05e46d628859c068af`.
  Owner Windows regression on this *combined* revision passed 111
  nonignored Rust tests, 4 intentionally ignored, separate R222 2/2
  actual MSVC Windows DLL/TLS, and each separate-process readback
  handoff (LOCAL and NON_LOCAL for the peer test; LOCAL for ours).
  Protected R50 SHA-256 before/after remained
  `FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A`.
- Guarded cleanup removed only `D:\Projects\NEPTUNE\investigation\NEPTUNE-R237-DXGI-ADMISSION-20261202\target`
  after full local testing and confirming ignored/untracked, clean
  Git, no reparse links or active build processes. D: free
  `7,161,659,392 -> 7,317,413,888` bytes; actual reclaimed
  `155,754,496` bytes, not inferred from file lengths.
  Regenerate via `cargo test --locked --offline`.
- Actual game process DXGI budget, graphics allocations, residency
  pressure, fences, shaders, native renderer, HUD/F1, FPS/soak:
  NOT TESTED.
- Inherited source rights or production release: BLOCKED.
- Delivery ETA: UNKNOWN.

Rollback: until merge, do not modify default main; discard only the
R237 investigation worktree/branch after preserving proof. After merge,
reviewed revert of R237 feature and CI scope with independent
source-bound Windows CI verification. R50 and GAME must remain untouched.

Next safe dependency R238: query DXGI from inside a controlled,
original native D3D12 allocation fixture in the *same process*, with
budget/usage readback and completion-fence ownership. No title
execution until provenance, loader and resource gates permit it.
