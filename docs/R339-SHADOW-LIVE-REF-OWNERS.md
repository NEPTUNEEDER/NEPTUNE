# R339 — Live shadow windows and reference owners during memory spike

Date: 2026-12-04. Stage: INVESTIGATION.
Source/native executable: unchanged since R337.
Native owner GAME execution and telemetry: PASS.
Intended 240-second memory soak: FAIL (memory guard).
Source pixels/gameplay: NOT TESTED for correctness.
Reference retention root cause: UNKNOWN.
Production: BLOCKED.

## Immutable baseline and license boundary

R339 reuses the existing owner-private GPL-3.0-derived Victory research source commit `a700393b7fd94497d72d01ae6e2ce0fe0a3a67fa` and the exact native executable SHA-256 `D8DAD70A0B9247C451306B07CB5B5D1FE01E233DAAB9F9856CE8A060CF64C9F3`. The new launcher changes only the owner-private output path, enables the **already-existing** `victory_gpu::copystat=info` log target, and sets `VICTORY_MEMORY_MAP=0` to avoid the optional full memory-map walk. All existing R337 allocation-origin and host DXGI logging remains enabled. **No new Rust code or GPU behavior change was made.**

All game content, native binaries, shaders, image captures and raw addresses remain owner-private at `D:\Projects\NEPTUNE`. Nothing inherited from GPL Victory has been relicensed or copied into the original public NEPTUNE `neptune-pe` repository.

## Signed native execution

```text
DEADBYTE MCP coding_command_run
root_id=projects
command_id=powershell_script
script_path=NEPTUNE/tools/R339-OWNER-D-LIVE-WINDOWS.ps1
script_sha256=40ee188d479770af758c7e6e480589dd65972641202842cf049867b780f36548
cwd=NEPTUNE
timeout_ms=400000
```

Tool status passed, exit0, timed_out=false, elapsed `141,228.757 ms`.
Signed command receipt `602bb2ed2cf46442ec1c0571`, SHA-256 `3AD441E868B2CC4FE029C5092555AF78DD5568B04E77523663AE459C6F224294`. The independent receipt verifier reported `ok=true`, `signature_valid=true`.

Native state: `2026-12-04T12:41:17.8488811Z` through `2026-12-04T12:43:37.3733680Z`, owner title PID `18456`. The runner cooperatively sent WM_CLOSE and observed exit0 after **`CLOSE_REASON=MEMORY_GUARD`**. At the labeled sample second111, process private bytes were **14,032,990,208**. The actual 240-second soak therefore **FAILED** despite command exit0. The source GAME, protected executable and source HEAD preconditions remained unchanged.

Owner-local receipts not attached to public Git:
`D:\Projects\NEPTUNE\private-evidence\R339-OWNER-D-LIVE-WINDOWS-20261204`

- `state.private.txt` SHA-256 `A4640396914799BC997B1B4EB38621B5B6CC84C5C262621E9EB84D4C6F05E1B8`
- `stderr.private.log` SHA-256 `7AD371C741525C84B01963689E28B51FE3203D62314F8C5F84E65CE1125E1535`
- `stdout.private.log` SHA-256 `C03B5E050C71C060ADDE305B10B161EF3B46E0ED1EA5A26D4AB382203A265444`

## First measurable live-reference divergence

Existing `copystat::log_memory()`, located around `crates/victory-gpu/src/copystat.rs:877`, uses `shadow::memory()` and `shadow::window_use()` to measure current `LOOSE` map holdings. We parsed **22 timestamp-aligned live/holder rows**, without implementing any new source instrumentation.

| Value | t=105.7s | t=111.3s | t=119.3s |
| --- | ---: | ---: | ---: |
| Process private memory (reported MiB) | 8,373 | 13,164 | 13,275 |
| Live windows outside buffers | 6 | 599 | 644 |
| Live window footprint | 24 MiB | 2,584 MiB | 2,792 MiB |
| Windows represented by descriptor slots | 4 (16 MiB) | 597 (2,576 MiB) | 585 (2,400 MiB) |
| Windows held by host lists or heap pass | 0 (0 MiB) | 596 (2,572 MiB) | 587 (2,472 MiB) |
| Host lists alive | 643 | 674 | 685 |

The t=119.3s counter may reflect continued activity while cooperative shutdown proceeds after the guard; it does not prove recovery or lack thereof. **Descriptor-slot and list/heap-pass reference counts can refer to overlapping windows. Never add the bytes in those columns.** Current title-memory windows are genuinely retained, but an extra `Arc` can be either legitimate in-flight ownership or a delayed-reference lifetime defect. The above rows establish holders at those moments, not why they are still held.

The single strongest observed transition is **t=105.7s to t=111.3s**, with approximately 2,560 MiB additional live window footprint and 4,791 MiB additional process-private memory, while descriptor-slot and list holders jump to ~600 each.

## Allocation-origin correlation on the same native run

The existing diagnostics-only R337 source tracer emits a record **after** a successful shared-buffer allocation of at least 1 MiB. R339 generated:

| Callsite | Count | Successful requested bytes |
| --- | ---: | ---: |
| `shadow::loose/title_memory` | 657 | 2,856 MiB |
| `title_buffer` | 80 | 658.94 MiB |
| `title_view` | 0 | 0 MiB |

**668** new successful requests totaling **3,031.6 MiB** were logged in the wall-time bucket t=100–110s, spanning native frames 2782–2925. The existing host five-second DXGI report at t=111.3s recorded **3,300 MiB of shared-buffer creation requests** in that interval. The log counters are not a live-bytes account. This temporal alignment and the separate live `LOOSE` counters support the traced allocation pathway. They do not establish a memory leak or a specific descriptor/list misuse.

From 22 DXGI host rows, GPU local usage max was **4,096 MiB** versus minimum measured local budget **7,188 MiB**, GPU nonlocal usage max **4,293 MiB** and host texture alive max **3,115 MiB**. No sampled local-VRAM budget breach. CPU process private, host requested bytes, GPU local and nonlocal usage measure different accounting domains, so cannot be summed as independent physical bytes.

## Source-level lifetime boundary

Static inspection of the same inherited GPL source explains why blind eviction would be unsafe:

- `shadow.rs::loose()` stores `Arc<Shadow>` in `LOOSE: Mutex<BTreeMap<(start,length),Arc<Shadow>>>` after acquiring `host()?.shared_buffer(len)`. The 657 `title_memory` events trace this site.
- `shadow.rs::let_go_idle()` removes an entry only if its `Arc` has no other strong holders, the host buffer has `references()==1`, and its idle frame/time threshold is satisfied.
- `descriptor/host.rs::HostHeap::kept()` retains resources associated with descriptors even after the guest title no longer refers to them, because stale descriptors may still be accessed. This is a documented safety mechanism.
- `host.rs::HostList::keep()` defers ownership; `HostList::reset()` clears deferred resources after host-list completion. It must not release GPU-in-flight buffers.
- `copystat::memory, what holds it` measures references that may overlap between slots and lists. These are observed facts; which reference stays stale or is missing a completion signal remains **UNKNOWN**.

Do not force-clear the `LOOSE` map, descriptor keeps or command lists. Doing so could produce GPU use-after-free and corrupt rendering while making memory appear smaller.

## Failure matrix and next safe action

```text
DIVERGENCE STATUS: FAIL
EVENT: window footprint t=105.7s -> t=111.3s
SUBSYSTEM: GPU host title-memory shadow ownership
EXPECTED: bounded live windows and release after safe fence completion
ACTUAL: LOOSE footprint 24 -> 2584 MiB; descriptor slots 4 -> 597 and list references 0 -> 596, process-private 8373 -> 13164 MiB
FIRST DIFFERENCE: live referenced shadow windows and matching allocation burst
REPRO COMMAND: powershell_script NEPTUNE/tools/R339-OWNER-D-LIVE-WINDOWS.ps1
ARTIFACT: owner-private private-evidence/R339-OWNER-D-LIVE-WINDOWS-20261204
REGRESSION TEST: shadow::window_tests::r337_shared_allocation_trace_threshold (scope: origin threshold only)
```

- Test class: native authorized workload PASSED execution and telemetry collection; 240s soak FAILED; gameplay and correct visual composition NOT TESTED; cross-hardware NOT TESTED.
- First falsifiable hypothesis: completed GPU command lists or stale descriptor heaps retain old title-memory windows longer than necessary. Need **per-reference identity, owner, fence completion, reuse/reset** evidence before proposing lifetime changes.
- Alternative: game workload legitimately holds hundreds of windows simultaneously; current reference safety is correct and the real defect is excessive workload/resource creation upstream.
- Next safe action: instrument/read descriptor-heap and host-list reference lifetime at sampled frame/batch boundaries in an isolated local GPL worktree, with negative tests for in-flight resources. Change no production policy, preserve R50/R297 and owner game assets.
- Rollback: original source commit `a700393b7f...` and SHA-pinned binary retained; R339 modifies launcher log settings only, not source or protected executable. Public evidence-only docs can be reverted by GitHub PR.

Root cause of improper retention UNKNOWN. No benchmark, gameplay or release ETA claimed.
