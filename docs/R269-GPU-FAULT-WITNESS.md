# R269 — GPU failure witness cannot be hidden by a complete success log

Date: 2026-12-02
Baseline: NEPTUNEEDER/NEPTUNE main 7b7e384b3bfddaebe5b760dd152b3c154ca04ed66a1804660c3bec8973d411bf
Classification: INVESTIGATION -> INTEGRATION candidate
Scope: original source only; no guest execution, no title frame capture

## First difference

EXPECTED: The R256 physical-GPU trace consistency checker must reject a
known R240 native failure event regardless of the surrounding success events.

ACTUAL before fix: It skipped unknown log lines. A transcript containing
R240_HRESULT_FAIL plus all valid R240/R254 success lines returned
GpuReceipt { jobs: 4, gpu_copy_bytes: 16384,
             high_water_bytes: 196608, remaining_bytes: 0 }.

RED:
cargo test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1
Observed: exit 101, 0 passed, 1 failed; "mutant must not pass" panic.

## Narrow change

src/gpu_trace.rs rejects five exact native R240 failure event tokens:
R240_HRESULT_FAIL; R240_GPU_COPY_FIRST_DIFFERENCE;
R240_UNCERTAIN_INFLIGHT_WORK_TERMINATE; R240_CREATE_EVENT_FAIL;
R240_READBACK_MUTANT_ACCEPTED.

Tokens verified against tests/r240-d3d12-lifetime.cpp. No general rejection
of unrelated debug messages, no GPU command change, no new allocation.

tests/r256_gpu_fence_trace.rs replays each failure both before and after a
complete valid success transcript, proving ten fail-closed paths.
GREEN: 13 passed, 0 failed, 1 owner-only ignored (focused suite).

The required Windows CI job checks Rust exit status plus the exact
R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10 witness.
tests/source-policy.ps1 has an AST-bound command guard and six negative
mutations (step, command, marker, throw, success witness, disabled step).
Local source-policy -SelfTest and -RepoRoot PASS.

## Owner physical synthetic positive control — R270

Owner Windows x86-64 / NVIDIA RTX 4060 (10de:2882) re-ran the existing
native R240 D3D12 fixture after the R269 fix at exact source commit
90cd599b70251a17d8656a460fb42236883c6eea663e4e68a075e34926b99561.

Command:
pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

Observed exit 0, R240_PHYSICAL_D3D12_PASS adapter=10de:2882
loops=4 bytes_per_buffer=4096 gpu_copy_bytes=16384.
R240_OWNER_PHYSICAL_D3D12_PASS and R240_OWNED_SCRATCH_CLEANED
also appeared in the live process output.

Private raw log (not committed):
%LOCALAPPDATA%\NEPTUNE\private-probes\r269-physical-r240-20261202\r240-physical.private.log

Raw log bytes: 4958
Raw log SHA-256: 77BA739960D23F0E4319115BF9B517D01428AE6E71E5EFD94D0D7EBDA548BB52

Explicit owner log replay used NEPTUNE_R256_GPU_LOG pointing at the
private path and ran:

cargo test --locked --offline --test r256_gpu_fence_trace owner_real_gpu_receipt_replays_r235_ledger -- --exact --ignored --nocapture --test-threads=1

Result: 1 passed / 0 failed, witness
R256_R235_OWNER_GPU_EVENT_LEDGER_PASS jobs=4 high_water=196608 bytes=16384.

This is physical synthetic D3D12 copy/fence/readback and receipt
accounting, not gameplay, image parity, sustained FPS or a GPU soak.
No game bytes were used and the scratch directory was cleaned.

## Reproduction

cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

## Evidence classification

The marker detection is a pure parser consistency check. A log cannot
authenticate GPU hardware or prove correct pixels. The native D3D12 fixture
was not re-executed as part of this R269 test. Xbox guest import execution,
GPU gameplay rendering, title FPS and long-session title soak remain NOT
TESTED or BLOCKED as documented in the main README.

Release: BLOCKED. Completion date: UNKNOWN.
Rollback: revert the exact R269 integration commit, rerun Windows CI;
preserve R50, GAME, ref, dev and all teammate worktrees.
