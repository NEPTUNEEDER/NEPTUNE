# R274 - Reconcile original DXIL cache with current R273 main

Date: 2026-12-03 Asia/Bangkok
Class: INTEGRATION
Repository: NEPTUNEEDER/NEPTUNE
Default branch: main
New integration worktree: D:\Projects\NEPTUNE\integration\NEPTUNE-R271-DXIL-PREWARM-20261202

## Exact baseline
- Current main at first inspection: 85d8d45f9a6e9cf0a82362722b70bd74e5a73c7035aeac0b52fb5450b19fe021
- Prior R271/R273 combined source: be5593019aa7b36ad64e0004a8dee65324e30d42b0ad5558bee48ee5a8f7213b
- Prior hosted exact combined source workflow_dispatch 46930201156:
  publication-policy SUCCESS, windows-native SUCCESS
- Source-only nonforce team-main reconciliation merge:
  2c092fb8c3ea4665483ab92b45dad91636bf09b93fae0c7054774b22dfa28ed6
  Parents be559301 and 85d8d45.
- Worktree clean after reconciliation and all conflict files resolved;
  no R273 runtime identity test or handler was overwritten.

## First difference / reason
main incorporated R273 branch workflow_dispatch binding independently while
the R271 shader source-keyed precompile cache lived on PR #131.
The branch previously targeted fb2bf70; merging it without reconciling
R273 main would duplicate competing manual identity changes and allow
stale requirements in docs. On inspecting the actual source, tests/ci-identity.ps1
was already logically identical to R273 current main. The only direct
merge conflicts were README.md, docs/ENGINEERING-TIMELINE.md and
docs/R273-MANUAL-DISPATCH-IDENTITY.md. The main-side conflict bodies
were empty; the branch-side owner measurement and raw witness entries
were preserved. No source-policy, workflow, native executable or game
artifact required a merge conflict override.

## Scope of the original R271 change
- scripts/precompile-dxil.ps1: original SDK DXC cs_6_0 fixture cache
  indexed by source and installed compiler identities.
- tests/r271-precompile-cache.ps1: MISS/HIT, no rewrite, source/DXC
  invalidation, malformed/oversized/escape rejection.
- tests/r259-dxil-compute.ps1: native GPU test can consume validated
  original DXIL cache, not Xbox shader binary.
- .github/workflows/ci.yml and tests/source-policy.ps1:
  mandatory exact native witnesses and fail-closed mutation controls.
- No game shader, GPU PSO, guest executable code or unauthorized material
  integrated. No old public GPL code transplanted into this MIT project.

## Existing observations inherited from earlier source
- Owner Win64 Rust 223 passed/0 failed/5 ignored on b6fc6b4.
- RTX 4060 D3D12 physical shader compute PSO/fence/readback 256/256
  words passed on b6fc6b4.
- Hosted GitHub workflow_dispatch on be559301 (run 46930201156)
  completed publication-policy and windows-native SUCCESS.
These are prior-source evidence, NOT proof of any new R274 commit.
Re-run required native checks and owner hardware probes on exact final
R274 source and collect log SHA-256/exit codes.

## Release boundaries
- GAME read-only probe previously detected KERNEL32 host export but
  GUEST_ABI_VERIFIED=0, GUEST_BOUND=0, GUEST_EXECUTED=0.
- run-verified returned exit2 R247_UNSUPPORTED_TITLE_NO_EXECUTION.
- Title boot BLOCKED; gameplay/FPS/frames/title long soak NOT TESTED.
- Native CPU fast path and GPU/VRAM work cannot be claimed compatible
  with this title without contract and runtime evidence.

## Integration and rollback
- Continue PR #131 on current main ancestry. No new project or forced
  pushes. Respect NEPTUNE MAIN GUARD's required PR check contexts.
- Mere workflow_dispatch check success is not a replacement for PR's
  exact-head required check rollup or approved merge semantics.
- Preserve R50, owner GAME, ref, dev and team worktrees unchanged.
- Rollback locally: create a fresh branch from main rather than
  resetting/deleting historical evidence; if already on main use
  a reviewed targeted revert after fresh status and exact parent check.
- ETA UNKNOWN; completion requires guest ABI binding then title frames
  then authorized gameplay, not synthetic test count alone.


## R274 test-artifact contamination - observed RED, root-cause correction

Pre-fix source commit:
76533ee5cee8993e72714029cdfb0b0c2aff2f49ea4fdc41d2a6b141b22fcdcc
Surgical fix commit:
fdb908a9839715e26ba9f108be0cf86b081e3ae4d674635d70b5267d326adc5a

On the current worktree, reused CARGO_TARGET_DIR from prior worktree runs
made all four R273 native identity tests fail. The failing output invoked
tests/ci-identity.ps1 in the *different* sister checkout
NEPTUNE-R273-DXIL-MAIN-20261202 and rejected its dirty checkout with
R214_TRACKED_SOURCE_MODIFIED. This is a source-identity contamination
failure in the test harness, not an R273 production handler or GPU failure.
The R273 test binary embedded env!("CARGO_MANIFEST_DIR") as the root.

The same unchanged 76533ee source with a fresh per-worktree Cargo target
passed all four R273 native tests. After this isolation diagnosis,
the small fdb908a change replaced the embedded compile-time absolute
directory with std::env::current_dir() while requiring both Cargo.toml
and the real tests/ci-identity.ps1 source file in that checkout.
Added two focused tests: one verifies the active runtime checkout and
the other runs the same test executable as an isolated child outside
any checkout, expects a specific R274_RUNNER_SOURCE_ROOT_MISSING
rejection, and cleans its owner TEMP directory. Existing positive
identity/push controls remain unchanged.

Pre-fix failed focused log:
%TEMP%\NEPTUNE-R274-INTEGRATED-20261203\r273-focused.out
SHA256 4C2BF54E57DD94E37A50C0805F4344E8F61A8BBE6B97C30106B40BC3669EA5A3
Exit 101, 0 passed, 4 failed; shared Cargo target.
Unchanged source isolated focused log:
r273-isolated-focused.out SHA256 E56AF24BE0EF4540BCD1D45E9008E4E6AFAC9D301ED41B6816F8D0577B6D994A
Exit0, 4/4 passed. Fresh cargo target:
%TEMP%\NEPTUNE-R274-ISOLATED-CARGO-20261203
Corrected source isolated focused log:
r274-targeted-6tests.out SHA256 22FF8501A09AB6F90018AA2F23E257B6E2E603327FF478F5409512EE588A0420
Exit0, 6/6 passed; R274_RUNTIME_CHECKOUT_ROOT_PASS,
R274_NONCHECKOUT_CWD_REJECTED.

## Fresh owner physical and regression tests at fdb908a

All commands exited zero on the owner Windows x86-64 worktree with
the per-worktree isolated CARGO_TARGET_DIR and no source differences.
- Rust full suite 225 PASS / 0 FAIL / 5 IGNORED, 31 harnesses.
- Source policy -SelfTest and -RepoRoot PASS, strict offline Clippy PASS,
  Rustfmt PASS, locked offline Cargo build PASS.
- R271 synthetic DXIL source cache MISS/HIT 2 PASS, no rewrite PASS,
  invalidation 3 PASS, malformed/missing/outside-TEMP negatives 4 rejected.
- RTX4060 original R259 D3D12 compute PSO creation, GPU fence value1,
  scalar readback 256/256 GPU words PASS on two real physical runs.
  Different separately built EXE hashes do not represent a renderer
  performance delta or Xbox title compatibility.

Owner raw files in %TEMP%\NEPTUNE-R274-INTEGRATED-20261203
r274-full-rust.out SHA256:
7F273E15888F337E6A86CD288BEBF6675B348C838AB1387CCBF147187C3A8692
r274-shader-cache.out SHA256:
EF33D8838B95F423F04EDAB7C0B511CB6916108F445649053779A7523064FE1D
r274-gpu-first.out SHA256:
6EC14358600345D8A5A893C64C6A809D084C25460C8D688B897DA7348563A4EB
r274-gpu-second.out SHA256:
1B54E6D841E26467F0545F1FF63E57D85B96049C24D0ECA7C5C048914801E4B5

## Owner GAME admission repeated on fdb908a

Fresh native neptune-pe.exe SHA256:
8FF8DCE31E143B8576D6C077E510D8ED7BE5ECFCEF6C8318AEE68A96B57FB424
Owner-only GAME input size 120181760 bytes.
probe-first-gap-apiset exit0: first module1 thunk0,
KERNEL32 host provider and export found, guest ABI/bound/executed 0,
BOOT_GATE=BLOCKED. read-only run-verified called three times, all
exit2 with R247_UNSUPPORTED_TITLE_NO_EXECUTION. Owner input SHA256
unchanged before/after; no GAME binary or derived data published.
Gameplay/FPSBox/rendering parity/title long soak NOT TESTED.

Initial R274 hosted PR HEAD checks: NOT TESTED before final source push.
No source-code optimization or GPU PSO caching claim. The final
integration requires both required GitHub PR-head CI jobs SUCCESS and
a confirmed merge into default main. Stable title boot and gameplay
ETA remain UNKNOWN. D: free at admission run: 4186689536 bytes;
that is a measurement, not reclaimed capacity.
