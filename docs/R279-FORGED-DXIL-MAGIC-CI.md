# R279 — Forge a matching digest over invalid DXIL magic

Date: 2026-12-03
Class: EXPERIMENTAL integration and CI evidence
Repository: NEPTUNEEDER/NEPTUNE
Base: PR #137 source 9a37c5cde4f95529deee34ff8507022145a285e00b790e4fe932d6abf3694ea5
Test commit: 9882aa1e6ab00731a471410f33a08a4aeb2133ff72795e061e09fc79fad8f1ff
CI contract commit: 4ae64588beb3b47c4d29276cd4f9379ffd74365455403981aec666330f7aafe9

## Earliest observable boundary

The existing R271 shader cache checked digest and DXBC magic separately.
The older test corrupted the bytes without updating its digest, so the
digest mismatch could conceal a missing magic check. R279 changes the
four-byte magic to FAKE, writes a matching SHA256 manifest, then requires
a fresh compile with matching pristine output hash. The adversarial cache
test is original synthetic HLSL, not material extracted from GAME.

## Reproduction and validation on owner Windows

Exact commands from an isolated clean branch derived from PR #137:
pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .

Focused cache: exit 0, R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1
Full original cache HIT/MISS, invalidation and R272 directive controls: PASS
Focused stdout SHA256: F91CE1F7B51F69B8EC1385DEB3290A42FD8A6BAD93AB80B198D4F340BB8BDF3F

Test-first CI guard RED: source-policy -RepoRoot exit 1,
R271_NATIVE_CI_GUARD_MISSING R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1.
The production workflow had no required R279 marker.
The source-policy test fixture and its deletion mutant were updated.
Then the actual native CI step was required to contain the R279 marker.
CI source-policy SelfTest exit 0; R271 mutants now 12.
SelfTest stdout SHA256: C63924C179D884C017B0D64BED01C471DA81D2914EAFADEBF9C2C3D91D22865A
RepoRoot exit 0; tracked files 161.
RepoRoot stdout SHA256: 4140899370ABAACD0C6B0EA827E1A57ECFD2FFFD857EC8E08CA0841CF9FDEF31

Private local evidence: %TEMP%\NEPTUNE-R279-CACHE-GATE-20261203
No private game bytes, shaders, asset names or keys are committed.

## Source, test and release boundary

Owner title admission used previously verified R274 neptune-pe.exe SHA256
7BA56B373100BB6D2A25FD6A84FA4A63AEB7FA4727DA7E0E31D536BD515A39BB.
run-verified on the owner GAME input returned exit2 with
R247_UNSUPPORTED_TITLE_NO_EXECUTION. Game SHA256 unchanged.
This is a fail-closed title admission, NOT game execution.

GitHub pull_request current merge-context checks: BLOCKED / NOT TESTED
until the new feature branch generates and passes both required jobs.
No review, CI rule, or authentication bypass. Keep main default.
Production title boot BLOCKED. Gameplay/FPS/title long soak NOT TESTED.
ETA: UNKNOWN. No claim that this cache test improves frame rate.

Rollback: git revert the R279 test and CI contract commits on a safe
integration branch; rerun source-policy and native cache test.
Do not reset protected R50, GAME, ref, dev, or team worktrees.
Next safe action: observe PR #137 pull_request event and required checks
on exact pushed commit; squash to main only after GitHub reports eligible.
