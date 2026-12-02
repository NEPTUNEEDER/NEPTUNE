# R236 — Read-only DXGI local/nonlocal video-memory observation

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Parent `main`: a067831b4dab2169395bba9d6fcf9340813d454ad9eed14e73cc911d22e4d4d5
Owner Windows machine: DESKTOP-VI6B955
Target: Windows x86-64 MSVC, public Windows SDK 10.0.26100.0
Source: tests/r236-dxgi-budget.c, tests/r236-dxgi-budget.ps1
No new Cargo dependencies. No proprietary source or title bytes.

## Architectural question

R235 `src/work_budget.rs` accounts for *planned bytes/jobs* and externally
supplied fence IDs; that is not actual DXGI video-memory budgeting.
First direct hardware evidence should distinguish process-local/nonlocal
`Budget`, `CurrentUsage`, `AvailableForReservation` and
`CurrentReservation` from resource charges supplied to R235.

The probe creates a DXGI factory, enumerates at most 16 adapters,
skips software adapters, obtains `IDXGIAdapter3`, and queries
`QueryVideoMemoryInfo(NodeIndex=0)` twice for LOCAL and NON_LOCAL.
Every interface is released on each success and error path.
It never calls `SetVideoMemoryReservation`, `D3D12CreateDevice`,
`VirtualAlloc`, GPU command submission, game entry, or any graphics
resource creation method.

## Physical owner observation

Command:

```powershell
pwsh -NoProfile -NonInteractive -File .\tests\r236-dxgi-budget.ps1 -RepoRoot .
```

Current source SHA-256 pinned by wrapper:
`0994f03e98c7eff1e3e78ec5da1d33b3e1f99615753a7717c57816ce2b5e1f5f`.
Earlier pre-C4127 source SHA-256:
`8c64bc442354c235d313044294a8f495cb1398b9bbafe997c7746fccd91bb870`.

Owner Windows run PID 15188, exit 0:

```text
R236_SDK_STRUCT_CONTRACT_PASS fields=4 bytes=32 groups=0,1
R236_BAD_ARGUMENT_NEGATIVE_PASS exit=2
R236_ADAPTER index=0 vendor_id=0x10DE device_id=0x2882 dedicated_video_memory_bytes=8342470656
R236_SEGMENT adapter=0 group=local budget_bytes=7537164288 current_usage_bytes=0 available_for_reservation_bytes=3902799872 current_reservation_bytes=0
R236_SEGMENT adapter=0 group=nonlocal budget_bytes=16287750144 current_usage_bytes=0 available_for_reservation_bytes=8278092800 current_reservation_bytes=0
R236_SOFTWARE_ADAPTER_SKIPPED index=1
R236_READ_ONLY_DXGI_QUERY_PASS adapters=1
R236_PHYSICAL_GPU_DXGI_PASS adapters=1
R236_OWNED_SCRATCH_CLEANED
```

Owner repeat run PID 6724, exit 0, the same queried numeric values.
This is **observed physical Windows API output**, not an emulated response.
`CurrentUsage=0` means the newly started probe process held no local
or nonlocal DXGI budget charge at this observation. It does NOT prove
total device usage is zero, and it is not the memory usage of the game,
NEPTUNE renderer, or other processes. The budget is OS-managed and
may change over time; two equal observations are not long-soak evidence.

The compiler output is not byte-for-byte reproducible:
the uniquely owned scratch directory and build environment may alter
the PE artifact hash. Each native executable hash was observed and
printed, not marketed as a reproducible binary.

## CI boundary and test-first policy defect

Hosted GitHub Windows runners may provide only a software graphics
adapter; their DXGI result is not a physical-GPU performance oracle.
The `-SelfTestOnly` mode compiles the exact original C source under
MSVC with /W4 /WX, checks four SDK `UINT64` struct fields and both
segment enums, rejects a bad argument with exit 2, and cleans scratch.
It MUST NOT enumerate adapters or invoke `QueryVideoMemoryInfo`.

Local compile-only run PID 6724 exit 0:

```text
R236_SDK_STRUCT_CONTRACT_PASS fields=4 bytes=32 groups=0,1
R236_BAD_ARGUMENT_NEGATIVE_PASS exit=2
R236_CI_COMPILE_ONLY_PASS
R236_OWNED_SCRATCH_CLEANED
```

The source-policy static CI contract was changed *before* the new
workflow step existed. Owner Windows policy `-RepoRoot` RED:
`R236_NATIVE_GATE_MISSING dxgi-step`, exit 1.
After adding the exact Windows-native named step and binding the compile-only
script to the `run:` block, GREEN policy. Six synthetic CI negatives
reject a missing step, NOOP command, `if: false`, advisory
`continue-on-error`, removal of marker enforcement, or a shadow job.
Existing R230, R233, R234, R235 negative gates remain required.

## Commands

```powershell
pwsh -NoProfile -NonInteractive -File .\tests\r236-dxgi-budget.ps1 -RepoRoot . -SelfTestOnly
pwsh -NoProfile -NonInteractive -File .\tests\r236-dxgi-budget.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File .\tests\r222-native-loader.ps1 -RepoRoot .
```

## Hosted Windows MSVC first-difference (R236)

GitHub Actions run
https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46838330918
first reported `publication-policy=SUCCESS` and `windows-native=FAIL`
at `R236 native DXGI SDK ABI compile-only`.
The original CI parent captured the child PowerShell stdout, and the
script threw `R236_NATIVE_MSVC_BUILD_FAILED` before returning buffered
compiler output. This made the first hosted failure uninspectable.

Commit `0b1b373` changed the wrapper to redirect MSVC stdout/stderr into
uniquely owned scratch files and reproduce the exact tool diagnostics on
stderr before failing. An owner Windows controlled negative set the
temporary inherited `CL=/FI__R236_TEST_ONLY_MISSING_HEADER__.h` for
one child process only. The compile failed with actual
`fatal error C1083`, native build exit 2 and outer PowerShell exit 1;
the scratch was removed. With CL restored, /W4 /WX owner compile-only
recovered PASS. No user environment change persisted.

Hosted run
https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46839011108
then exposed the real **first difference**:

```text
tests/r236-dxgi-budget.c(26):
error C2220: the following warning is treated as an error
warning C4127: conditional expression is constant
```

R236's initial `if (sizeof(...) != 32 || offsetof(...) ...)` used only
compile-time constant expressions. The owner's native MSVC accepted the
test, while hosted Windows MSVC emitted C4127 under /W4 /WX.
No DXGI calls or game binaries were involved in this failure.

Commit `624126a` removed the C4127 source condition by loading the
same `sizeof`, four `offsetof` values, and enum values into
ordinary local arrays before validating the unchanged ABI invariants.
It did **not** turn off /W4 or /WX, add a warning suppression, change
the DXGI API usage, or lower native test requirements. The C source
hash and the wrapper's exact SHA-256 pin were updated together.

Owner Windows post-change verification: MSVC compile-only PASS,
bad argument negative PASS, physical DXGI read-only query PASS,
source-policy SelfTest with six R236 mutants PASS and RepoRoot check
PASS. The hosted compiler-version regression is considered fixed
only after a **fresh exact-head GitHub Actions run** completes.
A local Windows PASS is not substitute evidence for that runner.

## R236 upstream CI-gate reconciliation

While the PR branch was under owner testing, main advanced by two commits
to `9a9ffdb3ab0cc974da0602e1ed5224f6c8e58b7296b44bdc2e4a109843a8f481`.
That added fifteen R235 source-policy guards for missing cargo commands,
skip/continue controls, wrong-step commands, and job shadowing.

The first merged owner Windows SelfTest returned
`R236_CI_MUTANT_ACCEPTED` (exit 1) after R235 mutation controls passed.
Source inspection established that `if: false` and
`continue-on-error: true` mutations already correctly trigger
`R235_NATIVE_CI_SKIPPED_OR_ADVISORY` before the R236-specific checker.
R236 SelfTest had incorrectly required all mutants to fail with an
`R236_NATIVE_GATE_MISSING` code. This was a false-negative test oracle,
not evidence that a malformed workflow passed unchanged.

The correction compares the **exact expected rejection reason by case**:
R236 missing step/command/marker guard for three cases, inherited
R235 skip/advisory rejection for two cases; shadow-job control separately
checks the mandatory owner job. Unknown exceptions are not accepted.
After repair: `R235_CI_BINDING_NEGATIVES_PASS cases=15` and
`R236_NATIVE_CI_NEGATIVES_PASS cases=6`, source-policy SelfTest and
RepoRoot checks exit 0. Owner Windows fmt, strict Clippy, entire Rust
suite, native executable build, R236 compile-only and real GPU query
all pass again after the merge.

Reconciled merge:
`0c403f9870c0a7ad769570959d6d3decf204022cc716c990ddc4b6920028f7a7`
Parents: R236 `07d9de0...` and main `9a9ffdb...`.
Both origins remain ancestors; no force push, no R50 or GAME write.

## Verification and limits

A successful static build/ABI contract is PASS only for the built SDK
probe and its scalar tests. The physical query from the owner Windows
machine is PASS only for read-only process-level DXGI adapter observation.
There is **no** GPU residency algorithm, eviction, hardware fence
completion, shader correctness, GPU command mapping, frame presentation,
game title execution, gameplay/FPS, FPSBOX or long-session soak in R236.
Planned vs physical-budget first-difference tracking inside a running
NEPTUNE GPU renderer is NOT TESTED.

R50 and GAME remain untouched. Source/history provenance and production
release remain BLOCKED. Completion deadline UNKNOWN.

Rollback: abandon R236 investigation PR before integration; otherwise
reviewed revert of scoped commits followed by exact-head GitHub CI.
Do not delete the independently verified R235 main checkpoint or R50.

Public reference: Microsoft
https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/nf-dxgi1_4-idxgiadapter3-queryvideomemoryinfo
https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/ns-dxgi1_4-dxgi_query_video_memory_info
