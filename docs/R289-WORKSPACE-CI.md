# R289 — Enforce Cargo workspace coverage in native CI

Date: 2026-12-03
Phase: Integration candidate, not a title runtime.
Base: 2fd8cc133dabb7799768907040b889761479d7f13c8d9540ffdda3b4cf60b5a5
Scope: .github/workflows/ci.yml and tests/source-policy.ps1

## Reproduced gap

A clean, pinned Victory source checkout at commit
829188e969ffd2907e5867c5d9aca29bd91cb1b6 compiled
victory-core with `cargo test -p victory-core --locked --offline --no-run`
(exit 0). In an isolated, never-published R288 worktree, the crate was
added under a root package workspace. Cargo metadata reported exactly
one `workspace_default_members` entry: neptune-pe. The three existing
primary CI commands lacked `--workspace`. Without that flag, they are
not required to include newly added workspace members.

The R288 full-workspace command
`cargo test --workspace --locked --offline --jobs 2 -- --test-threads=1`
failed with exit 101 because victory-core/src/config.rs used a
relative `include_str!` for a top-level example config that was not
copied. The unscoped command also failed (exit 101), but due to a
different guard: R214_TRACKED_SOURCE_MODIFIED in the dirty experimental
worktree. **Do not claim that the unscoped suite passed.**
This is a CI coverage gap proved by command semantics and Cargo
default-member metadata, not a title compatibility result.

## Change

The mandatory Clippy, native regression and native build commands now
include `--workspace`. Rustfmt already uses `--all`.
The source-policy contract and its original fixture require the exact
new commands. Three R289 negative mutations remove `--workspace`;
each must be rejected as a native-CI command mismatch. Older negative
controls and per-test probes remain unchanged.

## Upstream/provenance boundary

The upstream public GitHub endpoint for trustno1-coder/VIctory-NVIDIA
returned HTTP 451 with a published 2026-12-01 DMCA notice
(https://github.com/github/dmca/blob/master/2026/12/2026-12-01-take-two-2.md).
The notice is an allegation and a GitHub takedown, not a file-by-file
legal determination. The clean source experiment remains local and
was **not** uploaded in this PR. Importing third-party engine source
is separate and BLOCKED pending rights and provenance verification.
No executable, assets, game bytes, shader binaries or caches shipped.

## Verification

Required: source-policy SelfTest and RepoRoot, exact-HEAD hosted
publication-policy and windows-native, cargo fmt, full workspace
Clippy/tests/build. Record GitHub run ID only after observed completion.

Owner hardware/gameplay: NOT TESTED for this change.
Title boot: BLOCKED. Gameplay and FPS: NOT TESTED.

## Rollback

Revert the R289 CI command and source-policy commits together on a
fresh branch. Preserve main, R50, GAME, ref and dev. Do not force-push.

## Next action

Obtain a clean, rights-verified source boundary for the first backend
crate, then run its tests under the exact `--workspace` CI jobs.
