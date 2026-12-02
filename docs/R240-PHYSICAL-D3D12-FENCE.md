# R240 — bounded native D3D12 GPU copy, fence and COM lifetime

Snapshot: 2026-12-02. Class: INVESTIGATION.
Canonical repository: NEPTUNEEDER/NEPTUNE (Git SHA-256).
Base main: 2516c228ec43c2129928178878585bf1c2fb0d22674d7a9976c6348eb6fe0e4c.
Target: owner Windows x86-64; NVIDIA RTX 4060 PCI 10DE:2882,
display driver 32.0.16.2101; native Windows SDK via MSVC /W4 /WX /std:c++17.

## Source/intent

Original source only:
- tests/r240-d3d12-lifetime.cpp — 4096-byte original scalar pattern,
  independent first-difference oracle, four real GPU transfer cycles,
  actual D3D12 fence completion, and in-process DXGI observations.
- tests/r240-d3d12-lifetime.ps1 — strict native MSVC build, negative
  argument/selftest, opt-in owner hardware execution and owned scratch
  cleanup. GitHub runners execute only the non-GPU selftest.
- .github/workflows/ci.yml, tests/source-policy.ps1 — R240 named step,
  exact script command, and four missing/misplaced/disabled-step mutants.

The user-provided local "mr Hydrate notes" directory contains text mentioning
leaked GDK details. That content is untrusted reference material and has
NOT been used to implement, test, build or publish this fixture. The local
Victory Diagnostics README was examined READ-ONLY; its executable was
neither run nor copied. No user game or prior implementation was executed
or imported. Keep private game, assets and unverified inherited code out
of this repo. Original official API docs:
- https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nf-d3d12-id3d12device-createcommittedresource
- https://learn.microsoft.com/en-us/windows/win32/direct3d12/executing-and-synchronizing-command-lists
- https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nf-d3d12-id3d12fence-seteventoncompletion
- https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nf-d3d12-id3d12graphicscommandlist-copybufferregion

## Ownership and byte boundary

A fresh standalone process selects one non-software DXGI adapter whose
vendor/device are exactly 10DE:2882 and verifies its D3D12 device LUID.

Each cycle owns exactly one committed D3D12_HEAP_TYPE_UPLOAD buffer,
one D3D12_HEAP_TYPE_DEFAULT buffer, and one D3D12_HEAP_TYPE_READBACK
buffer, 4096 declared bytes each, plus an allocator/command list.
D3D12 driver/heap granularity may allocate more than 3 * 4096 bytes.
One DIRECT command queue and fence are process scoped. No GPU shader,
draw, render target, swapchain or title command stream.

Transfer:
1. Map upload, write the original 4096-byte deterministic scalar pattern.
2. CopyBufferRegion(upload -> default), transition default from COPY_DEST
   to COPY_SOURCE, CopyBufferRegion(default -> readback).
3. ExecuteCommandLists and Signal the queue fence with iteration 1..4.
4. If not completed, SetEventOnCompletion then WaitForSingleObject
   with a finite 5000 ms timeout. A removed-device UINT64_MAX sentinel
   never counts as completed. On an uncertain in-flight submission or
   timeout, the process uses explicit ExitProcess failure so no resource
   owner is destructed by a normal stack unwind while the GPU may be
   using it. No force-kill of other processes.
5. Only after observed fence completion, Map readback and compare
   *every byte* against the independently computed pattern.
6. Mutate one copied CPU-side byte at offset 127 and prove the same
   first-difference oracle rejects it. Unmap and let scoped COM owners
   release after GPU completion, then query DXGI again.

DXGI QueryVideoMemoryInfo for both LOCAL and NON_LOCAL runs in the
**same process** as allocation/submission: "before", "live", and
"after_release" phases. Four raw DXGI fields are reported unchanged;
do not calculate per-resource VRAM residency by subtracting two noisy
WDDM samples. Existing R235/R237 CPU BudgetQueue is not wired to GPU
allocation and no actual MakeResident/Evict is issued.

## Reproduction commands

From the exact R240 source checkout on an owner Windows machine:

    pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo test --locked --offline -- --test-threads=1
    cargo build --locked --offline

The selftest-only CI command does NOT use -ProbeHardware; a hosted
Windows runner therefore provides SDK/ABI and scalar negative evidence,
not evidence of the owner's physical RTX 4060.

## Test-first observed evidence

RED:
- First strict MSVC build exit=82: error C2220 / warning C4005,
  WIN32_LEAN_AND_MEAN duplicated in C++ and compiler options.
- Root cause: duplicate macro definition under /W4 /WX. Removed only
  the redundant /D flag in the wrapper; did not weaken /WX.
- RED diagnostic and owned temporary scratch cleanup were observed.

GREEN:
- C++ selftest exact pattern across four iterations, byte-127 mutation,
  UINT64_MAX fence sentinel rejected, unsupported argument exits 2.
- Physical DXGI adapter PCI 10DE:2882, D3D12 device LUID matched.
- Four consecutive real GPU copies complete with fences 1/1, 2/2,
  3/3, 4/4; readback matched all 4096 bytes each iteration.
- A deliberate CPU-side mutation of the mapped readback copy at byte
  127 was rejected each iteration. The GPU buffer is not mutated.
- All four COM resource-owner scopes ended after the matching fence.
- MSVC strict compile, physical process exit 0, scratch cleaned.
- Exact owner-native SHA-256 observed for one ephemeral build:
  27F485ABB06B25656659E0C6E6123C9D0DAC685658F28E86FF0925B73C007DDC.
  Executable was deleted with unique owned temp directory, not published.

DXGI raw process observations (bytes; single captured execution):
Phase                 LOCAL CurrentUsage    NON_LOCAL CurrentUsage
before                12001280             23949312
live iteration=1      12066816             25006080
after_release 1       12001280             26587136
live iteration=4      12066816             26595328
after_release 4       12001280             26587136

LOCAL Budget=7537164288 and NON_LOCAL Budget=16287750144 bytes
during this observation. After-release LOCAL sample returned to baseline;
NON_LOCAL did not return to its initial baseline. This is normal WDDM
accounting observation; it is NOT an independent proof of GPU residency
or driver memory reclamation. No throughput or FPS inference.

Owner strict Rustfmt/Clippy, full Rust tests, offline build, source
policy, and R240 CI gate mutation tests passed locally on 2516c228...
plus local uncommitted R240 changes. Rust suite intentionally ignores
three owner-specific/native DLL tests in its default invocation;
those cannot be reported as executed by the default command.

Post-merge GitHub PR/main exact-source CI: NOT TESTED at this document
snapshot. Do not relabel until raw workflow steps finish successfully.

## First difference / failure classification

DIVERGENCE STATUS: PASS (synthetic negative detected)
EVENT: byte 127
SUBSYSTEM: D3D12 readback scalar first-difference comparator
EXPECTED: original deterministic byte at offset 127
ACTUAL: CPU-side mutated copy has expected_byte XOR 1
FIRST DIFFERENCE: readback copy offset=127
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
ARTIFACT: owner-generated, transient synthetic D3D12 executable in private OS temp (deleted)
REGRESSION TEST: R240_GPU_READBACK_MUTANT_REJECTED

The mutation is to the captured CPU buffer. It demonstrates detection
quality; it is not a GPU command stream mutation or shader parity proof.

## Risks, release and rollback

- Actual Xbox title execution / ABI integration: NOT TESTED.
- D3D12x -> PC graphics command translation / shader ISA / DXIL: NOT TESTED.
- Real MakeResident/Evict, sparse textures and GPU-memory budgeting:
  NOT TESTED. Scope is committed resource lifetime only.
- Frame presentation, rendered frames, FPS and long soak: NOT TESTED.
- AMD GPU, other driver models and multi-adapter: NOT TESTED.
- Proprietary title/source-rights release gate: BLOCKED.
- Completion calendar: UNKNOWN.

Before integration: close R240 PR, leave main unchanged.
After integration: reviewed targeted revert of that integration commit,
re-run exact main Windows CI. Do not force-reset main.
Preserve protected R50, GAME, legacy project and sibling worktrees.

NEXT SAFE ACTION: prove the R240 compile-only strict Windows SDK gate
in source-bound GitHub PR CI, then verify exact main SHA after integration.
