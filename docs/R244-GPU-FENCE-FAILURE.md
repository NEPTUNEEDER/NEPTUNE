# R244 — GPU fence failure path and resource ownership

Snapshot 2026-12-02. Class INVESTIGATION. Target owner Windows x86-64, MSVC /W4 /WX /std:c++17 and NVIDIA RTX 4060 (10DE:2882).

Canonical NEPTUNEEDER/NEPTUNE base SHA-256:
6363be7a5c94a1cdd7f39348073f524ae95d7ae64516ca4e7bf93f4f6ff82fbc

## Observed defect and invariant

The original R240 run_one submitted a real D3D12 command list and signaled a GPU fence. On WAIT_OBJECT_0, if GetCompletedValue() was below the target, it returned false. That return triggered normal destruction of local upload/default/readback ComPtr owners and the command allocator/list despite uncertain GPU completion. The unsafe path was proven by static inspection; it was NOT induced on physical GPU.

Invariant: after a successful ExecuteCommandLists call, a pending/removed or ambiguous fence never causes normal in-flight COM resource-owner destruction. A valid completed fence with value greater or equal to target permits normal release only when the value is not UINT64_MAX. A malformed result, premature wake, timeout, failed wait or device removal fails closed by terminating the owner fixture process.

Microsoft documentation confirms GetCompletedValue() returns UINT64_MAX after device removal. A signaled event is therefore not an independent successful-submission witness.
- https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nf-d3d12-id3d12fence-getcompletedvalue
- https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nf-d3d12-id3d12fence-seteventoncompletion

## Minimal implementation

- tests/r240-d3d12-lifetime.cpp: shared fence_outcome and require_fence_or_exit are used by real post-submit logic and original native child-process fault injection. No GPU work is submitted by the fault injection modes.
- tests/r240-d3d12-lifetime.ps1: build one original C++ fixture with MSVC /W4 /WX, run four failing child-process modes and one successful mode, check exact exit code, completion witness and destructor marker. Existing R240 original GPU test and scratch cleanup remain enabled.
- .github/workflows/ci.yml: required markers are asserted inside the same named native SDK step.
- tests/source-policy.ps1: missing/moved R244 CI marker mutations fail closed without relaxing R240, R237 or earlier CI requirements.

No new framework, dependency, GPU command translation, shader or game-derived code was introduced.

## Owner RED/GREEN evidence

RED on unchanged R240 C++ with new R244 PowerShell negative controls:
- Native MSVC compilation passed, R240 old cases passed.
- First unsupported injection returned exit 2, expected fail-closed exit 54.
- R244_FAILURE_PATH_EXIT_MISMATCH case=timeout expected=54 actual=2; script exit 1; transient scratch cleaned.

GREEN on modified original C++:
- R244_INJECTED_TIMEOUT_FAIL_CLOSED exit=54
- R244_INJECTED_PREMATURE_FAIL_CLOSED exit=54
- R244_INJECTED_REMOVED_FAIL_CLOSED exit=54
- R244_INJECTED_WAIT_FAILED_FAIL_CLOSED exit=54
- R244_INJECTED_READY_SAFE_RELEASE_PASS
- R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1
- R244_NATIVE_CI_MARKER_NEGATIVES_PASS cases=2

Every failing child emits R244_FENCE_FAIL_CLOSED with its exact case and must exit 54 without the R244_OWNER_DESTRUCTOR_RAN marker. The successful control returns 0 and its local dummy RAII owner destructor emits that marker. This proves Windows child-process control flow through the SAME require_fence_or_exit function as the physical fixture. It does NOT prove a real GPU hang, real device removal, or kernel driver recovery.

## Owner physical regression

Owner original R240 GPU path reexecuted after the fix, with opt-in -ProbeHardware:
- RTX 4060 matched PCI 10DE:2882 and D3D12 device adapter LUID.
- GPU fence completed 1/1, 2/2, 3/3, 4/4.
- Four original 4096-byte GPU copy/readback cycles matched every byte of the scalar oracle.
- Four CPU-side byte-127 mutations rejected.
- GPU resource-owner lifetime markers occurred only after corresponding fence completion.
- Same-process LOCAL/NON_LOCAL DXGI QueryVideoMemoryInfo still exercised before/live/after.
- Native process exit 0 and owned scratch cleaned.
- One ephemeral native EXE hash from this run:
  30CE852E046027FBCB3CB10728B173F6EC3A304926E03F59ED6A36CE357ADD81
  (binary deleted by the fixture cleanup).

No actual timeout was deliberately triggered on the RTX 4060. The timeout injection is deterministic native process control-flow evidence only.

## Reproduce

From the exact checkout on authorized Windows x86-64:

    pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo test --locked --offline -- --test-threads=1
    cargo build --locked --offline

## Status boundary

PASS: native Windows fault-injection lifecycle, original physical R240 GPU success regression and owner source-policy mutants.
NOT TESTED: actual physical GPU timeout/device removal, GTA VI title CPU execution, Xbox D3D12.x command translation, shaders, real MakeResident/Evict, rendering/FPS, long-session soak and cross-vendor equivalence.
BLOCKED: inherited title runtime/source publication provenance and production release.
UNKNOWN: overall completion calendar.

This document initially records owner verification; exact PR and post-merge hosted CI must be attached separately after observing the runs. Never convert a pending run into PASS.

Rollback: reviewed targeted revert of the eventual R244 main integration commit on a new branch, rerun exact post-revert main Windows CI. Preserve R50, GAME and sibling worktrees. No force-reset.

NEXT SAFE ACTION: verify the exact PR synthetic merge and main Windows hosted jobs against the committed R244 source.

## Hosted integration closure — verified 2026-12-02

The historical NOT TESTED hosting statement above described the initial source-stage snapshot. The following evidence was obtained independently afterward.

- Source code commit: a0add91e17a53ff80a218c358809d844db39ac4cc151657e04065c33aa0e15e8
- CI and original evidence commit: e26ad986caf9415d3a20c445809d81139f521f3ea5e2799622379198ecc41438
- PR #60: https://github.com/NEPTUNEEDER/NEPTUNE/pull/60
- Exact PR Windows Actions: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46854075090
- PR synthetic merge SHA-256: 371d672085ab9421903639fb669405ff6464dbac667a7693ca085deee6ce0998
- Raw Git synthetic commit parents: 6363be7a5c94a1cdd7f39348073f524ae95d7ae64516ca4e7bf93f4f6ff82fbc (main) and e26ad986caf9415d3a20c445809d81139f521f3ea5e2799622379198ecc41438 (PR head).
- PR publication-policy SUCCESS, windows-native SUCCESS.
- PR raw native markers: R214_CI_IDENTITY_PASS sha=371d672..., R231_PR_MERGE_SOURCE_BINDING_PASS source=e26ad986... parents=2, R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1, R240_NATIVE_D3D12_CI_PASS.
- Squash-merged main SHA-256: e27a291d7db5662a2eb21e9982b8b5775a72930377c41b030e63ba2d2611e2b3
- Exact main Windows Actions: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46854497545
- Main publication-policy SUCCESS and windows-native SUCCESS; decoded logs confirmed R211_EXACT_SOURCE_HEAD, R244_NATIVE_CI_MARKER_NEGATIVES_PASS cases=2, R214_CI_IDENTITY_PASS and R231_PUSH_CHECKOUT_IDENTITY_PASS all binding to e27a291d..., four injected failure exits 54, one safe release, and R240_NATIVE_D3D12_CI_PASS.
- There was no independent human PR review at integration. This was allowed by the current unprotected main and explicit owner integration request.
- GitHub repository Description was updated and read back: Experimental Win64 PE32+, CPU budget admission and RTX 4060 D3D12 copy/fence fail-closed tests; title boot, gameplay and FPS unverified.
- Twenty existing relevant repository Topics were preserved; default branch remains main.
- Within only the clean, owned R244 investigation worktree, generated target/debug/incremental cache cleanup reclaimed 59,043,840 physical D: bytes (6,676,267,008 -> 6,735,310,848 free), 1,027 generated files; source and protected GAME untouched.

R244 local native failure simulation, original owner physical GPU success path and exact PR/main CI: PASS.
Actual GPU timeout and device removal, unmodified proprietary game execution, Xbox D3D12.x command lowering, shader/VRAM residency, frames/FPS and long soak: NOT TESTED.
Production release due to unresolved inherited source provenance: BLOCKED.

Rollback now: reviewed revert of e27a291d7db5662a2eb21e9982b8b5775a72930377c41b030e63ba2d2611e2b3 from a new integration branch, then require exact main CI; no force reset.

NEXT SAFE ACTION: implement same-process D3D12 resource admission with a bounded, synthetic headroom oracle before linking a real allocation; use current R235/R237 BudgetGate and never reclassify CPU-side budget samples as live GPU residency.
