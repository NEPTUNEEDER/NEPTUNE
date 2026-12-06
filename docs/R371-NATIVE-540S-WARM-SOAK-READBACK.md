# R371 — 540-second native warm-cache execution and independent post-run audit

2026-12-06 (Asia/Bangkok). Stage: INVESTIGATION. Original evidence text only; no proprietary game data, title captures, compiled shaders, pipeline caches or inherited GPL implementation published. This report does **not** certify world gameplay, native production compatibility, graphical parity or sustained FPS.

## Exact local machine/source identity

- Windows x86-64, physical NVIDIA RTX 4060, D3D12 Agility SDK 1.620.2 staged app-locally (Microsoft-signed x64 DLLs).
- Source worktree: `D:\Projects\NEPTUNE\investigation\R368-LARP-F5-20261206`, exact clean local LARP F5 commit `b892cbfd60a10c037b3f9ba633c2f136db2e0423`. GPL-derived code remains isolated from NEPTUNE original-only main.
- Native `E:\NEPTUNE-R368-LARP-F5-RUNTIME\larp.exe` SHA-256 `F118310FD4DB51FD9448AA56504F013A89F968F8B2F71948A08231EA5FF5DA47`.
- Authorized local title SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993` (no binary contents here).
- Owner wrapper `tools/R371-OWNER-LARP-WARM-SCCLOSE-540S.ps1` SHA-256 `1A5E3678B7A15954147AEC744A5013C389C5E5DFC4B08611FA4805920617CF98`.
- Native PID `16884`, Series S profile, stream budget 2000 MB, warm shader/pipeline cache under E:, `LARP_PRELOAD_THREADS=12`, no scripted input, unchanged 12 GiB process-private memory guard.
- Prior R368F–I warm-cache copy, SC_CLOSE and Win32 exit test evidence: `docs/R368F-R368I-WARM-SCCLOSE-EXIT-RECEIPTS.md`.

## Owner-native long-session observation

The owner-run state on disk records `OBSERVED_WALL_S=540.069`, **107 ordered process-private memory samples**, peak **9,994,657,792 bytes / approximately 9.31 GiB** at wall sample **364.141s**, all beneath the unchanged **12,884,901,888-byte** guard. It records:

```text
WINDOW_CAPTURE=1834x1032 PRINT_WINDOW=1 WINDOW_PID=16884
CLOSE_REASON=TIME_BOUND SC_CLOSE_ACCEPTED=1
WIN32_EXIT_QUERY=1 HAS_EXITED=1 NATIVE_EXIT_CODE=0
INPUT_SHA256_UNCHANGED=PASS
```

A later independent read found no remaining `larp.exe` process. Source, EXE and game SHA-256 were read back unchanged; source HEAD still matched the pinned local commit. This is evidence for a **bounded 540-second title UI/pipeline-prewarm run** under this specific hardware/profile/guard, including cooperative native shutdown. It does not imply equivalent results for world streaming, different graphics settings, AMD hardware, other games, or production releases.

### Raw private evidence identifiers

- Folder: `D:\Projects\NEPTUNE\private-evidence\R371-LARP-F5-WARM-SCCLOSE-540S-20261206`.
- `state.private.txt` SHA-256 `274E435D9871D875F19EE9306F4F70A0AB6463B8AA416D9FABAE74122EF2DB98`.
- `stdout.private.txt` SHA-256 `1D0FCA13E2FC852D04E2D9BD6C62A67CFB52E64D90058FE7C17DC8049DB5E3CA`.
- `stderr.private.txt` SHA-256 `5EF364C19F3C9B550BD7249B62A4BE0B5E4D763F66054DC98144984238FBD0A`.
- Early owner window `capture/window-print.png` SHA-256 `A0E2859233AC53B3CDCCEFF857700A3094401BC44C3CFB5D389CDCD0E8640C91`.
- Later separate read-only window capture `private-evidence/R371-READONLY-VISUAL-WITNESS-20261206/window-print.png` SHA-256 `7EEA3F544920017948974B12F44813290FE93FC0427728FF1AB9BDEE92B93610`.

Screenshots are **private**. The early image showed title Account Picker/Player plus shader-pipeline preprocessing `51986 / 60619` at wall 15.401s. The later owner-process-matched image showed an advanced Picture settings overlay with 81/81 available options and `Compiling pipelines 52778 / 60621`, `12` compiling and `7831` queued. Counts were visible at different instants; a rate or ETA is not established by these two images. No one sent input as part of the later read-only capture. Visible settings overlay is not a receipt of which key (F5, F10, controller, or other) opened it. Account Picker remained visible; **world gameplay NOT TESTED**. An instantaneous HUD FPS reading is not a benchmark or P99 frame distribution.

## Fresh signed read-only artifact audit

The original owner-run coding command receipt ID was **not independently available for verification** in this audit. The separately authored post-run auditor is deliberately not misrepresented as the original execution receipt.

Auditor v1 `tools/R371-VERIFY-540S-POSTRUN-EVIDENCE.ps1` printed an incorrect sample count of 1 because its local `$matches` variable was overwritten by PowerShell's case-insensitive automatic `$Matches` during a later regex. Despite command exit0, that report was *superseded*, not reported as complete PASS.

Auditor v2 `tools/R371-VERIFY-540S-POSTRUN-EVIDENCE-V2.ps1` SHA-256 `50D986032FD85330D68D5FD42E75A009F15723A8E7355B08FBF14F5805FDFCB0` corrected the sample variable, pinned **exactly 107** samples, their monotone timestamps, and the observed peak. It also checked the owner script, state, title, EXE, early screenshot, stdout and stderr SHA-256, source HEAD, wall duration, resource-guard threshold, title close/exit fields, post-run input integrity and PID absence. It performed **no mutation of runtime or evidence**.

```text
RESULT=PASS_POSTRUN_EVIDENCE_AUDIT
CLASS=SIGNED_READONLY_POSTRUN_AUDIT_NOT_ORIGINAL_LAUNCH_RECEIPT
SOURCE_HEAD=b892cbfd60a10c037b3f9ba633c2f136db2e0423
WALL_SECONDS=540.069
PRIVATE_SAMPLE_COUNT=107
PEAK_PRIVATE_BYTES=9994657792
PEAK_SAMPLE_SECOND=364.141
GUARD_BYTES=12884901888
SC_CLOSE_ACCEPTED=1
WIN32_EXIT_QUERY=1
NATIVE_EXIT_CODE=0
INPUT_HASHES_UNCHANGED=PASS
GAMEPLAY=NOT_TESTED
```

The v2 signed file-write receipt `88f0e1dc17af27737f18b8a2` was independently verified `signature_valid=true`. The actual v2 post-run coding-command receipt `f8789885f0b070a25e2f0be9` was independently verified `signature_valid=true`, `exit_code=0`, `timed_out=false`, with receipt SHA-256 `087F06E314AC5CC853A4AA8D0E8C2216308EC694A9D5078047ACA25CCB1EC4A3`.

## Qualification and limits

```text
NATIVE TITLE PROCESS AND OWNED UI: PASS (this hardware and configuration)
540-SECOND BOUNDED PRIVATE-MEMORY SOAK: PASS (sampled)
POST-BOUND SC_CLOSE / WIN32 EXIT 0: PASS (observed)
SIGNED POST-RUN ARTIFACT AUDIT: PASS
SIGNED ORIGINAL R371 LAUNCH COMMAND: NOT VERIFIED
F5 CAUSAL IN-GAME KEY INPUT: NOT TESTED
ACCOUNT PICKER TO WORLD GAMEPLAY: NOT TESTED
SUSTAINED GAMEPLAY FPS AND FRAME-TIME P99: NOT TESTED
GPU RESOURCE-LIFETIME ROOT CAUSE FOR ALL PROFILES: UNKNOWN
CROSS-HARDWARE / PRODUCTION COMPATIBILITY: BLOCKED
```

No automatic account selection, legal-term acceptance or inaccessible authentication bypass was performed. The precompiler can hold a large visible backlog despite a clean nine-minute run; measure its per-job throughput, memory ownership and input gating before optimizing it. No representative gameplay was reached.

Rollback: revert this original Git documentation by a normal Git revert. The immutable local title input, known-good R50 checkpoint, owner-native EXE, raw artifacts and reference worktrees remain intact. Do not delete proprietary input or signed receipts as part of documentation cleanup. Next safe action: capture an authorized *input-caused* menu transition (with host-to-title key provenance and before/after visual evidence) without automatically accepting account/terms UI; then observe a world-rendering frame before any gameplay/FPS compatibility claim.
