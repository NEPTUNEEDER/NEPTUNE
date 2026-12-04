# R327 - E drive migration and bounded native memory guard

Date: 2026-12-04 UTC. Classification: INVESTIGATION. Public record only.
Repository: NEPTUNEEDER/NEPTUNE. Runtime source is an existing GPL-derived Victory research checkout, not the public original neptune-pe executable.

## Migration evidence

- Canonical source repository on E: uses Git SHA-256 and tracks main. R324 evidence was merged by PR #204. The older research Git database uses SHA-1 and is preserved separately; mixing object databases directly was rejected by Git.
- Historical Victory research checkout on E: commit 7f8eee997d974dfaeae3ecf8e357df8524b04910. All 239 tracked source files SHA-256 matched their D-source counterparts after recheckout.
- Reference tree copied D to E: 66,757 files and 5,964,858,782 bytes. Full per-file source-versus-destination SHA-256 comparison: 66,757 matched, zero mismatches. The three mr Hydrate note directories are included.
- Preserved owner-private R50 checkpoint: 15 of 15 files matched SHA-256 after copy. R325 private evidence: 36 of 36 files matched.
- Existing owner-native victory.exe (22,384,128 bytes) and its PDB (178,327,552 bytes) copied to E with SHA-256 equality. The executable responded to --version with neptune 0.1.0, exit 0.
- Original authorized owner workload remains on D in the storages GAME directory. No game binary or data is committed or relocated. Original D references, checkpoints, research trees and private evidence remain available for rollback.
- This copy-first migration did NOT free disk space on D. No broad old-directory removal is claimed. Historical worktree Git pointers and dependency paths must be reconciled before attempting a destructive cleanup.

## R327 physical Win64 runtime evidence

- Owner-local runtime source: historical research commit 7f8eee997d974dfaeae3ecf8e357df8524b04910; runner SHA-256 657386C5829B9A4A9C097E3686293FB37A7503C77900C7BC0F8232AF2F2B256B.
- An existing separate owner process started at 2026-12-04T10:17:59.4933611Z. An attempt to start another bounded run was correctly denied by the concurrent-execution preflight. No force termination or duplicate game instance was triggered.
- Existing process sampled Win32 private bytes 44 times, ending at sample second 216. At second 186: 6,423,347,200 bytes; 191: 7,133,966,336 bytes; 196: 8,954,392,576 bytes; 201: 9,179,607,040 bytes; 216: 13,491,208,192 bytes.
- Private memory grew 7,067,860,992 bytes over sample seconds 186-216 (mean 224.68 MiB/s during that 30-second interval). This does not identify the allocation owner or prove a permanent leak.
- The 12 GiB (12,884,901,888 bytes) guard was breached. CLOSE_REASON=MEMORY_GUARD; WM_CLOSE_ACCEPTED=1; process exit_code=0; original protected inputs SHA-256 unchanged. Exit 0 proves cooperative close, NOT a successful soak.
- State file SHA-256 95AC0CE0CC75B2B6CA3A2700730B9334E610B4F4D44D37026417867FA6E3B81F. Private stderr SHA-256 6260B404D755DF4E7FF61AD10CB436B58AEA686B301A56E82CD5468B96D823E2. Private stdout SHA-256 AC763C422B9220136335BE913F0CED62EF9CFBE171529444A65C104FC450DDE6.
- Log warnings include slow native pipeline creation, an unmirrored placed unordered texture view, and a constant buffer not aligned to 256 bytes. These observations are not proven to cause the memory rise.
- Actual gameplay, second-plane nonblack pixels, correct presentation, FPS and production compatibility remain UNKNOWN or BLOCKED. The existing R324 intermittent parallel WARP heap failure also remains open.

## Regression, limitations and next action

Migration integrity PASS for the enumerated files. Native executable CLI PASS. Native 240-second target soak FAIL because its memory guard triggered before the target duration. No fresh native GPU regression tests were run for this R327 launcher change.
Do not prewarm additional shaders, increase queue depth, remove memory guards or switch Present planes merely to hide these symptoms.

Next safe action: instrument the ownership of the first large private-byte rise using bounded counters for GPU allocations, pipeline creation/backlog, staging and residency, then replay the same guarded workload with one hypothesis changed.
Rollback: old D source/ref and private checkpoints were not deleted. Original public main R325/PR204 history is untouched by this investigative evidence document.