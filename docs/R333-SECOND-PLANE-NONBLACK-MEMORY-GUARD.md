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

## R334 same-binary plane[0] negative control — PASS

Date: 2026-12-04. R334 reused the **identical R332 native executable**
SHA-256 00C53D2D6C2DAC4526AA34CA4E7557781056114330F4575D4031D8971610117D
and the same R332 Git source commit 0908f6d09a4b9fdb870d3d032602ad8e244341a6.
Only the option was changed from VICTORY_PRESENT_SECOND_PLANE=1 to 0;
the launcher's private evidence destination and R334 diagnostic labels were
also changed to avoid overwriting old receipts. Both runs were intended for
100 seconds and retained process ownership, memory guard and cooperative
WM_CLOSE behavior.

- R334 script: NEPTUNE/tools/R334-OWNER-D-FIRST-PLANE-CONTROL.ps1;
  SHA-256 1315275613165D3B31F3ED63A50B8AFD6976EC3BC16988595BCFC17D76964615.
- Signed command receipt: 9024b15f5573e8e67288f900;
  SHA-256 3e7e3d49617031fb8a1c572a32cceb96c16ce63d24e756d32aed42a456d6a945,
  independently verified signature_valid=true.
- Command status passed, exit0, timed_out=false, elapsed 105,099.306 ms.
  Native state: START_UTC=2026-12-04T11:59:11.4751987Z,
  END_UTC=2026-12-04T12:00:55.8257287Z, PID=18644,
  CLOSE_REASON=TIME_BOUND, WM_CLOSE_ACCEPTED=1, original game SHA unchanged.
- 20 private-memory samples, peak **6,060,232,704** bytes, at second76
  6,051,741,696 bytes and at second91 **6,051,741,696** bytes.
  The last sample at second96 was 6,051,741,696 bytes. No guard fired.
- All **12** owner-private PNG captures had identical SHA-256
  1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3,
  matching all-black R330 captures. Full native RGB decode of frame1024
  960x540 found **0 nonblack / 518,400 pixels**. No R332 experimental
  plane[1] Present event occurred. 29 original pipeline-method warnings remain.
- Private evidence: D:\Projects\NEPTUNE\private-evidence\R334-OWNER-D-FIRST-PLANE-CONTROL-20261204
  state.private.txt SHA-256 03A4EBD59DFD4A66488AA851DCA944A8382AB1D1C5696E74811FB9550D2CB871;
  stderr.private.log SHA-256 81F8E32761153941F52D1BBB0D0CC99EB1E9F3BC6ECEDCB1DED133A910B38A47;
  stdout.private.log SHA-256 3EEDB68D66D5D6AC4D814A89D5741E374A4710044AA02B9ED1925D180AECD8C0.

**Pairwise observation, not a general cause:** R333 plane[1] on and R334
plane[1] off used the identical executable and game: one produced nonblack
samples and a 13.74 GB memory guard, the other black samples and stable
~6.05 GB private memory. Subsequent R335 and R336 both kept plane[1] ON
and enabled the same host DXGI telemetry: R335 stayed near 5.9 GB with flat
color frames, while R336 produced dynamic varied-color frames and hit
13.71 GB at second91. Thus plane selection affects selected-source color
but **is not sufficient to cause the RAM spike on every run**.
Resource allocation owner and workload progression remain UNKNOWN.
See [R335-R336 native DXGI and allocation trace](R336-DXGI-ALLOC-TRIAGE.md).
No frame in this evidence alone proves gameplay.

Next evidence gate: attribute the memory rise using bounded GPU/CPU
resource ownership and residency telemetry, while protecting the working
same-binary control and all game inputs. No shader prewarm or FPS optimization
until that gate is understood.

## Next safe action and rollback

R334 negative control passed. R335/R336 existing DXGI telemetry identified growth of live host textures and cumulative shared write-back buffer creation during a reproduced guard, without proving allocation retention or a precise caller. Next: bounded allocator-origin and lifetime evidence in an isolated GPL owner worktree. No full-plane compositor or prewarm until ownership is established.

Rollback: experimental selector is OFF by default. Preserve original R325 source and executable, protected R50/R297 binaries and game inputs. Public documentation can be reverted independently.

Gameplay, stable long soak, performance parity and production release ETA: NOT TESTED / FAIL / UNKNOWN.
