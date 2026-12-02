# R297-GPU — owner-local physical D3D12 trace and R235 replay

Date: 2026-12-03
Phase: Investigation -> Integration, owner-only hardware witness
Destination: NEPTUNEEDER/NEPTUNE
Original code in this change: tools/r297-owner-gpu-replay.ps1, tests/r297-gpu-replay-selftest.ps1
Historical baseline: 4d96dc765d2963b5f5d782cfc7574f48be64f75cc74f45d489aceb752a056773
Unrelated team R297: owner title-admission runner integrity; preserve separately.

## Intent and boundary

Test a genuine owner RTX 4060 D3D12 fixture on actual Windows x86-64
and replay its exact event stream through the existing R256 verifier,
which uses the original R235 BudgetQueue. No standalone new scheduler,
no imported Victory implementation, no renderer, no title code.

The new replay tool has no GPU submit path. Only the existing, original,
owner-operated tests/r240-d3d12-lifetime.ps1 -ProbeHardware submits GPU
work. The replay tool requires an already captured raw text trace outside
the checkout with an explicitly pinned SHA-256, bounded size, exact
source HEAD, clean checkout and exact structured event counts.

SHA-256 pins bytes, not the identity or truthfulness of the log producer.
The live owner physical run, its path, and current observed source identity
are separate evidence. A hand-authored fake log with a new correct digest
must not be treated as hardware attestation.

## Owner native baseline

Hardware: NVIDIA GeForce RTX 4060 (PCI 10de:2882), Windows x86-64
Rust 1.100.0 x86_64-pc-windows-msvc
Protected R50, GAME, ref and old Victory dev were not modified.

Exact fresh native Rust command:
    cargo test --workspace --locked --offline --jobs 2 -- --test-threads=1

Observed after isolated worktree build target recovery:
    exit=0
    262 passed, 0 failed, 5 ignored, 32 test-result groups
    Git worktree clean
    stdout SHA256 2155381935013F1E325B085239540A0858B7A4C4EEEDC1DD720741658381BE63

Full-suite first failure: Cargo target put in nonignored .target-r297,
causing R214_DIRTY_WORKTREE in 4/6 R273 CI identity tests. Moving the
already-built target outside git fixed R273 6/6 but broke embedded
CARGO_BIN_EXE_neptune-pe paths in 8 CLI tests. Moved the same owned
build target to the git-ignored target/ directory, performed an owned
cargo clean and rebuilt. CLI 9/9, R273 6/6, then full 262/0/5 PASS.
This was an experiment environment/layout defect, not a production
runtime fix. Do not claim a reproduction of a native loader defect.

## Physical GPU fixture

Owner command (original repository test):
    pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

Original R240 script SHA256:
    96BD27CE5FA40A075C84340D6BDD580113B225CDE725A1C23D6C4411BABD8F09

Fresh owner Windows native executable SHA256:
    4D8B5D8E0CD70F5E9B97F7D55E807CAA8E9C4E33F6F2A8A5348848A3D53A2294

Observed: four full native D3D12 copy submissions, all four fences
completed, four exact 4096-byte GPU readbacks, four first-difference
mutants rejected, resource owners released after verified completion.
18 same-process DXGI snapshots across before/live/after-release;
local budget observation 7,537,164,288 bytes. R240/R244 fail-closed
native selftests also passed. No actual title was started.

Exact positive marker:
    R240_OWNER_PHYSICAL_D3D12_PASS gpu_copy_bytes=16384 loops=4

Owner native physical execution stdout SHA256:
    AB7E86852FDDB1E9C5D08D1256EB7652D11BC19F968D9FDBF606FE726DADD98B

## Replay evidence

Owner-private raw evidence location (never publish raw game data):
    D:\Projects\NEPTUNE\investigation\R297-OWNER-GPU-TRACE-20261203.txt
bytes: 4958
SHA256:
    F5735A6CCF00EA0DD8CC7D51F09940394BB9D716D4DAF2DC922E680FEA9DC4F5

Original owner replay:
    $env:NEPTUNE_R256_GPU_LOG = <owner evidence path>
    cargo test --workspace --locked --offline --jobs 2 --test r256_gpu_fence_trace owner_real_gpu_receipt_replays_r235_ledger -- --ignored --exact --nocapture --test-threads=1

Observed:
    1 passed / 0 failed
    R256_R235_OWNER_GPU_EVENT_LEDGER_PASS jobs=4 high_water=196608 bytes=16384
    input SHA256 unchanged, worktree clean
    stdout SHA256 3000C5F639F0DD46A4C2879AB0C1CE056782A55E13C327FF340CF54B5B393C12

The new replay-only wrapper can be rerun against the same evidence:
    pwsh -NoProfile -NonInteractive -File ./tools/r297-owner-gpu-replay.ps1 -RepoRoot . -ExpectedHead 4d96dc765d2963b5f5d782cfc7574f48be64f75cc74f45d489aceb752a056773 -EvidencePath D:\Projects\NEPTUNE\investigation\R297-OWNER-GPU-TRACE-20261203.txt -ExpectedTraceSha256 F5735A6CCF00EA0DD8CC7D51F09940394BB9D716D4DAF2DC922E680FEA9DC4F5

This command's ExpectedHead is the HEAD of the original owner source
used for the physical capture, not this PR or an arbitrary future main.
For replay on a later checkout, deliberately pin that later HEAD and
report that the historical GPU trace is being replayed on newer code;
it is NOT a fresh GPU run on the new commit.

Final local replay script SHA256:
    340375B8872B0A13162DC23041BBBF760C6409C2601050975509116042FBB7F1
Owner replay stdout SHA256:
    632AC48F9D7992A1790B9169A380CB9ADD1BAA112AE73F8950430D305EC018AC

Markers:
    R297_OWNER_GPU_LEDGER_REPLAY_PASS jobs=4 high_water=196608 gpu_copy_bytes=16384
    R297_SOURCE_CLEAN_PASS

The earlier experimental wrapper tried to re-run physical capture and
then replay in one owner Host action. It timed out at the 120-second
execution bound with zero stdout and no completed evidence file:
OUTCOME UNKNOWN, no GPU claim. The narrower replay-only tool was then
tested without submitting any further GPU work. The replay-only first
positive attempt hit a Windows PowerShell 5.1 NativeCommandError when
cargo emitted benign stderr; this was repaired by capturing cargo exit
status while temporarily disabling native stderr promotion in the
limited subprocess scope. Replayed PASS after repair.

## CI negative coverage

tests/r297-gpu-replay-selftest.ps1 creates only owner-temporary fake
text data outside the checkout. It must reject:

1. Incorrect raw log SHA-256.
2. Incorrect repository HEAD.
3. Missing evidence file.
4. An evidence path inside the checkout.
5. Fake hardware completion text with correct SHA-256.
6. Zero-byte evidence.

No real GPU action is invoked by the CI negative test. Its exact marker
is R297_GPU_REPLAY_NEGATIVES_PASS cases=6. The required Windows CI job invokes this script directly, and a failure
fails the required job. The existing source policy pins the native job,
not this specific new step.

Owner-local prototype passed the first four controls. All six are
required to pass fresh on exact PR-head hosted CI before merge.
Do not report a new CI result before the runner has finished.

## Provenance and limits

Reference directories and prior Victory engine source were inspected
read-only. The old Victory GitHub source was involved in a December 1,
2026 DMCA block. A GPL label alone cannot resolve independent source
rights, so there is NO backend source migration here.

No original GAME executable was started, changed, copied or published.
No Xbox ABI bridge completion, shader ISA lifting, GPU command lowering,
title FPS, F1 HUD, frame generation, title soak or production stability.
Physical D3D12 buffer-copy correctness is not proof of gameplay.

## Rollback

On any regression, revert only this scoped R297-GPU merge commit on a
new branch, then run required CI. For local investigation, safely
remove ONLY its owned ignored Cargo target and isolated R297 worktree
after checking its git status and reparse points; keep owner raw GPU
evidence and protected R50/GAME/ref/dev. Never force-update main.

## Next safe action

Use a provenance-verified synthetic native guest fixture to cross the
first unbound import boundary with an exact ABI and IAT lifetime oracle.
Title entry remains BLOCKED until the necessary contracts are proven.
Gameplay completion date UNKNOWN.
