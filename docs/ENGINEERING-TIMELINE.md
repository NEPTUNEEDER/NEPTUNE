# NEPTUNE — Evidence-gated engineering timeline

Snapshot: 2026-12-06. Destination: NEPTUNEEDER/NEPTUNE. Default branch: main.

R378–R382 (2026-12-06 Bangkok, GPL-derived experiments isolated):
R377 local commit 97540fde branded a Windows native `NEPTUNE.exe`.
R378 actual title on owner's RTX4060 ran 541.704s with 8.63GiB
sampled private peak and cooperative exit0. Pipeline gate
released at UTC13:52:23.698Z (made90575), late in the run.
Therefore **process survival PASS**, full post-load soak UNKNOWN.
R380 c5af7eeb made Win32 title `Americas | NEPTUNE` static,
preserving gameplay HUD. Focused Rust 2 PASS, GPU lib 10 PASS
1 ignored, signed native build. Actual R380 run **FAIL**
private memory 13,455,773,696 bytes at 283.254s, resource
guard closed at 297.131s after pipeline release; signed
run task receipt 4c1eab41f6e746bb53800f9fd3404cd01a54132e88baa0ba91f65ec7f3738f3c.
R381 local-only integration 85036fc0 cherry-picked opt-in
`NEPTUNE_TEST_INPUT=after-preload` diagnostics onto static
title. Signed Rust/HLE test and AMD64 native build task
receipt 19e7cd5981f46a929ef0d99b2aeec929bdcc0f5ca4d2919f484d14ac6077c059;
EXE SHA256 0B043FDBFE76B3CDA489D9C276641B1B60D3E28909BACFC118848C18EC4844A9.
Native R381 preloader released, then HLE host ESC and Enter
injection logged (virtual keys 27 and 13), but memory guard
cut the run at 160.678s. No guest return-value witness yet.
R382 repeated the same exact EXE with independent warm cache
and screenshot checkpoints. Full gate released at UTC
14:27:41.499Z, host HLE Enter at14:27:45.507Z. Native
owner screenshot 106.705s SHA256 ED68DD1F40FD324BFD7D393AE1017064AE1EBD11FDE2A654F4B763C1A1B11098
visibly showed the genuine photosensitivity health-warning
title UI with rendered architecture backdrop plus NEPTUNE
HUD. Loading spinner at 116/127/137s and asset/VRAM HUD
growth, not world gameplay. Private bytes 13,769,121,792
at142.136s; resource-guard shutdown at154.401s
= **soak FAIL**, native exit0, game unchanged. Signed R382
task receipt b61f2681d5035e9e56dcb05ff8e519f7dd5aee4d28b7e91e5757965b12a97a03
verified. Derived source and all proprietary assets remain
owner-local. Original public main still neptune-pe. World
playability UNKNOWN. Post-load memory allocation owner
UNKNOWN. ETA UNKNOWN. Detailed original forensic report:
docs/R378-R381-NEPTUNE-NATIVE-BRAND-INPUT-FORENSICS.md.



R371 (2026-12-06 Asia/Bangkok): independent GPLv3-derived
worktree branch investigation/r371-f5-settings-20261206
commit eaba87f781a24b918b3cb7b63c35bd4454fe386c.
F5-only Settings and value-column clipping tested:
behavioral RED F10=256 vs expected0, then focused GREEN
and full larp-hle suite 50 PASS, 0 FAIL, 3 ignored.
Rust native diag EXE SHA256 D07B17A6... created in
isolated E: target; exact PE32+ AMD64 header verified.
Build tool response failed internally; no signed build
completion receipt. Warm-cache staging signed receipt
e4c299a9b86c821e2d839b29 verified; source old
binary preserved. Owner-native game PID17636 ran
240.093 seconds, 48 process-private memory samples,
peak 8,707,313,664 bytes (8.11GiB), below 12GiB
guard. Cooperative SC_CLOSE accepted, Win32 exit query=1,
HAS_EXITED=1, NATIVE_EXIT_CODE=0, game hash unchanged.
Signed coding run receipt cfca84bc18e7b72955eb263c
signature valid. Late screenshot failed
WINDOW_DIMENSIONS_OUT_OF_RANGE. No F5 press causal
witness or world gameplay. End-of-run pipeline cache
diagnostics loaded_with_blob=2675, made_without=827,
no_entry=832, written799; list initially queued60619.
Four compute PSO creations refused HRESULT 0x80070057.
Preload HOLD intentionally blocks title input until queue
drains; root of non-drain UNKNOWN. Code remains isolated
under GPL and is not integrated into original public main.
See docs/R371-NATIVE-F5-240S-PRELOADER-FORENSICS.md.
Gameplay UNKNOWN, production BLOCKED, ETA UNKNOWN.

R368I (2026-12-06 Asia/Bangkok): fresh exact-source
240-second warm-cache, Win32-exit-witness script
SHA256 E2BEA077... parsed cleanly and had signed write
receipt 8ae722a19027b06862d83b2e, but launch was
DENIED BEFORE EXECUTION due to concurrent larp.exe PID16884
from owner R371 540-second soak. Signed command receipt
a0a61c24305da7d9a8f62e04 valid, exit110; no title
launched and no R368I output directory created.

R368H (2026-12-06 Asia/Bangkok): Win32 child exit-code
regression fixed uint32 initializer and used
GetExitCodeProcess on retained native process handle.
Synthetic cmd.exe exit17 checked through both managed and
Win32 APIs; source controls reproduced unsigned-constant
failure. Fresh native LARP run PID15080 reached 45.054s
with no 12GiB guard, SC_CLOSE accepted, WIN32_EXIT_QUERY=1,
HAS_EXITED=1, NATIVE_EXIT_CODE=0, input file hashes unchanged.
Signed coding command receipt ceddcf069f97864e7e38aba3
signature valid, execution exit0. No gameplay claim.

R368G (2026-12-06 Asia/Bangkok): warm LARP title run
PID15068 reached 240.052s wall with no sampled 12GiB
private-memory guard; observed peak 9,916,493,824 bytes
(9.24GiB). SC_CLOSE accepted and process later absent.
The owner harness then failed its uint32 initializer because
PowerShell 5.1 treated hex 0xffffffff as -1, preventing
GetExitCodeProcess. Signed command receipt
144c2f40b7bcd7860e3fb0ee observed_failure exit110;
NOT a successful 240s full clean-shutdown qualification.

R368F (2026-12-06 Asia/Bangkok): copied exact R368E
cold shader/pipeline cache to new E: warm-cache directory,
52,886 files and 777,587,340 bytes; critical pipeline/
shader index SHA256 checks matched, D: evidence preserved.
Source inspection found LARP lifecycle.rs intercepts
WM_SYSCOMMAND/SC_CLOSE rather than WM_CLOSE. Fresh 45.048s
native run delivered SC_CLOSE and process exited, with
signed observed_failure only because original managed
ExitCode was unknown. All new owner-only evidence in
docs/R368F-R368I-WARM-SCCLOSE-EXIT-RECEIPTS.md.

R368E (2026-12-06 Asia/Bangkok): SAME isolated GPL-derived F5
native executable as R368D, SHA256 F118310F..., staged with an
isolated D3D12/Agility runtime directory. Owner PID17504 survived
240.079 wall seconds, with native 1834x1032 window ownership
witness at 15.252s and no *sampled* private-memory guard hit.
At 237.633s private=8,496,996,352 bytes. No R368D
D3D12SerializeVersionedRootSignature title-level fatal found
at checked log points. However WM_CLOSE accepted and the
25-second cooperative shutdown window expired, ERROR=
COOPERATIVE_CLOSE_TIMEOUT. No native exit code or clean close
receipt; process was subsequently absent (cause UNKNOWN).
240s title survival PASS (bounded); long soak/shutdown FAIL.
World gameplay, scene transition and sustained FPS NOT TESTED.
See docs/R368D-R368E-LARP-AGILITY-SHUTDOWN.md.

R368D (2026-12-06 Asia/Bangkok): LARP F5 isolated native
title PID1204 exited at wall1.343 seconds after root signature
serialization fatal and an unhandled C++ exception 0xe06d7363.
Source HEAD b892cbfd... and binary SHA256 F118310F... .
Title exit0 does not make fatal render initialization PASS.
The R368E comparison changed runtime packaging, not EXE
code, so source patch root cause is UNKNOWN.
See docs/R368D-R368E-LARP-AGILITY-SHUTDOWN.md.

R366 (2026-12-06 Asia/Bangkok): owner-native, same R365
diagnostic executable SHA256 DFC80370... and authorized title.
A new pinned local PowerShell wrapper SHA256 583d5da3...
enabled the existing opt-in memory correlation plus trace filter
without modifying source or EXE. Signed coding write receipt
9b44c3337aa72313294c0959 and 107.19s command receipt
4e351d39289e336bf0c2e339 both verified.
100 native memory/fence records; 18 window censuses, one joint-
held positive: frame2369 579 windows / 2,629,828,608 bytes.
Non-atomic later frame2375 sample: 9830 submissions started,
9829 finished, completed fence 9829. No per-shadow last-use
fence proof. Process private bytes 15,400,824,832 at nominal
sample85.125, above unchanged 12 GiB guard; WM_CLOSE accepted,
native exit0, game hash unchanged. 120s soak FAIL.
GPU lifetime cause UNKNOWN; gameplay NOT TESTED; ETA UNKNOWN.
See docs/R366-NATIVE-GPU-FENCE-CORRELATION.md.

R365 (2026-12-06 Asia/Bangkok): isolated GPL-derived GameInput
diagnostics on local commit adfd81bd08d4cec2fa65496aa53016a83b2ab96e.
Source test 1 PASS; HLE full diagnostics 115 PASS / 1 ignored.
No broad cargo fmt PASS because inherited format drift exists.
Remote native build returned DOWNSTREAM_TIMEOUT after dispatch,
not retried. Independent PE32+ AMD64 executable SHA256 DFC80370...
and native --version PASS; build log says Finished diag profile in
2m30s. With no scripted keys, the real host pad produced
raw_buttons=4 scripted_buttons=0 origin="physical" at UTC10:15:07.825942.
Guest GetGamepadState returned buttons=4 device_index=0 at
UTC10:15:07.831153. This is raw XInput slot0 provenance, not proof of
menu navigation. Native R365 title run FAIL 12 GiB memory guard at
nominal95.125s private bytes=15,124,176,896. Near burst 590 joint
slot+list shadows / 2,684,354,560 bytes, 1,082 pipeline jobs
abandoned on shutdown. WM_CLOSE exit0, GAME SHA unchanged,
foreground window witness PASS. Gameplay/FPS/long soak BLOCKED.
Details: docs/R364-R365-GAMEINPUT-ORIGIN.md.

R364 (2026-12-06 Asia/Bangkok): unchanged R362 EXE, scripted
input disabled. Native process PID1416 produced zero host-scripted
A logs yet guest GetGamepadState still returned A (buttons=4,
sequence=2). Negative control wrapper correctly returned FAIL
(exit110) after native resource-guard close exit0. At nominal
70.125s private bytes=15,215,677,440. Physical vs fallback origin
in R364 itself UNKNOWN; R365 separately identifies raw XInput slot0
as a source under a new run. Earlier R362 script-caused-guest-input
claim remains unverified. See same R364/R365 evidence document.

R363 (2026-12-06 Asia/Bangkok): 240s nominal guarded owner-title
attempt with unchanged R362 diagnostics EXE SHA256 9911D786... and
separate pinned R363 launcher SHA256 64F6B2D2... . Native PID15632
started UTC09:54:58, host run elapsed200502.27ms. At nominal
sample170.125 private bytes=10,544,697,344 then sample175.125
private bytes=15,710,371,840, beyond the 12GiB guard. 36 sampled
window retention censuses, 35 joint slot+list=0; first nonzero
at frame5030: 585 windows / 2,629,828,608 bytes. Resource guard
requested WM_CLOSE, accepted=1, exit0, input hash unchanged.
Both one-shot host/guest A getter witnesses were present. Signed native
receipt 942aae4408aebbcd21ca53ea independently verified. R363
long soak FAIL; this does not contradict bounded R362 no-guard.
Gameplay and foreground display parity NOT TESTED. Main R360A
evidence identifies owner-facing Terms & Policies; legal acceptance
not automated. Root memory owner UNKNOWN, ETA UNKNOWN.
Details: docs/R363-GUARDED-LONG-SOAK.md.

R362 (2026-12-06 Asia/Bangkok): isolated GPL Victory guest-facing
GameInput getter witness, local commit
70e7e9e879f5a43d435b9f9b947669d449b5e225. Focused
host/guest ABI negatives passed; full HLE 114 PASS / 1 ignored;
native diagnostics executable SHA256 9911D786... built EXIT0.
Real native title PID19360, input script 35:Enter: at UTC
09:44:47.061527Z host set A bit 0x4 in XInput slot0, and at
09:44:47.066950Z guest-facing GetGamepadState returned Xbox A
buttons=4 sequence=2. Both witness counts exactly one.
Signed build d02dc5f6cf0a3797de9a4d28 and title-run
d0baa3b42982d92a13edcda1 independently signature-verified.
Title window captured, but foreground verification=0;
time-bound WM_CLOSE EXIT0, 90.125 private bytes=7,018,012,672.
No resource guard on this bounded run does NOT erase memory FAIL
from R358/R359/R361B. Title input reaction, world gameplay, FPS,
renderer window parity and long-session stability UNKNOWN/NOT TESTED.
R362 GPL source kept private, never imported into public main.
Details: docs/R362-GUEST-GAMEPAD-READ-WITNESS.md.

R361B (2026-12-06 Asia/Bangkok): diagnostics-only host GameInput
witness. Focused test 1 PASS, full HLE tests 113 PASS / 1 ignored,
native Win64 diagnostics binary SHA256 042629E9... built with a fixed
bounded direct child-wait harness. On physical RTX4060, title PID7996
ran and showed foreground owner-native window; a single
VICTORY_KEYS=35:Enter event was observed applying Xbox A 0x4 to host
XInput slot0. No title-consumption or world-gameplay witness.
Run FAIL memory guard at nominal sample85.125 with 15,058,419,712
private bytes, cooperative WM_CLOSE exit0. Window retention jumped
0 joint slot/list references at frame2499 to 562 / 2,529,165,312
bytes at frame2514. No correctness or FPS improvement claim.
Signed build receipt 5182f78133c2222646f8ac3a and native receipt
f444385b81d847605aaf7d18 independently signature-verified.
Details: docs/R361B-GAMEINPUT-HOST-PAD-WITNESS.md.

R360A (2026-12-06 Asia/Bangkok): owner-native 200ms scripted
Enter/Xbox A via diagnostics-only GameInput path, pinned R356C EXE,
private GAME SHA unchanged. Physical title process PID344 ran ~110 s
with WM_CLOSE exit0 and no RAM guard. The 1920x1080 selected GPU source
and backbuffer frame2048 PNG hashes matched. During a 1500ms frame hold,
an external desktop observer sampled 3176/3182 nonblack pixels from an
owner/foreground verified 1834x1032 native window. PrintWindow saved
outside hold, so exact window pixel parity is unproven. No matched
input-free control; Xbox A title consumption, gameplay, FPS and long
session stability NOT TESTED/UNKNOWN. Signed coding receipt ID
df6b7dfd66207dbcfd0023ae independently signature-verified.
Separate LARP GPU fixture tested cold PSO creation / warm blob load and
64 correct native GPU readbacks (receipt 8874b8a12613406e718c613f);
no donor-source integration or title FPS claim.
Details: docs/R360A-GAMEINPUT-WINDOW-WITNESS.md.

R360A (2026-12-06 Asia/Bangkok): owner-only native physical Windows
title UI witness using exact R356C executable and source eca6ec61
(later 29adeb59 ledger-only commit). Guarded script
tools/R360A-OWNER-SCRIPTED-A35.ps1 SHA256 6B56CB5E5131969CEF15D9AD361BF6D82CBB23DAC27A2D9D84BDF775C1C470B7
requested one Enter at 35s and held Present frame2048 for 1500ms.
Captured foreground-owned title window 1834x1032; verified the image
displays Terms & Policies game UI with controls and FPS HUD.
Frame2048 GPU selected-source and back-buffer PNG hashes identical:
EA1ACA0A70C5B4AE0B74053C2ECEAC32422185076D201C5C84DB155EE08FB89B.
The screen capture began within the frame hold; full aligned window
pixel parity was NOT TESTED. PID344 cooperative TIME_BOUND WM_CLOSE
exit0 on UTC 09:11:33; last nominal sample90.125 private bytes
7,395,147,776; game SHA unchanged. This was NOT world gameplay,
long-session stability, sustained FPS, or a PSO memory fix.
Owner-facing legal terms require personal action; automation did
not accept them. R358/R359 memory guards remain FAIL.
Private screenshot SHA256 765BA528385FB25586B4ED2651020AB6BB95180FEB757A34CF2BC7C717A353C4;
private state SHA256 449FC3C5134EB90508829F043DE9897608053132DA99DADE1DEF7B77BFBEBAB0.
No game content or inherited GPL code published.
Details docs/R360A-NATIVE-TITLE-UI-WITNESS.md. Release ETA UNKNOWN.

R359 (2026-12-06 Asia/Bangkok): one-variable owner-native shadow-grid
test VICTORY_WINDOW_KB=1024 with 194-PSO seed and plane[1].
Initial host transport returned DOWNSTREAM_TIMEOUT after dispatch and was
NOT replayed; independent process/state reads verified title PID17752 and
cooperative WM_CLOSE exit0. Bounded 240s soak FAIL: resource guard sampled
16,287,105,024 private bytes at nominal195.125s. Frame5993
slot_and_list=1753 windows / 2,614,099,968 bytes. R359 final pipeline
save skipped because workers did not shut down cleanly.
Original title SHA unchanged; no player input.
No signed host action receipt was fabricated.

R358 (2026-12-06 Asia/Bangkok): same pinned native EXE and warm194 cache
but default 4 MiB shadow grid. Bounded 240s soak FAIL at nominal90.125s:
14,990,999,552 private bytes. Frame2509 showed zero jointly held
windows; frame2580 jumped to 472 slot_and_list shadows / 2,126,512,128
bytes. WM_CLOSE accepted exit0; GAME hash unchanged.
R359's later resource guard is NOT proven improvement because source
frame capture phases differed substantially across runs. No gameplay,
matched FPS or title memory stability PASS.
Details: docs/R358-R359-SHADOW-RETENTION.md.

R357 (2026-12-06 Asia/Bangkok): owner-only offline D3D12 pipeline
precompilation with unchanged R356 executable 4784F900... generated
194/194 ready host PSOs from 512 selected recipes under a 75 s soft budget;
10,994,544-byte host library SHA256 1EA5C2B3... created. Original GAME
and early-list SHA256 unchanged. Child EXIT_CODE field blank (UNKNOWN),
though wrapper exit0 and host library save observed. Initial plane[1]
title run BLOCKED prestart by a concurrent owner session (exit110).
After that session ended, another pinned 95s plane[1] title run PID1620
completed WM_CLOSE exit0, game hash unchanged, no resource guard triggered.
Private memory sample90.125s = 9,357,733,888 bytes. 1920x1080 frame512
selected-source nonblack grid samples 9216/9216 with 7890 distinct
ARGB values; frames1024/1536 byte identical, frame2048 changed.
637 PSO jobs abandoned at shutdown. This proves real native title
execution and changing GPU-source pixels, NOT gameplay/window parity,
FPS benefit, or long-soak stability. No game screenshots or caches
were placed in the public repo.

R356 (2026-12-05 Asia/Bangkok): source 6cb9e772 owner GPL Victory
pipeline book plus offline PSO preload. GPU diagnostics serial 370 PASS,
37 ignored; app tests 3 PASS, build and normal check PASS. Cold/warm 8/8
and 91/91 host PSO fixtures passed; 91 warm library loads in 369 ms.
R356C 55s owner title warm91 completed cooperative WM_CLOSE exit0;
private memory 7,727,476,736 bytes at 50.125s; early_pending >1000,
873 jobs abandoned at shutdown, final cache save skipped. Neither
main's original neptune-pe nor game/renderer parity is verified by
these owner-local GPL-derived results.
Details: docs/R356-R357-PIPELINE-BOOK-PRELOAD.md.


R340 (2026-12-04 Asia/Bangkok): owner-local GPL-derived Victory
source R335 commit b07d0b2d4c2d11c4adcc4ce92612774315aef6d7,
evidence TASK-LEDGER commit 1267db9f9a7d621190a406a316a49c3867b1aba9.
Added opt-in 1,500ms hold after native host Present for exact
frame1024 while allowing an external owned-window capture.
Focused boundary test PASS 1/1; full native serial GPU diagnostics
350 passed / 0 failed / 37 ignored. Native diag exe build PASS,
11,303,936 bytes, SHA256
07EFEBE3121EF96565989E5FFD55AC09E68EAAF1134B45A51A4AD6B5F3C696EA.
Original R334 executable separately preserved.
Actual owner Windows title PID15544 signed command receipt
7a83a30da8815b0833fdee97 independently verified signature true.
GPU source PNG and swap-chain back buffer frame1024 byte-identical
SHA256 8CEEECB8ABE8DE5C35E171FD27B4B85D547C8ABA98F216C6040629A23229BB20.
Marker created 12:54:10.279789Z, screen PNG saved
12:54:10.749999Z, hold completed 12:54:11.781266Z.
Host logs before=1024 after=1024, concurrent_present=false,
held_ms=1500. Verified foreground game-window capture
1834x1032 had ROI 1500/1500 nonblack and bright pixels,
99 sampled distinct colors. PrintWindow reported success, but PNG
save 12:54:11.892483Z occurred AFTER hold, no exact-frame PrintWindow
parity. Window size differs from GPU source; no byte-perfect
source-to-window claim. Frame1024 native-window visibility PASS,
intermittent black-window root cause UNKNOWN and world gameplay
NOT TESTED.
Process private bytes at sample second60.125 were 13,587,632,128;
resource guard triggered, cooperative WM_CLOSE exit0. Soak FAIL.
No owner title, screenshot, shader asset or inherited GPL code
was published to original main. R340 owner-private raw state SHA256
0CADE8B54D78D8A0403CE6B3BF124491487F6254916E881B6C6A3F245B68DB76.
[Signed receipt, pixel/timestamp proof, controls and rollback](R340-NATIVE-WINDOW-WITNESS.md).
Next: reproduce intermittent black window using same held-frame witness
and locate the first differing surface while preserving memory guards.
Native FPS optimization, shader prewarm and world gameplay NOT TESTED.
ETA UNKNOWN.

R338 (2026-12-04 Asia/Bangkok): isolated owner-private GPL
Victory research branch based on R332, RED commit acf67016 (E0432
missing helper) then GREEN commit a700393b implementing a bounded
diagnostics-only successful shared_buffer origin trace in shadow.rs
(VICTORY_ALLOC_ORIGIN=1, minimum 1 MiB, no policy/lifetime change).
Windows focused 1/1 PASS and full serial GPU diagnostics
299 passed / 0 failed / 34 ignored. Native diag build and separate
rebuild PASS (pinned exe SHA256
D8DAD70A0B9247C451306B07CB5B5D1FE01E233DAAB9F9856CE8A060CF64C9F3).
R338 owner-local game run from 12:30:00Z to 12:33:29Z,
signed receipt d2ecd6a48cf6542461cd091c independently verified.
Private memory at sample second181 was 13,771,722,752 bytes,
cooperative WM_CLOSE with MEMORY_GUARD; long soak FAIL.
783 large successful shadow allocations classified:
title_memory 701 calls totaling 3,040 MiB; title_buffer
82 calls totaling 667.88 MiB; title_view zero.
675 events (about 3,043.6 MiB) concentrated t180–190s
around frames4720–4731; some events fall during shutdown.
Existing shadow sweeps retired 49 windows/244 MiB;
this is not a live-memory balance.
DXGI local max 4,143 MiB versus min budget 7,188 MiB;
nonlocal max 4,211 MiB; host textures alive max 3,126 MiB.
The direct creation path is shadow.rs::loose() into the LOOSE Arc map,
but actual held ref/fence owner remains UNKNOWN. Selected-source
captures remain flat blue or black; no gameplay proof.
No private game/art, shader binaries or inherited GPL source published.
[Evidence, source, receipt and caution](R338-SHADOW-SHARED-ALLOC-ORIGIN.md).
Next: live LOOSE occupancy and Arc/host/fence ownership under a
rate-limited read-only probe. Production ETA UNKNOWN.

R336 (2026-12-04 Asia/Bangkok): same R332 Windows executable
SHA256 00C53D2D6C2DAC4526AA34CA4E7557781056114330F4575D4031D8971610117D,
plane[1] ON, existing host DXGI telemetry ON. Owner-local 240-second
intended soak stopped by memory guard at second91, process private
13,708,394,496 bytes; cooperative WM_CLOSE exit0, signed receipt
4fdc19623afc6b4fbffde574 independently verified.
GPU memory sampling via DXGI_QUERY_VIDEO_MEMORY_INFO: local use max
3,956 MiB versus budget min 7,188 MiB; nonlocal shared use max
4,076 MiB. HostTexture live counter rose from 710 to 2,999 MiB.
Cumulative shared_buffer requested size rose by 2,827 MiB in
late t96.4s reporting row, close to/after guard; do NOT infer
that all were retained or that this row caused the earlier guard.
Frame256/512/1024 1920x1080 RGB native full-decodes were 100%
nonblack and had 189/192/151 distinct sampling-grid colors.
First demonstrable output variability but visual gameplay NOT TESTED.
The owner-local source inspection pins shared_buffer allocations to
D3D12 custom WRITE_BACK L0 and found multiple host/shadow callers.
No gameplay or sustained FPS claim. Release ETA UNKNOWN.
[Source, time series, signed receipts, risks](R336-DXGI-ALLOC-TRIAGE.md).

R335 (2026-12-04 Asia/Bangkok): same executable, plane[1] ON,
host info telemetry ON, bounded 100-second run cooperative exit0.
Signed receipt 193a0da7e1f9292792cb7b51 verified. Private RAM
peak 5,976,952,832 bytes, last 5,901,541,376; DXGI GPU local
use at most 889 MiB; host texture alive about 523 MiB.
Selected-source captures stayed flat blue after frame256.
Unlike R333 and R336, this run did NOT hit the memory guard.
Thus plane[1] ON is not alone sufficient to reproduce RAM growth,
and high-detail workload progression varies even with same binary.
Next: allocation callsite/live-lifetime trace, not prewarming.
[Paired evidence](R336-DXGI-ALLOC-TRIAGE.md).

R334 (2026-12-04 Asia/Bangkok): same R332 native executable
SHA256 00C53D2D6C2DAC4526AA34CA4E7557781056114330F4575D4031D8971610117D
and source commit 0908f6d0, but plane[1] experiment disabled
(VICTORY_PRESENT_SECOND_PLANE=0). The owner title completed the
100-second bounded native run with TIME_BOUND WM_CLOSE accepted,
exit0, signed receipt 9024b15f5573e8e67288f900 verified.
20 Win32 private-memory samples: peak 6,060,232,704 bytes,
second91 6,051,741,696 bytes. Memory guard did NOT fire.
12 PNG selected-source captures are byte-identical black;
frame1024 native full 960x540 RGB decode: 0/518,400 nonblack.
No R332 plane[1] Present event. This contrasts with R333
plane[1] ON, where frame1024 was 2,073,600/2,073,600 nonblack,
but memory crossed guard 13,739,364,352 bytes at second91.
A/B establishes presentation selection effect on sampled pixels
and correlated memory behavior, NOT the resource allocation owner.
[Same-executable control and signed receipts](R333-SECOND-PLANE-NONBLACK-MEMORY-GUARD.md).
Next: bounded allocator/VRAM residency ownership instrumentation.
Gameplay NOT TESTED. Production ETA UNKNOWN.

R333 (2026-12-04 Asia/Bangkok): Isolated GPL-derived owner-local
Victory source changed only queue.rs after test-first RED E0425,
local commits e509438b and 0908f6d0. The diagnostics opt-in switch
VICTORY_PRESENT_SECOND_PLANE=1 selects plane[1]; default plane[0]
unchanged, invalid resource fails closed. Windows focused 1/1 PASS,
native full serial GPU 298/0/34 ignored PASS; pinned diag executable
built and rebuilt successfully (SHA256 00C53D2D6C2DAC4526AA34CA4E7557781056114330F4575D4031D8971610117D).
Real owner authorized title, signed receipt 7d78144d02a0cd2d9b1f5095
verified, process cooperatively exited 0 after memory guard.
Native full PNG pixel check frame128: 0/2,073,600 nonblack;
frame256: 2,070,092/2,073,600 nonblack; frame1024:
2,073,600/2,073,600 nonblack, average RGB 147.61,116.66,94.08.
This is nonblack output evidence only, not proven gameplay.
Private memory at second76 6,650,408,960; second81 7,967,027,200;
second86 9,144,385,536; second91 13,739,364,352 bytes triggered
12 GiB guard. MEMORY SOAK FAIL. Allocation owner and full two-plane
composition UNKNOWN. Prior WARP parallel lifetime failure still OPEN.
No proprietary title, screenshot, shader or inherited GPL code on main.
[Native evidence/negative tests/rollback](R333-SECOND-PLANE-NONBLACK-MEMORY-GUARD.md).
R334 same-executable option-disabled negative control PASS (see above).
Next GPU allocation-owner and residency profiling. Release ETA UNKNOWN.

R330 (2026-12-04 Asia/Bangkok): owner workspace returned to
D:\Projects\NEPTUNE and stale E:\NEPTUNE removed after byte-for-byte
SHA-256 comparison of 83,508 development files. Git worktrees repaired.
No GAME source, assets, cache, or inherited GPL runtime published.
Source R325 7f8eee997d974dfaeae3ecf8e357df8524b04910;
R330 native 240-second D-local owner run cooperative WM_CLOSE exit0.
Signed command receipt bb5e4c10292298157c1af6f7 independently
verified. 48 process private-memory samples: peak 6,109,470,720
bytes, last 6,101,016,576 at second 236; no memory-guard stop.
13 selected-source captures are byte-identical black;
frame4096 RGB full decode 0/518400 nonblack pixels. First plane
1920x1080 RGBA8; second 3840x2160 RGBA8. Host currently
copies only first-plane resource. 3840x2160 recorded draw targets
do not establish identity with guest plane pointer.
29 unimplemented pipeline warnings. First divergence from
correct scene UNKNOWN. Gameplay NOT TESTED; visible rendering FAIL.
[Owner R330 evidence, command receipt, limitations](R330-D-OWNER-NATIVE-SOAK-BLACK-SOURCE.md).
Next: safe opt-in plane[1] host presentation A/B in isolated
GPL-derived owner worktree, not original public main.
Production ETA UNKNOWN.

R327 (2026-12-04 Asia/Bangkok): Canonical SHA-256 public main
checked out on E: with exact remote HEAD. Historical SHA-1 Victory
source preserved as a separate checkout, including R325 commit
7f8eee997d974dfaeae3ecf8e357df8524b04910.
Full reference copy checked 66,757/66,757 SHA-256 identical files
(5,964,858,782 bytes); preserved R50 15/15 and owner R325 evidence
36/36 identical. 239 tracked R325 source files identical to original.
Original game remains in D: storage. This migration did not reclaim
D: free capacity; no broad deletion was done.
R327 native bounded-run process sampled 44 private-memory values.
At second 186: 6,423,347,200 bytes; at 216: 13,491,208,192
bytes. The 12 GiB guard triggered, cooperative WM_CLOSE accepted,
exit0, original binary hashes unchanged. SOAK FAIL; allocation owner
UNKNOWN. R327 stderr contains slow PSO creation and descriptor
warnings but no demonstrated causal allocation path.
Gameplay, Present source correctness and FPS not proven. R324
intermittent parallel WARP decommit defect remains OPEN.
[R327 source checks, measurements and rollback](R327-E-MIGRATION-MEMORY-GUARD.md).
Next: bounded allocation-ownership attribution, then guarded replay.
Production ETA UNKNOWN.

R325 (2026-12-04 Asia/Bangkok): existing owner GPL-derived
Victory source +21 lines diagnostic under opt-in
VICTORY_PLANE_WRITER=1, local commit 7f8eee997d974dfaeae3ecf8e357df8524b04910.
Exact source SHA256 4815B2FCA5014152EB1E9CFBD2D5581EB2DC9FC2A22D78258F63642E2AE62EB7.
The event is captured before FRAMES advances to align with
existing capture::op presented()+1 accounting. No guest/GPU mutation.
Owner native Win64 focused bounded resource read 1 PASS,
full serial GPU 297 PASS 0 FAIL 34 IGNORED and four-thread
297 PASS 0 FAIL 34 IGNORED. Four-thread wrapper had
an invalid PowerShell final reporting expression and returned
1 after Cargo itself successfully returned 0; this is not
a native test crash. Intermittent R324 WARP decommit FAIL remains.
Owner native title launched PID8544 at 09:25:09.421 UTC, verified
WM_CLOSE exit0 at 09:27:13.852 UTC. 24 Win32 private-byte
samples peak 5,940,260,864 bytes, original protected title
and owner runner checksums unchanged. Four captured frames
32/64/128/256 had matched first/second Present resource IDs
but no recorded render-target draw matching either. 12 selected
source captures share SHA256
1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3,
native 960x540 decode gave 0/518,400 nonblack RGB pixels.
This is NOT a secondary plane or final swapchain capture.
Writer history, second-plane pixels and playable imagery
remain UNKNOWN/BLOCKED. Production ETA UNKNOWN.
[Private run hashes, commands, rollback and acceptance](R325-OWNER-NATIVE-PRESENT-WRITER-CORRELATION.md).
Next: actual last-writer history across graphics/compute/copy/fence
submissions before changing compositor or optimizing.

R324 (2026-12-04 Asia/Bangkok): actual owner Windows x64 title
run PID12240, source commit 68b04865, runner SHA
C40FD2DF044FFC5DB3026256FCC5009BC8BC40378578613475BCE5AB435D171A.
123.83s bounded execution 08:57:59.033–09:00:02.859 UTC,
cooperative WM_CLOSE exit0, original game checksum unchanged.
38/38 same-frame first/second PresentX resource descriptors
read; selected plane[0] TEXTURE2D 1920x1080 RGBA8, plane[1]
TEXTURE2D 3840x2160 RGBA8. Selected source snapshots 12/12
byte-identical and black. Plane1 pixels and final backbuffer
UNKNOWN, no playable scene evidence. Private log SHA
4E2FD4E9DCC36DE4028E952BB3037F6480CBC7F094B5616CBB3937E50F779BAD.
Native isolated Cargo target verified R321 test present.
Full 4-thread GPU tests 297 passed/34 ignored twice;
third replay 296 passed/1 failed/34 ignored exit101.
Failure test `inplace::tests::warp_a_title_buffer_in_place_shows_its_bytes_at_its_offset`
at inplace.rs:1395: `VirtualFree(MEM_DECOMMIT)` after dropping
WARP command rig and placed resource returned 0 with Win32
error87. That exact test alone passed 5 independent runs.
Parallel WARP heap lifetime remains FAIL. No sleep/retry,
test skip, test weakening or game mutation.
[Native source and raw receipt checks](R324-NATIVE-PRESENT-PAIR-WARP-LIFETIME.md).
Next: minimize parallel WARP test interference with exact
resource ownership and isolation checks. ETA UNKNOWN.

R323 (2026-12-04 Asia/Bangkok): owner R322 native stderr
SHA256 7762F854614C101F66E6DF3925C0875E0858368A01BD20400490F97D00B1EC6E
inspected against exact original GPL-derived legacy Victory
device.rs SHA 8ACFB0FE310FACBD07A223D053C99D98C1E58E05F6F3D6A3561E9D8DA05D939F.
35 WARN lines: 29 unimplemented pipeline creation method.
Device vtable slots 0x1c8 and 0x218 remain unknown_pipeline
in original VIctory, VIctory-NVIDIA, foxhound and ReVIctory.
This does NOT identify the first missing render-target writer.
Independent same-flags Windows x64 R319 full GPU four-thread
control 296 passed/34 ignored, exit0, stdout SHA256
6EE5163E445E0B214BA79148B0ACEB6BA23181E551FB452C6933A30E9C68FA31.
R321 candidate using shared CARGO_TARGET_DIR also printed
296 passed/34 ignored with exit0, but its R321-only named
regression was absent; that green output is NOT verified R321
source regression. Isolated R321 target focused stdout contains
one new named regression passed, 330 filtered; full isolated
parallel suite has no owner-controlled completed receipt.
Previous full R321 four-thread 0xc0000005 remains FAIL.
No GPU scene or playable FPS proof. Public evidence report:
[R323 pipeline and Cargo provenance](R323-GPU-PIPELINE-AND-CARGO-PROVENANCE.md).
Next gate: isolated full R321 test inventory and exit receipt.
Release BLOCKED; ETA UNKNOWN.

R323 (2026-12-04 Asia/Bangkok): continued the same owner-local
GPL Victory PresentX diagnostic branch without compositor changes.
Source commit 68b04865e76d107dd398604ba246f52ea6d2e2c8,
+18 lines in queue.rs. Existing 0x48 stride and bounded Win32
ReadProcessMemory path now sample first and second resource descriptions
in one native Present event. Windows x64 Rust/Cargo 1.100.0 serial
GPU suite fresh after final mutation: 297 passed, 0 failed,
34 ignored; stdout SHA256 6B9A78C00856E77681453F05412A32DC7AD8F2EA135F65D66AD06C4971C57DBD.
Native build exit0, diagnostic runner 22374912 bytes, SHA256
C40FD2DF044FFC5DB3026256FCC5009BC8BC40378578613475BCE5AB435D171A.
Owner hardware RTX4060 bounded title PID12240, start
08:57:59.033Z and end 09:00:02.859Z, cooperative WM_CLOSE accepted,
exit0 and all protected input hashes unchanged. In 38/38 matched
same-frame samples, selected first plane has Texture2D 1920x1080,
second plane Texture2D 3840x2160, both DXGI RGBA8 format28.
38/38 opaque resource identities are distinct. All 12 selected-source
captures share SHA 1D732A97...; decoded 960x540 frame512 has 0 of
518400 nonblack RGB pixels. The captures are NOT the plane[1] pixels
nor necessarily the swapchain backbuffer. 24 private-memory samples,
peak 5926326272 bytes and steady delta -6389760 bytes over seconds
21..116. No indefinite stability, scene rendering or FPS proof.
R321 concurrent test 0xC0000005 remains unresolved. Public main
continues original neptune-pe; release BLOCKED and ETA UNKNOWN.
Original GPL source and GAME remain local. See
[R323 bounded native evidence](R323-OWNER-PAIRED-PRESENT-RESOURCE-SHAPES.md).
Next: correlate Present resource identities with last observed
same-frame render-target writer before any plane selection change.

R322 (2026-12-04 Asia/Bangkok): continued the same owner-local
original GPL Victory source, not a rewrite. Source commit
455d06f108e33685f09bc2dbb825ec8f76c1d40a. Non-allocating
Win32 ReadProcessMemory inspector verified the second Present plane
resource object vtable and returned ResourceDesc shape 3 / 3840 /
2160 / DXGI format 28 for **38/38** sampled actual title Present events.
Native Windows x64 RTX 4060 build exit0 and runner SHA256
4BF40FB7D891187FC2B8A5DF2B139966388177D1E94168D72FC0552E7F6A534B.
Focused GPU regression 1/1 PASS; recorded full serial GPU suite
297 passed / 0 failed / 34 ignored. Owner title PID2968 ran
08:35:20.938–08:37:24.646 UTC, accepted WM_CLOSE, exited0,
protected inputs hash unchanged. Twenty-four private-memory samples,
observed peak 5941047296 bytes, second21-to-second116 delta -6258688;
this does NOT establish indefinite stability or leak freedom.
Twelve pre-Present selected-source capture PNGs had identical SHA;
decoded 960x540 frame512 contained 0 nonblack RGB pixels of 518400.
These are NOT plane[1] pixel captures, gameplay, or FPS evidence.
R321 concurrency crash is unresolved. Public main remains neptune-pe,
release BLOCKED and playable ETA UNKNOWN. Isolated GPL source and
owner game bytes are unpublished. Exact commands, hashes and rollback:
[R322 owner-native evidence](R322-OWNER-SECOND-PLANE-RESOURCE-DESC.md).
Next: correlate first/second Present resource IDs and descriptions
with prior render-target writers without changing composition.

R321 (2026-12-04 Asia/Bangkok): investigation of a second
guest PresentX plane, without new GPU copies or resource transitions.
Owner-local original GPL-derived Victory source branch
investigation/r321-present-plane-metadata-20261204,
initial commit a928071c and ABI correction b6dec653.
The first implementation indexed 24-byte plane prefixes at an
incorrect stride. Independent local source comparisons of
VIctory-NVIDIA, foxhound and ReVIctory identified the 72-byte
retail PresentX descriptor. Corrected source uses existing
checked guest reads and a fixed 72-byte layout assertion;
the original compositor still selects plane[0].
Native Windows focused 1/1 PASS; full serial 297/0/34 ignored
PASS. Full four-thread GPU suite terminated abnormally with
0xC0000005 STATUS_ACCESS_VIOLATION, no completed test summary.
Cause UNKNOWN; no R321 native title run or second-plane pixel
evidence. Public neptune-pe production remains BLOCKED.
[Source hashes and commands](R321-SECOND-PRESENT-PLANE-RETAIL-ABI.md).
Next: reproduce the crash on unchanged R319 baseline before
running new diagnostics against the title. Playable ETA UNKNOWN.

R317 (2026-12-04 Asia/Bangkok): test-first owner-native
PresentX second-plane ABI fix on isolated legacy GPL Victory branch
investigation/r315-plane-identity-20261204.
Full record stride x64 0x48, local scalar prefix 0x18.
RED fixture 0xA5A5A5A5A5A5A5A5 read instead of token 20,
exit101; commit bed91557. Corrected stride commit 10b188e3.
GREEN focused native Windows 1/1; full GPU 296/0/34 ignored;
native build exit0, binary SHA256 82185021209065621857B77181218E208B0204B8E13BCCD2AE4D114B9E3B4226.
Owner Windows x64 RTX4060 GAME process PID12820 bounded ~53s,
WM_CLOSE accepted exit0. 37/37 second-plane count=1 with
ReadableResource, first/second opaque IDs differ 37/37;
no raw addresses published. Private owner log SHA256
A345F4D44607707C536EFCBDA3461F03777C7499022352AB3F6E44288D550B03.
Original game hash unchanged. Scene color / gameplay / FPS
UNKNOWN or NOT TESTED. No public-main Victory source integration.
Current-main remains neptune-pe. Release BLOCKED; ETA UNKNOWN.
Additional exact-source 120-second owner run PID19840: cooperative exit0, 38/38 second-plane readable resource with distinct first-plane ID, 24 private-byte samples, peak 5956923392, 20 steady samples delta -6750208 bytes. No gameplay/FPS or indefinite stability proof. Private stderr SHA256 C0693FDB271127EF8CBBD5EB177F56EE3CCCCCD4DB15A522797705AA2CF22651.
Complete evidence docs/R317-OWNER-SECOND-PLANE-ABI-STRIDE.md.
Next: non-allocating host metadata probe for plane[1].

R320 (2026-12-04 Asia/Bangkok): original GPL Victory WARP
heap lifetime and decommit test executed on owner Windows x64,
isolated branch investigation/r319-warp-rig-lifetime-20261204,
test-first commit a871d8d6 and drop-command-rig commit 3a17fd39.
Original inplace.rs source SHA 60D00043... . A held
D3D12 heap MUST reject decommit with Win32 error 87.
After dropping GPU queue/list/fence rig and placed resource,
decommit must succeed or log last Win32 error.
Owner native focused WARP PASS 1/1, exit0, stdout SHA
6DE1A1C4221D9192464B208FF6F16ECD954F2E53A8113011C0E88A83B92A7236.
Native full GPU serial PASS 296/0/34 ignored, stdout SHA
6BC86161A64D4404D76D24686BA39756EEB77F6B39ED9E0694E2CF847F765B21;
full GPU four-thread PASS 296/0/34 ignored, stdout SHA
ED5FE6F3BF6CFFB786F52AA48C7E5E2B73C8786C458FC48801F18A01246B7D00.
Historical R318 default-parallel WARP decommit FAIL is intermittent,
so long-run root-cause closure remains UNKNOWN. This is a test-only
lifetime correction, not a production scene fix. R319's actual
title 124.289s process proof and 12 all-black pre-Present captures
stand separately. Current public main executable remains neptune-pe;
GPU gameplay FAIL, stable release BLOCKED.
Detailed evidence docs/R320-WARP-RIG-LIFETIME-NATIVE-CHECKS.md.
Next: repeated WARP stress plus owner-private plane[1] read-only probe.

R319 (2026-12-04 Asia/Bangkok): owner native game process and
GPU black-frame reproduction using new GPL legacy Victory
diagnostics built at c16a98a4, PE32+ SHA DABE1C26...
Native Win64 build and version smoke PASS, plus signed
owner process_session 5cc71a67... run PID13356
from 07:04:35.113Z to 07:06:39.403Z = 124.289s.
120-second bounded owner workload exited0 via WM_CLOSE
(accepted, verified_stop, no force). All owner input hash
readbacks matched original protected executables and source.
Frames 1,2,4,8,16,32,64,128,256,512,1024,2048 were
captured as GPU pre-Present source PNG; all 12 identical SHA
1D732A97...; independently decoded 960x540 frame512 shows
518400 black and 0 nonblack pixels. Gameplay image FAIL.
24 Win32 private-byte samples, 20 sec21..116 had net
+8339456 bytes; no proven leak absence or gameplay FPS.
Owner-only state/log hashes recorded; no private game data
published. R315 plane[1] content remains UNKNOWN.
Earlier R318 native full GPU suite passed serial 296/0/34
and 4-thread 296/0/34, but original default-parallel
WARP decommit failure is intermittent. New local
test-only WARP commits a871d8d6 (pinning negative control)
and 3a17fd39 (release GPU Rig before decommit) are
NOT TESTED due concurrent owner compilation preflight.
No runtime GPL code integrated into public main.
Production release BLOCKED; ETA UNKNOWN.
Full witness: docs/R319-OWNER-NATIVE-120S-AND-WARP-RIG.md.
Next native gate: exact R319 WARP focused and full regression,
then isolated physical plane[1] readback without guessed switching.

R315 (2026-12-04): live two-plane owner title evidence.
Isolated owner Windows 11 x64 RTX 4060 Victory backend worktree
investigation/r315-plane-identity-20261204 base 8b6bb98f.
Local commits ea0e32a2 (11 scalar RED cases) and 8629e341 (bounded
diagnostics opt-in VICTORY_PLANE_PROBE=1). Windows Rust/Cargo 1.100.0
focused test 1/1 PASS and full --test-threads=1 GPU 295/0/34 ignored.
Diag binary 10967040 bytes SHA256
165820DD559B5FAB947108366E9FA66055F8DC3CA8EB73B610611C3114F32027,
owner --version smoke exit0. Actual title --execute process PID 19156
from GAME SHA E95020B2, owner process_session
167b3e28c3a98c629ec415c2b68cb81be58452ca4bef3de2649a6184059cbc46,
start 2026-12-04T06:39:24Z end 06:40:17Z exit0, time-bound verified
WM_CLOSE, no force. Game, runner, R50 unaffected. Source-bound 37/37
sampled Present calls: planes=2, first_count=1, async=false, first
source opaque identities=2. Private stderr SHA256
7D5522C0F25D5236B13C2001ADCE5125A91A8F25EB3F71C3C19BDB456C2790F5.
Existing queue.rs selects only first plane/first resource; plane[1]
format, count, last writer and intended scene composition UNKNOWN.
11 actual source readback PNG 960x540 all 5702400 RGB pixels black;
this is NOT verified swapchain backbuffer or playable gameplay.
Original WinPS5.1 parser test-first RED receipt 07352103c0adeb0f5d520844,
corrected 1 positive / 8 negatives receipt 4ef35d8be4ae11cc705d375d,
exact owner 37-event replay receipt 32b851a06f6446b55f1a0021.
Signed receipts verified. The legacy Rust RED compile exit was not
verified due to concurrent builds; do not claim one. 37-event parser
does not dereference guest plane[1]. Full proprietary title log stays
owner-private. R318 Map UNKNOWN diagnostics fix and unrelated WARP
parallel failure are separate, not resolved by R315. Gameplay,
renderer FPS and release NOT TESTED/BLOCKED. ETA UNKNOWN.
[Full replay, hashes, risks and rollback](R315-OWNER-DUAL-PLANE-PRESENT-EVIDENCE.md).



R318 (2026-12-04 Asia/Bangkok): local GPL legacy GPU readback
classifier was still returning false when ID3D12Resource::Map failed,
so even after R316 it fabricated a known nonblack sample.
Isolated `investigation/r318-map-unknown-20261204` based on
`8b6bb98f`; TDD test commit `79b7bff1`; code commit `c16a98a4`.
The production `classify_mapped_level(Result<u8,()>) -> Option<bool>`
seam now returns None on Map failure or null mapped pointer, and only
records brightness when a real pixel sample was read.
Windows native focused test 1/1 PASS. The full parallel GPU suite
FAIL 295 passed / 1 failed / 34 ignored in an unrelated WARP in-place
title memory test at inplace.rs:1387: VirtualFree MEM_DECOMMIT
returned zero. The exact WARP test alone PASS 1/1, and a direct
Win32 write-watch allocation/decommit/release control PASS;
the WARP ownership/concurrency problem remains UNKNOWN.
The source test-only RED was a missing helper compilation error,
not a behavioral physical Map fault. No R318 title gameplay run,
correct scene, performance parity or production evidence.
Old main source and GPL restrictions preserved. Release BLOCKED.
[Detailed R318 evidence](R318-GPU-MAP-UNKNOWN-AND-WARP-REGRESSION.md).
Next: isolate WARP decommit failure with single-thread suite and
Win32 last-error evidence. ETA playable UNKNOWN.

R316 (2026-12-04 Asia/Bangkok): local legacy Victory D3D12
diagnostics false-nonblack probe fixed in isolated GPL worktree
`investigation/r313-black-transition-20261204`, head `8b6bb98f`.
Source queue.rs previously interpreted unmeasured `None` as a
verified nonblack previous frame; host.rs:10693 separately converted
absent `probe` into `Some(false)`. Original Win64 Rust TDD
RED exit101 (actual Some(false), expected None), GREEN same test exit0;
full native GPU tests 294 PASS / 0 FAIL / 34 ignored.
Offline diag runner SHA256 8C1F0B5A89DA3569CCA4CDCF7057456E7393E93A5DE170939268748AB0394ACD.
Actual owner Windows native game PID18780: UTC19:53:08–19:54:01,
52.944 seconds, owner-window WM_CLOSE accepted, cooperative exit0,
verified_stop and protected input SHA unchanged. R316 stderr SHA256
E0E1985D7AF74A9362E52281ADF729107AB67ABD332F35E8B85DF296B1CC2E7F
reports 0 misleading black transitions and 11 frame counters.
11 captured GPU present SOURCE PNGs still black; no genuine game
scene output, long-session new-binary stability or gameplay proven.
Older R313 seven-minute run had 132 warnings but different settings,
so don't call it a controlled head-to-head speed or quality improvement.
Residual capture::black Map failure => false still requires own
negative test. Public main retains original `neptune-pe` and does not
yet integrate GPL Victory runtime. No game bytes or private artifacts
published. Source file-size policy host.rs 524237 <= 524288.
[R316 source and owner evidence](R316-OWNER-UNKNOWN-GPU-PROBE-FIX.md).
ETA UNKNOWN.

R314 (2026-12-04): source-provenance correction.
Owner legacy host.rs SHA256
3EC859FD57C9B29C98716B30C9289B631F5E22E2EF157C9FC6BDD340CA1936D0:
Host::present(texture) transitions source texture -> COPY_SOURCE, calls
CopyResource(&back,texture), then capture::read_back(...,texture),
executes list, saves PNG from SOURCE texture, then calls DXGI Present.
Owner capture.rs SHA256
5F46043F52CAC42D07B682676B170BE9A45394ACBD35B551D46DA3AB12E307A4
confirms CopyTextureRegion uses texture pointer, NOT swapchain back.
Thus the R313 black frame2367 PNG is an observed black guest
PRESENT SOURCE TEXTURE/readback rather than verified black swapchain.
Next: correlate selected present source identity with prior RGBA8 RT
pass writers; gameplay and title renderer FPS NOT TESTED.
[Call chain, uncertainty, rollback](R314-PRESENT-SOURCE-TEXTURE-PROVENANCE.md).

R313 (2026-12-04): actual owner-native authorized legacy Victory
--execute title on RTX4060. Existing stage snapshot and final GPU
readback enabled in ONE process, same frame 2367; natural exit0
PID3944, start19:18:37 UTC, end19:22:56 UTC and verified process stop.
Original source a4d6749a, runner SHA F3FC34D6, game SHA E95020B2
unchanged. Shot done + info ended complete, 21 stage PNG:
12 nonblack, 9 black; 2 RGBA8 render-target-to-copy-source
1280x720 images each 921600/921600 nonblack pixels.
Same-frame final GPU frame-2367.png 960x540 entirely black,
SHA256 1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3.
Private snaps.txt SHA256 0BFC67506E4E1ECCBDD58100CCB033002EBFFB8A8FEDBCADC89F7DA7BDE619E4;
snapshot-set digest 4AC62A79452D7E94F153C292BC2B4F102EFCC16BA06A96C15189EEBFF9E4FEDB.
Owner event R312 parser records 6012 rows, 2233 dropped ops,
2010 queued/19 making/203 disabled RT builder/1 refused.
Original strict read-only GDI+ verifier built test-first.
RED receipt 74b20790c535779603ea1f60; initial bad synthetic
fixture failed receipt ef7e28a3d784bb1603d94b6d; corrected
GREEN 1 positive 6 negatives receipt 5667fd42b7ae9c02b6ad08f9;
exact physical replay receipt 2787f6064427545be919a282.
All signed receipts signature-valid. No private images uploaded.
First incorrect composition/descriptor/command UNKNOWN;
gameplay/FPS NOT TESTED, ETA UNKNOWN.
[Source, reproduction, hashes, rollback](R313-OWNER-SAME-FRAME-RT-BACKBUFFER-CONTRAST.md).



R312 (2026-12-04): authorized original Victory diagnostics ran owner GAME
twice under pinned source a4d6749a and runner SHA F3FC34D6.
R310 cold-cache frame2880 shot complete (done) 30 actual target PNG:
20 nonblack, 10 black, one 1280x720 target 495841 nonblack pixels.
R310 owner-private 6265-event SHA256
88FD8A2DE481479FFBEA5DBF05FB9073C3DE54F2A54332CD267A966ED33C6B12;
3917 dropped operations; queued 3699, builder claimed 74,
RT builder disabled 143, refused 1; first dropped event index69.
R311 isolated copy of 850 source-cache files, 183358120 logical bytes,
hash-verified. Title naturally exited0 but shot-2431 lacked done and
info.txt (partial); 9172 logged events and 4727 dropped, so the warm
vs cold test cannot prove performance. Both title processes natural
exit0 and unchanged source, game, runner hashes. Test-first R312 RED
receipt 305d99901410cb9a22599aba, initial failed negative
12ec7002edc6a947bc30b6e8, corrected PowerShell input generator,
GREEN receipt 7acce94c7cef3350a627edd6. Exact owner R310/R311
events replays receipts d7602ac1945b90c3dbb8ba83 and
eaa78d9342f7f53f416c69f3, signed and verified.
CI tests synthetic only; no shader addresses, private events or game
data published. First scene-critical missing GPU op UNKNOWN.
[Repro, hashes, permissions, rollback](R312-OWNER-PIPELINE-SHOT-DROP-EVIDENCE.md).
ETA UNKNOWN.



R309 (2026-12-04): owner-native legacy Victory diagnostics source a4d6749a
ran the title with --execute and created fourteen GPU readback frame PNGs at
960x540, sampled at powers of two through frame 8192. All fourteen owner
private PNGs share SHA256
1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3.
The original SHA-pinned WinPS5.1 native pixel verifier passed test-first
RED, two positive and five negative controls, and exact actual owner replay.
7,257,600 opaque RGB-black pixels, zero nonblack pixels. Three native signed
receipts verified: RED 67f6bcbb30f03379642e65f9, GREEN
0fcf492f5369b3d797837952, physical replay 70b55adcd1c271fd5d3b30e3.
Source capture.rs uses D3D12 CopyTextureRegion into READBACK buffer.
GPU path black is observed; root cause and first divergent draw/pass UNKNOWN.
Gameplay, scene parity and renderer FPS NOT TESTED. Existing legacy
VICTORY_SHOT should record next render-target stage snapshots.
[Evidence and rollback](R309-OWNER-GPU-READBACK-BLACK-PNG.md).
ETA UNKNOWN.




R308 (2026-12-04 Asia/Bangkok):
Separate legacy Victory `diagnostics` build from exact source a4d6749a
replayed via offline Cargo diag (hash 125E5129...6F35AB1) using C: target
to preserve D:. Owner native title process PID2292 exited naturally 0 in
28.201s without protected game/runner mutation; 10 full-frame pre-Present
GPU source texture PNGs captured through existing capture.rs/host.rs.
All 960x540 PNGs were byte-identical (SHA 1D732A97...DE7FA3).
Original SHA-pinned WinPS5.1 full-frame verifier decoded frame256:
518400 black / 0 nonblack. Local synthetic 2 positives/2 negatives PASS,
actual replay PASS and forged-hash rejection exit1 observed. Source GPU
host draw path ran; indexed textures waiting for memory were reported.
Root cause of black source remains UNKNOWN: target/PSO/binding/residency/
fence versus legitimately black input not isolated. No title content
published; no gameplay proof, no sustained soak, no FPS figure. Next:
bounded correlation of first texture writer to Present source,
without a new rendering framework. ETA UNKNOWN.
[R308 evidence](R308-PREPRESENT-GPU-BLACK-SOURCE.md).

R307 (2026-12-04 Asia/Bangkok):
Already-running owner native legacy Victory process PID 3252, binary SHA256
DE460C1F561D644FC45B01C5AE356B641CC1A2A3E01332A27589B588AC2709C3,
had --execute and an owned window. Existing owner-only PresentMon CSV SHA256
9BEC8007A45366F7658528EF1FA95CB0CC829578283A6C14DA242C73C2B6D19B
contains 357 DXGI Present intervals: mean 33.332 ms, p50 33.331 ms,
p95 33.877 ms, p99 34.433 ms, reciprocal mean 30.001 Hz. Owner-private
120 process samples spanned 119.984 seconds. Two nonforeground PrintWindow
captures had zero changing non-HUD pixels; black-frame root cause UNKNOWN.
An original SHA-pinned read-only WinPS5.1 parser passed 1 positive,
9 negatives, actual CSV replay and forged-hash rejection; three signed
execution receipts verified. CI tests synthetic data only. No actual title
launch, game data modification, scene frame, native gameplay FPS or
playable evidence is claimed in this R307 work. Main remains small neptune-pe.
[R307 source/evidence](R307-NATIVE-PRESENTMON-SOAK.md).
ETA UNKNOWN.

R307 owner title process lifecycle continuation:
Original R304 owner SHA-pinned launcher invoked under active
DEADBYTE powershell process profile max_args=1 using one -Command argv;
PID3252 ran from UTC 18:07:00.2767765 to 18:19:53.2464141,
772.970 seconds, natural exit0, no forced termination. Host queue
log counted nonzero draw/dispatch activity; owner 120s CSV private
bytes +90112B. Intel PresentMon 12s median present cadence 30.002Hz.
Independent native pixel differential observed exactly 1718874
non-HUD black pixels in each of two offscreen PrintWindow captures,
0 changed; PrintWindow cannot prove actual D3D12 target color.
Test-first RED exit1 receipt 38e586092fb710f2557b7a46; GREEN
2 positive/8 negative WinPS5.1 exit0 receipt
9f8430ee728bf7cb7a1c3830; exact SHA-pinned owner PresentMon
CSV replay receipt 0a1a416fd7db1aa287c3eee9. Receipts verified.
No private artifacts in Git.
[Owner native boot, source, hashes, rollback](R307-OWNER-NATIVE-TITLE-PRESENT-EVIDENCE.md).
Next: compile existing diagnostics feature separately and capture
first actual GPU pre-Present render-target content. Gameplay NOT TESTED,
completion ETA UNKNOWN.

R306 (2026-12-04 Asia/Bangkok):
Owner native Windows test-first RED exit 101 proved an R240/R254 GPU
receipt accepted a complete synthetic success record plus fatal native
adapter-missing, device-LUID-mismatch or invalid-mode markers.
Exact original source at tests/r240-d3d12-lifetime.cpp exits 34, 37 and 2.
Original two-file fix rejects those tokens and preserves a benign
selftest control. Owner GREEN: GPU suite 14 PASS / 1 ignored; full
workspace 263 PASS / 0 FAIL / 5 ignored; fmt, strict Clippy, native
build and source policy PASS. Raw stdout SHA and repro commands in
[R306 evidence](R306-FATAL-GPU-RECEIPT-MARKERS.md). Normal merge of
R305 main 1f3c5f35 into the R306 branch; no force-push and no GAME changes.
Title GPU submission/Present NOT TESTED; playable ETA UNKNOWN.
R305 (2026-12-03 UTC / 2026-12-04 Asia/Bangkok):
Legacy host.rs at source a4d6749a has PORTABLE_VIEWS 1000000,
DYNAMIC 262144 and null slot 999999; therefore the actual
title-visible capacity is only 737855 slots (indices 0..737854).
Existing HostHeap::mirror warns with index/count/for_draw when an
out-of-bounds slot produces a new highest index.
Original read-only, SHA-pinned R305 parser implemented test-first.
Owner WinPS5.1 RED exit1 receipt 8636d72da6924756538173aa;
GREEN 2 positives + 9 negatives PASS receipt b95ec93bd5b5434f7ee4e97e.
Exact historical title stderr SHA256
6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D
parsed PASS, zero out-of-bounds mirror warning, verdict UNKNOWN for first
actual bind/draw access; receipt d646057135b2bc5cdd9b7414. All three
receipts signature_valid=true. No game was launched this session:
process_session twice denied start ("process arguments exceed profile
bounds"), no bypass. Source/game/R50 untouched.
[Evidence and rollback](R305-DESCRIPTOR-MIRROR-FIRST-USE.md).
Title playable ETA UNKNOWN; first GPU queue submission/Present still BLOCKED.


R303 CI regression (2026-12-03): PR-head hosted Windows job 144116662175 caught MSVC C4127 constant expression, while owner local compiler did not. Portable C ABI check now uses volatile expected values and preserves /W4 /WX without disabling C4127. Latest original source SHA256 5E3896057ACD698D60101BDCF143F90307B6CC593F4E9FD4F8846B4E99FCAD36, updated script SHA256 62319F94B29286772F3BC926A893AE1936391CD12F77DE3C8647CA12087D9189. Owner rerun exit0, native exe 0283CB4AEC24D537956DB053330193EB777FFA724956A9FA386D8D43051AA14B, signed receipt d31809938a8b67fe99225ddb verified. Six GPU API HRESULTs unchanged. Post-merge run 47069095945 completed SUCCESS on exact main 42dca5a9, both required jobs SUCCESS; black frame remains UNKNOWN.\n\nR303 (2026-12-03): original native C / Direct3D12 owner physical
RTX 4060 descriptor heap admission. Owner Windows 11 Pro build 26300,
GPU PCI vendor 10DE device 2882, driver 32.0.16.2101, binding Tier 3.
C source SHA256 5E3896057ACD698D60101BDCF143F90307B6CC593F4E9FD4F8846B4E99FCAD36.
First C toolchain attempt failed compile (C2220/C4005, SDK C4201,
library parameters used as sources). Script corrected to compile /c
then link, with SDK-only warning suppression; owner native test exit0,
signed coding receipt 7c413ad81ca37f341bc17e63 verified.
Physical D3D12 shader-visible CBV/SRV/UAV heap: 999999 and 1000000
SUCCESS 0x00000000. 1000001, 1245184, 1507328, 2097152
FAIL 0x80070057. Source unchanged; no guest executable or GPU command
submitted; temp objects removed. Proves host capacity warning, not
root cause of black frame. Required Windows CI performs only native
ABI selftest / invalid argument rejection; not physical adapter run.
[Evidence and rollback](R303-PHYSICAL-D3D12-DESCRIPTOR-LIMIT.md).
Next: capture first actual GPU descriptor read/submission/Present.
Estimated gameplay date UNKNOWN.


R303 PSO call high-water (2026-12-03): original R302
warning parser preserves per-slot atomic call-counter maxima.
Owner-private R297 24,888-byte stderr SHA-256
6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D.
29 sampled PSO WARN rows but at least 16,384 method
calls at 0x1c8 and 2,048 at 0x218. WinPS5.1
RED exit1 (missing field), GREEN synthetic with
out-of-order values and seven negative controls,
owner exact SHA-pinned log replay exit0.
Receipts independently verified signature_valid=true.
No new host DXGI Present or title game FPS proven;
R50, GAME, ref and dev unmodified.
[Evidence, reproduction, rollback](R303-PSO-CALL-HIGHWATER.md).

R302 PSO-slot invariant (2026-12-03): original R302 first-hop
warning classifier previously admitted slot=0x3f8 although
historical device.rs has only unknown_pipeline at 0x1c8/0x218.
Owner Windows PowerShell 5.1 test-first RED exit1:
R302_BAD_TRACE_ACCEPTED index=1. Source guard GREEN: native
synthetic seven negatives PASS, unchanged private SHA256-bound
owner 51-warning replay PASS. CI marker now requires seven.
No title runtime code altered, no new video frame or gameplay,
black-screen cause UNKNOWN, ETA UNKNOWN.
[Exact owner test, provenance, rollback](R302-PSO-SLOT-INVARIANT.md).

R302 (2026-12-03): exact owner native black-frame warning triage.
Owner previous R301 guest --execute physical process survived 206.129s
but displayed no changing non-HUD pixels. It is no longer running.
Original R297 stderr SHA256
6B2F0528330DDAA184836DCB4882C12377502C9500004BC4008CF6AF7DB3CC6D
was read-only classified via test-first PowerShell 5.1 parser:
RED 31c20e1 exit1 missing classifier; GREEN 4e43791 exit0
synthetic positive and six negatives, actual log exit0.
51 warnings: pipeline 29 (0x1c8 / 0x218), descriptor cap 1
(request 1245184 / host 1000000), missing BCPack 1,
texture reupload 14, host policy 2, CPU fallback 4.
First observed warning UTC 2026-12-02T23:01:24.309931Z.
New physical RTX 4060 descriptor admission probe BLOCKED by MSVC
C1060 before executing GPU code; memory observations do not prove
system-wide RAM exhaustion. Black-frame root cause UNKNOWN.
Current-main guest runtime, real FPS and gameplay NOT TESTED.
No calendar completion ETA, no unauthorized BCPack tables.
[Evidence and rollback](R302-OWNER-FIRST-HOP-WARNING-CLASSIFICATION.md).


R299 (2026-12-03): exact parsed-byte identity for owner bind-only
evidence. Test-first RED d67acb4 on owner WinPS5.1 exit1
(Assert-R299PinnedBytes absent). Fix 0a37395 owner GREEN exit0
on SHA256 586C9DD1DA63EAB9FB0BFBD1564BFB9F808BC7DC53FD1C53DBA07A8D4C2DEB7A.
Eight synthetic negatives total and existing positive PASS.
Original owner-private transcript SHA256 71074FA22BA2237D53DC28C503E8028E8127CD821D14F709EF90D06D57CA62D4
classified PASS after fix, 5 images / 134 HLE / 718 host /
72 title / 0 missing. Fresh owner title bind-only replay exit0,
unmodified runner and title SHA256. Process session refused local_d
and projects roots; no guest execution. GAME boot BLOCKED; FPS,
gameplay and long title soak NOT TESTED. Final PR-head hosted CI
required before merge. No calendar ETA supported.
[Evidence](R299-PARSED-BIND-BYTE-IDENTITY.md).

R298 (2026-12-03): owner Windows native full legacy loader bind.
Clean historical source HEAD a4d6749a, Rust 1.100, offline release build
PASS; 9,110,016-byte victory.exe SHA256 DE460C1F561D644F...
Owner-local bind-only GAME run exited 0 and retained title SHA256.
Five images: 134 HLE / 718 host / 72 title / zero missing bindings.
Private bind log hash 71074FA22BA2237D53DC28C503E8028E8127CD821D14F709EF90D06D57CA62D4.
R298 original read-only transcript verifier: owner synthetic six negatives
PASS, owner real transcript readback PASS. Hosted exact-HEAD CI required.
Guest code has NOT run during this R298 work. Host kill-on-close job and
changing Desktop foreground blocked a safe unrestricted long-soak launch.
Historic 9-crate source retains GPL/BCPack provenance limitations; not
merged wholesale into minimal main. Title gameplay/soak NOT TESTED;
production completion UNKNOWN.
[Evidence, reproduction and rollback](R298-LEGACY-LOADER-BIND-EVIDENCE.md).

Calendar deadline: UNKNOWN. No gameplay ETA is supported by current evidence.

R301 (2026-12-03): independent owner live native Victory execution.
Actual `victory.exe` PID 16160 launched through guarded interactive
desktop from SHA-pinned original 9-crate legacy build. Native PowerShell
preflight PASS, owner receipt a6087fbcc74db2e23e6a89d2. Process samples
20/20 ALIVE spanning 206.129 seconds; owner private CSV SHA256
A5C8F502F0314ECF0EDC7BCEE8C4B8D8435E7E6EF1B946E0FD9A703E8A3499D2.
Two owner-only physical window client captures 118.662 seconds apart
had unchanged BLACK visual area: 0 RGB changes in 1,718,874 sampled
full-resolution pixels outside a 480x180 HUD mask. The HUD claimed
30 FPS but no independently verified gameplay FPS exists.
Actual process survival PASS, visible game-scene progression FAIL,
guest RIP and causal D3D12/PSO/shader defect UNKNOWN. Live stdout/stderr
gateway refused reads; no permissions bypassed. No proprietary imagery
uploaded. Main remains a small experimental neptune-pe; legacy source
not wholesale imported. Production ETA UNKNOWN.
[Full exact-boundary evidence](R301-OWNER-PHYSICAL-BLACK-FRAME.md).

R300 (2026-12-03): owner-safe Windows process observation.
Test-first RED missing observer. PS5.1 native integration GREEN:
five 1-second samples from the actual PowerShell test process and
six negative cases rejected, owner signed receipt e0bf079b4819bc51ff2e50f6.
R297 exact title/binary SHA + AST + disk + no-running-process
preflight PASS, receipt c7b7bb8d9c3e7aabf34f862c.
Two external Victory PIDs were observed but vanished before process
internals were captured. Desktop Win+R was injected; command text was
denied by foreground/pixel guard, no game launched by this work.
R299 generated Cargo build scratch was already absent at cleanup
attempt; no deletion is claimed. Hosted R300 selftest CI required.
Title gameplay / FPS / 120-second game soak NOT TESTED.
ETA UNKNOWN.
[Original source, evidence, rollback](R300-OWNER-PROCESS-SOAK.md).

R298 (2026-12-03): DXIL expected-failure host parity.
Owner Windows PowerShell 5.1 pre-fix observed R271 regression exit1 at
expected-invalid-HLSL child stderr, test line167. Earlier cache hit/miss,
digest corruption, DXBC span and invalidation markers passed; scratch
cleanup passed. Scoped expected-failure output/exit capture and a new
Windows PS5.1 CI job step added alongside pwsh 7, without touching
shader compiler or DXIL format. RED owner receipt b5a5d4102de69a3c2ff846ea.
Hosted exact-head CI and post-fix PS5.1 replay: NOT TESTED at authoring.
Title execution and shader precompile: BLOCKED/NOT TESTED. ETA UNKNOWN.
[Evidence and rollback](R298-PS51-DXIL-NEGATIVE-CAPTURE.md).

R297-GPU (2026-12-03): owner native D3D12/R235 verified replay.
Exact source 4d96dc76; RTX 4060 10de:2882; Rust 1.100.0.
Owner fresh Rust full suite 262 pass / 0 fail / 5 ignored.
R240 physical D3D12 fixture: 4 completed copy/fence/readback
iterations, 16,384 exact bytes, 18 DXGI same-process observations.
Owner-only event trace 4,958 bytes / SHA256 F5735A6CCF00EA0D...
replayed through R256 -> existing R235 BudgetQueue: 1 pass,
planned bytes high-water 196,608, no remaining reservations.
The narrow replay tool requires exact source HEAD, exact trace
hash, clean source checkout and bounded evidence outside repository.
Its CI negative controls cover six malicious/invalid inputs.
No title code or console shader invoked. GAME boot BLOCKED;
real frame timing/FPS/title soak NOT TESTED; production ETA UNKNOWN.
[Evidence and replay procedure](R297-GPU-LEDGER-REPLAY.md).


R297 (2026-12-03): owner admission runner integrity, native Windows.
Exact original SHA-256 main 4d96dc7 built on owner Windows with Rust 1.100;
a stale local R272 CLI lacked coverage, proving the first tool failure was
a revision mismatch rather than a PE parser failure.
Fresh read-only GAME gate: 68 modules / 587 imports, 5 reviewed and 582
unresolved. First gap module1/thunk4, host provider/export present,
guest ABI and bindings zero. Unsupported title rejected before execution.
RED 274dbb6: self-mutating synthetic runner still printed PASS (exit0).
GREEN c756a41: rehash after last probe; title and runner mutants fail
closed. Owner positive source-pinned title/runner SHA unchanged; five
metadata probes exit0. Full offline cargo tests, Clippy, Rustfmt and
source-policy SelfTest/RepoRoot PASS on owner exact-main checkout.
PR final-head hosted Windows CI required. Neither game boot nor title
long-session soak took place; gameplay/FPS NOT TESTED.
ETA UNKNOWN. [Local receipts and rollback](R297-OWNER-RUNNER-INTEGRITY.md).

R296 (2026-12-03): exact Win64 HANDLE -> DWORD import prototype.
R290's original byte-verified synthetic Win64 IAT already forwards
GetCurrentProcess() into GetProcessId(HANDLE) with a pinned kernel32
provider, but R253 audit lacked a distinct HANDLE-argument contract.
Recognize ONLY case-sensitive GetProcessId under exact kernel32.dll.
Test-first 0965acd9, Rustfmt 43cb0ca8, hosted RED 46973960066
(E0609 missing metadata counter in 3 test sites). Implementation
d03e23ff and 2931133a plus synthetic negative fixtures.
Require hosted exact-final-head Windows CI before integration.
No guest IAT bound, no arbitrary GAME execution, no claimed FPS.
Actual GAME boot BLOCKED; gameplay/title long soak NOT TESTED.
ETA UNKNOWN. [Repro and rollback](R296-HANDLE-TO-PID-IMPORT-CONTRACT.md).

R294 (2026-12-03): FPSBox absolute timestamp admission, original Rust.
First clock stamp primes without recording a frame. Equal/backward
stamps and intervals >u32::MAX are rejected without clock or ring
mutation. Explicit reset clears both. Three tests added first.
No physical Present hook, title execution, gameplay FPS, or title soak.
CI exact-head checks required; GAME boot BLOCKED; ETA UNKNOWN.
[Proof boundary](R294-PRESENT-TIMESTAMP-GATE.md).


R293 (2026-12-03): Win64 exception unwind evidence correction.
Original 21-byte synthetic import caller epilog +16; R251/R259
two-call epilog +36; R290 process-handle epilog +31; distinct dual
55-byte caller epilog +50. Previously the non-Dual branch checked
+16 for every variant and reported epilog=true despite +16 being
body for two-call variants. Add exact machine-tail gate and actual
RtlVirtualUnwind on the correct tail before reporting epilog proof.
Original synthetic tests include four epilog corruption negatives.
Native hosted exact-head CI is required. Title execution BLOCKED;
gameplay/render/frame timing/soak NOT TESTED. ETA UNKNOWN.
[Analysis and reproduction](R293-WIN64-EPILOG-UNWIND.md).

R293 (2026-12-03): chronological FPSBox graph-data readout.
Original `copy_recent_into` copies the most recent min(count, capacity)
u32 microsecond intervals, oldest-to-newest, by at most two slices.
No heap allocation, sort, guest execution, GPU command or time source.
Tests committed first (pre-fix RED NOT OBSERVED); cases cover empty,
partial, destination sentinel, reset, wrap, and 8449-event oracle.
Exact final-head hosted Windows CI is the admission gate. Graph HUD,
F1 settings, real Present hook and GAME frames NOT TESTED.
Boot BLOCKED; production ETA UNKNOWN.
[Source, verification, rollback](R293-FPSBOX-CHRONOLOGICAL.md).

R292 (2026-12-03): FPSBox telemetry ring experiment. Original
4096-frame fixed u32 ring; zero rejected, no allocations/timer/GPU/title call
in record path. Snapshot computes p50/p95/p99 and slowest-mean
1%/0.1% low. Tests authored before implementation but pre-fix RED execution
was NOT OBSERVED. Exact-HEAD hosted CI required.
Present hook, F1 HUD, native FPS and title soak NOT TESTED.
Title boot BLOCKED. ETA UNKNOWN.
[Commands and scope](R292-FPSBOX-FRAME-TELEMETRY.md).


R288 (2026-12-03): owner-local source-pinned title metadata admission.
Fresh Windows positive script exit 0 with five bounded probes and unchanged
title SHA-256; wrong runner SHA, missing title and reused evidence path
negatives exited 1. Synthetic mid-probe title mutation revealed early PASS
(RED exit1) then rejected it after final-hash ordering fix (GREEN exit0).
Windows CI requires the negative and four source-policy deletion mutants.
Coverage 68 modules / 587 imports / 583 unresolved. First gap module 1,
thunk 1. Host export present; guest ABI verified 0, bound 0, executed 0.
run-verified exit 2. Boot BLOCKED; title gameplay/FPS/soak NOT TESTED.
No game code, leaked GDK or GPL reference code imported.
[Reproduction and rollback](R288-OWNER-TITLE-ADMISSION.md).

R288 (2026-12-03): exactly 120.729 seconds of repeated owner
Windows RTX 4060 physical **synthetic** DXIL compute on clean
main 2fd8cc1. 38/38 sequential probes exit0; each observed
256-word readback scalar oracle and completed GPU fence. Failures=0.
Raw private CSV SHA256:
D1C022B070AE33A71B9777BED97EA89842D4E3BBC4685D7D97570E459CD99E27.
This is NOT frame time, GPU-residency stability or gameplay soak.
Game file SHA256 unchanged; no title code executed.
[R288 receipt](R288-OWNER-PHYSICAL-GPU-SOAK.md).

R289 (2026-12-03): original owner native CLI digest precondition.
The title preflight previously checked game input hash but only printed
the executable hash after success. R289 accepts ExpectedCliSha256,
rejects mismatch before CLI use and detects hash drift before success.
RED exit101 for absent digest gate; GREEN 7/7 title preflight tests.
Owner full Rust suite, Clippy, fmt and source-policy PASS; hosted
exact-head PR CI pending. Title execution BLOCKED.
[Evidence](R289-NATIVE-CLI-DIGEST-GATE.md).

R288 (2026-12-03): owner Windows isolated rebuild and GAME admission.
Old R287 output artifact SHA disagreed with recorded prior SHA; provenance
guard stopped before title inspection. Clean R287 source was rebuilt into
a distinct target directory, exit0, EXE SHA256 892C313D...6B1DBDC8.
Read-only GAME triage: 68 modules, 587 total imports, 583 unresolved,
0 bindings. run-verified exit2, R247_UNSUPPORTED_TITLE_NO_EXECUTION,
GAME hash unchanged. Gameplay/FPS/long title soak still NOT TESTED.
[Evidence and exact reproduction](R288-ISOLATED-TITLE-GATE.md).

R287 (2026-12-03): source-bound native metadata CLI gate.
PR #145 exact head 0dc015fd passed hosted pull_request CI
run 46953723537 (publication-policy and windows-native SUCCESS).
Squash merge 2fd8cc13 confirmed on main by GitHub readback.
No guest execution implied; title boot remains BLOCKED.

## Active engineering gates

| Milestone | Evidence needed | Status |
| --- | --- | --- |
| R286 import scanner | overlapping-IAT negatives, full local and exact PR CI | PASS (merged PR #143) |
| Migrate audited Victory backend | source map, GPL attribution, clean nine-crate integration | BLOCKED |
| First title entry | verified guest service ABI, TLS, unwind and IAT bindings | BLOCKED |
| D3D12x command and residency translation | actual guest-vs-host differential GPU trace | NOT TESTED |
| Title shader translation | authorized shader semantic differential | NOT TESTED |
| First gameplay frame | direct title execution and frame capture receipt | BLOCKED |
| 120-second gameplay soak | frame-time distribution, resource high-water, fault record | NOT TESTED |
| R288 synthetic physical GPU soak | 38 DXIL probes / 120.729 s / GPU oracle/fence / private CSV SHA-256 | PASS (synthetic only) |
| R287 native CLI source-bound CI | actual built native binary and malformed-input negatives | PASS (main Actions 46954361441) |

Release date remains UNKNOWN until title entry and frame evidence exist.
Owner synthetic GPU tests are not title performance evidence.

R286 (2026-12-03): source 9d043bc rejected IAT aliasing after RED exit101;
merge 66989aa integrated R285 main ff950914. Local Rust 231 PASS,
0 FAIL, 5 ignored; fmt, strict Clippy, offline build, source-policy,
shader cache and RTX 4060 synthetic GPU tests PASS. GAME run-verified
exit2 with unchanged SHA-256 and zero gameplay frames. Hosted final-head
CI remains a separate admission gate. [R286](R286-IAT-DISJOINT.md).

R285 (2026-12-03): duplicate and overlapping DXBC cache parts
are no longer admitted using a matching forged digest. RED exit1,
GREEN two negative cases exit0. Local CI source-policy RED before
required marker was added, then SelfTest/RepoRoot PASS with 14
native CI mutants. Hosted R285 exact-HEAD CI NOT TESTED at this
checkpoint. Title boot BLOCKED; gameplay/FPS/soak NOT TESTED.
[R285 evidence](R285-DXBC-OVERLAP.md).
Owner physical R285 replay: native RTX 4060 D3D12 copy/fence/readback
4 x 4096B PASS; DXIL 256-word GPU oracle and fence PASS. Authorized
GAME CLI rejection exit2 with SHA unchanged. Raw private TEMP log
SHA-256 recorded; actual title execution still BLOCKED.
[Owner receipt](R285-OWNER-HARDWARE.md).

R284 (2026-12-03) DXBC part header and payload bounds in original
source-keyed shader cache. RED owner Windows synthetic malformed
part-offset fixture exited1. GREEN 2/2 forged part-offset and
oversized payload negatives passed. Source-policy exact CI
witness RED exit1 before workflow fix; SelfTest/RepoRoot exit0
after fix with 14 R271 negative mutants. Hosted exact-HEAD
CI NOT TESTED until PR run. GAME entry BLOCKED; gameplay,
FPS and title soak NOT TESTED. ETA UNKNOWN.
[R284 evidence](R284-DXBC-PART-BOUNDS.md).

R284 (2026-12-03) bounded read-only module family triage:
Original Rust code commit 0498b55 extends R283 validated scanner only.
New CLI triage groups Windows host, console HLE and other candidates
without retaining names or binding symbols. TEST-FIRST RED 0/4 exit101,
GREEN 5/5 exit0, incl exact-match negative and late ordinal rejection
without partial stdout. Owner private GAME read-only pass, unchanged
SHA256, no title execution and no gameplay. Compared reference
DexNom/VIctory at 64bd58f (GPL-3.0-or-later). Reference-loader offline
test FAILED exit101 because required hidapi was not in Cargo cache;
no third-party code or separately licensed BCPack table copied.
PR #139 existing branch. Required GitHub PR CI exact HEAD currently
pending/missing; do not assert success or bypass active branch ruleset.
[Technical evidence and rollback](R284-IMPORT-FAMILY-TRIAGE.md).

R283 (2026-12-03) read-only bounded PE import module coverage:
Source branch integration/r283-bounded-import-coverage-20261203 from
exact main 654631d3. Reuses validated scanner, <=256 module descriptors,
<=8192 total symbols. Keeps no private name or guest-derived byte.
Owner RED 0/3 exit101, GREEN 3/3 exit0; late invalid ordinal rejected
without partial stdout. Owner GAME read-only exit0, 35 ms single sample,
68 modules, 587 imports, 4 reviewed, 583 unresolved. Largest missing
module index=4 count=113; next index62=41 and index47=38.
GAME SHA-256 unchanged. Guest binding and entry remain BLOCKED.
Private owner coverage log SHA-256:
0738BC9FF0D43FC9D7E6495316B5C0C1C097FE530F8A50B116D28FF28AB90ABB.
[Source, test and rollback](R283-BOUNDED-IMPORT-COVERAGE.md).

R282 (2026-12-03) exact-main merge and physical repeat:
GitHub PR #133 merged by squash to main commit
654631d3a8a44f6f7a617d22fe7133df08085c9cf723cb7ee1827dfa8450cf39.
Genuine pull_request CI run 46938849742 at head 3f90907:
publication-policy SUCCESS, windows-native SUCCESS. Full raw job log
contained R271 precompile, R259 GPU fixture, R269 GPU fault and native
unwind markers; metadata status appeared late after log completion.
Owner GPU repeat of synthetic R259 on RTX 4060: 24/24 exit0 in 72.427s.
Owner private GPU repeat log SHA-256:
47447DE8A03E92E4CC5577DE9D38B09F9F8CA7FA7B2B9509D3DAD0571D317224.
This is repeated physical process testing, NOT long title soak.
Original GAME boot BLOCKED, gameplay/FPS/title soak NOT TESTED.
BCPack tables in VIctory-NVIDIA carry an explicit non-GPL exception
per its docs/asset-policy.md. No external binaries or tables copied.

R282 (2026-12-03): incorporate concurrently updated main
654631d into existing R281 integration 56e89ab. Main adds
R280 public Win64 CreateThread prototype metadata, no
execution, while the existing feature branch retains R272/R279/R280
DXIL cache safety negatives. Owner new-main synthetic import tests 2/2 and four
negative variants PASS. On clean exact two-parent
commit b40e32d, full Rust 230 PASS/0 FAIL/5 ignored,
fmt/Clippy/build/source-policy PASS; physical RTX4060
D3D12 GPU oracle readback 256/256 PASS. Owner private
GAME first gap module1/thunk1, host export available
but guest ABI/bound/executed 0, run-verified exit2,
title SHA unchanged. Hosted PR HEAD checks still need
fresh verification. Boot BLOCKED, gameplay/FPS/soak
NOT TESTED. ETA UNKNOWN.
[Source merge, test receipts and rollback](R282-MAIN-RECONCILIATION.md).

R281 (2026-12-03): merge latest team PR #137 014c5bdb DXBC
container-size/part-table rejection into R280 existing 5e4e1ad
branch. Original synthetic matching-digest forged-size cache test
RED on old logic and GREEN on bounded fix per team source.
Owner focused negative replay and source-policy PASS.
On exact source merge 716ce4b owner full Rust 228 PASS / 0 FAIL
/ 5 ignored, fmt/strict Clippy/build PASS, RTX4060 native
D3D12 synthetic scalar readback 256/256 PASS. Private title
first-gap host export present, guest ABI/bound/executed 0;
run-verified exit2, GAME source hash unchanged.
Hosted final HEAD PR checks NOT TESTED yet. Title boot
BLOCKED, gameplay/FPS/title soak NOT TESTED.
No ETA. [Exact source and receipt](R281-DXBC-RECONCILIATION.md).

R280 (2026-12-03): exact two-parent integration under development,
R275 44fcf48 + team PR #137 R279 dec5b50. Retains R275 runtime
checkout negative controls and new R272 HLSL preprocessor rejection,
R279 forged DXIL artifact magic rejection, original DXIL cache.
Owner source-policy and cache tests PASS. On exact merge commit
1faa3ba owner full Rust 228 PASS/0 FAIL/5 ignored, strict fmt,
Clippy/build PASS; RTX4060 original synthetic D3D12 256/256
GPU readback PASS. Private GAME SHA unchanged; guest ABI/bound/
executed 0 and two run-verified attempts exited 2. Hosted exact
HEAD CI and PR-context checks remain separate gates NOT TESTED.
Actual GAME boot BLOCKED, gameplay/FPS/title soak NOT TESTED.
Timeline ETA UNKNOWN.
[Source merge evidence](R280-TEAM-RECONCILIATION.md).

R275 (2026-12-03): red/green corrected 8 remaining compile-time
CARGO_MANIFEST_DIR references in native integration tests for
title preflight, title import admission and CLI. Before fix the
same test binary launched from a foreign cwd falsely passed.
Three controlled foreign-cwd negatives now reject; owner source
commit a87f78c clean full regression 228 PASS/0 FAIL/5 ignored,
source-policy/fmt/Clippy/build PASS, RTX4060 native D3D12
synthetic 256/256 readback PASS. Owner GAME read-only probe shows
host export available but guest ABI/bound/executed 0; native
run-verified exit2 twice. Boot BLOCKED, gameplay/FPS/soak
NOT TESTED. PR #131 required CI merge gate BLOCKED and
tracked as issue #136. See
[R275 exact source and red/green evidence](R275-CHECKOUT-ROOT-FORENSICS.md).
Calendar ETA UNKNOWN.

R274 (2026-12-03 Asia/Bangkok) branch reconciled with current main
85d8d45 after R273 manual workflow identity was merged independently.
Two-parent merge 2c092fb preserved all R271 source-keyed DXIL cache code,
the team's original R273 handler/tests, and owner evidence in conflict
documents. Prior branch hosted run 46930201156 completed both jobs
SUCCESS on be559301, not on new R274 head. Re-run exact final source,
then require a PR-head hosted check rollup for integration. GAME title
boot BLOCKED; gameplay/FPS/soak NOT TESTED; calendar ETA UNKNOWN.
[R274 baseline and integration boundary](R274-MAIN-DXIL-RECONCILE.md).

R273 combined owner source b6fc6b4 (2026-12-02):
reconciled team original test-first branch source 1383f30 with
our R271 precompile and R272 exact manual CI evidence. Preserved
both sides of README/timeline and adopted R273 named branch
workflow_dispatch binding instead of the narrower R272 main-only
variant. Team hosted run 46928622342: publication-policy and
windows-native SUCCESS for source 1383f30 only. Combined owner
Windows: full Rust 223 PASS/0 FAIL/5 ignored, R273 four native
integration tests, source-policy/fmt/Clippy/build PASS; physical
RTX 4060 original DXIL 256/256 readback oracle PASS. Combined
GitHub hosted CI still requires exact-SHA execution.
GAME boot remains BLOCKED, gameplay/FPS/title soak NOT TESTED.
[R273 evidence and raw hashes](R273-MANUAL-DISPATCH-IDENTITY.md).

R272 (2026-12-02) exact-main manual CI event identity fix:
manual Actions run 46927167271 on fb2bf70 passed publication-policy
but rejected workflow_dispatch with R231_UNSUPPORTED_CI_EVENT inside
tests/ci-identity.ps1 after exact SHA/Rust checks passed. Added explicit
workflow_dispatch handling bound to refs/heads/main and
NEPTUNEEDER/NEPTUNE. Owner actual native PowerShell tests: manual
positive 1, push unchanged 1, off-main negative 1, foreign-repository
negative 1; synthetic ref/repository mutation 3 rejected. Full local
regression and new exact-head CI still required prior to main merge.
[R272 commands and evidence](R272-MAIN-DISPATCH-IDENTITY.md).
Game title boot BLOCKED, gameplay/FPS/soak NOT TESTED, ETA UNKNOWN.

R273 (2026-12-02) source-bound manual CI dispatch identity.
R271 workflow_dispatch was merged as main fb2bf70dcf83 and manually
triggered GitHub Actions run 46927167271 on that exact main SHA.
publication-policy PASS; windows-native FAIL at tests/ci-identity.ps1
R231_UNSUPPORTED_CI_EVENT immediately after R214 source identity PASS.
The existing CI had no admission branch for a manual workflow event.
Owner Windows test-first RED exit101 on test-only commit 105184f.
Original production fix 9d71ffb accepts hosted workflow_dispatch only
on valid refs/heads/<branch> with exact full/ref-name agreement and
git check-ref-format validation. Preserves R214 SHA/rust/dirty checks,
PR synthetic merge parents, original push event, and unknown-event
fail-closed semantics. GREEN 4/4 focused tests, valid refs=2,
bad refs=5, non-host=1, push regression=1. Full owner Windows
Rustfmt/Clippy/offline tests/build and both source-policy modes PASS.
Hosted CI on the new R273 source remains NOT TESTED until published.
No game boot, rendering, FPS or title soak; all still BLOCKED or
NOT TESTED; calendar ETA UNKNOWN.
[R273 evidence and command reproductions](R273-MANUAL-DISPATCH-IDENTITY.md).

R271 (2026-12-02) exact-main hosted CI replay: after R269 squash
merge afbc0dbe, no automated push workflow run was observed for that
SHA. Exact PR-head CI and fresh owner Windows main tests passed, but
they do not substitute for hosted checks on merged main. The existing
CI workflow now adds workflow_dispatch while preserving unchanged
push/pull_request triggers, both required jobs, source SHA identity
and read-only token permissions. Source-policy rejects an omitted
manual trigger (1 negative); RED repo exit1 then GREEN local selftest,
source-policy, rustfmt, Clippy, full Rust tests and build.
The first exact-main manual dispatch did run but failed at the previously
unsupported R231 CI identity event; see R273 above.
[R271 replay evidence](R271-EXACT-MAIN-CI-REPLAY.md).

R269 (2026-12-02) exact-main native CI source integrity:
Original main 7b7e384b, SHA-256 Git object format. R268 wildcard
accepted invalid cases=100 as cases=10 on owner PowerShell.
TDD source-policy RED exit1, GREEN exact test-name/line check.
Two wrong-count/wildcard negative mutants rejected. Owner Windows
Rustfmt/Clippy/offline full Rust tests/build and both source policy
gates exited 0. The initial combined-source PR passed both hosted
CI jobs. Any rebased head and merged main need their own exact-SHA checks.
Owner GAME read-only evidence: 68 modules, 563 named + 24 ordinal,
584 unresolved; first gap module1/thunk0. run-verified exit2,
guest code executed0, source SHA-256 unchanged. Title boot BLOCKED,
gameplay/FPS/soak NOT TESTED.
[R269 technical evidence](R269-EXACT-NATIVE-CI-WITNESSES.md).

Future acceptance gates (not calendar promises): exact hosted CI on
integrated main; typed first-gap guest ABI and bounded service binding;
controlled loader TLS/exception/thread ownership; physical GPU shader
and command readback parity; then title boot, game frames and title soak.

R271 (2026-12-02) original source-keyed DXIL precompilation:
the R259 Windows compute fixture now consumes a bounded cache keyed
by HLSL SHA-256, installed Windows SDK DXC SHA-256, cs_6_0 and main.
Owner Win64 cache HIT/MISS 2 PASS, corrupt blob/digest and source
mutation 3 PASS, invalid/missing/oversized/outside-TEMP 4 rejected.
Both cold and warm RTX 4060 D3D12 compute runs matched 256-word
scalar oracle and released original owned scratch. Full Rust suite
219 PASS, 0 FAIL, 5 ignored; build/fmt/Clippy PASS, required CI
source-policy 10 mutation negatives PASS. This does NOT persist a GPU
PSO or support title shaders. GAME read-only probe: KERNEL32 host
export present, guest ABI/bound/executed 0; run-verified exit2;
GAME SHA-256 unchanged. Title boot/release BLOCKED; gameplay/FPS/title
long soak NOT TESTED. [R271 raw receipt and rollback](R271-DXIL-PRECOMPILE-CACHE.md).
Calendar ETA stays UNKNOWN until actual title admission and measured
frame stream exist.

R270 (2026-12-02) owner RTX 4060 synthetic GPU evidence readback.
After R269's parser fix, R240 native D3D12 -ProbeHardware exit0:
adapter 10de:2882, 4 x 4096-byte buffer copies, 16384 bytes total,
native script scratch cleaned. The 4958-byte private raw log SHA-256
77BA739960D23F0E4319115BF9B517D01428AE6E71E5EFD94D0D7EBDA548BB52
was replayed through R256/R235: 1/1 PASS, jobs=4, planned
high-water=196608 bytes. Documentation only; no new guest execution,
FPS measurement or gameplay. Title boot/release still BLOCKED.
[Private-log identity and replay commands](R269-GPU-FAULT-WITNESS.md).

R269 (2026-12-02) CPU/ABI milestone: from `main` 7b7e384, compose
the unchanged R268 fixed 38-byte six-arg PE32+ IAT caller with the R266
owned Win32 CreateThread lifecycle using one bounded private provider.
Owner Windows 4 exact native result cases, 15 negative inputs/PE mutants,
32 callback+handle+unwind lifetimes PASS. Full Rust 218 PASS, 0 FAIL,
5 IGNORED. Rustfmt, strict Clippy, offline build and source-policy PASS.
Required native CI step rejects 8 missing/disabled/mutated commands.
Actual owner GAME remains fail-closed: host export present but guest
ABI/bound/executed = 0, run-verified exits 2, file SHA-256 unchanged.
Title boot/release BLOCKED; gameplay/rendering/FPS/title soak NOT TESTED.
[Commands, exact limits, local hashes, rollback](R269-OWNED-THREAD-IAT.md).
Next admission gates have no measured completion estimate; calendar ETA
remains UNKNOWN. No roadmap date implies playable title.

R269 (2026-12-02) original native GPU fault witness verifier fix.
RED demonstrated success marker laundering: known R240 failure text plus
an otherwise valid event stream produced a success GpuReceipt. GREEN
rejected five real R240 source failure tokens at both ends of a valid
transcript (10 negative cases); focused 13 PASS / 1 ignored.
The required native CI command, exact witness and six fail-open mutations
are source-bound. No game execution, GPU rendering or frame observation.
[R269 first-difference and replay commands](R269-GPU-FAULT-WITNESS.md).

R268 (2026-12-02) source-bound six-argument native Win64 synthetic IAT
callback landed on main 7b7e384. This exercises six u64 values and
private code/IAT/unwind ownership. Title entry remains BLOCKED.
[R268 original evidence](R268-SIX-ARG-IAT-BRIDGE.md).

R267 (2026-12-02) exact original main 2033b24f owner Windows acceptance:
205/205 Rust regressions, fmt, strict Clippy, offline build and required
source-policy SelfTest/RepoRoot PASS. GitHub push CI 46910326114 SUCCESS.
RTX 4060 physical synthetic DXIL compute 256/256 readback words and
4 x 4096-byte D3D12 copy/fence readbacks matched. Actual private GAME
read-only first API-set host probe returns provider KERNEL32 export
present, but guest ABI/bind/execute all 0 and run-verified exit 2.
Input hash unchanged, no proprietary content published. Title boot and
release BLOCKED; gameplay/FPS/title long soak NOT TESTED, ETA UNKNOWN.
[R267 exact source, commands, log hashes and limits](R267-EXACT-MAIN-NATIVE-EVIDENCE.md).

R266 (2026-12-02): original Win64 sparse PE fixture page materialization
on top of the already merged R262 layout and R264 private reservation.
Native test RED exit101 E0599 before methods existed. GREEN four tests
validated 192 MiB virtual extent, three 4 KiB committed read-only
pages, exact raw input byte parity with zero-filled tails/BSS,
five malformed input negatives, seven page budget/aliasing negatives,
64 private reserve/copy/release cycles and no guest execution.
Required source-bound Windows CI gate RED exit1 before job; GREEN
with nine deleted/disabled marker/throw/command mutants rejected.
Original R264 mid-batch OS release and full Rust regression PASS.
This is NOT GPU residency or measured physical RAM savings, NOT
native game execution, and NOT proof of FPS/gameplay/title soak.
Title boot BLOCKED, gameplay/FPS/long soak NOT TESTED,
release BLOCKED and calendar ETA UNKNOWN. Preserve team R265,
R264 first-gap one-pass, R50, GAME/ref originals and protected main.
[R266 engineering evidence](R266-SPARSE-RAW-PAGES.md).

R264 (2026-12-02) first unsupported import public Win32 API-set provider:
owner private GAME (120181760 bytes, 68 modules, 563 named, 24 ordinals,
584 unresolved) read-only first gap module1/thunk0; exact public
api-ms-win-core-processthreads-l1-1-0.dll, not l1-1-2. One original
Windows loader probe uses only fixed public API-set versions V110/V112,
LoadLibraryW and GetModuleFileNameW observed provider KERNEL32.DLL, and
GetProcAddress reported exact export name present. R263 two-pass symbol
TOCTOU defect caught by original read-once test and corrected with one
bounded scan. TDD native RED exit101 absent CLI, second RED on double
symbol read, third RED on wrong API-set version, GREEN 5/5 focused
synthetic tests including wrong case, wrong module, unsupported version
and ordinal, malformed late IAT. Full owner Windows Rustfmt/Clippy
-D warnings/offline cargo test/build PASS. Mandatory native Windows CI
step RED absent then GREEN: 10/10 fail-open mutations rejected;
R263 8/8 and R262 9/9 inherited. Owner GAME/CLI hashes unchanged,
verified native GAME admission rejected exit2, guest ABI verified0,
guest bound0, guest executed0. This verifies only host Windows loader
mapping, not Xbox platform ABI or title boot. No imported backend,
GAME bytes or restricted proprietary data. Protected R50 preserved.
Release / title boot BLOCKED; actual gameplay/FPS/title soak NOT TESTED.
GitHub PR/main exact-source CI NOT TESTED at document creation.
Completion date UNKNOWN.
[R264 provenance and exact first difference](R264-FIRST-GAP-APISET.md).


R264 (2026-12-02) original data-only Windows sparse reservation owner
added on top of R262's PE32+ layout planner. Native RED E0432 exit101,
GREEN four integration tests: 192 MiB private virtual address
reservation, 8 KiB selective commit, exact MEM_RESERVE / MEM_COMMIT and
PAGE_READONLY states through VirtualQuery, seven rejected page requests,
five rejected malformed plans/budgets, 32 explicit release cycles.
Private Rust unit test creates Win32 OS-vs-owner state drift after one
commit and confirms a subsequent batch poisons/releases the whole owner.
CI required-step RED -> GREEN, nine skip/throw/marker mutations rejected.
Existing R220 mapper, R233 native entry, R259 DXIL, R260 minidump,
R263 host export, R50 and GAME/ref originals preserved. This is
not a GAME loader, gameplay evidence, GPU residency measurement or
working-set benchmark. Boot BLOCKED, gameplay/FPS/long title soak
NOT TESTED, release BLOCKED, calendar ETA UNKNOWN.
[R264 engineering evidence](R264-SPARSE-VM-OWNERSHIP.md).

R265 (2026-12-02) closes a read-only x64 minidump validation gap: incomplete MINIDUMP_SYSTEM_INFO streams with 2 bytes previously passed the architecture probe and created a FaultReport. Native TDD RED exit101 reproduced the false acceptance. The minimum accepted SystemInfoStream extent now matches its 56-byte layout. Four short-size mutants (0, 1, 2, 55) reject; the exact 56-byte control accepts. Targeted minidump 4/4 PASS, including the native CLI exit2 and empty stdout rejection; owner Windows full Cargo suite exit 0. No dump or owner GAME mutated; this is not a crash-stack fix or gameplay compatibility proof. Current title boot BLOCKED, gameplay/FPS/soak NOT TESTED. [R265 evidence](R265-MINIDUMP-SYSTEM-INFO.md).
R264 (2026-12-02) one-pass validated first-gap host import observation:
the existing R263 host probe rescanned the same unbound PE import table
and compared only module/name/ordinal counts, permitting a mismatched
same-size name observation. Original Windows Read+Seek oracle:
contract scan reads-at-zero=6, old host probe=12, RED exit101;
after private callback in the same validated pass host probe=6,
2/2 focused synthetic tests GREEN and late corrupt IAT still rejected.
Source policy before workflow update failed R211_NATIVE_CI_INCOMPLETE
as required. Existing native R263 CI step now executes R263+R264
tests and rejects missing one-pass / malformed-negative witnesses,
R264 CI mutants 2/2 PASS. No new game execution, no performance
claim and no inherited code imported. GAME boot/production BLOCKED,
gameplay/FPS/soak NOT TESTED, ETA UNKNOWN.
[R264 exact first difference](R264-SINGLE-PASS-IMPORT-OBSERVATION.md).

R263 (2026-12-02) first unsupported game import host-name existence investigation:
reused the bounded R253/R255 import contract to locate first noncandidate
module 1 / thunk 0 in a public process/threads API-set on the owner's
120181760-byte GAME (68 descriptors, 563 names, 24 ordinals, 584 unrecognized).
Test-first native RED exit101 absent CLI, GREEN 3 original synthetic
contract tests and 18/18 full import-contract regressions; one pinned,
already-loaded kernel32 GetProcAddress checks name *presence only*.
Owner read-only result R263_KERNEL32_NAME_PRESENT=1, R263_GUEST_BOUND=0,
R263_GUEST_EXECUTED=0, R263_BOOT_GATE=BLOCKED; owner GAME/CLI hashes unchanged
and guest admission exit2. No inferred Xbox ABI, API-set provider binding,
guest import execution or game frame. Windows native CI source gate
RED absent step -> GREEN eight fail-closed mutants plus preserved R260/R261
regressions. Full Windows Rust/fmt/Clippy/build and exact GitHub PR/main CI
must be checked separately after this documentation snapshot. Preserves
R259 DXIL/R260 minidump/R261 GPU work and R50; source provenance release
BLOCKED; gameplay/FPS/title soak NOT TESTED; completion ETA UNKNOWN.
[R263 exact technical evidence](R263-HOST-EXPORT-NAME-PRESENCE.md).


R262 (2026-12-02) original PE32+ sparse virtual image layout inspection, not an executable loader. The old R220 16 MiB synthetic image mapper is untouched. R262 validates virtual/raw section spans and overlaps, header/file alignment, bounds, disjoint ownership and checked byte accounting via existing inspect_reader without reading any raw section content or allocating guest SizeOfImage. Native RED CLI absent exit 101 with 0/2; GREEN four targeted tests including seven fail-closed byte mutants, 1 GiB header-only virtual file bounded to 2048 bytes actual reads, section-reordering consistency. CI omission RED source-policy exit1, GREEN direct Windows cargo test, four exact execution witnesses and nine CI skip/witness/throw mutants rejected. Full owner Windows fmt/strict Clippy/offline Cargo full suite/build/source policy PASS before integration. Owner GAME read-only: image 184995840 bytes, ten sections, 120180736 file-backed section bytes and 64814080 zero-or-gap bytes; original SHA-256 unchanged; IMAGE_MAPPED=0, GUEST_EXECUTED=0, BOOT_GATE=BLOCKED. This is NOT a measured working-set saving, actual title boot or rendered frame. Concurrent team's R261 live DXGI and R259 synthetic DXIL compute preserved via clean rebase on d00af6b. Hosted PR/main CI requires separate exact-SHA verification. No leaked GDK or GPL backend source imported. Full gameplay/FPS/long soak NOT TESTED; production BLOCKED; estimated completion date UNKNOWN. [R262 documentation](R262-SPARSE-PE-LAYOUT.md).

R260 (2026-12-02) original x64 MINIDUMP exception reader and native CLI: owner exact main checkout 81a49a0, RED E0432 unresolved minidump module / GREEN original 9 synthetic cases with eight negative controls, CLI synthetic roundtrip plus bad-magic rejection; original no-dependency Rust parser bounds 2 MiB and extracts AMD64 CONTEXT RIP, exception code/parameter, module base/RVA, PE timestamp and RSDS GUID+age, without reading PDB paths or claiming a call stack. Ten existing owner local dumps each verified with matching SHA256 before/after, 10/10 valid: seven RVA 0x27A95 age4 timestamp 6b0f2c15, two RVA 0x27BC5 age3 timestamp 6b0f2226, one RVA 0x4CF65 age1 timestamp 6b0f228b; all c0000409/data7. Identical hashed basename can conceal distinct PE/PDB revisions; NO source-level root cause established. R258 WER entries and dump inventory are different denominators. Native CI missing R260 step failed RED; required direct Windows test and seven negative PowerShell AST mutants GREEN. No title code, external source, private dumps or game binaries distributed. Game boot/release BLOCKED, gameplay/FPS/soak NOT TESTED, crash stack UNKNOWN, calendar ETA UNKNOWN. [R260 minidump evidence](R260-X64-MINIDUMP-EXCEPTION.md).
R259 (2026-12-02) original bounded DXIL compute dispatch: Windows SDK DXC compiles a 256-word synthetic HLSL program to SM6.0 DXIL; physical owner RTX 4060 D3D12 device/root signature/UAV descriptor/compute PSO, 4 x 64 thread dispatch, UAV and COPY_SOURCE barriers, one command queue submission, fence value 1 and exact 256-word GPU readback oracle PASS. MSVC /W4 /WX, unsupported CLI and missing DXIL negatives, three fail-closed CI gate mutants PASS. PR #91 exact-head Actions 46896118416 and merged-main Actions 46896577979 both completed SUCCESS for publication-policy/windows-native; main commit d00af6b4edc6cf7c9f1721153270e740cecc2cfad6a569da9ae7c00a57958967. Title shader translation, draw, world rendering, FPS and gameplay NOT TESTED. Rights/provenance release BLOCKED; ETA UNKNOWN. [R259 evidence](R259-DXIL-COMPUTE-DISPATCH.md).

R259 (2026-12-02) exact native Win64 API-set two-import call: reuse the original R251 1536-byte synthetic PE fixture and 41-byte Win64 caller; update exact module descriptor RVA/name to documented `api-ms-win-core-processthreads-l1-1-0.dll`, atomically bind its PID/TID prototypes through pinned in-process Win32 providers under existing private IAT/W^X/unwind owners. TDD native RED exit101 (0/2) -> GREEN 3/3 including seven byte-mutant + oversized refusal, 256 serial and 256 parallel owned calls. Native R234 CI required three exact test witnesses; source-policy CI fail-open RED exit1 then GREEN five negative mutants. Owner Windows full Cargo/fmt/strict Clippy/build, R222 real DLL/TLS and R240 RTX 4060 four exact 4096B D3D12 copy/fence/readback PASS before reconciliation. Owner GAME unchanged, 68 import modules/563 names/24 ordinals, two exact PID/TID plus one BOOL typed candidate but no bound title service, first unsupported-name at module1/thunk0, both execution commands reject GAME exit2, guest title executed zero. Team R255 first-uncovered command preserved during R259 rebase. Hosted source-bound postintegration CI must be verified separately; completion ETA UNKNOWN. Title boot BLOCKED; gameplay/FPS/soak NOT TESTED, production BLOCKED. [R259 source and machine evidence](R259-NATIVE-APISET-IAT.md).

R261 (2026-12-02) current Windows GPU receipt correctness: original R256 src/gpu_trace.rs accepted malformed R240 phase=live DXGI fields without error. Owner synthetic RED test exit 101 reproduced missing field accepted as four successful jobs; minimal parser fix requires unique numeric budget/usage/available/reservation but preserves valid transient CurrentUsage > Budget. GREEN 12/12 synthetic tests, 1 owner-only physical replay PASS, planned high-water 196608 and 0 outstanding jobs. Owner RTX 4060 D3D12 fixture 4x4096B hardware fence/readback PASS; raw untracked owner log 4633 bytes with SHA-256 verified. Windows CI source-policy RED -> GREEN with six rejected bypass mutants and exact native markers; full Windows Rustfmt/Clippy/offline Cargo build/test and publication policy PASS locally. Owner GAME preflight 68 descriptors/587 imports/584 unresolved, run-verified exit2 with no guest instructions. No imported VIctory backend or BCPack tables. Gameplay, frame parity, FPS and title soak NOT TESTED; production/boot BLOCKED; ETA UNKNOWN. Exact GitHub PR/main CI NOT TESTED at this source snapshot. [R261 evidence](R261-DXGI-LIVE-TELEMETRY.md).


R258 (2026-12-02) original bounded Windows Error Reporting triage: owner-local read-only parser of existing Report.wer metadata; max 128 matching directories, 127 structurally valid reports, 1 rejected, 17 distinct signatures; top repeated legacy loader at offset 0x19A92 counted 82 reports, and another loader at 0x27A95 counted 15. All selected reports carry 0xC0000409/subcode 7. These archived loader reports cannot be equated with the separate later R257 ReVIctory session. Test-first missing implementation RED, then real WER auxiliary 9211-character line triggered a second RED despite initial small synthetic GREEN; fixed by bounding critical signature fields but skipping unrelated long metadata under a 65536-byte whole-file cap. R258 synthetic Windows PowerShell and actual owner WER scan GREEN. CI omission RED then mandatory direct Windows test/PowerShell AST gate GREEN with five negative mutations. No title process, dump, registry, shader, proprietary payload or game asset touched. Root crash stack UNKNOWN; NEPTUNE title entry BLOCKED, gameplay FPS and real-game soak NOT TESTED, release BLOCKED, calendar ETA UNKNOWN. [R258 WER evidence](R258-WER-FASTFAIL-TRIAGE.md).

R257 (2026-12-02) exact API-set Process/Thread ID source-bound first hop: original public contract `api-ms-win-core-processthreads-l1-1-0.dll` with only two documented Win64 DWORD(void) names classified through the existing scanner, not loaded or bound. Test-first RED both cases fail 101, GREEN 2/2; CI witness RED exit1 then GREEN 3 fail-open mutants rejected and 15/15 total contract tests. Owner Windows exact source Rust/fmt/Clippy/build/source policy R222 loader and RTX4060 native D3D12 4 x 4096B physical copy/fence PASS. Owner authorized GAME read-only: 68 modules/587 import thunks, PID/TID candidates 2, 560 unresolved named/24 unresolved ordinal, first gap module1 thunk0 unsupported-name, title executed 0. R50 strict legacy separate map/bind found 403 main-image missing imports, no title execution. Preserves the team's independent external ReVIctory observer work and earlier R256 prototype. Current `main` title entry BLOCKED; game FPS/soak NOT TESTED; provenance/release BLOCKED; ETA UNKNOWN. [R257 first-hop evidence](R257-APISET-PID-TID-FIRSTHOP.md).

R257 (2026-12-02): original external ReVIctory binary observed running under the owner's --execute command. First owner PID 17640 crashed/aborted with 0xC0000409; cause UNKNOWN. Subsequent owner PID 5716 sampled read-only 8 and 20 times, with CPU/GPU title overlay draws observed but gameplay pixels UNVERIFIED. Last window 20/20 responding, 8..13 HUD FPS, sampled HUD p50/p95/p99 95.3/114/131.9 ms, 345,985,024 bytes observed private memory growth, no second process started. Added one original PowerShell 5-capable observer, synthetic negative tests and mandatory Windows CI step backed by five rejected bypass mutations. No ReVIctory GPL source or excluded BCPack tables copied. R256 GPU fence ledger preserved. Title execution on NEPTUNE main BLOCKED, game gameplay/FPS/long soak NOT TESTED; first external failure requires a first-fault trace. Completion date UNKNOWN. [R257 evidence](R257-EXTERNAL-VICTORY-TELEMETRY.md).

R257 reference audit (2026-12-02): read-only local Git refs: pinned VIctory DexNom 64bd58f, VIctory-NVIDIA trustno1 e1f2eb6, foxhound readmet3xt 297f58a and ReVIctory ReTerry 925ac0a. Actual source manifests include GPU/loader/shader dependency chain; three refs track BCPack tables with explicit asset-policy exceptions. NEPTUNE current Cargo.toml has no external dependencies and GPL-3.0-only. No file imported, GPU backend benchmark NOT TESTED; assigning a best renderer is BLOCKED pending per-file provenance and same-workload native differential. [Source-bound backend inventory](R257-VICTORY-BACKEND-SOURCE-INVENTORY.md).

R255 linear recovery (2026-12-02): GitHub ruleset GH013 rejected old two-parent PR #83 source commit 34916fd even after successful PR CI; the no-merge-commits rule was NOT disabled. On source main 37c42d7 with concurrent R256 Win64 API-set and GPU fence ledger preserved, rebased only original R255 test and CLI onto one-parent history. Linear TDD RED native exit101 -> GREEN; import_symbols 11/11, import_contracts 13/13, full offline Cargo, fmt, strict Clippy and build PASS. CI source policy failed closed until the distinct R255 coordinate step was added; R255 coordinate 5/5, existing R255 contracts 5/5 and R256 API-set 6/6 bypass mutants rejected. Owner RTX 4060 R222 loader and R240/R254 physical 4x4096B D3D12 GPU copy/fence/readback PASS. Owner GAME 120181760 bytes inspected read-only: 587 import records, 3 typed R256/R257 API-set candidates, 584 unresolved, first uncovered module 1/thunk 0/named (unsupported-name), R247 run-verified rejected exit2, GAME and probe SHA-256 unchanged, zero guest code executed. Historical README R41 claims explicitly classified as legacy and not current-main gameplay evidence. Exact R255 linear PR and main CI NOT TESTED at this snapshot. Boot and release BLOCKED, gameplay/FPS/title soak NOT TESTED, finish ETA UNKNOWN. [R255 current owner evidence](R255-FIRST-NON-CANDIDATE.md).


R256 (2026-12-02) first owner title API-set prototype: public Win64 api-ms-win-core-processthreads-l1-1-2.dll!SetProcessPriorityBoost BOOL WINAPI(HANDLE,BOOL), found by original owner dumpbin read-only. Extended shared bounded import audit by one exact typed prototype without binding or changing owner process state. Test-first RED missing prototype and incorrect known-module/unknown-symbol error; 5 original synthetic tests + 8 existing = 13/13 GREEN. Additional native CI witness fail-open RED, AST source policy six bypass mutants GREEN. Owner GAME read-only 68 modules/587 symbols: first gap now module 1 thunk 0, recognized prototypes 1; original GAME and CLI hashes unchanged, run-verified exit 2, zero guest bindings/title instructions. Combined R256 GPU ledger from teammate requires reconciliation and hosted exact-source CI. Gameplay/FPS/soak NOT TESTED, release BLOCKED, finish date UNKNOWN. [R256 ABI evidence](R256-FIRST-APISET-ABI.md).

R256 (2026-12-02) bounded GPU fence event ledger integration: team source reuses existing R235 BudgetQueue for deterministic DXGI allocation admission, native R240 fence/readback/owner-release event ordering and negative regression. Team reports RED 101, GREEN 10 original synthetic tests, owner RTX 4060 physical event trace replay PASS 4/4 copies of 4096 bytes with planned 196608-byte high-water and zero pending charges after fence retirement. This is not title GPU residency, frame rendering or gameplay. The protected R50 legacy runtime was separately observed mapping/binding an owner title in read-only mode without executing title CPU code; current main title entry remains BLOCKED. Host runas denial was honored; no permission bypass. Production BLOCKED, finish ETA UNKNOWN. [R256 GPU evidence](R256-GPU-FENCE-LEDGER.md).

R255 (2026-12-02) source-bound contract audit CI: main already contains R253 single-parser import contract and first-hop tests. Reproduced source-policy RED `R255_CONTRACT_CI_FAIL_OPEN`; R255 named native Windows step requires five exact original synthetic import-contract witness markers and fail-closed AST checks. Five new CI negative mutants GREEN; inherited R253/R252 negatives preserved. Owner Windows full Rust/fmt/Clippy/build and R254 physical RTX 4060 preallocation/fence/readback PASS. Title boot BLOCKED, gameplay/FPS/soak NOT TESTED, production BLOCKED. Completion date UNKNOWN. [R255 evidence](R255-IMPORT-CONTRACT-CI.md).

R253 verified integration (2026-12-02): source `93404fbf18d7010ca8e7a273297dbd944809734f2f353f77d732d8f0aa08541c` became default main via guarded non-force fast-forward and [PR #78](https://github.com/NEPTUNEEDER/NEPTUNE/pull/78) merged. [Exact PR Actions 46876614090](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46876614090) and [post-main Actions 46877102520](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46877102520) both SUCCESS in publication-policy and windows-native. Hosted raw markers: R231_PR_MERGE_SOURCE_BINDING_PASS source=93404fb, R214_CI_IDENTITY_PASS main=93404fb, R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2, R253_FIRST_HOP_NATIVE_CI_PASS, R253_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4, R251_TWO_NATIVE_WIN32_IAT_PASS, R222_REAL_WINDOWS_LOADER_DIFFERENTIAL_PASS, R250_NATIVE_UNWIND_CI_PASS and R240_NATIVE_D3D12_CI_SELFTEST_PASS. Physical RTX4060 D3D12 copy/fence is separately verified owner-local, not the hosted CI. Private GAME still title_executed=0 and boot=BLOCKED; gameplay/FPS/game soak NOT TESTED, production BLOCKED, ETA UNKNOWN.

R254 (2026-12-02): owner RTX 4060 same-process DXGI preallocation budget check is now placed BEFORE all three synthetic R240 committed GPU buffers. MSVC test-first RED for missing bounded admission then GREEN 13 scalar budget/alignment/overflow negative controls, 4/4 physical GPU copy/fence/exact readback, and one ordered preallocation witness per iteration. Driver aligned each 4096-byte payload to 65536 allocation bytes; 196608-byte planned batch charge is conservatively checked against both DXGI memory groups with 8 MiB explicit margins. This is not a residency manager, title renderer, FPS benchmark or game launch. [R254 evidence](R254-DXGI-PREALLOCATION-ADMISSION.md). Gameplay/FPS/soak NOT TESTED; production BLOCKED; finish date UNKNOWN.

R253 (2026-12-02) read-only first-hop import coverage: original bounded metadata parser now classifies only exact name+DLL pairs for the two reviewed R251 Win32 PID/TID host APIs without resolving symbols or executing title bytes. TDD focused RED exit101 then GREEN, private owner title metadata 68 descriptors/563 names/24 ordinals/0 candidates against this limited allowlist, unchanged input/tool hashes, title executed=0, boot BLOCKED. Four CI bypass mutants rejected, native Windows owner Rust suite, fmt, strict Clippy, build, R222 DLL/TLS, R250 Win64 CONTEXT, and RTX 4060 R240 4x4096-byte copy/fence PASS. Hosted source-bound PR and main CI NOT TESTED at documentation snapshot. Actual game boot/gameplay/FPS/soak NOT TESTED; ETA UNKNOWN. [R253](R253-FIRST-HOP-COVERAGE.md).

Milestone dependency for gameplay: verified title service/ABI mapping -> admitted title entry -> graphics command and shader semantics -> first frame present -> representative gameplay -> FPS and long-session soak. None of these can be assigned a calendar deadline from current synthetic fixtures.

R253 (2026-12-02) first unresolved symbol contract: extend R246 bounded read-only PE32+ import scanner to report a private-free first module/thunk index with explicitly reviewed Win64 U32(void) signatures; never bind an inferred Xbox service or execute title bytes. Test-first RED exit 101, R253 original tests 7/7 PASS, prior R246 8/8 and R250/R251 bridge 24/24 PASS. Full Rust/fmt/strict Clippy/build/source policy, R222 native MSVC/TLS, R250 SDK CONTEXT and R240 physical RTX4060 4x4096-byte D3D12 readback PASS on owner Windows. Actual GAME input read-only 68 modules/563 named/24 ordinal symbols, zero matches in the narrow two-Win32-prototype allowlist, first unsupported module 0 thunk 0. Source and CLI hash unchanged; title instructions executed 0. Hosted source-bound PR/main CI pending; gameplay/FPS/title soak NOT TESTED, release BLOCKED, calendar deadline UNKNOWN. [R253 evidence](R253-IMPORT-CONTRACT-AUDIT.md).

R252 (2026-12-02) source-bound Windows CI correctness: R234 import-bridge CI now requires eight exact R250 native integration witnesses. Test-first negative mutations including no-throw fail-open, four cases, are rejected. SHA-256 integration source reconciled against 84928fde with R250 native Win64 CONTEXT and unwind gate preserved. Owner Windows fmt/Clippy/full Rust/build/source policy PASS; R222 native DLL/TLS PASS; R250 Win64 SDK CONTEXT mutation reject PASS; owner physical RTX 4060 R240 D3D12 16384-byte copy/fence/readback PASS. Owner GAME read-only R245 admission returned title-executed=0 and boot=BLOCKED. PR/post-merge CI pending exact SHA verification. Gameplay/FPS/soak NOT TESTED, production BLOCKED. [R252 evidence](R252-NATIVE-CI-IMPORT-EVIDENCE.md).

R251 (2026-12-02): R245 first-hop module classification and R246 bounded import-symbol scanning now share one read-only, source-and-CLI-SHA-bound pre-execution admission contract. Test-first RED exit 101 (2 missing receipt assertions), GREEN title admission 4/4 and symbol parser 8/8, plus five inconsistent mock metadata outputs rejected before a false admission witness, including test-first RED for a total of 8193 thunks incorrectly accepted by the original script and GREEN after enforcing the bounded parser's 8192 limit. Owner-local authorized GAME input: 68 import descriptors, 563 named + 24 ordinal = 587 total, first-hop API-set unresolved 47, missing physical file names 7, `R251_VERIFIED_GUEST_BINDINGS=0`, source hash unchanged, no title code executed; BOOT BLOCKED, gameplay/FPS/soak NOT TESTED. This does not prove actual Windows or Xbox import resolution. See [R251 evidence](R251-TITLE-IMPORT-CONTRACT.md). Completion ETA UNKNOWN; exact-source GitHub CI must be checked on its final commit.

R251 companion native Win32 two-export fixture (2026-12-02): concurrent team main c5342272 adds one exact independent synthetic PE32+ KERNEL32.DLL fixture with both GetCurrentProcessId and GetCurrentThreadId, using two private IAT slots and typed Win64 host exports. Existing team documentation reports original 41-byte caller, all-or-none service admission and fixed unwind. The current R251 reconciliation preserves this work and the separate read-only title-import contract. Neither path executes the private GAME title, and fresh owner/hosted CI on the combined commit must be observed before integration. [R251 native service evidence](R251-ATOMIC-TWO-WIN32-IMPORTS.md).

R250 integrated evidence (2026-12-02): main `84928fdec7db0a3bc4f871ba54f88469131aba4079d942c0ff707593a2a69a8d` received a guarded non-force fast-forward preserving R249 ordinal, R250 Win32 import, dual import and guest PID service changes. [PR #74](https://github.com/NEPTUNEEDER/NEPTUNE/pull/74) merged; exact-source [PR Actions 46871462194](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46871462194) and [post-main Actions 46871961406](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46871961406) both completed SUCCESS for publication-policy and windows-native. Hosted raw markers show R250_NATIVE_VIRTUAL_UNWIND_PASS cases=3, R250_NATIVE_UNWIND_CI_PASS, R250_NATIVE_CONTEXT_ABI_PASS, R250_TWO_IMPORT_WIN64_ABI_PASS cases=6 and R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8. Owner Windows combined import_bridge 20/20, full offline Rust/fmt/strict Clippy/build/source policy, R222 MSVC DLL/TLS and RTX4060 physical R240 D3D12 4x4096B copy/fence/readback PASS. Six native admission modes rejected the 120181760-byte private GAME input before execution, matching before/after SHA-256. No title gameplay, FPS, rendering parity or game long-soak proof. Production BLOCKED and finish date UNKNOWN. [R250 root-cause receipt](R250-DUAL-UNWIND-RECONCILIATION.md).

R250 (2026-12-02) original synthetic named guest-to-host Win64 PID service: test-first library RED E0432 / exit 101 and CLI RED child exit 2; owner Windows GREEN original private IAT -> typed `NeptunePidU32` adapter -> R249 fixed `GetCurrentProcessId` probe -> exact child PID. Six API test cases and eight negative mutations, four CLI child positives and four negatives, full import bridge 13/13. Existing R249 unwind-table registration/removal, W^X, owner R222 native loader/forwarder and physical RTX 4060 R240 D3D12 four exact readback/fence cycles PASS. Private owner GAME passed only as non-executable file input: exit 2 and unchanged SHA-256. Xbox guest service compatibility still BLOCKED; gameplay/FPS/title soak NOT TESTED; completion ETA UNKNOWN. See [R250 evidence](R250-NAMED-PID-GUEST-IAT.md). GitHub exact-source PR and main CI require later verification on their actual commits.

This is a dependency sequence, not a claim that work has already been delivered.

R211 evidence (2026-12-02): new GitHub SHA-256 repository main advanced by non-force fast-forward to 0378fb5bdd76a0babde1e3f59e154f261692aab6f7dcdbf4780b582d75200f29, preserving four independent commits. Source-bound PR Windows CI run 46737631214 and post-merge main Windows CI run 46737810824 both completed SUCCESS. Synthetic old-BCPack-path current-tree-removed/history-present mutation was rejected as designed on the owner machine, and synthetic scratch was cleaned. R50 remained unchanged. Scope: repository provenance-path gate ONLY; actual runtime source, native build, shader correctness, authorized title graphics and gameplay were not present and are NOT TESTED. Rights for former inherited source/history are still BLOCKED.

R216 main integration (2026-12-02): PR #3 merged through the repository's allowed squash method at commit f24706c1743b8fd6a4952854b67be74effa1aa0ba037fa387ca22127ca44a235. Source-bound GitHub Actions PR run 46740117991 and post-merge main run 46740456764 both completed SUCCESS for R211 provenance plus native Windows jobs. This is independent PE32+ parsing and CLI verification, not old-runtime migration, title boot, GPU rendering or gameplay.

| Milestone | Exit criterion | Status |
| --- | --- | --- |
| R253 first-hop allowlisted import candidate scan | Original PE32+ CLI counts only pinned Win32 PID/TID module+name candidates without exposing private names or binding anything, 3 synthetic positive/negative cases, correct fail-closed Windows CI and source-policy controls, source integrity | PASS owner Windows: focused TDD RED 101 -> GREEN 1/1; original fixture 1 positive/2 negative, four CI mutants rejected, full Rust/fmt/Clippy/build and R222/R250/R240 physical GPU fixture PASS. GAME 120181760B read-only: 68 modules, 563 names, 24 ordinals, 0 candidates from the two approved Win32 exports, pre/post SHA-256 equal, title executed=0, boot BLOCKED. Hosted exact-source CI NOT TESTED at initial snapshot; gameplay/FPS/soak NOT TESTED. Production BLOCKED. Calendar ETA UNKNOWN. [R253 evidence](R253-FIRST-HOP-COVERAGE.md) |
| R251 two fixed real Win32 imports via atomic private IAT | Use one exact PE32+ by-name KERNEL32.DLL PID/TID fixture, original 41-byte caller, 40-byte frame and stable pinned module; resolve both pointers before native IAT writes, check scalar oracle, virtual unwind compatibility, W^X, cleanup, missing-provider and byte-mutant negatives; retain R250 team dual/guest adapter | Owner Windows R251 4/4 native and 1/1 staging PASS, eight byte mutants and two CLI negatives rejected, 256 serial plus 256 parallel synthetic calls, R250 8/8 coexistence, source-policy/native R222/R240 PASS before latest main reconciliation. Hosted PR source-bound CI run 46871603747 completed SUCCESS for both jobs on exact integration 1f32054; after additional main 84928fd merge, combined owner and hosted CI must be reverified. Protected GAME rejected exit 2 before entry; gameplay/FPS/soak NOT TESTED, production BLOCKED, deadline UNKNOWN. [R251](R251-ATOMIC-TWO-WIN32-IMPORTS.md) |
| R250 40/56-byte Win64 virtual unwind reconciliation | Preserve 21-byte original and 55-byte two-import native callers, use exact live RUNTIME_FUNCTION and correct prolog/body/epilog RIP/RSP differential; reject wrong stack layout before any title execution | PASS owner Windows: first merged run 16/18 FAIL on 56-byte allocation handled as 40 bytes, then root-cause fixed GREEN 18/18, dual arithmetic 6/6 and dual CLI 6 positives/5 negatives, full cargo/fmt/Clippy/build/source policy PASS, MSVC SDK CONTEXT ABI+negative PASS, R222 native DLL/TLS PASS, owner RTX4060 R240 physical 4x4096B PASS. Owner GAME five admission modes all exit 2 with SHA before/after unchanged; no title code. Fresh hosted exact-head CI NOT TESTED at documentation snapshot. Production BLOCKED; gameplay/FPS/game soak NOT TESTED. ETA UNKNOWN. [R250 dual unwind](R250-DUAL-UNWIND-RECONCILIATION.md) |
| R250 Win64 RtlVirtualUnwind semantic differential | Use the live R249 function-table entry and original private RX caller to reconstruct exact RIP/RSP across prolog, body and epilog from owned fake stack contexts; independently verify Win64 CONTEXT offsets with MSVC SDK; reject CI bypass mutants; preserve R50 and title boundaries | PASS owner Windows: test-first RED exit 101, focused GREEN 1/1 `R250_NATIVE_VIRTUAL_UNWIND_PASS cases=3`, import 9/9 with 256 serial + 128 concurrent calls, full Rust/fmt/Clippy/build/source policy; MSVC SDK ABI layout and wrong-offset negative PASS; six source-policy CI negative mutants PASS. R222 native loader 2/2 and owner RTX 4060 R240 physical D3D12 4x4096B PASS. Owner private title blocked with both native CLI exit 2 and unchanged SHA; no title execution. Hosted R250 exact-head CI NOT TESTED at snapshot. No actual guest unwind, title boot, GPU renderer, FPS or gameplay soak; production BLOCKED. ETA UNKNOWN. [R250 evidence](R250-WIN64-VIRTUAL-UNWIND.md) |
| R250 original two-import Win64 synthetic service table | Both original IAT slots and import metadata must match an independently authored PE, providers bind all-or-none, execute exact typed Win64 callbacks with W^X, unwind and cleanup; no title execution | PASS owner Windows on initial 0ad7c1d source: RED E0432 exit 101, 6 ABI scalar cases, 15 rejected byte/variant changes, 3 missing-provider set negatives, CLI 6 positive/5 negative, full Rust/fmt/strict Clippy/build/source-policy/R222 DLL/TLS, independent RTX 4060 R240 physical 4 x 4096-byte copy/fence PASS. New combined R250 exact-head CI pending. Title boot/FPS/soak NOT TESTED, release BLOCKED. [R250 dual](R250-DUAL-IMPORT-ATOMIC.md) |
| R250 fixed Win32 export through native synthetic IAT | Exactly one original PE32+ KERNEL32.DLL!GetCurrentProcessId import is admitted; real Windows host-export pointer stays pinned while a byte-verified 21-byte guest caller executes; prove RW/RX, unwind and cleanup, reject source mutants and the owner's large GAME executable | PASS owner Windows: test-first RED E0425, GREEN focused 3/3, 8 byte mutants and CLI negatives, child PID matches, strict Clippy/fmt/full Rust/build/source-policy, R222 loader and RTX 4060 R240 GPU regressions. Real title rejected exit 2 with SHA-256 unchanged; title code 0, gameplay/FPS/soak NOT TESTED, release BLOCKED. Hosted exact CI must bind to final commit. [R250](R250-WIN32-IAT-EXECUTION.md) |
| R249 exact PE import-by-ordinal #77 and native CLI | Independently authored synthetic PE ILT/IAT ordinal 77 must bind a typed Win64 host callback without changing existing name-based admission or executing unreviewed bytes; scalar oracle, cross-mode negatives, W^X, input identity and owner hardware regressions mandatory | PASS owner Windows: native 6/6 oracle, 7/7 malformed, CLI 6/6 positives and 5/5 negatives; test-first RED exit 101 twice; full Rust, Rustfmt, Clippy, build, source-policy, R222 MSVC TLS/ordinal forwarder, R240 RTX 4060 GPU 4 x 4096 B/fences PASS. Owner GAME input read-only rejected exit 2 with SHA unchanged; title code not run. GitHub PR #70 exact-source Actions 46865212107 and integrated main Actions 46865726092 completed SUCCESS for publication-policy/windows-native with raw R214/R231 identity, R249 ordinal/unwind, R222 DLL/TLS and R240 D3D12 markers; game/FPS/soak NOT TESTED, production BLOCKED. [R249 evidence](R249-ORDINAL-HOST-IMPORT.md) |
| R249 Win64 dynamic unwind table | Register and verify the one exact synthetic non-leaf Win64 caller using RtlAddFunctionTable / RtlLookupFunctionEntry, then remove the table before code/data free; preserve all ABI and native GPU tests | PASS owner Windows: initial child RED `R249_UNWIND_LOOKUP_NOT_VERIFIED` exit 101, then GREEN marker `R249_NATIVE_UNWIND_REGISTRATION_PASS`. Import tests 8/8 including 256 serial and 128 concurrent lifetimes; full Cargo/fmt/Clippy/build/source-policy PASS; separate R222 Windows DLL/TLS 2/2 PASS, owner RTX 4060 R240 4 x 4096-byte real GPU copies PASS. Hosted CI pending. VirtualUnwind semantic differential, title boot, FPS and game soak NOT TESTED; production BLOCKED. [R249 evidence](R249-WIN64-UNWIND-TABLE.md) |
| R249 typed Win32 host export binding | Resolve one known kernel32.dll GetCurrentProcessId export with pinned module lifetime and fixed Win64 `u32(void)` prototype; reject all other module/name/signature requests; no arbitrary guest code or DLL loads | PASS owner Windows: test-first RED cargo exit 101, GREEN 1 positive / 7 negatives with exact child PID. Combined R247 ordinal/forwarder MSVC loader suite, full Rust, fmt, Clippy, build and source policy PASS on 3fc0c67. Hosted exact-head CI NOT TESTED at this local stage; title boot/gameplay NOT TESTED, release BLOCKED; completion date UNKNOWN. [R249](R249-WIN32-HOST-EXPORT.md) |
| R247 native Win64 ordinal/forwarder oracle | Extend original R222 MSVC DLL with ordinal 77 NONAME and GetCurrentProcessId forwarding, call via native GetProcAddress on Windows, reject a renamed-forwarder alias mutant; preserve R222 DLL/TLS and R240 D3D12 owner GPU regressions | PASS owner native RED/GREEN and 2/2 explicit R222 MSVC Rust tests, 4x4096 B RTX 4060 GPU readback; GitHub exact reconciled PR #64 source ed919961 Actions 46860308935 both hosted jobs SUCCESS with R231 SHA binding and R247/R240 markers. Xbox title entry, FPS and long-game soak NOT TESTED; production BLOCKED; new combined source CI and independent review pending. [R247 evidence](R247-ORDINAL-FORWARDER-ABI.md) |
| R248 reviewed Win64 imported-service CLI | Run an exact original 1536-byte R234 synthetic PE through the original native Win64 indirect import bridge with wrapping arithmetic, separate RX code/RW IAT and cleanup; reject arbitrary title bytes | PASS owner Windows RED cargo exit 101 then GREEN 6 ABI cases / 4 negatives. R248/main merge kept the main title import symbol command. Full local Rust/format/Clippy/build/source-policy PASS; owner title input deliberately rejected exit 2, unchanged SHA-256 and no guest code executed. Hosted exact-source CI NOT TESTED at local stage; production BLOCKED; calendar date UNKNOWN. [R248](R248-WIN64-IMPORT-CLI.md) |
| R247 reviewed Win64 CLI execution seam | Expose the existing original R233 fixed, byte-verified 1024-byte synthetic PE as a real CLI child process without permitting arbitrary guest entry; preserve fail-closed owner title boundary | PASS owner Windows RED exit 101, GREEN positive=1/negative=2, verified RW-to-RX and value=15; full default Rust, fmt, strict Clippy/build/source policy PASS. Private owner GAME file deliberately rejected exit 2 with before/after SHA equal, game never executed. Hosted exact-head CI NOT TESTED until run; release and gameplay BLOCKED; completion date UNKNOWN. [R247](R247-REVIEWED-NATIVE-CLI.md) |
| R246 merge-safe CI control-transfer guard | Preserve latest main R244 GPU fence markers and R242/R244 AST reachability, repair invalid merged fixture syntax, and reject bare break/continue before mandatory commands | PASS owner Windows: merge conflict in README/timeline/source-policy resolved without dropping either side; original merged fixture RED parse error exit 1, repaired PASS with existing R242 7 / R244 3+2 controls. New R246 RED early break exit 1, GREEN 6 negative + 1 literal positive; source policy, Rust default suite, fmt/Clippy/build PASS on merge baseline. Hosted exact-head CI and independent review NOT TESTED at source stage; gameplay and production BLOCKED. [R246 evidence](R246-CI-CONTROL-FLOW-RECONCILIATION.md) |
| R244 required native CI statement reachability | Reject an exact required invocation hidden inside a never-executed `if ($false)`, inert here-string or unused function; keep original top-level executable assignment accepted | PASS owner Windows test-first RED exit 1 on source f4529d0 then GREEN cases=3 positive=1 on dbc87b3; R242 seven exit/return mutants remain rejected, repository source policy PASS. Rust / GitHub exact-head CI status must be verified on the final R244 head. Scope: CI static guard only. See docs/R244-NATIVE-CI-REACHABILITY.md |
| R242 PowerShell AST mandatory native CI control-transfer gate | Reject early success `exit`/`return` in actual mandatory run-block scripts, including nested and semicolon control flow; preserve legitimate string literals and all existing R235–R240 source gates | PASS owner Windows RED exit 1 then GREEN seven negative / one positive, full source inventory and Rust 111 tests, fmt/Clippy/build; unchanged R240 GPU hardware 4 x 4096 bytes PASS; GAME read-only PE/import preflight PASS (68 imports, no file mutation). Exact-head PR CI NOT TESTED at source stage. No renderer/game entry/FPS/soak; production BLOCKED. See docs/R242-NATIVE-CI-AST-CONTROL-TRANSFER.md |
| R247 first title execution admission boundary | Integrate R243/R245/R246 original metadata contracts on current main; refuse boot until verified Xbox export/service ABI binding; test zero missing physical DLLs against false admission; collect read-only private-title witnesses and independent physical regression | PASS owner Windows: RED exit 101 with R245_BOOT_GATE=UNVERIFIED under zero missing DLLs, GREEN R245_BOOT_GATE=BLOCKED; R243 4/4, R245 4/4, R246 8/8; real input read-only 68 descriptors, 563 named + 24 ordinal thunks, 47 unresolved API-set contracts and 7 missing physical names, owner source hashes unchanged; full Rust/strict Clippy/format/build/source-policy/R222 native and RTX 4060 R240 4/4 GPU copies PASS. Title execution, service mapping, gameplay, FPS and soak NOT TESTED; production BLOCKED. [R247 evidence](R247-TITLE-BOOT-ADMISSION.md) |
| R246 bounded import-symbol metadata | Validate unbound PE32+ import thunk names/ordinals and IAT consistency using original synthetic negatives, then inspect one owner-authorized executable strictly read-only; never load or run a title | PASS owner Windows: 8/8 focused synthetic tests and 68 descriptor / 587 symbol private-file metadata (563 named, 24 ordinal), unchanged file/CLI hashes. Full Rust/fmt/Clippy/build/source-policy PASS. Hosted exact-source CI and independent review NOT TESTED. Actual title boot, FPS and long soak NOT TESTED; production BLOCKED. [R246 protocol](R246-IMPORT-SYMBOL-METADATA.md) |
| R245 first-hop title import admission | Hash-bound read-only R243 preflight and local file-presence categories for first-hop module descriptors, no export binding or execution | Owner Windows reported 68 descriptors, 7 local physical, 7 System32 physical, 47 unresolved API-set contracts, 7 missing physical. Prior source-stage focused tests 4/4; exact new integration Windows CI NOT TESTED pending this merge. Boot BLOCKED because physical file presence is not Xbox ABI compatibility; gameplay NOT TESTED. [R245 protocol](R245-TITLE-IMPORT-ADMISSION.md) |
| R243 read-only title preflight | Hash-bound PE32+ inspection and import enumeration on owner-authorized local inputs, no game execution; test missing/malformed/hash mismatch as negatives | PASS owner Windows focused tests 4/4 and local title-file read-only inspection with matching before/after SHA-256. The preflight does not execute the target and does not establish game boot, graphics, FPS or rights. Hosted CI and integration review NOT TESTED at source stage; production BLOCKED. [R243 protocol](R243-READONLY-TITLE-PREFLIGHT.md) |
| R244 fail-closed D3D12 GPU fence wake and resource lifetime | Real post-submit path cannot unwind COM owners on timeout, premature event, removed-device fence or failed wait; deterministic native child-process fault injection validates exact exit 54 with no destructor, success runs destructor; original owner RTX 4060 physical copy/readback stays correct; source-bound CI requires the failure markers | PASS owner Windows RED unsupported injection exit=2 (expected 54) then GREEN four failing child exits 54 and one safe-release completion, plus physical GPU four 4096-byte fence/readbacks, strict MSVC /W4 /WX, two fail-closed CI marker mutants; exact PR #60 source e26ad986 and synthetic merge 371d6720 Actions 46854075090 and integrated main e27a291d Actions 46854497545 both required jobs SUCCESS; native log shows R214/R231 checkout identity, four injected failures, safe completion, R240 native pass; no actual hardware timeout or GTA VI workload; production BLOCKED. See docs/R244-GPU-FENCE-FAILURE.md |
| R241 Rust-only GitHub Languages display | Preserve every tracked PowerShell/C/C++ fixture and its required CI gate; use `.gitattributes` Linguist detectability to count only real `*.rs` source without relabeling other languages; verify Git attributes and existing EOL rules | PASS owner Windows: Git `check-attr` checked all 35 Rust/PowerShell/C/C++ files, preserved LF/CRLF, source-policy selftest and historical inventory PASS. Concurrent main `e06a851` independently shipped the same Rust-only presentation policy via PR #53 with both hosted CI jobs SUCCESS; upstream .gitattributes preserved unchanged. GitHub REST /languages still returned Rust 159371, PowerShell 60424, C 9626 and C++ 7320 bytes on the subsequent owner readback, so Rust-only server-side display is NOT VERIFIED. The isolated follow-on catch-all `* -linguist-detectable` then `*.rs linguist-detectable` proposal passed local RED/GREEN, three parser mutants and eight Git-attribute path checks. Hosted exact PR/main language gate and live server cache refresh must be verified before claiming Rust 100%. Actual implementation remains mixed-language, gameplay NOT TESTED, production BLOCKED |
| R240 real D3D12 bounded resource lifetime | Owner RTX 4060 native 4 x 4096-byte upload->default->readback, D3D12 queue Signal / fence observed before COM release, byte-127 and removed-device-fence negatives, strict MSVC and source-bound CI step | PASS owner Windows physical 4/4 fence/readback + same-process DXGI before/live/after samples + MSVC /W4 /WX; CPU/Rust/Clippy/fmt/source-policy PASS; 4/4 R240 CI contract mutants rejected. Exact PR #52 Actions 46845224437 and integrated main Actions 46845635415 both required Windows CI jobs SUCCESS. PR source f44afc6e8fa6e779a0ce1c6a9cb70f97993cf6acf03acdb6261995948729181e; main SHA e1d21537c4918a18c23d24883e60263e5193ac43842c8570501d2c8771f9a30c. Owner GPU test is separate from hosted native SDK selftest. Xbox D3D12x translation, GPU residency API, renderer, FPS, long soak NOT TESTED |
| R237 changing DXGI budget admission | Original CPU-only BudgetGate accepts R236-structured DXGI Local/Non-local process-budget observations for exact vendor/device/LUID/node, subtracting CurrentUsage/margin/pending R235 planned charges, preserving existing work on budget shrink; explicit owner-local physical probe-process readback handoff; CI differential | PASS owner Windows: RED E0432 exit 101, 7 focused tests including 4096-event scalar oracle, strict Clippy/Rustfmt; source-policy RED missing native step exit 1, 4 missing/misplaced/disabled controls caught then GREEN; separate physical R236 probe process value budget=7537164288 usage=0 transported to Rust and 1 MiB synthetic charge admitted; exact PR #49 Actions 46842786509 and separate merged-main Actions 46843198158 both publication-policy/windows-native SUCCESS; source SHAs 03218b4b5bd97991008a48f08c58ebc4d7dd58e7131bac05e46d628859c068af and 2516c228ec43c2129928178878585bf1c2fb0d22674d7a9976c6348eb6fe0e4c; decoded raw markers R214/R222/R230-R237 present, R237 4 CI negatives, missing=0. No in-process renderer or GPU allocation, title boot, FPS or long soak. |
| R237 DXGI snapshot to CPU admission differential | Reuse original R236 read-only physical DXGI output and R235 BudgetQueue with first-difference and corrupt-budget negative; separate probe process from renderer accounting | PASS owner Windows: 2/2 synthetic default tests, 1 ignored owner-only physical test replayed for LOCAL/NON_LOCAL, off-by-one reported headroom rejected with exit 101; strict Clippy/fmt/full Rust/build/source policy PASS. PR #49 exact-head Actions 46842786509 and independent merged-main Actions 46843198158 both required jobs SUCCESS on exact source; decoded R237 dynamic 4096-event oracle, two-segment CPU snapshot, R236 DXGI/native and mandatory source identity witnesses verified. Actual GPU allocation and residency NOT TESTED |
| R236 DXGI 1.4 physical budget probe | Original MSVC x64 read-only IDXGIAdapter3 QueryVideoMemoryInfo for local/non-local node 0, exact vendor/device/LUID; uint64 overflow/overage negative tests; mandatory Windows CI source-bound gate | PASS owner physical RTX 4060: Local Budget 7537164288, Usage 0; Non-local Budget 16287750144, Usage 0; native selftest + COM query + scratch teardown. Source-policy RED missing step exit 1, 3 negative mutants caught, local CI gate GREEN; exact PR #43 Actions 46839191529 and independent post-merge main Actions 46839618980 both publication-policy/windows-native SUCCESS with decoded R231/R214/R222/R230/R233/R234/R235/R236 raw markers, missing=0. Merged main SHA-256 1388cb96c49065647fe89e13b75313cf3bb51b8039a1495b5e56683712018500. These are per-process budgets, not VRAM totals, workloads or FPS measurements |
| R235 native CI step ownership | Required cargo commands cannot be no-ops; R222/R230/R233/R234 commands belong to their named Windows job steps; skip/shadow mutants fail closed | PASS owner Windows RED/GREEN, 14/14 original controls plus 1 bounded-work wrong-step RED/GREEN control = 15/15 after concurrent main reconciliation; 4/4 real-workflow negative controls, 97/97 earlier Rust, explicit MSVC 2/2; PR #38 old-base Windows CI 46835667553 PASS, reconciled PR/main CI pending |
| R211 repository bootstrap | New repo branch, current README, source-provenance policy, signed local negative checks and real GitHub CI | PASS |
| Source rights and history boundary | Source/component ownership and attribution reviewed; restricted blobs excluded without rewriting protected local original | BLOCKED |
| R216 independent PE foundation | Native x86-64 PE32+ inspector and CLI, strict Clippy, 13 bounded tests | PASS — owner-local and source-bound GitHub Windows CI |
| R216 merged R211 + native CI contract | Preserve publication policy and require Windows native job; reject removal mutants | PASS (owner-local policy tests) |
| R216 initial native smoke harness | Negative rejection exit propagated to CI despite correct assertions | FAIL — run 46739490864; fixed without relaxing assertions |
| R216 exact PR CI | Both publication-policy and windows-native at PR merge SHA | PASS — run 46740117991 |
| R216 post-merge main CI | Both jobs at main commit f24706c1743b8fd6a4952854b67be74effa1aa0ba037fa387ca22127ca44a235 | PASS — run 46740456764 |
| R217 Git SHA-1/SHA-256 blob interoperability | Original object ID mapper, Git sha1/sha256 oracle, twelve real blob readbacks, five invalid-input controls, required Windows CI | PASS — exact-head PR 46751616984 and main push 46751954081, both jobs SUCCESS |
| R218 private read-only source inventory | Independently inspect exact legacy SHA-1 tree and new SHA-256 tree with content hashes, preserve source licenses and avoid publishing restricted history | BLOCKED — 237/239 legacy blobs rehashed, two >16 MiB NOT VERIFIED, historical restricted BCPack object present; rights unresolved |
| R218 bounded PE reader and GitHub CI | Header-only Read + Seek with 1 MiB cap; native 128 MiB synthetic tests; 21/21 Rust tests; exact-source Windows CI | PASS — PR run 46753399716 and main run 46753624755 both jobs SUCCESS |
| R218 final main integration | PR #7 merge commit d9e95ea0b44ee85883dfe262d852a17950a901be92619cffdf31c76b55b0c956 | PASS — main source and two required GitHub jobs verified |
| R218 native title file boundary | Owner-local private executable is recognized as PE32+ without executing entry point or reading raw section data | PASS — header inspection only; gameplay NOT TESTED |
| R219 synthetic Git scratch teardown | Reproduce intermittent Windows CI directory-not-empty error; bounded owner-scratch retries, fail-closed exhaustion and path-scope negative tests | PASS — exact-head PR #9 run 46755258857 and post-merge main run 46755593375, both Windows jobs SUCCESS; long-term recurrence rate UNKNOWN |
| R220 synthetic PE32+ section map and DIR64 relocation | Bounded data-only mapping, 21 positive/negative native Windows tests, no executable mappings | PASS — owner-local 42/42 Rust, PR #10 CI 46757809081 and main CI 46758122028; title execution NOT TESTED |
| R221 synthetic PE import and TLS directory validation | Bounds, raw backing, 64-bit IAT/lookup, ordinal/name, TLS VAs, rebased callback pointers; no import resolution or callback execution | PASS — owner-local 61/61 Rust tests and exact-head PR CI 46761064101 plus post-merge main CI 46761395501 both jobs SUCCESS; title loader execution NOT TESTED |
| R222 native Windows synthetic loader differential | MSVC x64 DLL+host; Win32 LoadLibraryExW import binding, process/thread TLS lifecycle, R221 metadata comparison with exact compiled DLL; negative/mutant controls | PASS — owner-local native witness and two fixture tests; exact-head PR #18 run 46765147222 and post-merge main run 46765638816 both publication-policy/windows-native jobs SUCCESS; native title loader NOT TESTED |
| R223 fail-closed PE import/TLS corrections | Nonzero bound import descriptor fields and invalid zero-length TLS VA reject; aggregate-import-budget fixture preserved | PASS — owner-local 21/21 focused and 63/63 full, strict Clippy/Rustfmt; PR #16 CI 46762856356 and main CI 46763239216 both jobs SUCCESS; title execution NOT TESTED |
| R225 TLS callback raw-backing counterexample | Rawless callback destination at virtual RVA 0x1200 rejected; positive last-file-backed-byte control accepted; no callbacks executed | PASS owner-local RED 101, 23/23 focused, 65/65 Rust on R222/R223 main base; two R222 fixture tests ignored by default but explicitly rerun 2/2 PASS with native MSVC DLL and Windows loader; PR #20 exact-head CI 46766363743 and post-merge main 46767182745 both jobs SUCCESS at c5382e11; title execution NOT TESTED |
| R228 bounded PE32+ import names | Raw RVA-to-file-backed DLL name inspection without loading any target; invalid names, overlaps, oversize and missing terminator reject | PASS owner-local 14/14 import and 8/8 CLI fixtures, Rust/Clippy, Win32 R222 oracle; PR #27 exact-head CI 46776233375 and post-merge main 46776538289 both jobs SUCCESS at 62a689ef; initial CI 46775816200 FAIL preserved and corrected |
| R227 mandatory native loader CI contract | Deleting R222 differential step or its invocation must make policy self-test fail; original Windows DLL oracle must still run | PASS — RED exit 1, six removal mutants rejected and owner-local Windows source-policy/Rust/Clippy/build and native R222 2/2 PASS; exact PR #23 Actions 46773577871 and post-merge main Actions 46773995458 both publication-policy/windows-native SUCCESS on e82d59904b1edf0777e3fd1f9b7993d69796339400d6e684be87c04520d2dbd5; title execution NOT TESTED |
| R230 fixed original AMD64 execution seam | Execute controlled leaf bytes on physical Windows: five-arg Win64 ABI, RSP entry alignment, W^X VirtualQuery and instruction cache, one-opcode divergence; fail-closed mandatory CI | PASS owner-local — 4/4 native entry tests (including 4,096 allocation/release cycles), 1 opcode mutant and Rust/Clippy/Rustfmt/build, source-policy nine removal negatives; PR #30 run 46778260968 and exact post-merge main 46778574641 both jobs SUCCESS on bda2a25101f6912abb31950f2352f9d9bd6fd13d6a631644c30b94176454df5e; title execution NOT TESTED |
| R232 Windows checkout EOL identity repair | Reject a fresh main checkout whose attributes make a tracked file appear modified, preserve exact identity gate and normalize the offending Git object | FAIL observed at main runs 46783817132, 46783994851 and 46784036614; PASS owner-local RED/GREEN identity, source-policy and 86 executed Rust tests; exact PR/main CI NOT TESTED in this snapshot |
| R233 controlled mapped PE32+ entry on physical Win64 | Original 0x400-byte synthetic PE file passes existing bounded image_map, exact 15-byte known leaf verified at mapped RVA, then R230 W^X page lifecycle runs with Win64 5-argument ABI; unsupported guest metadata fails closed | PASS owner Windows RED E0432 exit 101, targeted 5/5 and four scalar-differential tuples, negative opcode/rawless/unsupported-directory/truncation tests; source-policy required CI step RED exit 1 and 11 missing-step negatives; exact PR #34 run 46787112315 and post-merge main run 46787417222 both jobs SUCCESS with raw R233/R222/R230 markers, merged SHA-256 56a8bd7775716f3808b23c81194875f3f964c77a54dcabf3201890c2e0717259; title execution NOT TESTED |
| R234 PR identity / R231 PR merge source identity reconciliation | Require the PR synthetic merge second parent to equal webhook source SHA; preserve current R232/R233 native CI and EOL policy | PASS owner-local matching/forged event controls, 91 default Rust tests, 2/2 explicit R222 fixtures, 5/5 R233 mapped entry; hosted R234 PR/main CI NOT TESTED at this snapshot |
| R234-SYNTHETIC-IAT synthetic PE32+ Win64 IAT callback | Original 0x600-byte PE fixture, exactly one import descriptor, reviewed 21-byte caller and private 2-page W^X code/RW IAT; R228/R220 parser and mapper reused | PASS owner physical Windows RED E0432 exit 101, 6/6 targeted, 6 scalar tuples, 256 allocation releases, 128 concurrent callbacks, import/opcode/metadata mutation rejects; CI policy RED until dedicated step, 13 removal mutants caught; exact PR #36 Actions run 46790855319 and post-merge main Actions run 46791186513 both completed SUCCESS, decoded R231/R214/R222/R233/R234 raw markers present, merged main SHA-256 adf3e66c951dbec0025465301bc26bf31ffca6e4bc87572c813a549fa3f9b440; Xbox title boot NOT TESTED |
| R235 bounded host-work admission, monotonic fence ledger | Independent dependency-free Rust CPU-side accounting: per-job planned bytes, max slots, fail-closed backpressure, monotonic completion, no eviction or hidden worker | PASS owner Windows RED E0432 exit 101, 5/5 focused, 4096-event scalar oracle, 512 serialized calls, u64 boundary tests, Clippy fix; R211 mandatory CI step RED exit 1 then 15 dropped-step cases rejected and local R235_BOUNDED_WORK_BUDGET_CI_PASS; exact PR #39 run 46835675476 and separate merged-main run 46835996849 both completed SUCCESS with decoded R231/R214/R222/R230/R233/R234/R235 markers, merged source SHA-256 494c0442a40811fb8479b9d7a390a63dbe6b7265a45a6776c7a31765f7849a15. Actual DXGI memory budget and GPU fence completion NOT TESTED |
| Native title loader / ABI CI integration | Game entry execution, import bridging, static TLS, unwind and exception behavior on authorized workloads | NOT TESTED |
| GPU correctness | Physical D3D12 synthetic fixtures: CPU oracle, command mapping, shader readback, fence/lifetime negative tests | NOT TESTED |
| Private title diagnosis | Separate authorization and provenance; observed exit, first failure, safe process/memory guards | BLOCKED |
| Gameplay verification | PresentMon PID-bound frame rows, visible title framebuffer and input; source-linked capture receipt | NOT TESTED |
| Soak | Repeated guarded long sessions with memory budgets, p99 frame-time and error/driver telemetry | NOT TESTED |
| Optimization | Same-workload baseline/candidate raw samples, variance, correctness and fallback | NOT TESTED |
| Release | Rights clearance, rebuilt artifacts, reproducible tests and audited release receipts | BLOCKED |

Old local work is not automatically evidence for a new repository revision. R210's protected-R50 binary results apply only to its original workspace. The new R216 source builds its own independent `neptune-pe.exe`; this is a PE inspector, NOT a native title loader or renderer. Independent public CI and post-merge native proof remain separate gates.

Priority: license/source boundaries, then native CI correctness, then source-bound GPU semantics and memory ownership. Frame generation, upscaling, HUD graphs and F1 settings cannot substitute for a working renderer or verified frame output.

Git object formats: GitHub main stores SHA-256 objects (64 hex). Separate SHA-1 and SHA-256 repos were initialized on Windows and produced 40/64-digit object IDs for the same synthetic input. This does not prove mixed-format fetch/push compatibility; no Git history was imported or converted. Details in docs/R218-BOUNDED-PE.md.

ETA stays UNKNOWN until the actual-title, soak and cross-hardware gates have observed evidence. No completion date is inferred from green unit tests.
