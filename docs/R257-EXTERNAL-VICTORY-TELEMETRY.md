# R257 — Live external ReVIctory process evidence

Date: 2026-12-02 (Asia/Bangkok)
Repository: NEPTUNEEDER/NEPTUNE
Base: 992343485deb668ce1b407460e4f0659cea3dc3c2877ca8e880edd11ea63740a
Scope: read-only observation of a separately built GPL ReVIctory executable
Title and graphics execution under NEPTUNE main: BLOCKED / NOT TESTED
External host process observation: PASS
Production: BLOCKED
Estimated completion: UNKNOWN

## Baseline and provenance

Owner's independently cloned ReTerryDavis/ReVIctory repository:
  Git commit 925ac0a32f6a05c31373a2843bc555f57afba4f7
  Manifest license GPL-3.0-or-later
  Windows diag/release builds reported successful by owner
  Disk image SHA-256 FE2DC1B3DEEEAC2FDF879B59DFE6AD3C2420D7BDE30711DA9D8D7D3327419F5F

The upstream has a separately excluded binary data exception in its
docs/asset-policy.md for bcpack-tables.bin. No ReVIctory source, BCPack
tables, shader binaries, assets, game data or proprietary symbols were
copied into NEPTUNE. NEPTUNE preserves its independent source and R50
checkpoint. The raw externally generated logs remain outside Git.

The initial ReVIctory victory.toml selected a nonexistent D:\victory-data\game
path; the actual owner-local title directory was read-only verified.
The command `victory.exe config` with a process-local VICTORY_GAME_DIR
override returned the expected path. No tracked configuration was changed.

The owner's own live ReVIctory process used the CLI `run <title> --execute`.
This means the launch mode was requested, not that each guest instruction,
gameplay scene or visual parity has been independently verified.

## First failure boundary: prior external session

Host PID 17640 started at 19:34:51, local date 2026-12-02.
Its `play.ps1` log recorded exit 0xC0000409 at 19:38:43.
The return indicates Windows fast fail / abort; whether caused by
allocation, panic, guard, graphics driver or guest execution is UNKNOWN.
No dump/exception context with reproducible first fault was inspected.
Therefore: external session long soak FAIL. Crash root cause UNKNOWN.
A second owner-initiated PID 5716 started at 19:40:12; NEPTUNE
did not launch, terminate or interact with either process.

## The original R257 observer

`tools/r257-victory-live.ps1` uses PowerShell 5-compatible process and
window APIs. It never starts, injects into, stops, or alters the title.
It binds observation to PID, process creation UTC, exact on-disk executable
SHA-256, a visible --execute command flag, and the process name.
It emits numeric title-overlay readings and Windows host memory counters.
It rejects nonexistent PID, wrong process identity, missing --execute,
wrong disk image hash and PID reuse; if the process exits while sampled,
observation fails rather than claiming a completed soak.

Sampling makes no screen capture and stores no title paths, symbols,
shaders, frames or user data. The matching HUD string is not a trustworthy
independent performance counter. Its `fps` and `ms/frame` can refer to
menu/loading/rendered content; they are NOT measured PresentMon/ETW frames.

## Owner Windows evidence

TEST-FIRST RED:
  tests/r257-victory-live.ps1 threw R257_OBSERVER_IMPLEMENTATION_MISSING
  child exit 1; RED recorded in commit 87e5808.

GREEN synthetic:
  R257_OVERLAY_PARSE_VALID_PASS
  R257_OVERLAY_REJECT_MALFORMED_PASS
  R257_OVERLAY_REJECT_OVERFLOW_PASS
  R257_NEAREST_RANK_PASS
  R257_SELFTEST_PASS
  R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5

Negative host probes:
  nonexistent PID was rejected
  live PID 5716 with incorrect disk SHA-256 was rejected
No negative test was upgraded to PASS merely because a PID had exited.

First live eight-sample window (PID 5716):
  8/8 responsive; 8/8 overlay samples, approximate duration 7.9 seconds
  overlay FPS readings 9..20, draws/frame 106..362
  sampled overlay ms p50 72.3, p95 110.8, p99 110.8
  private memory growth +553000960 bytes
  private memory high-water 23058464768 bytes
  observer exit 0

Second live twenty-sample window (same host PID):
  20/20 responsive; 20/20 overlay samples, ~20.4 seconds
  overlay FPS readings 8..13, draws/frame 1626..3064
  sampled overlay ms p50 95.3, p95 114, p99 131.9
  private memory growth +345985024 bytes
  private memory high-water 24681967616 bytes
  observer exit 0

These percentiles are nearest-rank percentiles of *sampled HUD readings*,
not a per-frame distribution or a validated gameplay FPS benchmark.
Observed growth alone is not proof of a leak: title streaming, caches and
deferred allocations are possible and unverified explanations.

## R257 CI

The existing Windows native CI job executes
`tests/r257-victory-live.ps1` using a fresh PowerShell process, and requires
the exact five-case synthetic witness. `tests/source-policy.ps1` requires
that the command belongs to an enabled named step, appears as a top-level
PowerShell AST assignment, and that missing child exit or witness throws.
Five mutations were rejected: removed step, command, marker, throw,
and disabled step. No Windows CI job launches external ReVIctory or
loads game files.

Local source-policy `-SelfTest` and `-RepoRoot` passed after the CI
step was added; the missing-step RED was reproduced first.

## Divergence and rollback

DIVERGENCE STATUS: FAIL
EVENT: prior external ReVIctory session termination
SUBSYSTEM: host/process stability
EXPECTED: process remains alive throughout requested soak, exits normally
ACTUAL: host exit 0xC0000409; process lifetime ended
FIRST DIFFERENCE: unknown; no first-fault trace or exception dump
REPRO COMMAND: only with a licensed owner-local title and the original
  external ReVIctory executable; never in CI
ARTIFACT: owner-local sanitized play.ps1 terminal/log exit receipt
REGRESSION TEST: R257 observer synthetic and PID/hash negatives; the
  original abort itself has no deterministic regression yet

If integration is rejected, revert only R257 files from the exact branch
head, preserving R256 main, R50, owner GAME, local refs and dirty dev.
No force push, no silent source or artifact deletion.

Next safe action: isolate 0xC0000409 from owner-authorized, locally
held exception/dump data without changing the running title; derive a
reproducible first-fault case before any FPS tuning or long-soak claim.
