# R333 — Owner-native second-plane A/B and memory guard

Date: 2026-12-04
Stage: INVESTIGATION
Selected-source color: PASS at frames 256–2048
Memory soak: FAIL (guard triggered)
Gameplay: NOT TESTED
Production: BLOCKED

## Scope and provenance

Owner-controlled native Windows x86-64 research only. The existing GPL-3.0-derived VIctory backend is not included or relicensed in the public original NEPTUNE main. Game executable, assets, shaders, screenshots and generated binaries stay owner-private.

The source is an isolated local Git worktree under D:\Projects\NEPTUNE\investigation\R332-SECOND-PLANE-20261204. Original source HEAD: 7f8eee997d974dfaeae3ecf8e357df8524b04910. Test-first RED commit e509438bdf61fc097d5d1fa2ba974c4c7892f2ba. GREEN source commit 0908f6d09a4b9fdb870d3d032602ad8e244341a6. Only crates/victory-gpu/src/queue.rs changed. The default still presents plane[0]; the opt-in environment variable VICTORY_PRESENT_SECOND_PLANE=1 selects plane[1] by bounded Windows reads, 0x48-byte PresentX descriptor stride, a resource-shape check and host resource mapping. Invalid plane[1] input refuses presentation rather than silently falling back.

Tests: expected RED Cargo exit 101 (E0425 missing selector helper); focused GREEN 1/1; full serial GPU diagnostics 298 passed, 0 failed, 34 ignored. Earlier intermittent parallel WARP heap lifetime defect is NOT cleared. Native pinned diag executable built and rebuilt with exit0 and identical bytes: SHA256 00C53D2D6C2DAC4526AA34CA4E7557781056114330F4575D4031D8971610117D; size 10,983,936 bytes. Source SHA256 (queue.rs) DDD0EFA0E630129DAE29549301DFB2E4D68CF071CE22A0A8B5EE98D42D06123F.

## Exact signed execution

Command method: DEADBYTE MCP coding_command_run
root_id: projects
command_id: powershell_script
script_path: NEPTUNE/tools/R333-OWNER-D-SECOND-PLANE.ps1
script_sha256: 3b88d31d299dbae80b6d77ac3433ec0d9a7108f47a5c3cf9b2cb4bb485ccbcf8
cwd: NEPTUNE
timeout_ms: 240000

Command exit 0, elapsed 104,771.37 ms, tool timed_out false. Signed receipt ID 7d78144d02a0cd2d9b1f5095, receipt SHA256 711f526f7546c44efdb3830940a20209ec2e91b7447efe8b9b2337117607a1e1. The independent coding-receipt verifier returned signature_valid=true.

The owner-private execution ran from 2026-12-04T11:52:36.3391862Z to 2026-12-04T11:54:20.3086698Z with title PID 6536. Guarded cooperative shutdown: CLOSE_REASON=MEMORY_GUARD, WM_CLOSE_ACCEPTED=1, EXIT_CODE=0, protected input SHA256 unchanged. The 100-second intended soak **FAILED** even though the process cooperatively exited zero.

Owner-only artifacts on D: under private-evidence/R333-OWNER-D-SECOND-PLANE-20261204.
state.private.txt SHA256 9D90067939743C2F537701F2FCBFC703F23669B2FDF0DFA46F1B8A0C8DB0E193
stderr.private.log SHA256 4F6BC11D5F0A1C4A3A641138709938A3E85BD508149D76A9B3EFB8C0D2ABCEB3
stdout.private.log SHA256 8971D4CFD36FC64F059E761281B5C1D00CC030AC6E82546F17829B32541A6A24

## Native pixel A/B finding

R330 selected only plane[0]; 13 PNG captures were identical black. R333 opt-in uses plane[1]. Its host Present reports black through sampled frame128, and nonblack at 256, 512, 1024 and 2048. The native full-frame PNG decode found:

| R333 frame | Output dimensions | Nonblack pixels | Nonblack percent |
| --- | --- | ---: | ---: |
| 128 | 1920x1080 | 0 / 2,073,600 | 0% |
| 256 | 1920x1080 | 2,070,092 / 2,073,600 | 99.831% |
| 512 | 1920x1080 | 2,070,092 / 2,073,600 | 99.831% |
| 1024 | 1920x1080 | 2,073,600 / 2,073,600 | 100% |
| 2048 | 1920x1080 | 2,073,600 / 2,073,600 | 100% |

Frame1024 PNG SHA256 05476D631AF51D1A46B84F172A0A1634A82BC7DEDFC56AFB86D4A68B08929B74, average RGB (147.61,116.66,94.08), center (139,123,131), corner (93,55,32). Frame256 is mainly flat RGB (32,32,44). Nonblack color proves changed source pixels, NOT visually recognizable gameplay or correct graphics. A policy-protected attempt to access the full private PNG by paged file read was denied, and no other route was used to bypass the denial. Actual screenshots remain private.

Guest resource metadata still reports plane[0] 1920x1080, plane[1] 3840x2160; the R333 captured PNG is 1920x1080. Host texture dimensions and full two-plane composition remain unverified. Local reference source in VIctory-NVIDIA, foxhound and ReVIctory has an explicit present_planes overlay compositor. No code from those GPL forks has been copied to public main.

## Memory guard and remaining defects

Windows native private-memory samples, NOT measured VRAM residency, showed:

second 76: 6,650,408,960 bytes
second 81: 7,967,027,200 bytes
second 86: 9,144,385,536 bytes
second 91: 13,739,364,352 bytes — MEMORY_GUARD

R330 all-black original R325 run completed 240 seconds with peak private memory 6,109,470,720 bytes. The differing source/runtime progression is a confound; selection alone has not been proven the allocation owner. R333 stderr also contains 29 unimplemented pipeline-creation warnings, host pipeline refusal, dropped dispatch and bindless texture upload warnings. All require separate investigation, not speculative optimization.

DIVERGENCE STATUS: PASS for native selected-source nonblack pixels; FAIL for bounded memory soak.
EVENT: first sampled nonblack frame 256.
SUBSYSTEM: resource selection at GPU host Present.
EXPECTED: original plane[0] all-black selected-source captures.
ACTUAL: experimental plane[1] nonblack from frame256.
FIRST DIFFERENCE: selected plane index; color data later changed. Full scene correctness UNKNOWN.
REPRO COMMAND: powershell_script NEPTUNE/tools/R333-OWNER-D-SECOND-PLANE.ps1
ARTIFACT: owner-local private-evidence/R333-OWNER-D-SECOND-PLANE-20261204
REGRESSION TEST: queue::tests::experimental_second_plane_selection_rejects_invalid_headers

## Next safe action and rollback

Run a same-binary negative control (R334, plane1 option disabled, new evidence path, 100-second guard) to isolate selector effects. Probe allocation ownership and GPU budget before any shader prewarming, residency caching or FPS claims.

Rollback: experimental selector is OFF by default. Preserve original R325 source and executable, protected R50/R297 binaries and game inputs. Public documentation can be reverted independently.

Gameplay, stable long soak, performance parity and production release ETA: NOT TESTED / FAIL / UNKNOWN.
