# R245 — R242 AST and R244 GPU fence CI reconciliation

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Working branch: investigation/r242-native-ci-ast-20261202
Owner Windows worktree: D:\Projects\NEPTUNE\investigation\NEPTUNE-R242-CI-AST-20261202
Pre-merge head: 578981fc3ab9b7c8a466056328d26996be26588d9c2f0958dae1b7ddd5fac66c
New upstream main: e27a291d7db5662a2eb21e9982b8b5775a72930377c41b030e63ba2d2611e2b3
Local two-parent merge: eacf5d4bc7280f3387ffdaefc215c8e08ad215ea4fa2c38c630ac28896abead6
Destination: PR #57, not main without independent review

## Defect and first divergence

New upstream R244 fail-closed GPU fence changes overlap the older R242/R244
PowerShell AST-source CI checker on three text paths: README, engineering
timeline and tests/source-policy.ps1. Git merge --no-commit --no-ff origin/main
reported three real content conflicts. The upstream new native code/workflow
merged cleanly.

DIVERGENCE STATUS: FAIL (original conflict resolution before fixture repair)
EVENT: 1
SUBSYSTEM: tests/source-policy.ps1 / nativeFixture / Assert-NativeCi
EXPECTED: syntactically valid R240 PowerShell native-run fixture preserving the
  mandatory R244 failure marker and both R242/R244 AST validators
ACTUAL: fixture had a single R244 quoted marker as a bare script expression,
  then as an array with an illegal trailing comma and no following element
FIRST DIFFERENCE: PowerShell ParseInput reported MissingExpressionAfterToken
  at the synthetic array's trailing comma, before native CI contract assertions
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
ARTIFACT: owner Windows merge SelfTest exit 1; error
  R242_NATIVE_RUN_SCRIPT_UNPARSEABLE R240 native D3D12 copy fence selftest
REGRESSION TEST: R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED,
  R244_NATIVE_TOPLEVEL_COMMAND_REJECTED, R244_NATIVE_CI_MARKER_NEGATIVES_PASS

Independent reduced parser control on owner Windows:
  foreach ($v in @('x',)) { Write-Output $v }  => error count=1,
    MissingExpressionAfterToken
  foreach ($v in @('x','y')) { Write-Output $v } => error count=0

## Smallest repair

Merged all three conflicting text files without dropping either source's
content. Converted R240 positive synthetic PowerShell run fixture to a valid
foreach marker array with the unchanged R244 marker and a final
R240_OWNED_SCRATCH_CLEANED item. Kept:
- R242 seven AST exit/return negative cases
- R244 three top-level-required-command mutants and one positive
- upstream R244 two GPU fence marker removal/relocation mutants
- the upstream exact .github/workflows/ci.yml,
  tests/r240-d3d12-lifetime.cpp, tests/r240-d3d12-lifetime.ps1,
  docs/R244-GPU-FENCE-FAILURE.md Git blobs (verified identical OIDs)
- the existing R235-R240 CI and native test contracts

No synthetic shader or game executable was imported. No GPU driver state,
proprietary references, protected GAME, dev, or team worktrees mutated.

## Owner Windows exact source evidence (pre-commit staged index)

Log root (gitignored; owner Windows only):
  target/r245-owner-reconcile-20261202/

PowerShell 7.7.0, rustc/cargo 1.100.0, owner RTX 4060:
- source-policy SelfTest PASS, stdout SHA-256
  902C92C471508167C0ADCF824CB2AFDC8E9CECC5860260874AE3C4F32A19D00F
- source-policy -RepoRoot PASS, stdout SHA-256
  13CFF7DB8F261658828BC3E38A3A96952583A2937CF5E7F871DB798203D9290A
- R242 AST rejected 7 mutants, R244 top-level 3 mutants/1 positive,
  R244 GPU CI marker rejected 2 mutants
- rust-language-policy PASS and git-blob-pair PASS
- cargo test --locked --offline -- --test-threads=1: 111 passed, 0 failed,
  4 ignored; stdout SHA-256
  E0665E3E6618E1ED2F37E6B48FCF5DD2F51EBFF173925DD7EF50B290EE00CEA2
- cargo fmt --all -- --check PASS
- cargo clippy --all-targets --locked --offline -- -D warnings PASS
- cargo build --locked --offline PASS
- R222 native Win32 loader oracle PASS
- R240 owner physical same-process native D3D12 copy PASS:
  adapter 10de:2882, four 4096-byte exact readbacks, completed fence values
  1..4, invalid byte 127 rejected. Negative child-process fence injections:
  timeout, premature completion, device removal, wait failure each exit=54;
  valid completion positive. R244 failure marker present.
  Original raw stdout SHA-256:
  A8842CCC7814245A0EA617F7ADEC549D0D87A6D0ABC8BC19F48E9952AAEA0109
  R240_OWNED_SCRATCH_CLEANED observed.
- R240 observed local DXGI before=12,001,280, after=12,001,280;
  non-local usage before=23,949,312, after=26,587,136 bytes.
  Do not claim all local/non-local GPU allocations are reclaimed or no leak
  from four samples.
- R50 untouched SHA-256
  FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A

## Integration scope and limitations

This validates syntactic source-policy acceptance and original synthetic
native GPU queue/lifetime tests on the combined source. It does not prove
arbitrary PowerShell control flow, GPU timeout recovery on hardware, VRAM
residency/eviction, shader ISA/DXIL, Xbox services, arbitrary executable
entry, gameplay, FPSBOX or long soak. Title entry and gameplay NOT TESTED.
Production release BLOCKED due to game/runtime gaps and inherited provenance.
Completion date UNKNOWN.

Do not equate merge commit on the investigation branch with merging PR #57
into main. The independent reviewer gate remains mandatory. Re-run exact-head
GitHub Actions after publication; local test exit 0 is not hosted CI evidence.

## Reproduction

```powershell
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/rust-language-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/git-blob-pair-tests.ps1
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
```

Rollback: before publishing, return only this owned investigation branch to
the protected pre-merge commit using the normal reviewed Git workflow,
retaining main; after publishing use a reviewed revert of merge and docs
commits. No force push and no reset of any other worktree.
