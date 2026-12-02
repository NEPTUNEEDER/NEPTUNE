# R236 — Original native DXGI 1.4 video-memory budget probe

Date: 2026-12-02
Classification: INVESTIGATION
Base main: `9a9ffdb3ab0cc974da0602e1ed5224f6c8e58b7296b44bdc2e4a109843a8f481`
Scope: *read-only* process-local DXGI Local/Non-local budget inspection
No game data, inherited source code, GPU allocations, reservations or release artifacts.

## Source and relevant API

`tests/r236-dxgi-budget.cpp` is original, standalone native C++17.
It calls `CreateDXGIFactory1`, enumerates up to 64 adapters using
`IDXGIFactory1::EnumAdapters1`, reads `DXGI_ADAPTER_DESC1`, and
selects exactly the hardware adapter PCI vendor 0x10de / device 0x2882.
It queries `IDXGIAdapter3` via COM `QueryInterface`.
For node 0 it makes exactly two native
`QueryVideoMemoryInfo` calls, one
`DXGI_MEMORY_SEGMENT_GROUP_LOCAL` and one
`DXGI_MEMORY_SEGMENT_GROUP_NON_LOCAL`.

Each result retains the four original `UINT64` fields independently:
`Budget`, `CurrentUsage`, `AvailableForReservation` and
`CurrentReservation`. It also emits the adapter's two 32-bit LUID
halves, vendor/device ids, node, and a derived saturating headroom,
where `headroom = max(0, Budget - CurrentUsage)`.
`CurrentUsage > Budget` is permitted and signaled, not rejected.
There is no frame timer, memory reservation, GPU resource or copy.

All COM interfaces are explicitly `Release`d on the success and
error paths. Failure surfaces carry a stage-specific HRESULT.
MSVC `/W4 /WX` makes warnings fatal. Executable and object are
generated under one unique temporary folder and removed afterwards.
The source, script and workflow never access GAME, cache or R50.
The original `src/work_budget.rs` is left unchanged. No budget
binding to a real workload has been made.

Microsoft primary API:
https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/nf-dxgi1_4-idxgiadapter3-queryvideomemoryinfo
Native field contract:
https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/ns-dxgi1_4-dxgi_query_video_memory_info
Memory segments:
https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/ne-dxgi1_4-dxgi_memory_segment_group

## Test-first and native compiler failures

1. `tests/r236-dxgi-budget.ps1` added before C++ source.
   Running the script failed, exit 1, with
   `R236_NATIVE_SOURCE_MISSING`. No executable was built.
2. On first real MSVC build, `/WX` rejected source macro
   `WIN32_LEAN_AND_MEAN` defined a second time by compiler argv:
   `C4005` and `C2220`, build exit 82, wrapper exit 1.
   Removed duplicate definition, kept `/W4 /WX` intact.
3. Physical owner Windows MSVC rebuilt, selftest PASS.
   Four deterministic checks: over-budget and equality,
   UINT64_MAX saturation/zero, reservation-field non-normalization,
   and immutable input for derived accounting.
4. `tests/source-policy.ps1` added a mandatory R236 native job step
   and exact nested-PowerShell test invocation before that step
   existed. Real current workflow rejected:
   `R211_NATIVE_CI_INCOMPLETE`, exit 1.
   Synthetic policy fixture rejected 3 R236 negative mutants:
   missing step, missing command and cross-step relocation.
5. Added Windows-2022 `R236 native DXGI budget ABI selftest`
   with checked exit status and six raw selftest/cleanup markers.
   This CI step compiles and executes original C++ code but does
   **not** pretend a GitHub-hosted runner is the owner's RTX 4060.

## Owner Windows physical run — observed unrounded bytes

Observed adapter:
- display: NVIDIA GeForce RTX 4060
- PCI vendor: 0x10DE, device: 0x2882
- DXGI enumerated adapter index: 0
- adapter LUID: high 0x00000000, low 0x0000A96D
- node index: 0
- native compiler: Microsoft Visual C++ x64 14.44.35207
- Rust host (regression only): rustc 1.100.0

| Group | Budget bytes | CurrentUsage bytes | AvailableForReservation bytes | CurrentReservation bytes |
| --- | ---: | ---: | ---: | ---: |
| LOCAL | 7537164288 | 0 | 3902799872 | 0 |
| NON_LOCAL | 16287750144 | 0 | 8278092800 | 0 |

Repro:

```powershell
pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot . -ProbeHardware
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
```

Native output markers from the live owner device:

```text
R236_BUDGET_OVERAGE_MUTANT_REJECTED
R236_UINT64_HEADROOM_BOUNDARY_PASS
R236_RAW_SEGMENT_FIELDS_PASS
R236_DERIVE_INPUT_UNCHANGED_PASS
R236_DXGI_NATIVE_SELFTEST_PASS
R236_NATIVE_DXGI_COM_QUERY_PASS
R236_PHYSICAL_DXGI_QUERY_PASS adapter=10de:2882 segments=2
R236_OWNED_SCRATCH_CLEANED
```

The budget is a **per-process OS budget**, not physical dedicated
video-memory size or aggregate system GPU utilization.
`CurrentUsage=0` is the newly executed probe process with no GPU
resource allocation, not proof that the RTX 4060 was idle.
`AvailableForReservation` is not available GPU memory.
Numbers are a time-varying observation, not a fixed target for eviction.

## Acceptance, limitations and dependency order

- R236 native standalone C++ source, Win64 exact vendor/device and LUID
  binding, two real DXGI queries and teardown: observed physical PASS.
- Deterministic native overage, UINT64 and immutable-input negatives:
  owner-local PASS.
- R236 required CI contract RED/GREEN and mutants: owner-local PASS.
- Exact PR #43 Windows GitHub Actions run
  https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46839191529
  completed SUCCESS for both publication-policy and windows-native jobs
  on feature SHA-256
  `fc9eeb1356c18209e5cb969225d5dd94ed7508bd8149c7ce063acde9ebc50525`.
  Decoded raw job logs include R231 source binding, R214 identity,
  real R222 Windows loader/TLS, R230/R233/R234 native controls,
  R235 bounded queue, R236 3 mandatory-step negatives,
  R236 actual MSVC `--self-test` output, and scratch cleanup.
- Squash merge main `1388cb96c49065647fe89e13b75313cf3bb51b8039a1495b5e56683712018500`;
  separate post-merge hosted Windows Actions run
  https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46839618980
  also completed SUCCESS for both jobs on exact main SHA.
  Independently decoded raw logs: all required markers present,
  missing=0. GitHub hosted selftest did not query an RTX 4060.
- Executable SHA-256 values are deliberately distinguished:
  owner physical exact-head MSVC build
  `8A83EE2B55C468CCC1098ABEA47C9DD31FB81680D68DABF60C7522BDFE9A3EDB`;
  PR hosted build
  `A9FDF5C74F89C27CA3DF9C50AB8B3E7B85DB9511F48922C98AED7AB7941766EB`;
  merged-main hosted build
  `0998959979F560CF6B991EF50D6FE3AB4EEE1BC44A3C1AB69AB2B2EC077003BC`.
  Not byte-identical; no reproducible-binary claim is made.
- Physical owner full Rust/CI/native regression exited 0 with
  `R236_OWNER_WINDOWS_FULL_REGRESSION_PASS`;
  protected R50 SHA-256 remained
  `FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A`.
  Subsequent cleanup removed ONLY inspected, untracked,
  process-free, non-reparse Cargo target caches for R235/R236.
  Volume D: free space increased from 7,526,084,608 to
  7,792,484,352 bytes, delta 266,399,744 measured bytes.
  Regeneration is `cargo test --locked --offline`.
- True D3D12 memory allocation, queues, resource fences, process
  residency-pressure behavior, Evict/MakeResident: NOT TESTED.
- CPU/GPU command translation, shader lifting, games, FPS, HUD/F1
  live telemetry and long soak: NOT TESTED.
- Inherited source/history license release: BLOCKED.

First valid next dependency: R237 binds **observed** DXGI budget
to an original synthetic work-charge fixture under a conservative
safety margin with negative tests for budget changes and overcommit.
Actual GPU allocations and eviction remain separate later milestones.
No deadline estimate from current evidence: UNKNOWN.

Rollback: before merge, discard only the R236 investigation
branch/worktree. After merge, reviewed revert of its scoped
feature/CI commits and rerun source-bound Windows CI. Never reset
or delete protected R50, GAME, dev, or github-workspace.
