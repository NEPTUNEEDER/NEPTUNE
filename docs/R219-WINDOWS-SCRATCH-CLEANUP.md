# R219 — Windows synthetic Git directory cleanup race

Classification: INVESTIGATION. Runtime/Title: NOT TESTED. Release: BLOCKED.

## Observed failure
At new-repository main push SHA `ac7e5646d75eb310689c79cdecbb8d0762c061c39f223a3a2810dc35c9ba5720`, GitHub Actions run 46752946963, windows-native job 143020867655 failed. The real log shows:
- R217 canonical blob oracle PASS reads=12
- R217 Git fixture oracle PASS fixtures=6
- R217 negatives PASS cases=5
- tests/git-blob-pair-tests.ps1 line 110: Remove-Item: The directory is not empty
- wrapper R217_SHA1_SHA256_ORACLE_FAILED and job exit 1

Nearby GitHub Actions runs succeeded, so this is an intermittent teardown outcome. Exact transient filesystem mechanism is UNKNOWN (process-exit timing, scanner activity, and NTFS changes not separately proved). Do not treat the earlier success as reliability proof.

## Minimal repair
Single owned cleanup helper in tests/git-blob-pair-tests.ps1:
- Only accepts the exact script-created GUID scratch root or its descendants.
- Refuses attempts to remove paths outside scratch.
- Retries up to eight times on an observed delete failure, at most 50+100+...+350 milliseconds between the first seven attempts.
- Never force-closes a process and never discards a final cleanup error. On retry exhaustion the test must exit nonzero.
- Uses Remove-Item -LiteralPath -Force -Recurse and verifies path absence.
- Synthetic fault injection verifies recovery after one forced error, fail-closed after eight forced errors, and rejection of an unowned path.

This is a test harness teardown fix, not production GPU allocation/release lifetime, not a shortcut for source migration, and not gameplay evidence. The CI job still runs the complete R217 oracle and negatives.

## Run evidence and gate
Owner-local signed test script execution before PR:
- R219_CLEANUP_TRANSIENT_RETRY_PASS attempts=2
- R219_CLEANUP_EXHAUSTION_NEGATIVE_PASS attempts=8
- R219_CLEANUP_SCOPE_NEGATIVE_PASS
- R217_CANONICAL_BLOB_ORACLE_PASS reads=12
- R217_GIT_INDEPENDENT_ORACLE_PASS fixtures=6 formats=sha1,sha256
- R217_NEGATIVE_CONTROLS_PASS cases=5
- R217_SYNTHETIC_SCRATCH_REMOVED
- R217_GIT_BLOB_PAIR_TEST_PASS

Exact-head PR #9 CI run 46755258857 (publication-policy and windows-native) and post-merge main CI run 46755593375 (both jobs) completed SUCCESS at ecaca82e3291c26a4af74fedbc8525348ca7d0774afd80eed7bf0ecd89a064ca. Main updated by non-force fast-forward after reviewed conflict reconciliation with concurrent R218 source changes. These bounded tests establish this fix's observed outcomes, not a statistical zero-recurrence guarantee. No independent human reviewer approval was observed before integration.

Rollback: revert R219's exact patch commit(s) after review. Preserve original R217 branch and GitHub CI logs. A rollback to failing delete path may reintroduce intermittent CI failures.

Next safe action: maintain independent source/provenance review; old Git history and authorization are not cleared by this test fix.
