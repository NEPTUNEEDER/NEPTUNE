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
