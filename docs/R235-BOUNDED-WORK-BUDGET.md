# R235 — Bounded host-work admission, backpressure, monotonic fence accounting

Date: 2026-12-02
Class: INVESTIGATION, original independent code only
Repo: NEPTUNEEDER/NEPTUNE
Base `main`: `9dbc517d1ff993b7fdc380b05dd475ed08c903248c12c351da52effa4fc11c2e`
Target: Windows x86-64, Rust 1.100.0, no external dependencies

## Problem boundary

The user's original diagrams contrast a synchronous critical path
(Disk -> shader compile -> pipeline creation -> texture upload -> frame)
with a bounded producer-to-consumer queue. They are conceptual diagrams,
not evidence of existing graphics execution or a physical GPU bottleneck.

The public NEPTUNE main repository implements a bounded PE32+ inspector,
native Win64 synthetic calling-convention fixture and limited synthetic
import binding. The old `D:\Projects\NEPTUNE\dev` GPU source is a separate
dirty tree with unresolved inherited-source provenance. Its code was
not copied, merged or published in R235.

Therefore R235 builds only an **original, deterministic CPU-side admission
ledger** behind `src/work_budget.rs`. It never calls D3D12/DXGI, maps GPU
virtual addresses, schedules an actual worker, submits commands, checks
GPU fences, performs streaming I/O or releases real GPU resources.

## Design and explicit invariant

Single producer owner or externally serialized access.
Single monotonically increasing *external* completion timeline.
Each admitted planned job owns one slot, one nonzero caller-supplied
byte charge and one strictly increasing nonzero completion fence.

Limits:
- `limit_bytes`: 1..=u64::MAX, represents **planned work charge**,
  not physical/available VRAM or an actual allocated buffer.
- `limit_jobs`: 1..=4096; the queue is lazily allocated and
  `try_reserve(1)` fails as a result rather than panicking on a
  predictable capacity allocation error.
- `used_bytes <= limit_bytes`
- `queued_jobs <= limit_jobs`
- `used_bytes == sum(bytes for every outstanding job)`
- `last_completed` is monotonic
- accepted `fence > max(last_submitted, last_completed)`
- an unsuccessful `try_admit` or regressed `retire_through`
  preserves observable counters and outstanding work
- only a caller-observed completion fence retires charges
- high-water tracks charged bytes only, not resident GPU memory

`try_admit` never blocks or evicts. On pressure it returns `JobSlots`
or `ByteBudget`; a future scheduler must decide whether to retry,
wait, drop optional work or lower resource quality. A stale fence is
rejected before budget checks and cannot reuse another resource's
lifetime. No under/overflow via `bytes > limit_bytes - used_bytes`.

`retire_through(completed)` releases only FIFO entries with
`entry.fence <= completed`. Completion advance may exceed last
submitted when an external shared timeline moves. A regression is
an error with no state change. For `u64::MAX` completed fence, further
admission on the same ledger is intentionally impossible; reconstruct
a new queue/timeline instead of wrapping an epoch.

This is a small state machine. Do not call it a GPU residency engine.

## Test-first receipts

1. `e056eafa7c6aab240a6339d523ef43be7f1d9c8871e0cb674bf5a0e5253fa288`
   added tests before implementation. Targeted cargo test failed with
   Rust E0432 unresolved `neptune_pe::work_budget`, exit 101.
2. `a0b9cde8f4f0d091b64a5faad58100d556585cbf172eb4194d0d0fd605a0657b`
   added the minimal host-work ledger and exported module.
   Physical owner Windows Rust tests passed 5/5:
   - `R235_BACKPRESSURE_NEGATIVES_PASS bytes=10 slots=2`
   - `R235_FENCE_FIRST_DIFFERENCE_REJECTED`
   - `R235_SCALAR_QUEUE_ORACLE_PASS events=4096`
   - `R235_SERIAL_OWNERSHIP_PASS workers=4 calls=512`
   - `R235_UINT64_AND_CONFIGURATION_NEGATIVES_PASS`
   Strict offline Clippy originally FAILED (exit 101) on a redundant
   initializer in the test. The initializer was removed and the strict
   warning-free run returned exit 0. No warnings were disabled.
3. `16bc1f84b1d45fa3a822135c0f04473b6d1b8a1878863cf357cf401b69caa034`
   added the mandatory Windows workflow step and exact cargo invocation
   to the publication/source-policy contract **before the CI step
   existed**. Local source-policy RED: `R211_NATIVE_CI_INCOMPLETE`,
   exit 1. The SelfTest rejected 15 dropped mandatory gates.
4. `9dade72171fa7038a3559072bb7e048817cd3bae8f50edbd20a496de0c9bea2c`
   added the actual Windows-native cargo test command and all five
   required markers. Local source-policy and focused native test PASS.
   `R235_BOUNDED_WORK_BUDGET_CI_PASS` observed.
5. Exact-head PR #39 Windows GitHub Actions run:
   https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46835675476
   completed SUCCESS for both `publication-policy` and `windows-native`
   on source SHA-256 `59ada07b37777f2d1107098df104d76707840e0f3125fb50319ec6cba4991452`.
   Decoded raw logs confirmed `R231_PR_MERGE_SOURCE_BINDING_PASS`,
   `R214_CI_IDENTITY_PASS`, R211/R217/R222/R228/R230/R233/R234
   and five positive R235 markers. The source-policy selftest printed
   `R235_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=15`.
6. Squash merged into default `main` with guarded head/base/CI checks,
   no force-push: `494c0442a40811fb8479b9d7a390a63dbe6b7265a45a6776c7a31765f7849a15`.
   The **separate post-merge** Windows Actions run
   https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46835996849
   completed SUCCESS for both required jobs on that exact SHA.
   Independently decoded raw logs contained all required R235 witness
   strings, prior native R222/R230/R233/R234 controls, CI source
   identity and 15 mandatory-step negative controls. Missing markers: 0.
7. The protected `D:\Projects\NEPTUNE\R50\NEPTUNE.exe`
   SHA-256 was read before and after exact-head full Windows regression:
   `FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A`.
   No private GAME executable was launched or submitted.
8. Read-only owner-local GPU device observations identified
   `NVIDIA GeForce RTX 4060` and Windows CIM driver
   `32.0.16.2101`. These are **device enumeration**, not D3D12
   residency or completion-fence proof. Owner-local free space on D:
   increased from 7,793,651,712 to 7,913,308,160 bytes
   (observed delta 119,656,448) after deleting only the R234
   investigation worktree's inspected untracked Cargo `target`
   directory with no reparse links or active build processes.
   Git status and R50 SHA-256 were verified unchanged.

### Independent oracle

The 4096-event deterministic trace tracks outstanding `(fence, bytes)`
records in an independent test vector, computes expected queue
saturation using scalar `sum`, and compares the first differing
event for every admission/rejection/retirement. It rejects state
mutation after rejected work. It is not a proof of arbitrary scheduler
concurrency or physical fence completion.

A separate 4-worker test shares `Arc<Mutex<BudgetQueue>>`, exercises
512 calls and checks the explicit ownership lock and integer charging.
There is no implicit internal synchronization or worker pool.

### Reproduction

```powershell
git rev-parse HEAD
pwsh -NoProfile -NonInteractive -File ./tests/ci-identity.ps1 -ExpectedCommit (git rev-parse HEAD) -ExpectedRustVersion '1.100.0'
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/git-blob-pair-tests.ps1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline --test work_budget -- --nocapture --test-threads=1
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
```

## Hardware and integration limitations

No GPU budget or `CurrentUsage` was queried. No D3D12 fence completed.
No GPU residency, shader compilation, frame present, title execution or
gameplay/soak measurement occurred. Existing native Win64 fixture tests
and physical MSVC DLL differential are regression gates but unrelated
to this synthetic host-work model's graphics correctness.

Microsoft describes `IDXGIAdapter3::QueryVideoMemoryInfo` as providing
process local/nonlocal `Budget` and `CurrentUsage`; exceeding the budget
can cause OS memory management and stuttering. These are not the
model's arbitrary `limit_bytes`.
Reference: https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/nn-dxgi1_4-idxgiadapter3

D3D12 fence completion and cross-engine ordering must be observed from
a real GPU before this model can safely own actual resources.
Reference: https://learn.microsoft.com/en-us/windows/win32/direct3d12/user-mode-heap-synchronization

Reusing an old GPU codebase without verifying licenses and historical
objects remains BLOCKED. No benchmark, FPS uplift, memory reduction
or production compatibility has been measured.

Rollback: abandon the new investigation worktree before merge; after
merge, reviewed revert of the R235 feature/CI commit and run all source-
bound Windows regression gates. Never touch R50 or published history.

Next safe action: original DXGI local/nonlocal video-memory budget and
current-usage read-only probe on authorized Windows hardware, plus
first-difference comparison against this model's limits. No external
GPU resource allocation until the probe is verified.
