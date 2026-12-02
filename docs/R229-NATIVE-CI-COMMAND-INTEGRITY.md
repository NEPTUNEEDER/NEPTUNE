# R229 - Native CI command integrity

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Base main: e82d59904b1edf0777e3fd1f9b7993d69796339400d6e684be87c04520d2dbd5
Owner workstation: Windows x86-64 / PowerShell 7.7.0 / Rust 1.100.0
Production: BLOCKED
Game execution / FPS / long soak: NOT TESTED

## Failure and reproduction

Original source-policy.ps1 Assert-NativeCi checked the names of four cargo
gates but did not prove that the matching command was still attached.
A mutant changed the actual cargo format run command to a no-op while
keeping the step name. The previous policy accepted this mutant.

DIVERGENCE STATUS: FAIL
EVENT: 1
SUBSYSTEM: Native GitHub Actions static policy
EXPECTED: a named gate with a no-op command must be rejected
ACTUAL: original Assert-NativeCi accepted the no-op
FIRST DIFFERENCE: tests/source-policy.ps1::Assert-NativeCi name-only patterns
REPRO COMMAND: pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
ARTIFACT: owner Windows MCP command output (not independently persisted)
REGRESSION TEST: R229_NATIVE_COMMAND_NOOP_NEGATIVES_PASS cases=4

RED test-only revision: R229_NOOP_ACCEPTED on Rust format; exit 1.
Failure was observed before the production fix. An initial attempted
string transformation subsequently introduced invalid PowerShell syntax
only in this uncommitted investigation worktree. That attempt was discarded
by reconstructing the file from exact main content and retaining the RED
tests. Final GREEN was obtained after the corrected surgical transformation.

## Fix and controls

- Four required steps bind the exact adjacent commands for fmt, Clippy,
  Rust regression, and native executable build.
- The windows-native job forbids job/step if and continue-on-error controls.
- Four command-replacement mutants must be rejected.
- Five skip/advisory mutants must be rejected, including R222 step skip.
- Keep the existing R227 R222 invocation gate and six removal mutants.
- No workflow job, executable loader, or proprietary title code was added.

## Observed owner Windows checks

pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
  GREEN exit 0; R229 no-op cases=4 and skip/ignore cases=5.

pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
  PASS; tracked files=36; history paths=131.

cargo test --locked --offline -- --test-threads=1
  PASS: 65 Rust tests; two native MSVC fixtures ignored by default.

cargo fmt --all -- --check
  PASS.

cargo clippy --all-targets --locked --offline -- -D warnings
  PASS.

cargo build --locked --offline
  PASS.

git -c core.whitespace=cr-at-eol diff --check
  PASS in working tree. Source file retains pre-existing CRLF conventions;
  plain git diff --check flags added CRLF as trailing whitespace. Do not
  misreport the two variants as identical checks.

Owner Windows R222 synthetic native DLL/host differential:
  R222_DLL_SHA256=0676F42FC83EE8E7C0AA06410B8E5F2A56EBB803775C6A762E25D2EC3F0A70D4
  R222_HOST_SHA256=0BEE816B5FF77BE31E6ACBB73AC5C5CD64FB865A934EB669038E0872E3597E90
  2/2 explicitly enabled MSVC fixture tests PASS; native event-order mutant
  rejected; scratch cleaned; exit 0.

Native neptune-pe.exe --version: 0.1.0, exit 0.
Native neptune-pe.exe inspect itself: EXE AMD64 PE32+, exit 0.
Neither command executes the title or loads any proprietary game data.

Original main e82d599 GitHub Actions 46773995458:
publication-policy SUCCESS; windows-native SUCCESS.
This is baseline CI, not R229 CI.

## Limitations and rollback

The policy is a bounded text contract, not a general YAML interpreter.
It does not establish that every action in a future workflow will be safe.
GitHub R229 PR #26 exact-head 46775599845 completed SUCCESS for both
publication-policy and windows-native at d0228616. Independent human review
still requires a reviewer submission. Native game code, D3D12 execution, shader parity, GPU
residency, FPS HUD, and long soak remain untested on this repository.
Inherited code/history provenance remains BLOCKED.

Protected R50 and local GAME paths must not be mutated or published.
Rollback: close R229 PR without merging, or reviewed revert of its
individual scoped commits after integration.
Completion date: UNKNOWN; only evidence gates define promotion.
