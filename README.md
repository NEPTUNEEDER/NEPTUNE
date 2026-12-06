# NEPTUNE

native execution. native graphics. no full-system emulation.

NEPTUNE aims to build a native Windows x86-64 compatibility and graphics
runtime for console workloads. The current `main` executable is
`neptune-pe`: an original, bounded PE32+ reader plus synthetic native
Win64 ABI and D3D12 fixtures. It is NOT yet a runnable title compatibility
runtime. Historical NEPTUNE/VIctory work is retained for architectural
reference; historical guest execution does not prove current-main boot,
GPU translation or gameplay.

**R382 first native title health-warning rendering after post-preloader ENTER (2026-12-06):**
A separately staged, unchanged R381 `NEPTUNE.exe` (source `85036fc0`,
SHA-256 `0B043FDB...`) completed the full 90,577-pipeline preload gate,
then its diagnostics-only host GameInput emitted one Enter. The owner-local
Win32 screenshot at wall 106.705s, SHA-256 `ED68DD1F...`, shows the
game's real **photosensitivity health-warning screen** with architectural
background and NEPTUNE HUD. Screenshots at 116.835–137.120s show a
loading spinner, **not interactive world gameplay**. Native PID17788
crossed the unchanged 12 GiB private-memory guard at 142.136s
(13,769,121,792 bytes sampled), triggering cooperative shutdown;
**native soak FAIL** despite exit0 and signed task receipt
`b61f2681d5035e9e56dcb05ff8e519f7dd5aee4d28b7e91e5757965b12a97a03`.
No guest GameInput return-value or verified playable world yet.
[Original R378–R382 evidence report](docs/R378-R381-NEPTUNE-NATIVE-BRAND-INPUT-FORENSICS.md).
No inherited GPL source, game assets, screenshot or cache is in public main.

**R378–R381 NEPTUNE-named Windows native title investigation (2026-12-06):**
An isolated GPL-derived **NEPTUNE.exe** now passes native AMD64 PE32+
inspection, `NEPTUNE 0.1.0` CLI smoke and real Windows title execution;
the original public `main` still runs **neptune-pe**, not this inherited
runtime. Owner-local R378 survived 541.704 seconds with sampled private
peak 8.63 GiB, exit0 and an actual GPU pipeline/input gate release;
this did **not** exercise a long post-preload session. R380 kept the title
bar static as `Americas | NEPTUNE`, passed its focused Rust tests and
native build checks with signed receipts; however its guarded native title
run reached 12.53 GiB sampled private memory by 283.254 seconds and
was stopped at 297.131 seconds: **long soak FAIL**. R381 incorporates
a diagnostics-only, opt-in post-preload input test seam in a separate
local worktree, with native gameplay still **UNKNOWN**. No complete
world-rendering/interactive gameplay receipt exists. Derived GPL source,
title assets, caches and native game binaries stay local.
[Exact R378–R381 native receipts, memory divergence and next tests](docs/R378-R381-NEPTUNE-NATIVE-BRAND-INPUT-FORENSICS.md).

**R371 native F5-only Settings and 240-second title soak (2026-12-06, INVESTIGATION):**
An isolated GPL-derived local worktree committed F5-only toggle (no F10
settings alias), shorter seven-language footer and Unicode-safe menu
value clipping. Behavioral RED test caught old F10=256; GREEN HLE suite
**50 passed / 3 ignored**. The resulting physical Windows x64/RTX 4060
candidate EXE (SHA256 `D07B17A6...`) ran the owner-local game for
**240.093 seconds**, peak sampled private memory **8,707,313,664 bytes**
(8.11 GiB) below the 12 GiB guard, native Win32 cooperative SC_CLOSE
**exit code 0**, input SHA unchanged; signed run receipt
`cfca84bc18e7b72955eb263c` verified. **This is process survival,
not world gameplay.** Late-frame capture failed with window dimensions
out of range; F5 press causality remains UNKNOWN. Native logs listed
**60,619** queued pipelines, while only 2,675 were created with stored
PSO blobs during the observed run; input remains held until the queue drains.
Four compute PSOs returned 0x80070057. Derived GPL source, executable,
game and shader caches remain local; original public main remains
`neptune-pe`, not a title-running release.
[R371 exact receipts, preloader diagnostics and rollback](docs/R371-NATIVE-F5-240S-PRELOADER-FORENSICS.md).

**R368F–H native Win32 SC_CLOSE and warm-cache regression (2026-12-06, INVESTIGATION):**
The original R368E owner harness sent WM_CLOSE, whereas the isolated LARP
lifecycle hook handles WM_SYSCOMMAND/SC_CLOSE. A separately seeded warm cache
(52,886 files / 777,587,340 bytes, two key blob hashes matched) was stored
on E: without deleting owner-private evidence on D:. A warm 240.052-second
title run R368G reached a **sampled 9.24 GiB** private-memory peak, below
the unchanged 12 GiB guard, and observed SC_CLOSE accepted. But R368G's
Win32 exit-code witness failed on a signed -1 to UInt32 conversion:
**no full clean-240s PASS**. R368H fixed the harness, and a fresh native
45.054-second run produced **SC_CLOSE accepted, Win32 exit query PASS,
native exit code 0, signed command PASS**. R368I 240s recheck was denied
before launch when another R371 title process was active; no force-close.
No world gameplay, F5 key causality, stable FPS or production parity proven.
[Reproducible exact-source receipts and rollback](docs/R368F-R368I-WARM-SCCLOSE-EXIT-RECEIPTS.md).

**R368D/R368E LARP native Agility investigation (2026-12-06, INVESTIGATION):**
With the unchanged GPL-derived F5 executable, R368D failed title-level
D3D12 versioned root-signature serialization and exited after 1.343 seconds.
An isolated R368E runtime staging experiment with the **same EXE digest**
survived to 240.079 seconds without a sampled 12 GiB RAM-guard hit
(8,496,996,352 private bytes at wall-time 237.633). An owned native
window was captured at 15.252 seconds. **R368E still FAILED shutdown**:
WM_CLOSE was accepted, then the owner's 25-second grace period ended with
COOPERATIVE_CLOSE_TIMEOUT. Process absence later does not establish its
exit code or a clean close. The R368D root-signature fatal was not observed
in the R368E sampled log, but rendering parity, menu input response,
world gameplay and sustained FPS remain NOT TESTED. Neither run is a
production compatibility PASS.
[Native R368D/R368E evidence and failure boundary](docs/R368D-R368E-LARP-AGILITY-SHUTDOWN.md).

**R366 native GPU fence correlation (2026-12-06, INVESTIGATION):**
A separate owner-authorized bounded game run of the unchanged R365
diagnostics executable enabled opt-in memory correlation and produced
100 native GPU submissions/fence records alongside 18 shadow window
censuses. One census at frame2369 found 579 jointly held windows /
2,629,828,608 bytes; a later, non-atomic correlation sample recorded
9,830 submissions started, 9,829 finished and completed fence 9,829.
Private memory exceeded the unchanged 12 GiB guard at nominal sample85.125
(15,400,824,832 bytes), so **120-second soak FAIL** despite
cooperative WM_CLOSE and native exit0. No per-resource last-use fence,
GPU-lifetime root cause, world gameplay or sustained FPS is proven.
[Signed R366 native fence correlation and failure](docs/R366-NATIVE-GPU-FENCE-CORRELATION.md).

**R364–R365 GameInput origin investigation (2026-12-06, INVESTIGATION):**
A no-script negative control returned guest Xbox A (buttons=4) without
any scripted host A event, falsifying the assumption that the R362
guest A witness was necessarily caused by scripted Enter.
An isolated diagnostic Win64 executable then observed raw host XInput A
on slot0 (raw_buttons=4, scripted_buttons=0), followed by the guest-facing
getter receiving A on device_index=0 about 5.21ms later. This proves
raw host input delivery, not the physical device or human source.
The R365 source is kept private under its inherited GPLv3 terms.
The new run **FAILED** the 12 GiB memory guard at nominal sample95.125
(15,124,176,896 private bytes). No accepted Terms & Policies,
world gameplay, stable FPS or fixed GPU memory lifetime are claimed.
[Exact R364/R365 negative control, signed-boundary gaps and rollback](docs/R364-R365-GAMEINPUT-ORIGIN.md).

**R363 guarded 240-second native title attempt (2026-12-06, INVESTIGATION):**
With the unchanged R362 native EXE and same one-shot Xbox A diagnostics
script, a longer time-bound owner-title test **FAILED** the 12 GiB
private-memory guard at nominal sample175.125 with 15,710,371,840
bytes. The first positive joint descriptor-slot plus command-list
window-retention census was frame5030: 585 windows holding
2,629,828,608 bytes. WM_CLOSE exit0 and both host/guest A input witnesses
passed, but this is not world gameplay, stable FPS, a memory fix, or a
successful long soak. The R360A real native UI identified owner-facing
Terms & Policies; no automation accepted those terms. Root allocation
owner and valid GPU fence retirement remain UNKNOWN.
[Signed R363 evidence and rollback](docs/R363-GUARDED-LONG-SOAK.md).

**R362 guest-facing Xbox A read (2026-12-06, INVESTIGATION):**
An isolated GPL-derived Win64 diagnostics executable passed 114 HLE
tests with 1 ignored and executed the owner-authorized title. Two
one-shot native witnesses confirmed host XInput A bit applied to slot0
and the guest-facing GetGamepadState method copied A into its output
buffer roughly 5.423 ms later. Both signed build and native receipts
verified. This is stronger than host input injection, but the title's
menu reaction, world gameplay, movement and FPS remain UNKNOWN/NOT TESTED.
The run cooperatively exited after its bounded time with no RAM guard,
**not** proof the earlier GPU memory burst was fixed. Foreground capture
verification failed for this run. GPL source stays isolated.
[Source-bound R362 evidence](docs/R362-GUEST-GAMEPAD-READ-WITNESS.md).

**R361B native Xbox A host-pad witness (2026-12-06, INVESTIGATION):**
A separately built diagnostics Victory EXE passed 113 HLE tests
(1 ignored), then executed the owner-authorized title on RTX4060.
Native log proved exactly one scripted Xbox A bit applied to host XInput
slot0; an actual foreground window was observed. This is **host delivery,
not title acceptance or gameplay proof**. The 12 GiB memory guard fired
again at nominal sample85.125 (15,058,419,712 process-private bytes).
Shadow slot+list joint ownership rose from 0 at frame2499 to 562 windows
(2,529,165,312 bytes) at frame2514. Exit0 was cooperative WM_CLOSE,
**not** a long-soak PASS. Title gameplay, input consumption, renderer
parity and FPS improvement remain UNKNOWN/NOT TESTED.
[Exact signed receipts and guarded outcome](docs/R361B-GAMEINPUT-HOST-PAD-WITNESS.md).

**R360A native GameInput/window witness (2026-12-06, INVESTIGATION):**
A pinned GPL-derived Victory owner-local run executed the authorized title
for about 110 seconds and exited cooperatively without a memory guard.
The runtime held its 1920x1080 frame2048 for 1,500 ms. During that hold,
an external observer verified a foreground native game window with
3,176/3,182 sampled nonblack pixels. Source and backbuffer PNG hashes
matched; desktop window dimensions differed, so exact window parity was
not asserted. One 200 ms Xbox A (Enter) script was configured, but the title's
input consumption, world gameplay and FPS remain UNKNOWN/NOT TESTED.
The signed coding receipt was independently verified. A separate GPL LARP
cold/warm PSO GPU fixture passed, **not** integrated into the title runtime.
[Signed evidence boundaries](docs/R360A-GAMEINPUT-WINDOW-WITNESS.md).

**R360A native title UI witness (2026-12-06, INVESTIGATION):**
The owner-local GPL-derived Victory executable launched the authorized title
on physical Windows x86-64 / RTX 4060. One scripted Enter at 35s was
configured. At frame2048 a 1500ms Present hold enabled an independently
captured, foreground-verified native title window. The captured display
visibly showed a **Terms & Policies** menu with text, controls and FPS HUD.
Selected GPU source and swap-chain back-buffer PNGs at frame2048 matched
SHA256 exactly. The native owner process closed cooperatively
(`TIME_BOUND`, exit0) without crossing the private-memory guard in this
~110s wall run. **World gameplay remains BLOCKED at the owner-facing
agreement**, and no legal terms were accepted by automation. This is
a real game UI witness, not world gameplay, stable FPS, or a memory fix.
R358/R359 long-soak failures remain FAIL.
[Source pins and private evidence hashes](docs/R360A-NATIVE-TITLE-UI-WITNESS.md).

**R358–R359 memory-retention experiments (2026-12-06, INVESTIGATION):**
On the owner-local GPL-derived Victory runtime with the same pinned native
exe and 194-PSO seed, both guarded title experiments **FAILED** long-soak:
default 4 MiB shadow windows crossed the 12 GiB private-memory guard at
nominal sample90.125 (14,990,999,552 bytes); a 1 MiB grid crossed at
sample195.125 (16,287,105,024 bytes). Both closed cooperatively exit0 and
left the title executable unchanged. The first visible ownership divergence
was 472 descriptor-and-list-held shadow windows (2.13 GB) in R358 versus
1,753 (2.61 GB) in R359. Frame captures show unmatched loading phases,
so the later R359 threshold is **not** a proven grid optimization.
Gameplay, performance uplift and production stability remain NOT TESTED
or BLOCKED. [Raw-boundary evidence and rollback](docs/R358-R359-SHADOW-RETENTION.md).

**R357 offline PSO preload (2026-12-06, INVESTIGATION):**
On an isolated GPL-derived Victory owner worktree at `6cb9e772`, a pinned
RTX 4060 D3D12 executable built 194 host PSOs from 194 attempted recipes
within a 75 s soft budget (0 failures; new 10,994,544-byte host library).
The original title and early pipeline list hashes stayed unchanged.
The first guarded plane[1] attempt was BLOCKED by another running title.
After that process exited, a pinned 95 s plane[1] title run completed
cooperative WM_CLOSE exit0. Captures of frames 512/1024/2048 have changing,
nonblack 1920x1080 selected-source pixels; process-private memory reached
9,357,733,888 bytes at sample90.125 s without tripping the guard.
637 pipeline jobs were abandoned during shutdown. This is actual bounded
native title execution, not verified gameplay, frame/window parity, FPS gain,
or stable long soak. No game-derived materials or inherited GPL source
were published. [Exact source and R356–R357 receipts](docs/R356-R357-PIPELINE-BOOK-PRELOAD.md).

**R340 held native window and back-buffer witness (2026-12-04, INVESTIGATION):**
Continued the existing owner-local GPL-derived Victory research at source
commits `b07d0b2d` (diagnostic code) and `1267db9f` (owner-only receipt).
Windows diagnostics **350 passed / 0 failed / 37 ignored** and a pinned
native diagnostic build passed. With the owner-authorized title,
`VICTORY_WINDOW_WITNESS_FRAME=1024` held the Present thread for 1,500 ms;
`before=1024 after=1024 concurrent_present=false`.
The frame1024 selected GPU source and swap-chain back-buffer PNGs matched
**byte-for-byte**. During the hold, an independently verified foreground
native game window was captured on-screen: **1,500/1,500** sampled ROI
pixels were nonblack (99 colors). This is genuine **native-window color
evidence**, not a world gameplay claim or full image-parity proof.
`PrintWindow` saved its file **after** the hold, so exact-frame parity
cannot be claimed from that second capture. The title still crossed
**13,587,632,128 bytes private memory** at sample second60.125,
triggered the resource guard and exited cooperatively; **soak FAIL**.
The earlier intermittent black-window root cause is **UNKNOWN**.
Source remains isolated under its inherited license; no private title
images or game data are published. [R340 signed receipt, exact timestamps
and limits](docs/R340-NATIVE-WINDOW-WITNESS.md).

**R338 native shadow allocation origin (2026-12-04, INVESTIGATION):**
Isolated owner-local GPL Victory R337 worktree (RED `acf67016`,
GREEN `a700393b`) introduced diagnostics-only
`VICTORY_ALLOC_ORIGIN=1` for successful shadow shared-buffer
allocations >=1 MiB, without changing default lifetime or GPU policy.
Focused regression **1/1 PASS**, full serial GPU diagnostics
**299/0/34 ignored PASS**, pinned native build and reproducible
rebuild PASS. The owner-only R338 native title run returned
cooperatively (signed receipt verified), but **memory soak FAILED**:
process-private bytes reached **13,771,722,752** at memory-guard
sample second181. The trace recorded **701 `title_memory` calls
totaling 3,040 MiB** and **82 `title_buffer` calls totaling
667.88 MiB**; **0 `title_view` calls**.
The largest event burst was frames 4720–4731. Existing shadow
sweeps retired 49 window copies totaling 244 MiB. GPU local usage
peaked at 4,143 MiB against minimum observed budget 7,188 MiB.
Cumulative allocated sizes **do not prove live or leaked bytes**;
some events were during cooperative shutdown. Owner of outstanding
references still UNKNOWN; dynamic colorful frame content did not
recur in R338. No game data, private imagery, or GPL source was
published. [R338 source, receipts, allocation breakdown and
rollback](docs/R338-SHADOW-SHARED-ALLOC-ORIGIN.md).

**R335/R336 DXGI allocator evidence (2026-12-04, INVESTIGATION):**
The exact same owner-local GPL-derived R332 executable with plane[1]
enabled produced **different** native outcomes in repeated bounded runs.
R335 completed 100 seconds, near **5.9 GB process private memory**,
DXGI local usage at most **889 MiB**, and predominantly flat-color captures.
R336 reproduced dynamic multi-color captures at frames 256/512/1024
and triggered its memory guard at second91 with **13.71 GB private memory**.
Existing Victory host telemetry observed local GPU usage max **3,956 MiB**
against budget min **7,188 MiB**, shared GPU-memory usage max
**4,076 MiB**, host textures alive **2,999 MiB**, and **2,827 MiB
of shared write-back buffer requests** in the late five-second row.
The late row may overlap the cooperative shutdown; requested buffer
bytes are not proven live allocations. **No observed local VRAM budget
overrun, but allocation owner and gameplay remain UNKNOWN.** Neither
plane selection alone nor a memory leak has been established as cause.
No private screenshots, title data or inherited GPL source published.
[Native R335/R336 source-backed telemetry and hypotheses](docs/R336-DXGI-ALLOC-TRIAGE.md).

**R333 experimental second-plane owner-native A/B (2026-12-04, INVESTIGATION):**
Test-first isolated GPL Victory research (commits `e509438b`, `0908f6d0`)
adds a diagnostics-only opt-in selection of the second Present plane;
the default plane[0] behavior is unchanged. Focused Windows regression
**1/1 PASS**, full serial GPU suite **298/0/34 ignored PASS**, native
build/rebuild **PASS** with pinned executable hash. The owner-local
100-second native test recorded **nonblack pixel output** starting at
frame256; native decode of frame1024 yielded **2,073,600/2,073,600
nonblack RGB pixels**, versus R330 selected-source black frames.
This is **not proof of gameplay or graphics parity**.
At 91 seconds Win32 private memory reached **13,739,364,352 bytes**,
the 12 GiB guard triggered, WM_CLOSE accepted and exit0. **Soak FAIL**;
allocation owner UNKNOWN. The **R334 same-executable negative control**
disabled plane[1], completed the bounded 100-second run without triggering
its memory guard, peaked at **6,060,232,704 private bytes** and captured
12 byte-identical black PNGs (frame1024: 0/518,400 nonblack RGB pixels).
The paired difference identifies Present plane selection as a crucial
experimental variable, **not yet the allocation owner**. No owner game data
or inherited GPL code were published.
[Source evidence, signed run, pixel verification and rollback](docs/R333-SECOND-PLANE-NONBLACK-MEMORY-GUARD.md).

**R330 owner-native D-workspace 240-second execution (2026-12-04, INVESTIGATION):**  
Owner research workspace was restored to `D:\Projects\NEPTUNE`, with
`E:\NEPTUNE` removed after full per-file SHA-256 verification. The existing
GPL-derived R325 Victory backend (not included in public `main`) executed
the owner's locally authorized title for a time-bounded 240-second soak,
then cooperatively exited (Windows WM_CLOSE, exit 0; signed command receipt
verified). 48 private-memory samples peaked at **6,109,470,720 bytes**;
the memory guard did not trip. **13** selected-source frame captures
were byte-identical black; frame4096 decoded **0/518,400 nonblack RGB
pixels**. The host Present path selects only plane[0] (1920x1080), while
a separately observed plane[1] is 3840x2160 and captured draws use
3840x2160 targets. Guest-versus-host resource identity and plane[1] pixels
are **UNKNOWN**; 29 unimplemented pipeline warnings were recorded.
This proves native execution and the black-source symptom, **not**
gameplay, graphics correctness, long-term stability or FPS. The original
`neptune-pe` main remains a synthetic-fixture runtime. **No release ETA
can be claimed.** [R330 owner-native receipt and divergence](docs/R330-D-OWNER-NATIVE-SOAK-BLACK-SOURCE.md).

**R327 E workspace migration and owner-native memory guard (2026-12-04, INVESTIGATION):**
The public Git SHA-256 main checkout is now on E:, separate from the
historical SHA-1 Victory research repository. The owner reference tree
was copied to E: and all 66,757 files (5,964,858,782 bytes) matched
per-file SHA-256; R50 and R325 checkpoints also matched their sources.
The existing R325 native research executable ran the authorized owner
workload from its original D: storage path, but the bounded R327 run
crossed its 12 GiB private-memory guard at sample second 216
(13,491,208,192 bytes). Cooperative exit 0 is **not** a soak PASS.
Allocation owner, gameplay, second-plane pixels and FPS remain
UNKNOWN/BLOCKED. No destructive D: cleanup or inherited GPL runtime
release is claimed. [R327 migration and memory evidence](docs/R327-E-MIGRATION-MEMORY-GUARD.md).

**R325 owner-native Present writer correlation (2026-12-04, INVESTIGATION):**
On the existing GPL-derived Victory backend, local commit
`7f8eee997d974dfaeae3ecf8e357df8524b04910` records
**same-frame** first/second Present resource IDs alongside existing
GPU draw event logs, without any GPU mutation. Focused native
Win64 test **1/1 PASS**, full serial and 4-thread GPU tests
**297/0/34 ignored PASS** in these individual runs. The 120-second
owner title execution completed with verified cooperative shutdown,
original protected inputs unchanged and peak Win32 private memory
**5,940,260,864 bytes**. Frames **32, 64, 128, 256** have exactly
one Present witness each but **0 matching recorded render-target draws**
for either plane; writer before/through other GPU paths remains
**UNKNOWN**. Twelve selected-source PNGs are identical; native
960x540 decode found **0/518,400 nonblack RGB pixels**. Second-plane
pixels, final backbuffer, actual gameplay and FPS remain
**BLOCKED/UNKNOWN**. The intermittent WARP heap lifetime failure
from R324 is **not** fixed by a successful R325 four-thread run.
Public `main` still only includes original `neptune-pe` fixtures,
not the proprietary title or inherited GPL backend. [R325 exact
commands, source IDs, log hashes and limitations](docs/R325-OWNER-NATIVE-PRESENT-WRITER-CORRELATION.md).

**R324 physical Present pair and intermittent WARP heap lifetime (2026-12-04, INVESTIGATION):**
Owner Windows x64 title ran ~123.83 s with a cooperative exit.
Matched **38/38 same-frame** Present resource descriptors:
selected plane[0] **1920x1080 RGBA8** and plane[1]
**3840x2160 RGBA8**. Twelve selected-source PNGs remain
byte-identical black; second-plane pixels are **UNKNOWN**.
On a source-verified isolated Cargo target, the R321 four-thread
GPU suite passed 297/0/34 twice but reproduced **296/1/34 FAIL**
on another run: `inplace::tests::warp_a_title_buffer_in_place_shows_its_bytes_at_its_offset`
could not `VirtualFree(MEM_DECOMMIT)` after dropping its
WARP rig/heap; Win32 error **87**. Five single-test runs passed.
This is an intermittent resource-lifetime/concurrency defect,
not a reason to disable tests or claim gameplay.
[Exact native receipts, source and negative gate](docs/R324-NATIVE-PRESENT-PAIR-WARP-LIFETIME.md).

**R323 pipeline-slot and test-binary provenance (2026-12-04, INVESTIGATION):**
R322 owner stderr has **29/35 warnings** for unimplemented
D3D12 device pipeline methods at vtable offsets `0x1c8` and
`0x218`. Source inspection found the same stub mappings in
VIctory, VIctory-NVIDIA, foxhound and ReVIctory; neither their
presence nor copy-pasting a fork proves the cause of black frames.
A separate verification defect was detected: with one shared
Cargo target directory, R321 full suite reported 296/34 tests
and omitted its R321-only test, though R321 source requires
297/34. That green output is **not valid R321 regression evidence**.
An isolated target has shown the missing focused test (1 pass,
330 filtered); full parallel isolation remains unresolved.
[Raw test identifiers, source hashes and hypotheses](docs/R323-GPU-PIPELINE-AND-CARGO-PROVENANCE.md).

**R323 paired owner-native Present resource shapes (2026-12-04, INVESTIGATION):**
The continued, isolated GPL legacy backend now reports bounded first-plane
and second-plane resource descriptors at the same sampled Present frame.
Windows x64 RTX 4060 original-title run (~124 seconds, WM_CLOSE exit0,
input hashes unchanged) produced **38/38** complete paired records:
first-plane Texture2D **1920x1080 RGBA8** and second-plane Texture2D
**3840x2160 RGBA8**, with distinct opaque resource identities in all
38 pairs. Exact R323 diagnostic EXE SHA256
`C40FD2DF044FFC5DB3026256FCC5009BC8BC40378578613475BCE5AB435D171A`;
full native serial GPU test **297/0/34 ignored PASS**. Selected source
captures remain black (frame512: 0 nonblack / 518400), **not evidence
about second-plane pixels**. Gameplay and original-main title compatibility
remain UNKNOWN/BLOCKED; R321 parallel crash unresolved. Source/GAME
unpublished; ETA UNKNOWN.
[Owner-native frame-paired receipts](docs/R323-OWNER-PAIRED-PRESENT-RESOURCE-SHAPES.md).

**R322 owner-native second Present resource description (2026-12-04, INVESTIGATION):**
An isolated GPL legacy backend branch now validates the second-plane resource
vtable and reads only its scalar descriptor through bounded Win32 memory copies.
Owner-native Windows x64 RTX 4060 execution lasted ~124 seconds, used cooperative
WM_CLOSE (exit0), and returned **38/38** matching second-plane descriptors
`Some((3,3840,2160,28))` (Texture2D 4K RGBA8). Focused regression **1/1 PASS**,
recorded full serial GPU suite **297/0/34 ignored PASS**, and native executable
build **PASS**, SHA256 `4BF40FB7D891187FC2B8A5DF2B139966388177D1E94168D72FC0552E7F6A534B`.
Twelve captured selected-source PNGs had the same SHA; frame512 decoded to
**0 nonblack RGB pixels of 518,400**. This proves resource metadata, NOT
second-plane pixel contents or gameplay. Existing R321 parallel GPU crash
is unresolved. Source/GAME remain owner-local; production BLOCKED, ETA UNKNOWN.
[Native receipts, negative tests and rollback](docs/R322-OWNER-SECOND-PLANE-RESOURCE-DESC.md).

**R321 secondary Present plane retail ABI (2026-12-04, INVESTIGATION):**
The owner GPL legacy `queue::present_now` still copies only
plane[0]. Original R321 instrumentation incorrectly treated its
24-byte prefix as the full plane stride. Reference source inspection
(VIctory-NVIDIA, foxhound, ReVIctory) confirms **retail PresentX
descriptors are 72 bytes apart**. Isolated legacy commits `a928071c`
and `b6dec653` add a 72-byte layout invariant and checked reads of
unused plane[1] metadata. **Native Windows focused 1/1 PASS**;
**full serial GPU 297/0/34 ignored PASS**; **full four-thread GPU
FAIL** (test process access violation `0xC0000005`, cause UNKNOWN).
R321 game executable and physical scene NOT TESTED. Public main still
does not contain the inherited GPL runtime. No gameplay or FPS claim.
[Bounded source and native evidence](docs/R321-SECOND-PRESENT-PLANE-RETAIL-ABI.md).

**R317 owner-native two-plane ABI stride correction (2026-12-04, INVESTIGATION):**
The isolated inherited GPL Victory diagnostic initially used the
0x18-byte local `Plane` prefix as the array stride. A test-first
0x48-byte Xbox PresentX fixture reproduced the wrong read from an
0xA5 sentinel (RED exit101), then verified the corrected 0x48 stride
(GREEN 1/1). Windows x64 GPU tests passed **296/0/34 ignored**.
The exact native build passed, and a bounded authorized owner-title
run returned **37/37** second-plane `count=1` /
`ReadableResource` events, each with a per-process opaque resource
identity different from selected plane[0]. Cooperative WM_CLOSE exit0
and original game hash unchanged. This establishes distinct readable
plane resource pointers, **NOT** scene color, gameplay or parity.
A separate 120-second bounded native run confirmed 38/38 readable second-plane resources and different identities; exit0 via cooperative WM_CLOSE, 24 private-memory samples, net -6,750,208 bytes across 20 steady samples. No long-term leak proof. Legacy source stays isolated and unpublished. Current-main still
contains only `neptune-pe`; release BLOCKED, ETA UNKNOWN.
[Exact RED/GREEN, binary and private log hashes](docs/R317-OWNER-SECOND-PLANE-ABI-STRIDE.md).

**R320 WARP heap lifetime negative control (2026-12-04, INVESTIGATION):**
On original GPL legacy Victory source in an isolated local branch
`investigation/r319-warp-rig-lifetime-20261204`, exact commit
`3a17fd39` now tests that `MEM_DECOMMIT` returns Win32 error 87
while a D3D12 address-backed heap still owns pages, and that
decommit succeeds after dropping the GPU command rig and placed
resource. Native Windows x64 WARP focused **1/1 PASS**, complete
GPU suite with `--test-threads=1` **296/0/34 ignored PASS**,
and full suite with `--test-threads=4` **296/0/34 ignored PASS**.
Earlier R318 intermittent parallel decommit failure remains
**UNKNOWN**, not declared fixed. The R319 actual title GPU
Present source remained **all black**; neither this test nor public
`main` proves gameplay. No inherited GPL runtime source or owner
game assets were integrated.
[R320 exact commands and test log hashes](docs/R320-WARP-RIG-LIFETIME-NATIVE-CHECKS.md).

**R319 native 120-second title and WARP lifetime investigation (2026-12-04):**
Rebuilt the inherited GPL Victory diagnostics from exact local commit
`c16a98a4` on Windows x64. Native PE32+ binary
`DABE1C26846F455D1D2411BCF89E3D8EB1193DF2E221C81A63982235FB1E63CA`
passed smoke and the authorized title ran under owner process-session
PID 13356 for **124.289 seconds**. Owner-time-bound `WM_CLOSE`
was accepted, exit0, verified_stop, no force, protected hashes
unchanged. All **12 D3D12 pre-Present source PNGs** from frames
1..2048 have identical SHA and decode to **518400/518400 black
pixels**. This establishes a runnable title process, **not gameplay
rendering**. Twenty steady samples (seconds 21..116) had net private
growth **+8339456 bytes**, but no long-term leak/stability proof.
R318 unchanged source full GPU serial and 4-thread checks both
**296 passed / 0 failed / 34 ignored**, while an earlier parallel
WARP decommit FAIL remains intermittent. Isolated local test-only
commits `a871d8d6` (live heap must pin pages) and `3a17fd39`
(drop WARP command rig before decommit) are **NOT TESTED** on the
modified branch; do not claim a fixed runtime. `plane[1]`, actual
scene rendering, FPS, residency and release readiness remain
**UNKNOWN/BLOCKED**.
[Complete R319 native/owner-private hash evidence](docs/R319-OWNER-NATIVE-120S-AND-WARP-RIG.md).

**R315 owner-native dual Present-plane observation (2026-12-04, INVESTIGATION):**
Continued the original 9-crate GPL Victory backend in an isolated
owner-local worktree (base R316 8b6bb98f, local commits ea0e32a2
and 8629e341). Native Windows x64 GPU tests **295 passed,
0 failed, 34 ignored** under --test-threads=1; the original
opt-in plane probe ran the authorized title `--execute`
on RTX 4060, cooperative owner window close, exit0, protected
input hashes unchanged. In **37/37 actual sampled present events**
the guest supplied `planes=2`, first plane `count=1`, while
legacy `queue.rs` selects only plane[0].resources[0].
Eleven same-run selected-source D3D12 capture PNGs, each 960x540,
contained **0 of 5,702,400 nonblack pixels total**. Thus
multiple planes from the actual game are **observed**, but
plane[1] content, the scene source, compositor semantics and
the root cause of black output are **UNKNOWN**. No arbitrary
plane switch or proprietary guest data published.
Original SHA-pinned read-only Windows log parser passed
1 synthetic positive, 8 negatives, and a signed exact 37-event
owner replay. Gameplay/FPS and public-main executable ability
to boot title remain NOT TESTED.
[Full private-hash evidence and rollback](docs/R315-OWNER-DUAL-PLANE-PRESENT-EVIDENCE.md).
R318's independent GPU Map fix and parallel WARP test failure below
remain separate, unresolved gates.

**R318 GPU Map unknown-state and WARP regression (2026-12-04, INVESTIGATION):**
Inherited Victory `capture::black` still fabricated a nonblack
result when GPU `Map` failed. The isolated legacy GPL worktree now
returns `None` for failed/null mapped readbacks, and preserves
`Some(true/false)` only for valid samples. Two local commits
`79b7bff1` (negative tests) and `c16a98a4` (small fix) were
recorded. Native Windows focused regression: **PASS 1/1**.
Default-parallel GPU suite: **FAIL 295/1/34 ignored** at an unrelated
WARP `VirtualFree(MEM_DECOMMIT)` assertion in `inplace.rs:1387`.
The exact failing test separately passed **1/1**, so concurrency or
GPU ownership remains **UNKNOWN**, not repaired. No R318 physical
gameplay run or scene-output proof exists. Public `main` remains
`neptune-pe`, not the GPL legacy game launcher.
[Raw evidence, source hashes and blockers](docs/R318-GPU-MAP-UNKNOWN-AND-WARP-REGRESSION.md).
Do not claim release readiness from the focused test.

**R316 physical GPU probe unknown-state fix (2026-12-04, INVESTIGATION):**
Original legacy Victory diagnostics contained a real false-positive boundary:
`Host::present` coerced `probe=None` into `Some(false)`, and the
queue later treated that as a confirmed nonblack frame. An isolated
GPL-derived source worktree now preserves `None` end-to-end. Actual
Win64 Rust RED returned exit101, `Some(false)` versus expected `None`;
GREEN passed the same test and the **294 passed / 0 failed / 34 ignored**
Victory GPU suite. New offline diag executable SHA256
`8C1F0B5A89DA3569CCA4CDCF7057456E7393E93A5DE170939268748AB0394ACD`
was used for an owner-native 53-second title test, PID18780, cooperative
WM_CLOSE and exit0. **Zero black-transition warnings** were observed in
that short run, compared to 132 in the earlier seven-minute R313 run;
different settings and exposure mean this is NOT a matched performance
comparison. Eleven GPU present-**source** PNGs were still fully black.
No playable gameplay or corrected scene output is claimed. The code
change remains in a separate GPL legacy investigation branch; public
`main` still builds original `neptune-pe`, not this Victory title runtime.
[Native hashes, negative regression, limitations and rollback](docs/R316-OWNER-UNKNOWN-GPU-PROBE-FIX.md).

**R314 source-level Present provenance correction (2026-12-04):**
Source inspection of the owner-pinned Victory `host.rs:10641–10684`
shows the final PNG is `capture::read_back(..., texture)` of the
**source texture passed to `Host::present()`**, NOT of the
swapchain backbuffer. `CopyResource(&back, texture)` and DXGI Present
are distinct subsequent operations. Thus the same-frame evidence
means two colored intermediate targets and a BLACK **selected source
texture/readback**, not proof that the swapchain turned colored pixels
black. First missing guest output-writer or resource-identity
divergence remains UNKNOWN.
[Source SHA and API call chain](docs/R314-PRESENT-SOURCE-TEXTURE-PROVENANCE.md).

**R313 owner same-frame GPU render-target versus black final (2026-12-04, INVESTIGATION):**
Ran the original Victory diagnostics runner with `VICTORY_SHOT` and
`VICTORY_CAPTURE` together on authorized owner hardware, natural
exit0 and source/GAME/runner SHA unchanged. The completed frame2367
shot contains 21 real D3D12 target snapshots (12 nonblack, 9 black).
Two 1280x720 RGBA8 render-target snapshots, transitioning from
`RENDER_TARGET` to `COPY_SOURCE`, have nonblack RGB in **all**
921,600 pixels each. The final GPU readback of **the same frame2367**
remains entirely black (518,400 pixels). An original SHA-pinned
WinPS5.1 verifier passed test-first RED/GREEN, 1 positive and 6
negative cases, plus exact owner 21-stage/final replay with signed
receipts. This is same-run GPU output evidence, NOT verified gameplay:
these colors could be debug/fallback data. First incorrect composition
command, descriptor binding or resource identity remains UNKNOWN.
[Exact source, execution receipts, SHA metadata and rollback](docs/R313-OWNER-SAME-FRAME-RT-BACKBUFFER-CONTRAST.md).

**R312 owner-native per-pass GPU shot and pipeline readiness (2026-12-04, INVESTIGATION):**
Used the original Victory `VICTORY_SHOT` diagnostics on the owner's
authorized title without rewriting or publishing its GPU shaders.
An R310 completed frame-2880 shot had 30 genuine D3D12 target
snapshots: **20 contain nonblack RGB pixels** and 10 are all black.
One 1280x720 intermediate target had **495,841 nonblack pixels**.
The original SHA-pinned, WinPS5.1 read-only event parser, using
one positive and five negative synthetic cases, replayed the actual
6,265-row owner log: **3,917 dropped draw/dispatch events**,
including 3,699 pipeline queued on first use and 74 claimed by a
builder. The source uses a default 500-ms per-frame wait budget;
these are observed pending phases, not proof of shader correctness.
A separate R311 warm-cache test naturally exited but its shot was
**incomplete** (no `done`), so its 4,727 observed drop rows
cannot establish a speedup or regression. R308 final readback PNGs
were black in a DIFFERENT native run. The exact first divergent
graphics stage is still UNKNOWN and gameplay NOT TESTED.
[Raw SHA-pinned local receipts, source bounds and rollback](docs/R312-OWNER-PIPELINE-SHOT-DROP-EVIDENCE.md).

**R309 owner D3D12 GPU readback pixel proof (2026-12-04, INVESTIGATION):**
Reused the original nine-crate Victory `diagnostics` build rather
than rewriting its capture path. Owner native R308 `--execute`
completed with normal exit 0 and emitted fourteen
`frame-{1..8192}.png` D3D12 copy/readback captures at 960x540.
All fourteen files had **identical SHA-256** and all 7,257,600
decoded pixels were opaque black. An original SHA-pinned read-only
WinPS5.1 verifier passed test-first RED/GREEN (2 positives,
5 negatives), then exact 14-file owner replay with signed receipts.
GitHub CI runs synthetic tests only; owner-private game PNGs remain
on D:. This establishes **black output in the GPU readback
capture path**, unlike earlier nonforeground PrintWindow only.
It does not identify whether a shader, PSO, resource transition,
copy or synchronization failure caused the black image, and it
does not prove gameplay. The existing `VICTORY_SHOT` pass-level
diagnostic is the next evidence boundary.
[Reproduction, source, raw hashed results and rollback](docs/R309-OWNER-GPU-READBACK-BLACK-PNG.md).

**R308 actual pre-Present GPU source pixels (2026-12-04, INVESTIGATION):**
The separate SHA-pinned legacy Victory diagnostics build was replay-built offline
on owner Windows x64 without changing the protected release. A new owner-native
title test (PID 2292, natural exit 0 after **28.201 seconds**) captured
10 GPU source-texture PNGs *before* DXGI Present. All 960x540 files
had identical SHA-256; a full decoded image witness established
**518,400 black pixels and zero nonblack pixels** in frame 256.
This is more direct than nonforeground PrintWindow, but it does not
prove which shader, descriptor, PSO, residency or fence caused the absence
of scene color. It is **not gameplay**, not 120-second soak, and not FPS
parity. The original bounded SHA-pinned Windows PowerShell pixel oracle
passed its synthetic controls and exact private-frame replay; CI runs
synthetic cases only. No private PNG, title executable or game data is
published. [R308 proof boundary and private hashes](docs/R308-PREPRESENT-GPU-BLACK-SOURCE.md).

**R307 owner native DXGI Present and process soak (2026-12-04, INVESTIGATION):**
An already-running SHA-pinned legacy `victory.exe --execute` (PID 3252)
produced 357 independently captured DXGI Present intervals on owner Windows
(33.332 ms mean, 33.877 ms p95, 34.433 ms p99, 30.001 Hz cadence).
A separate owner-private 120-sample process observer spanned 119.984 seconds.
The original bounded, SHA-pinned, read-only PowerShell 5.1 verifier passed
nine synthetic negatives and exact owner CSV replay; Windows CI runs only
synthetic tests. Nonforeground PrintWindow captures showed black outside HUD,
but cannot prove visible scene content. This validates Present cadence,
NOT playable GTA VI, game-render FPS, scene pixels or a black-frame root cause.
[Private-artifact hashes, replay and rollback](docs/R307-NATIVE-PRESENTMON-SOAK.md).

The original owner R304 launcher was additionally **launched in this verified
session** using the active DEADBYTE process profile's one allowed PowerShell
`-Command` argument. PID 3252 ran 2026-12-03T18:07:00Z to 18:19:53Z,
**natural exit 0 after about 773 s**, and source/game/runner hashes remained
unchanged. Source-bound GPU queue reported nonzero host draw/dispatch paths.
A separate native 24-bit per-pixel differential confirmed 1,718,874 black
non-HUD pixels in both offscreen captures; this is **not** actual D3D12
backbuffer readback, and is **not** gameplay evidence.
The existing `diagnostics` feature has the next pre-Present readback path.
[Owner launch receipts, source bounds, PNG differential and rollback](docs/R307-OWNER-NATIVE-TITLE-PRESENT-EVIDENCE.md).

**R306 fatal native GPU marker regression (2026-12-04, INTEGRATION):**
The original R240/R254 GPU event verifier could accept a complete
synthetic PASS transcript alongside one of three native failure-exit tokens
(adapter absent, device LUID mismatch or unsupported mode).
Test-first RED exit 101 demonstrated the false receipt. The bounded fix
rejects those tokens at either end of a transcript without changing GPU
submission or resource ownership. Owner native Windows validation:
263 Rust tests PASS, zero FAIL, 5 ignored, plus fmt, strict Clippy, build
and source-policy PASS. Hosted exact-head CI is a separate merge gate.
No new game execution, Present proof or gameplay FPS.
[Source, negative controls and raw evidence](docs/R306-FATAL-GPU-RECEIPT-MARKERS.md).
**R305 guest descriptor mirror boundary (2026-12-03 UTC, INVESTIGATION):**
Read the existing legacy Victory host code rather than rewriting it.
An RTX 4060 shader-visible heap holds 1,000,000 descriptors in the
measured configuration; legacy Victory reserves 262,144 dynamic slots
and one null descriptor. That leaves **737,855 title descriptors**
(valid indices 0–737,854), not a million title slots.
The legacy `HostHeap::mirror` already warns on a new out-of-range
title-slot high-water and records `for_draw`.
An original SHA-pinned read-only classifier was developed using
a test-first RED, 2 synthetic positives and 9 negative cases on owner
Windows PowerShell 5.1. The exact historical R297 title log showed
**zero emitted mirror-OOB warnings**; this is `UNKNOWN` for actual
shader index access, first GPU submission and gameplay.
The managed owner title launch was denied by process profile argument
bounds, so **no new game or long-soak run was performed**.
[Actual source, signed native receipts and repro](docs/R305-DESCRIPTOR-MIRROR-FIRST-USE.md).

**R303 owner physical RTX 4060 shader-visible descriptor capacity (2026-12-03, INVESTIGATION):**
A new original C/Windows SDK native fixture **ran on the owner's actual RTX 4060**,
PCI vendor 10DE, device 2882, WMI driver 32.0.16.2101, Windows 11 build 26300,
Resource Binding Tier 3. It directly called `CreateDescriptorHeap` for
shader-visible CBV/SRV/UAV heaps and immediately released each created heap.
999,999 and 1,000,000 views succeeded (HRESULT 0x00000000);
1,000,001, 1,245,184, 1,507,328, and 2,097,152 were rejected
(HRESULT 0x80070057). This **confirms the host-cap warning**
seen in the earlier native title log, but does **not** prove
which guest descriptors were accessed or why the game remained black.
No game executed in the R303 experiment; renderer FPS and gameplay
remain NOT TESTED. Exact original source SHA-256
`5E3896057ACD698D60101BDCF143F90307B6CC593F4E9FD4F8846B4E99FCAD36`;
signed owner native execution receipt `d31809938a8b67fe99225ddb`
verified after cross-MSVC C4127 ABI fix (the first owner run is retained in the R303 evidence record). Hosted Windows CI builds only the native C ABI/CLI self-tests
and is not a physical GPU witness.
[Raw six-count hardware results, commands and rollback](docs/R303-PHYSICAL-D3D12-DESCRIPTOR-LIMIT.md).

**R303 PSO atomic call high-water (2026-12-03, INVESTIGATION):**
The 29 sampled PSO warnings in the owner's R297 log represent
at least 16,384 native method calls (0x1c8) and 2,048 (0x218).
The original R302 source-bound classifier now preserves
per-slot maxima and still rejects unknown vtable slots.
Owner Windows PowerShell 5.1 RED/GREEN and exact pinned
24,888-byte owner log replay PASS; seven synthetic negatives
and the forged BCPack module guard remain intact.
These are attempted method calls, not successful pipelines,
title rendering, DXGI Presents or gameplay FPS.
[Source, original receipts and rollback](docs/R303-PSO-CALL-HIGHWATER.md).

**R302 strict native PSO-slot contract (2026-12-03, INTEGRATION):**
The existing GPU warning classifier now rejects method slots other
than 0x1c8 and 0x218, the only two documented unknown-pipeline methods
in the pinned historical device vtable. An owner Windows PowerShell
5.1 test-first mutation previously accepted slot 0x3f8 (RED) and
now rejects it (seven synthetic negatives PASS). Exact owner-private
stderr replay still classifies 51 warnings with unchanged counts.
This fixes diagnostic trust, NOT the game's black frame or FPS.
[Evidence and rollback](docs/R302-PSO-SLOT-INVARIANT.md).

**R302 owner native first-hop GPU warning analysis (2026-12-03, INVESTIGATION):**
Post-R301 original Windows stderr is now classified with an exact
in-memory SHA-256 pin, strict UTF-8, six synthetic negatives and a
positive test on Windows PowerShell 5.1. Owner log classification PASS:
51 warnings, 29 unimplemented pipeline calls (slots 0x1c8/0x218),
1 shader-visible descriptor heap cap (requested 1,245,184, host 1,000,000),
1 missing BCPack table path, 14 repeated texture uploads, 2 host-policy
refusals and 4 CPU instruction emulations. This is **not proof** of the
root cause of black output; current guest RIP, Present provenance and
gameplay remain UNKNOWN / NOT TESTED. The initial R302 C++
heap-size experiment failed compilation with MSVC C1060. A later, separate
R303 native C experiment executed successfully and measured the host limit;
see the R303 physical hardware record above. No title, shader or
proprietary bytes were pushed. Main remains the original small neptune-pe,
while the legacy full runtime is not wholesale transferred.
[Owner receipts, source correlation, limitations and rollback](docs/R302-OWNER-FIRST-HOP-WARNING-CLASSIFICATION.md).

**R301 owner physical title-window black-frame witness (2026-12-03, INVESTIGATION):**
A distinct owner interactive Windows session launched the existing original
9-crate Victory-derived `victory.exe` with `--execute`, after SHA/AST/disk
preflight. The owner machine confirmed native PID 16160 and its foreground
window. Twenty read-only OS samples spanning 206.129 seconds confirmed
process survival and increasing CPU time, without terminating the process.
Two local-only 1818x993 Win32 GDI captures 118.662 seconds apart showed a
yellow FPSBox HUD over black output: outside the 480x180 HUD mask,
**0 of 1,718,874 RGB pixels changed**. HUD 30 FPS is not verified renderer
FPS. Process survival PASS; **non-HUD visual progress FAIL** in this
observation; guest RIP, GPU first failure and playable gameplay UNKNOWN/
NOT TESTED. No images, title bytes or shader assets were pushed.
[Owner SHA256-bound receipt, first difference and rollback](docs/R301-OWNER-PHYSICAL-BLACK-FRAME.md).

**R299 owner Windows bind-byte integrity (2026-12-03, INTEGRATION):**
The existing R298 read-only classifier now SHA-256 hashes the **exact
byte array parsed** and matches both the prior disk digest and the owner's
expected digest; before/after disk hashes alone could not prove that
identity. On Windows PowerShell 5.1 the test-first RED exited 1 (missing
helper); fixed GREEN exited 0 with 2 new mutation negatives, 6 existing
negatives and the existing positive. The private pinned owner transcript
then passed with 5 images / 134 HLE / 718 host / 72 title / 0 missing.
A fresh legacy native bind-only replay also exited 0 with unchanged
runner/title SHA-256. Guest entry, gameplay, FPS, graphics and long title
soak remain NOT TESTED. Process-session root authority denied the
unbounded launch path; no permission bypass or timeout-induced game kill
was attempted. Current `main` is still the small `neptune-pe`, not the
legacy full runtime.
[Reproduce and rollback](docs/R299-PARSED-BIND-BYTE-IDENTITY.md).

**R300 process soak sampler (2026-12-03, EXPERIMENTAL):**
Owner Windows PowerShell 5.1 test-first RED/green produced five real
PowerShell-process samples and rejected six negative cases. The
original `tools/r300-process-soak.ps1` records only OS process
liveness, CPU time, private bytes, working set, thread/handle counts,
a private CSV SHA-256 and identity guards, without launching, injecting,
suspending or terminating any target. The existing GAME-launch
preflight rechecked source-pinned binary/title hashes and disk space,
but live Desktop text injection was denied when foreground pixels
changed. No guest entry or gameplay was observed.
Hosted Windows CI requires the selftest on exact PR head.
[Repro, receipts, boundaries and rollback](docs/R300-OWNER-PROCESS-SOAK.md).

**R298 legacy full-runtime bind evidence (2026-12-03, owner Windows):**
The owner retains a complete 9-crate Victory-derived NEPTUNE runtime in a
separate source checkout. A fresh Rust 1.100 release build at original clean
Git HEAD `a4d6749a` produced an actual `victory.exe`; its bind-only
run against the unchanged owner-authorized title mapped five images and
reported 134 HLE, 718 host, 72 title bindings and **0 missing**.
The exact transcript, pinned by SHA256, was validated by the original
`tools/r298-legacy-bind-evidence.ps1`; its six synthetic negatives and
positive ran on the owner Windows machine. GitHub Windows CI also
requires the synthetic contract. No `--execute` was passed; guest
execution, rendering and gameplay remain NOT TESTED.
This legacy loader is NOT part of the small GitHub `neptune-pe` main crate,
and historical GPL/BCPack provenance prevents blind wholesale source copying.
[Source, observed receipts, migration limits](docs/R298-LEGACY-LOADER-BIND-EVIDENCE.md).

**development workspace, not a playable release.**

**R298 DXIL negative-case host parity (2026-12-03, INTEGRATION):**
Owner Windows PowerShell 5.1 exposed an actual test-harness failure in
R271 shader precompile: the expected invalid-HLSL compiler stderr was
promoted to a terminating error before the negative assertions. The
pre-fix owner test exited 1 at line 167 after seven previous positive
and cache-corruption markers. R298 captures expected native stderr
under scoped nonterminating error policy, restores the strict policy
afterwards and adds an independent PowerShell 5.1 Windows CI step to
the existing pwsh 7 regression. Final-head CI and post-fix owner replay
are not yet asserted here. No title shader, GPU gameplay or boot claim.
[Reproduction, evidence and rollback](docs/R298-PS51-DXIL-NEGATIVE-CAPTURE.md).

**R297-GPU owner physical D3D12 event-ledger replay (2026-12-03, EXPERIMENTAL):**
On owner Windows x86-64 / RTX 4060 (10de:2882), the original
R240 native D3D12 fixture completed four real GPU copies, four
fences and 16,384 bytes of exact readback. The owner-private 4,958-byte
event trace (SHA-256 F5735A6CCF00EA0DD8CC7D51F09940394BB9D716D4DAF2DC922E680FEA9DC4F5)
was replayed by the existing R256/R235 Rust verifier: one owner test
passed, no outstanding reservations, 196,608-byte planned high-water.
A separate fail-closed replay-only PowerShell tool pins source and
trace hashes; synthetic CI negative controls verify six rejection
paths without running the GPU. No Victory code was imported, and no
title, rendering, FPS, shader translation or gameplay was executed.
[Full evidence, commands and rollback](docs/R297-GPU-LEDGER-REPLAY.md).


**R297 owner admission runner integrity (2026-12-03, INTEGRATION):**
An exact-main Windows x64 native build ran five owner-local metadata probes.
Observed 68 import modules / 587 symbols / 5 reviewed / 582 unresolved,
first gap module 1 thunk 4; guest ABI/bindings/execution remain zero.
The original R288 admission runner could change during its probes and still
print PASS. R297 synthetic test-first RED observed a false success
(`R297_MUTATED_RUNNER_ACCEPTED exit=0`). The fix rehashes the runner
after the final probe, before PASS; Windows GREEN confirmed both title-
mutation and runner-mutation negatives plus the real read-only title gate.
No arbitrary title code executed. Hosted exact-head CI remains the merge
gate. Boot BLOCKED; gameplay, FPS and title soak NOT TESTED, ETA UNKNOWN.
[Raw scope, exact commands, limits and rollback](docs/R297-OWNER-RUNNER-INTEGRITY.md).

**R296 exact HANDLE-to-PID import contract (2026-12-03, INTEGRATION):**
The existing R290 original synthetic Win64 IAT already calls
GetCurrentProcess() -> HANDLE and GetProcessId(HANDLE) -> DWORD through
a pinned kernel32 provider. The bounded read-only import audit now
classifies that exact named GetProcessId prototype separately from
DWORD(void) and HANDLE(void) for kernel32.dll only. Five synthetic
negative cases reject wrong names/modules/ordinals and corrupt later
IAT bytes. Test-first Windows RED observed E0609; exact-head GREEN CI
is required before merge. This adds **no** title IAT binding, guest
service implementation or title execution. GAME BOOT BLOCKED, actual
gameplay/FPS and title soak NOT TESTED; ETA UNKNOWN.
[Contract, negative cases and rollback](docs/R296-HANDLE-TO-PID-IMPORT-CONTRACT.md).

**R294 FPSBox Present timestamp admission (2026-12-03, EXPERIMENTAL):**
An original `PresentStampGate` accepts caller-provided monotonic integer
microsecond timestamps. The first stamp only primes an epoch; equal,
backward and unrepresentable (>u32) intervals are rejected without
changing history. Explicit reset clears both epoch and frame ring.
Three negative/boundary tests cover exact deltas and u64/u32 extremes.
This does not hook a DXGI Present event or prove frame provenance.
Title boot BLOCKED; gameplay/FPS/title soak NOT TESTED.
[Source and rollback](docs/R294-PRESENT-TIMESTAMP-GATE.md).


**R293 Win64 epilog evidence correction (2026-12-03, INTEGRATION):**
The R251/R259 two-import and R290 process-handle callers previously
reported successful native epilog unwind after probing offset +16, which
is their body rather than their true epilog (+36 or +31). The fixed
caller now explicitly checks its real add-rsp/ret bytes and exercises
RtlVirtualUnwind there before marking epilog proof. Source-bound
mutants at each epilog must fail closed. [Evidence and replay](docs/R293-WIN64-EPILOG-UNWIND.md).
The change does not admit title execution, GTA VI graphics, F1 HUD or gameplay.
PR-head hosted CI is required before treating R293 as verified.

**R293 FPSBox chronological frame history (2026-12-03, EXPERIMENTAL):**
`FrameRing::copy_recent_into` copies the newest bounded frame intervals in
oldest-to-newest order into a caller-owned buffer, including 4096-slot
wraparound. No heap allocation, sorting or GPU call in this readout.
Deterministic tests check empty, truncation, reset and 8449-event scalar
differential. Tests were committed before the fix; pre-fix RED NOT OBSERVED.
Final-head hosted CI is required. This is a graph-data substrate, not an
overlay or source of actual Present samples. Game boot BLOCKED; FPS/title
soak NOT TESTED.
[Code, test scope and rollback](docs/R293-FPSBOX-CHRONOLOGICAL.md).

**R292 FPSBox bounded frame telemetry (2026-12-03, EXPERIMENTAL):**
An original fixed-capacity 4096 x u32 frame interval ring is present in
src/frame_timing.rs. It records O(1) with no heap allocation; an on-demand
snapshot calculates nearest-rank p50/p95/p99 and separate slowest-mean
1%/0.1% low in milliFPS. Tests cover zero rejection, 4097-sample rollover,
8192-sample scalar differential and u32 extrema. This data core has no
game integration, graphics overlay, F1 menu, real Present callback or measured
FPS; all are NOT TESTED. Current title entry remains BLOCKED.
[Scope, tests and rollback](docs/R292-FPSBOX-FRAME-TELEMETRY.md).
Hosted CI for R292 must pass at its final HEAD before integration.


**R288 owner-local title admission (2026-12-03, INVESTIGATION):**
A new source-pinned PowerShell gate runs five bounded metadata probes on an
owner-authorized title without executing guest code. Fresh Windows owner
proof: 68 import modules, 587 imports, 583 unresolved; first gap at
module 1 / thunk 1. The host API-set provider and export are present,
but verified guest ABI and bindings remain zero. Actual title run-verified
returns exit 2. The input SHA-256 was unchanged. Positive owner run and
negative controls for wrong runner SHA, missing input and reused evidence
path passed. A synthetic mutation test first exposed a false PASS marker
before final integrity checking (RED exit 1); moving the marker after the
final SHA check made the same negative pass (GREEN exit 0). Windows CI
requires this test and four deletion mutants.
[Commands, evidence limits and rollback](docs/R288-OWNER-TITLE-ADMISSION.md).
This is not title boot, gameplay, render parity, shader translation or FPS.

**R288 120-second owner GPU soak (2026-12-03, synthetic):**
On exact main 2fd8cc1, Windows / RTX 4060 completed 38/38
physical DXIL compute probes with correct 256-word readback and
GPU fence. Total measured process-loop duration: 120.729 seconds;
all 38 exits 0, no guard trip, original GAME SHA-256 unchanged.
This measures **synthetic repeated GPU invocation**, NOT gameplay,
frame time, title shader compatibility, native FPS, or production
long-session stability. Raw owner CSV SHA-256
D1C022B070AE33A71B9777BED97EA89842D4E3BBC4685D7D97570E459CD99E27.
Post-merge main CI run 46954361441 publication-policy and
windows-native: SUCCESS. [R288 evidence](docs/R288-OWNER-PHYSICAL-GPU-SOAK.md).
Title entry BLOCKED; gameplay/FPS/title soak NOT TESTED.

**R289 native CLI digest admission (2026-12-03, EXPERIMENTAL):**
Original Windows `tools/title-preflight.ps1` previously reported the
native executable's SHA-256 only after its successful run. It now accepts
`-ExpectedCliSha256` and rejects mismatches before the CLI runs; a second
hash check rejects changes before the success receipt.
Test-first RED exit101, GREEN 7/7 title-preflight cases; owner Windows
full Rust suite, strict Clippy, format and source-policy passed.
No arbitrary GAME execution or guest service binding is added.
[Reproduction and limitations](docs/R289-NATIVE-CLI-DIGEST-GATE.md).
Hosted exact-head R289 CI remains NOT TESTED until the PR run.

**R288 isolated binary provenance and GAME admission (2026-12-03, INVESTIGATION):**
A previously reused R287 target EXE did not match the recorded SHA-256.
A new build from clean exact source `0dc015fd` in a separate Cargo target
passed on Windows x86-64. Owner GAME triage returned 68 modules and
587 imports (583 unresolved), with 0 verified guest bindings.
`run-verified` returned exit 2 with `R247_UNSUPPORTED_TITLE_NO_EXECUTION`;
GAME SHA-256 remained unchanged. No title instructions executed.
[Owner investigation and reproduction](docs/R288-ISOLATED-TITLE-GATE.md).

**R287 native CI admission (2026-12-03, INTEGRATED):**
PR [#145](https://github.com/NEPTUNEEDER/NEPTUNE/pull/145) head
`0dc015fd` passed GitHub Actions `pull_request` run
[46953723537](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46953723537)
with both publication-policy and windows-native SUCCESS.
Squash merge `2fd8cc13` was read back on `main`.
The CI now executes the produced native metadata CLI and checks both
positive and negative admission behavior. It does not run title code.

**R286 Win64 IAT ownership (2026-12-03, EXPERIMENTAL):**
A synthetic two-DLL PE reused writable IAT cells and was incorrectly
accepted. R286 rejects overlapping IAT ranges including NULL terminators
without rejecting adjacent valid ranges. RED exit 101, GREEN after fix.
Commit 66989aa reconciles R286 with R285 current main. On owner Windows,
231 Rust tests passed (0 failed, 5 ignored); fmt, Clippy, build, source
policy and shader cache negatives passed. RTX 4060 D3D12 readback
4 x 4096 bytes and DXIL 256-word oracle passed. GAME run-verified
returned exit 2 without executing or modifying title bytes. GitHub
reports PR #143 merged into main; title execution is still BLOCKED.
[Evidence](docs/R286-IAT-DISJOINT.md).

**Migration boundary:** the new SHA-256 repository currently has one
`neptune-pe` package. The older SHA-1 `dev` workspace has nine Victory
crates including GPU, shader, loader and HLE. This is not a complete
1:1 engine migration. No title renderer, gameplay, FPS or title soak
is established by the current main. [Gates](docs/ENGINEERING-TIMELINE.md).

**R285 DXBC cache overlap rejection (2026-12-03, EXPERIMENTAL):**
RED synthetic cache accepted duplicate DXBC part offsets with a matching
SHA-256 manifest (exit 1). The original source-only precompile path now
rejects duplicate and overlapping part spans. Focused test GREEN 2/2,
source-policy SelfTest/RepoRoot PASS with CI deletion controls.
Owner RTX 4060 synthetic hardware replay passed four 4096-byte D3D12
copies and 256-word DXIL compute readback. Authorized GAME run-verified
rejected exit 2, with source SHA unchanged. [Owner hardware receipt](docs/R285-OWNER-HARDWARE.md).
Exact-HEAD R285 hosted CI NOT TESTED at this checkpoint. GAME boot BLOCKED;
gameplay/FPS/title soak NOT TESTED. [R285 evidence](docs/R285-DXBC-OVERLAP.md).

**R284 DXBC part bounds (2026-12-03, EXPERIMENTAL):**
A forged cache preserved DXBC magic, declared container size and matching
SHA-256 but moved a part offset beyond its readable header. Owner test-first
RED exit1; bounding each part header and payload then rejected both the
offset and length mutants (two negative cases). Source policy RED then GREEN,
14 native CI deletion mutants. Exact-HEAD PR #141 hosted
publication-policy and windows-native succeeded, and GitHub confirmed
the squash merge ff926961 on main. Title boot BLOCKED;
gameplay/FPS/title soak NOT TESTED.
[R284 evidence](docs/R284-DXBC-PART-BOUNDS.md).

**R284 read-only import family triage (2026-12-03, EXPERIMENTAL):**
`neptune-pe triage` reuses the R283 single-pass bounded PE scanner and
classifies only public module-family candidates for Windows host,
console HLE and other/unknown. No guest module names, import names,
game bytes, API pointers or IAT bindings are printed or published.
Owner synthetic RED 0/4 exit101, GREEN 5/5 exit0 including
near-match and malformed-ordinal negatives. Private owner GAME scan
exit0 with unchanged file SHA256; boot BLOCKED, gameplay NOT TESTED.
VIctory HLE/loader source inspected for architecture only;
its missing `hidapi` offline registry dependency blocked reference build.
[Implementation, provenance and rollback](docs/R284-IMPORT-FAMILY-TRIAGE.md).

**R283 redacted module coverage (2026-12-03, EXPERIMENTAL):**
The existing bounded PE32+ import scanner now exposes per-module
reviewed/unresolved counters, never names or code, via `neptune-pe coverage`.
Synthetic test-first RED 0/3 exit101, GREEN 3/3 exit0; owner GAME read-only
scan found 68 modules, 587 total imports, 4 reviewed public prototypes and
583 unresolved. Largest gap: module index 4 with 113 unresolved imports.
No guest code executed and no title boot or FPS claim.
[R283 source, negative tests and owner-only receipts](docs/R283-BOUNDED-IMPORT-COVERAGE.md).

**R282 verified main integration (2026-12-03, INTEGRATED):**
PR #133 merged by squash to main 654631d3 after genuine pull_request
GitHub Actions run 46938849742 completed SUCCESS at source 3f90907.
Both publication-policy and windows-native checks passed without bypass.
Owner RTX 4060 repeated the synthetic R259 DXIL compute probe 24/24
with zero failures in 72.427 seconds. This is repeated independent
process execution, NOT continuous title soak or gameplay evidence.
The reference VIctory-NVIDIA repo's own asset policy identifies BCPack
tables as NOT covered by its GPL source license; none were imported.
[Main merge and CI](https://github.com/NEPTUNEEDER/NEPTUNE/pull/133).

**R282 current-main combined native verification (2026-12-03):**
Two-parent commit `b40e32d` merged current main `654631d`
with our R281 branch. R280 exact public CreateThread import
metadata from main and our R272/R279/R280 strict shader cache
safety gates all survive. Owner clean Windows Rust **230 PASS /
0 FAIL / 5 ignored**, fmt/strict Clippy/offline build and
source-policy PASS, RTX4060 original synthetic D3D12
PSO/fence/readback 256/256 PASS. Owner private GAME read-only
first gap advanced to module1/thunk1, but guest ABI/bound/
executed still 0; run-verified exit2, title SHA unchanged.
**Boot BLOCKED; gameplay/FPS/title soak NOT TESTED.**
Hosted final merge HEAD PR checks still require separately
observed SUCCESS; ETA UNKNOWN.
[Actual differential and rollback](docs/R282-MAIN-RECONCILIATION.md).

**R281 DXBC cache integrity verified (2026-12-03):**
Integrated team PR #137 source 014c5bdb into our previous R280
5e4e1ad as two-parent commit `716ce4b` without rewriting native
runtime. DXBC container size and bounded part table are checked
before cache reuse; forged magic/digest/size and preprocessor
negative controls PASS. Owner Win64 full Rust **228 PASS / 0 FAIL /
5 ignored**, strict Clippy/fmt/build/source-policy PASS, physical
RTX4060 synthetic D3D12 PSO/fence/scalar readback 256/256 PASS.
Owner GAME read-only import probe: guest ABI/bound/executed 0,
run-verified exit2, title hash unchanged. **Boot BLOCKED;
gameplay/FPS/title soak NOT TESTED.** Latest hosted PR CI
requires exact final HEAD evidence, not earlier runs.
No proprietary backend imported.
[Owner evidence and rollback](docs/R281-DXBC-RECONCILIATION.md).

**R280 combined integration verified on owner Windows (2026-12-03):**
Two-parent merge `1faa3ba` incorporates R275 checkout-root fixes and
team PR #137 R279 DXIL cache security tests without a rewrite. Full
Rust **228 PASS / 0 FAIL / 5 ignored**, rustfmt, strict Clippy,
offline build and source-policy PASS. R272 HLSL preprocessor negatives
2/2; R279 forged DXIL artifact magic 1/1 PASS. Physical RTX4060
original synthetic D3D12 PSO/fence/readback 256/256 words PASS.
Owner private GAME read-only probe confirms host export present but
guest ABI/bound/executed 0; run-verified exit2 twice and GAME SHA
unchanged. **Boot BLOCKED; gameplay/FPS/title soak NOT TESTED**.
Active main ruleset still requires true PR-context checks; hosted
exact combined HEAD CI has not yet been verified. ETA UNKNOWN.
[Reconciliation evidence](docs/R280-TEAM-RECONCILIATION.md).

**R275 checkout-root regression repaired (2026-12-03):**
The inherited title preflight, title-import admission and CLI native
tests still embedded compile-time absolute source directories. A
controlled off-checkout child returned a false PASS before the fix;
after commit `a87f78c`, all three harnesses reject foreign cwd.
Full owner Rust 228 PASS / 0 FAIL / 5 IGNORED, offline Clippy,
rustfmt, build, source-policy and R271 DXIL cache PASS. Physical
RTX4060 original D3D12 scalar readback 256/256 PASS. Owner GAME
first gap still has no verified guest ABI/binding/execution and
`run-verified` returned exit2 twice without mutation. **Boot
BLOCKED; gameplay/FPS/title soak NOT TESTED.** PR #131 merge
requires genuine pull_request checks, not manual CI. ETA UNKNOWN.
[RED/GREEN, commands and owner hashes](docs/R275-CHECKOUT-ROOT-FORENSICS.md).

**R274 required GitHub status check boundary (2026-12-03):**
Both hosted manual exact-head CI jobs on 81afbf7 passed in run
46933178121, but PR #131 and duplicate exact-source PR #135 still
show no required pull_request checks. Protected normal squash attempt
returned HTTP 405 `2 of 2 required status checks are expected`.
Main stayed at 85d8d45. No policy bypass. This CI scheduling/PR
admission defect is tracked in [R274 PR check evidence](docs/R274-PR-CHECK-ADMISSION.md)
and [GitHub issue #136](https://github.com/NEPTUNEEDER/NEPTUNE/issues/136).
Root cause UNKNOWN. GAME boot remains BLOCKED.

**R274 checkout-bound native CI and DXIL integration (2026-12-03):**
After merging current main 85d8d45 into the R271 DXIL source-cache
branch, owner Windows found a shared-Cargo-target false worktree
binding: 4/4 identity tests failed using a binary compiled with a
different source checkout. A fresh isolated target passed unchanged
source 4/4. Original focused fix `fdb908a` now uses runtime checkout
cwd and rejects non-checkout launches; focused tests 6/6 PASS.
Fresh full Rust 225 PASS, 0 FAIL, 5 ignored; source-policy,
strict Clippy, build and rustfmt PASS. RTX 4060 native D3D12 synthetic
GPU readback matched scalar 256/256 twice. Current native EXE inspected
the owner GAME file without mutation; all three `run-verified` calls
returned exit2 and guest execution 0. **Title boot BLOCKED, gameplay,
native FPS and game long soak NOT TESTED.** R274 PR #131 exact head
CI and main integration remain separate gates. ETA UNKNOWN.
[Commands, red/green and raw hashes](docs/R274-MAIN-DXIL-RECONCILE.md).

**R273 combined CI identity and DXIL source cache (2026-12-02):**
Merged the team's proven Windows manual-dispatch identity implementation
into our existing R271 precompile branch without rewriting the renderer.
Owner Win64 fresh regression: 223 Rust PASS / 0 FAIL / 5 IGNORED,
4/4 dispatch integration tests with 5 malformed ref negatives, strict
Clippy/fmt/build/source-policy PASS, RTX 4060 D3D12 compute 256/256
GPU readback PASS. Team R273 source `1383f30` and previous combined
source `be55930` both passed real hosted manual CI; combined run
46930201156 ended SUCCESS for both required jobs. The R274 reconciliation
with newer main requires a fresh exact-commit PR check before integration.
**Title boot BLOCKED;
gameplay, native FPS, FPSBox and title soak NOT TESTED. ETA UNKNOWN.**
[Original code/test lineage and owner evidence](docs/R273-MANUAL-DISPATCH-IDENTITY.md).

**R272 exact-main manual CI identity (2026-12-02, INTEGRATION):**
A real `workflow_dispatch` run on main `fb2bf70` passed publication
policy but failed Windows native source identity with
`R231_UNSUPPORTED_CI_EVENT`. The R272 source-only fix adds explicit
main/ref/repository binding while preserving SHA, Rust version and
clean-checkout checks. Owner native event probes PASS (2 positive,
2 negative); three synthetic dispatch-identity mutations rejected.
A hosted exact-main manual replay after merging R272 is still required.
**Title boot BLOCKED, gameplay/FPS/title soak NOT TESTED.**
[First divergence, raw receipts and rollback](docs/R272-MAIN-DISPATCH-IDENTITY.md).

**R271 synthetic shader precompilation (2026-12-02, EXPERIMENTAL):**
the original R259 Windows SDK DXC cs_6_0 fixture now compiles DXIL
once into a bounded source/compiler-hash keyed TEMP cache. Repeated
runs reuse validated DXIL rather than compiling HLSL each time.
Owner tests: HIT/MISS 2/2, invalidations 3/3, malformed/path negatives
4/4, native GPU 256/256 readback words on RTX 4060 for both cold and
warm runs. Full Rust 219 PASS, 0 FAIL, 5 ignored. CI source-policy
rejects 10 native gate mutations. No NVIDIA binaries or GAME bytes
included; no title shader ISA lifting or PSO caching yet. **Title boot
BLOCKED, gameplay/FPS/title soak NOT TESTED, ETA UNKNOWN.**
[Commands, hashes and scope](docs/R271-DXIL-PRECOMPILE-CACHE.md).

**R273 manual dispatch identity (2026-12-02, INVESTIGATION):**
A real manual dispatch on main fb2bf70 generated hosted run 46927167271.
The publication-policy job passed, but windows-native failed at
tests/ci-identity.ps1 because R231 rejected workflow_dispatch before
running any native regression. R273 reproduced that exact failure in a
test-first Windows integration probe (RED exit 101). The minimal identity
change now accepts only hosted, valid named branch dispatch refs while
retaining original SHA/rust/dirty checks, push semantics and PR merge
parent validation. Focused GREEN 4/4 tests: two positive refs, five
invalid refs, one nonhost denial and one push regression.
Fresh owner Windows offline Rustfmt, strict Clippy, full tests, build
and both source-policy gates all PASS. **Hosted R273 CI NOT TESTED
until this source reaches GitHub. Title boot BLOCKED; gameplay,
FPS and long title soak NOT TESTED.**
[First divergence and test receipts](docs/R273-MANUAL-DISPATCH-IDENTITY.md).

**R271 exact-main CI replay (2026-12-02, INVESTIGATION):**
The existing workflow_dispatch trigger is now merged on main fb2bf70.
Real GitHub manual run 46927167271 started on that exact source SHA.
It failed in R231 CI identity checking (not in Rust/native workload).
R273 is the bounded fix; the unchanged required jobs remain enforced.
[R271 exact-main replay boundary](docs/R271-EXACT-MAIN-CI-REPLAY.md).

**R269 exact native CI witness (2026-12-02, INVESTIGATION):**
The R268 CI wildcard accepted an invalid cases=100 witness as cases=10.
The owner Windows source-policy RED exited 1; exact case-sensitive
Cargo harness line checks now reject the wrong-count and wildcard
mutants (2/2). Local Rustfmt, strict Clippy, offline Rust regression,
build and both source-policy gates exited 0. The original combined PR
passed hosted publication-policy and windows-native CI; a rebased head
and final main still require their own exact-SHA CI observations. Read-only owner GAME inspection found 584
unresolved import contracts; run-verified returned exit 2 and the
original input SHA-256 was unchanged. **Title boot BLOCKED; game FPS,
gameplay and title soak NOT TESTED; ETA UNKNOWN.**
[R269 measured boundary](docs/R269-EXACT-NATIVE-CI-WITNESSES.md).

**R269 synthetic owned Win64 thread IAT (2026-12-02, EXPERIMENTAL):**
reuses the original R268 38-byte six-argument x86-64 PE caller and
R266 owned CreateThread lifetime, without importing GPL code or guest
machine bytes. Owner Windows measured 4/4 PE-IAT/thread results, 15/15
invalid arguments/source mutations rejected, and 32/32 owned thread
lifetime cycles. Full Rust suite 218 PASS / 0 FAIL / 5 IGNORED; offline
build, rustfmt, strict Clippy and fail-closed native source-policy PASS.
Owner GAME read-only gate still returns guest ABI/bound/executed = 0,
`run-verified` exit 2, with title SHA-256 unchanged. **Title boot BLOCKED;
gameplay/FPS/title long soak NOT TESTED; release BLOCKED; ETA UNKNOWN.**
[Full R269 evidence and exact boundary](docs/R269-OWNED-THREAD-IAT.md).
**R269 GPU failure witness (2026-12-02, EXPERIMENTAL):**
The R256 GPU trace verifier used to accept a complete synthetic success
transcript even if a real R240 native failure marker was inserted.
Test-first RED exit101 proved false-positive GpuReceipt admission.
A narrow exact-token check now rejects five observed native fault events
before or after the complete positive log (10 negative cases); focused
suite 13 PASS / 1 owner-only ignored, six CI bypass controls rejected.
Owner RTX 4060 later reran the synthetic R240 physical D3D12 fixture:
4 x 4096-byte GPU copies/readbacks, with the R256 bounded event ledger
replay passing for four jobs (196608-byte planned high-water).
Raw log SHA-256: 77BA739960D23F0E4319115BF9B517D01428AE6E71E5EFD94D0D7EBDA548BB52; raw log stays private.
This validates log consistency and a bounded synthetic GPU control,
not a rendered game frame, title FPS or guest execution.
[Commands, source and first difference](docs/R269-GPU-FAULT-WITNESS.md).

**R268 native six-argument IAT ABI (2026-12-02, EXPERIMENTAL):**
Existing original byte-exact PE32+ indirect IAT caller forwards six
u64 Win64 parameters into an owned callback, retains private W^X pages,
and unregisters unwind metadata before releasing memory.
The dedicated main CI checks 10 positive ABI cases, 12 oracle mutants
and 32 ownership lifetimes. No guest/title executable code is admitted.
[Original synthetic ABI evidence](docs/R268-SIX-ARG-IAT-BRIDGE.md).

**R267 exact-main Windows verification (2026-12-02, INTEGRATION):**
On original `main` `2033b24f` the owner ran 205 Rust tests (0 failed),
Rustfmt, strict Clippy, offline build and both source-policy gates: PASS.
Physical RTX 4060 synthetic D3D12 readback (4 x 4096 bytes) and DXIL
compute (256 words) matched their scalar oracles. Owner `GAME` read-only
API-set probe found the host KERNEL32 export but proved no guest ABI or
binding. `run-verified` refused title execution (exit 2); the private input
hash was unchanged. **Title boot/release BLOCKED, gameplay/FPS/title long
soak NOT TESTED, completion date UNKNOWN.** This is not a playable port.
[R267 commands, hashes and failure boundary](docs/R267-EXACT-MAIN-NATIVE-EVIDENCE.md).

**R266 sparse PE raw-backed Win32 pages (2026-12-02, EXPERIMENTAL):**
extends the existing R262 metadata plan and R264 private Windows
virtual reservation. A source-bound original PE32+ fixture (1024 bytes)
materialized exactly three 4 KiB PAGE_READONLY pages inside a 192 MiB
virtual address reservation, including exact raw header/section bytes,
zero-fill BSS and uncommitted gaps. Four Win64 integration tests PASS,
five source/layout negatives rejected, seven page/budget negatives
rejected, 64 reserve/copy/release cycles PASS. Nine CI bypass mutations
rejected by the required native job source contract. No guest entry
executed and no executable page allocated. Virtual reservation is NOT
working-set RAM savings. **Title boot BLOCKED, gameplay/FPS/soak
NOT TESTED, release BLOCKED, finish date UNKNOWN.**
[R266 raw evidence](docs/R266-SPARSE-RAW-PAGES.md).

**R264 public API-set loader first gap (2026-12-02, INVESTIGATION):**
on the owner GAME the first unsupported import remains module 1/thunk 0
under the public process/threads API-set l1-1-0. A fixed-literal
Win32 LoadLibraryW observation confirmed that this specific public
API-set contract maps to host KERNEL32.DLL, and GetProcAddress reports
the exact first export name present. No title import was bound, no
Xbox ABI signature validated and no guest code executed. The preexisting
R263 double-read first-gap symbol probe was fixed using one complete
bounded import scan; synthetic read-once negative catches a repeat scan.
Test-first RED exit101 -> GREEN 5/5 focused native tests; required
Windows CI rejects 10/10 fail-open mutations and preserves R263/R262
gates. Owner GAME/CLI SHA-256 unchanged; actual game execution admission
still rejects with exit 2. **Title boot and release BLOCKED; game
rendering, FPS and long soak NOT TESTED; finish date UNKNOWN.**
[Original R264 source and exact evidence](docs/R264-FIRST-GAP-APISET.md).


**R264 Windows sparse virtual memory ownership (2026-12-02, EXPERIMENTAL):**
added original SparseReservation over the existing R262 validated synthetic
PE layout. Owner Windows x86-64 VirtualAlloc reserved 192 MiB of address
space with MEM_RESERVE and selectively committed **8 KiB**; VirtualQuery
confirmed two private read-only committed pages and uncommitted synthetic
BSS. Four native integration tests, seven precommit mutants, five invalid
layout/budget cases, 32 explicit release cycles and a separate mid-batch
OS-state-drift unit test passed. Fail-closed CI source contract rejects nine
deliberate step/witness/throw mutations. No guest bytes were loaded, no
executable page was created, no guest instruction executed; **GAME boot
BLOCKED, title FPS/gameplay/soak NOT TESTED, release BLOCKED, ETA UNKNOWN**.
These are virtual-memory receipts, not measured RAM savings or GPU
residency. [R264 exact evidence](docs/R264-SPARSE-VM-OWNERSHIP.md).

**R265 minidump structural bound (2026-12-02, INVESTIGATION):** an original synthetic MINIDUMP_SYSTEM_INFO with a truncated 2-byte stream previously produced a false-positive FaultReport. Test-first RED exit 101; narrow 56-byte structure extent check; GREEN 4/4 minidump regressions including four invalid extents, one exact-length positive control and the CLI rejection/no-success-witness check; full owner Windows Cargo suite exit 0. This fixes read-only crash metadata admission only. Crash root cause UNKNOWN; title boot BLOCKED; gameplay/FPS/soak NOT TESTED. [R265 source and evidence](docs/R265-MINIDUMP-SYSTEM-INFO.md).
**R264 single-pass first-gap host observation (2026-12-02, EXPERIMENTAL):**
R263's host-name preflight replayed the same import metadata twice and
compared symbol counts only. Original Rust Read+Seek regression proved
6 header reads for the validated audit versus 12 for the host probe;
this allows a same-count name mismatch between scans. R264 now captures
the first unsupported name during the original complete validated scan,
using the existing fixed 256-byte stack buffer. RED 12 != 6, GREEN
6 == 6 and late-invalid IAT rejection 2/2 PASS on owner Windows.
Required native CI now executes R263/R264 together and source policy
rejects two absent R264 witnesses. No imported guest code bound, no
Xbox ABI proved, no title boot; gameplay/FPS/soak NOT TESTED,
production BLOCKED, ETA UNKNOWN.
[R264 first-difference proof](docs/R264-SINGLE-PASS-IMPORT-OBSERVATION.md).

**R263 first-gap native host-name presence (2026-12-02, INTEGRATION):** the first
unrecognized owner GAME load-time import is still module 1 / thunk 0 of
a public process/threads API-set. The new bounded, redacted, read-only
`neptune-pe probe-first-gap-host` reused R253/R255's validated PE parser
and R249's owned already-loaded kernel32 pin: the matching ASCII export
name is **present** in the host's kernel32 export table. No guest API-set
mapping, ABI signature, return semantics or title-service binding was
proved. TDD RED exit 101 / GREEN 3/3 native synthetic tests; 8/8 Windows
CI skip/throw/marker mutations rejected. Owner GAME and CLI hashes
unchanged; GAME still rejects native guest admission with exit 2;
**R263_GUEST_EXECUTED=0**, title boot BLOCKED, gameplay/FPS/soak NOT TESTED,
production BLOCKED, completion ETA UNKNOWN.
[Original R263 source and exact evidence](docs/R263-HOST-EXPORT-NAME-PRESENCE.md).


**R262 sparse PE32+ layout (2026-12-02, EXPERIMENTAL):** added the original read-only neptune-pe layout command for images larger than the existing 16 MiB synthetic mapper cap. On the owner GAME, the 10-section 184995840-byte virtual image was planned without reading or copying raw sections; 120180736 raw-section bytes and 64814080 zero-or-gap bytes were accounted for without allocating SizeOfImage. The original file's SHA-256 matched before/after. TDD native RED 0/2 -> GREEN 4/4, seven invalid-layout mutants, 1 GiB virtual-file header-only oracle with <=2048 bytes actually read, reordered-section differential, nine rejected CI bypass mutations and full owner Windows Rust/fmt/Clippy/build/source-policy PASS. **No image mapped, guest code executed 0, boot BLOCKED, gameplay/FPS/title soak NOT TESTED, production BLOCKED, finish ETA UNKNOWN.** [R262 source and first-difference evidence](docs/R262-SPARSE-PE-LAYOUT.md).

R259 synthetic DXIL compute (2026-12-02, INVESTIGATION): original CC0-1.0 HLSL compiled with Windows SDK DXC, D3D12 compute root signature and PSO created, one 256-thread dispatch submitted to the owner RTX 4060, fence value 1 completed and all 256 readback words matched the scalar CPU oracle. Strict MSVC and negative controls PASS. Exact-source [PR CI 46896118416](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46896118416) and [post-main CI 46896577979](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46896577979) both passed hosted compile/selftest and repository gates. This standalone fixture does not translate title shaders, draw a frame, or demonstrate gameplay/FPS. [R259 evidence](docs/R259-DXIL-COMPUTE-DISPATCH.md).

**R259 native API-set PID/TID execution (2026-12-02, EXPERIMENTAL):** extended the existing R251 exact synthetic Win64 PE32+ two-import caller to one published `api-ms-win-core-processthreads-l1-1-0.dll` DWORD(void) pair, mapped to pinned already-loaded Windows kernel32 exports. Test-first native RED 0/2 -> GREEN 3/3; seven byte mutants, oversized-source refusal, 256 serial + 256 parallel private W^X/IAT/unwind lifetimes, and five CI fail-open mutants verified on owner Windows. The R222 native DLL/TLS and RTX 4060 R240 physical D3D12 fixture passed. The owner GAME was inspected read-only: 68 modules, 563 names, 24 ordinals, 2 PID/TID candidates, 1 other typed prototype, 560 unresolved names and 24 unresolved ordinals; the first gap remains module 1/thunk 0 (unsupported-name). Original input unchanged; `run-win32-apiset-two-verified` and `run-verified` refused GAME, exit 2; title guest executed 0. **Synthetic host ABI PASS; actual title boot BLOCKED; gameplay/FPS/long soak NOT TESTED; release BLOCKED; ETA UNKNOWN.** [R259 technical evidence](docs/R259-NATIVE-APISET-IAT.md).

R261 live DXGI evidence integrity (2026-12-02, INTEGRATION):
the original R256 GPU-fence log verifier previously accepted a
missing live DXGI budget field as if the observation were complete.
Test-first native RED exit 101, then GREEN: four malformed snapshots
rejected and a real over-budget WDDM numeric snapshot accepted without
invented headroom rules. 12/12 focused synthetic regressions PASS;
six Windows CI bypass mutations rejected. Owner RTX 4060 physical
D3D12 4 x 4096-byte copy/fence/readback and fresh R235 receipt replay
PASS (planned high-water 196608 bytes, remaining charge 0).
No title renderer, residency manager, GPU FPS or game code execution.
The owner GAME read-only probe still reports 584 unresolved imports;
run-verified exits 2 and title boot remains BLOCKED.
[Exact R261 source and owner physical evidence](docs/R261-DXGI-LIVE-TELEMETRY.md).


R257 first-hop API-set PID/TID (2026-12-02, INVESTIGATION): current clean-room `neptune-pe` classifies two additional exact Win64 DWORD(void) public API-set names (`GetCurrentProcessId`, `GetCurrentThreadId`) from `api-ms-win-core-processthreads-l1-1-0.dll` using the existing shared bounded PE scanner. Test-first native RED 2 failures / GREEN 2 PASS, native CI missing-witness RED then GREEN 3 negative mutations, 15/15 import-contract tests, full Windows Rust/fmt/Clippy/build, R222 loader and RTX4060 R240 physical D3D12 fixture PASS. Owner private GAME input read-only: 68 modules, 563 named, 24 ordinal; two Win32 PID/TID candidates, one prior BOOL(HANDLE,BOOL) recognized, 560 named + 24 ordinal not recognized, zero title guest execution or service bindings. This is **metadata only**. External ReVIctory observations below are NOT executable-title evidence on public `main`. `GAME`, R50, `dev`, `ref` and all legacy sources remain owner-local; 1:1 history migration BLOCKED; Xbox boot BLOCKED; gameplay/FPS/soak on current main NOT TESTED. [R257 source evidence](docs/R257-APISET-PID-TID-FIRSTHOP.md).

**Public-main evidence boundary (2026-12-02):** the R39/R41 legacy
VIctory-derived results below are historical workspace reports and do not
prove that the current public `neptune-pe` source boots a title or renders
gameplay. The current R256 first API-set import prototype is classified as
metadata only; it is not a verified guest service binding. NEPTUNE main
title entry and gameplay remain BLOCKED / NOT TESTED. Completion date UNKNOWN.

**R257 external reference observation:** the owner ran a separate GPL
ReVIctory binary with `--execute`. One session terminated with Windows
`0xC0000409`; a later 20-sample read-only overlay/host-process probe
reported p50 95.3 ms, p99 131.9 ms and 1,626–3,064 draws/frame.
These are sampled HUD readings, not verified gameplay, long soak, or
NEPTUNE main execution. No ReVIctory source, BCPack tables, shader/cache
data or game assets were imported into this repository.
[R257 evidence](docs/R257-EXTERNAL-VICTORY-TELEMETRY.md).

**R258 original Windows crash forensics (2026-12-02):** bounded read-only
analysis of 128 existing owner WER directories found 127 valid reports,
1 rejected report and 17 distinct fault signatures. The most frequent
loader-binary cluster had 82 reports at module offset 0x19A92 with
exception 0xC0000409/subcode 7. Neither WER metadata nor the old overlay
proves the cause of the external abort, game frames, gameplay or native
NEPTUNE compatibility. R258 synthetic tests and Windows CI enforce
fail-closed WER signature parsing; no crash dumps, executable bytes, game
assets, excluded tables or disputed source are copied. The protected
R50/GAME remain unchanged. Native title boot and release BLOCKED,
gameplay/FPS/long soak NOT TESTED, completion UNKNOWN.
[R258 crash metadata evidence](docs/R258-WER-FASTFAIL-TRIAGE.md).

**R260 native x64 crash dump forensics (2026-12-02):** original
no-dependency 2 MiB-capped MINIDUMP parser and read-only
neptune-pe dump-fault CLI verified ten existing owner-local
victory_loader crash dumps with all source SHA-256 hashes unchanged.
Three fault/build signatures: seven dumps at 0x27A95/RSDS age4,
two at 0x27BC5/RSDS age3, one at 0x4CF65/RSDS age1. All ten record
0xC0000409 and parameter7. The two -9ff34b44 groups share a Rust
executable basename but differ in PE timestamp and PDB age; they
must not be attributed to the same executable build based on filename.
Eight malformed synthetic records plus a separate CLI bad-magic
negative are rejected; native Windows CI uses a required
PowerShell AST/source-bound gate with seven bypass controls.
No debugger stack, original binary/PDB, private dump content or
outside source copied. Crash root cause UNKNOWN; current-main
Xbox boot and release BLOCKED; title gameplay/FPS/long soak NOT
TESTED; calendar completion UNKNOWN.
[R260 minidump evidence](docs/R260-X64-MINIDUMP-EXCEPTION.md).

## machine path

The native CPU and shader translation paths converge at the host graphics API.

```mermaid
flowchart TD
    PE["PE32+ title image"] --> CPU["Native x86-64 execution"]
    CPU --> ABI["Platform ABI and runtime services"]
    ABI --> CMD["D3D12.X command translation"]
    ISA["Console GPU shader ISA"] --> IR["IR and control-flow recovery"]
    IR --> DXIL["DXIL generation"]
    CMD --> HOST["Host D3D12 and driver"]
    DXIL --> HOST
    HOST --> GPU["Physical GPU"]
```

this is not a source-level port of the original game. it is a compatibility
runtime with native CPU execution and shader recompilation. not every console
API or GPU behavior is implemented. CPU-native execution is not proof of
correct rendering, security, or gameplay.

## current executable evidence — 2026-12-02

The latest R255 investigation on the R256 source reuses the shared
`src/import_contract.rs` audit and does not duplicate the PE parser.
On the owner-authorized 120181760-byte private GAME file:
587 load-time imports, three reviewed Win64 API-set/Win32 *prototype* candidates,
584 unresolved, first contract gap module 1/thunk 0 (`unsupported-name`),
zero verified Xbox guest service bindings and zero guest instructions.
`run-verified` returned exit 2 with `R247_UNSUPPORTED_TITLE_NO_EXECUTION`.
Owner source and native CLI SHA-256 were unchanged.
Original Windows synthetic `import_symbols` 11/11 and
`import_contracts` 13/13, full offline Rust suite, Rustfmt, strict Clippy,
native build and source-policy gates PASS on the R255 linear integration
branch. Physical D3D12 fixture evidence is separate from gameplay.
Title boot BLOCKED; graphics parity, gameplay FPS and game soak NOT TESTED;
production release BLOCKED, completion ETA UNKNOWN.
[Read-only R255 receipt](docs/R255-FIRST-NON-CANDIDATE.md),
[dated milestones](docs/ENGINEERING-TIMELINE.md) and
[read-only pinned VIctory backend provenance](docs/R257-VICTORY-BACKEND-SOURCE-INVENTORY.md).
No VIctory GPU crate or restricted BCPack tables were added to the
current `neptune-pe` dependency-free codebase.

## historical VIctory evidence — not current-main proof

checkpoint: R41B, 2026-11-28. Executable evidence uses the R39F source baseline; R40A compares build profiles without changing release defaults. Windows 11 x64, Intel Core i5-12400F,
NVIDIA GeForce RTX 4060 8 GB. Rust 1.100.0.

| boundary | evidence |
| --- | --- |
| workspace regression | 686 passed, 0 failed, 40 ignored (exit 0) |
| source asset-policy check | 228 files passed in integrated regression |
| physical D3D12 two-flight publication | fence ordering verified on the test GPU |
| command-list retirement | fresh physical fixtures checked readback and completion |
| experimental AVX2 detiling | 24 held-out shapes matched scalar bytes; not default |
| CLI native entry point | two raw PE32+ fixtures returned distinct expected x86-64 results; two malformed/no-entry cases rejected |
| CLI console graphics ABI | strict IAT binding, valid memory-range witness and null E_INVALIDARG verified |
| Thin LTO | mixed CPU measurements; 520 passed, 0 failed, 40 ignored across formats, shader and GPU suites |
| actual title startup | user-reported R41A run reached menu, intro and credits; world rendering incorrect |
| real-game FPS / frame time | user-supplied R41A logs: menu near 30 FPS, lowest report 0.2 FPS, highest reported window mean 5731.8 ms; not a controlled A/B |
| long-session stability / VRAM peaks | not established |

R39C's synthetic AVX2 test measured up to 1.80x on a held-out CPU detiling
workload. some shapes regressed. this is not game FPS. the experimental
path stays disabled unless `VICTORY_DETILE_AVX2=1` is explicitly set.
unsupported CPU features and other layouts use the scalar path.

R38D's four-list admission bound is integrated. the bound is a count of
lists, not an exact memory limit. R39E fixes duplicate event ticks under concurrent waits. the
RED test observed four successful waits sharing tick 1; the corrected
implementation delivered four distinct ticks. eight further concurrent
rounds passed, together with seven GPU/worker fixture executions.
R39F adds process-lifetime heap worker stop, wake and join ownership.
The concurrent shutdown RED fixture falsely reported a live worker joined;
GREEN returns false for the second caller until the worker is joined.
Eight targeted executions passed on the integrated candidate, including
five physical GPU fixtures. Shutdown does not cover forced process
termination, and the wait budget does not bound arbitrary destructors.
Worker starvation and full title-level lifecycle are still open.
These are scoped tests, not an end-to-end gameplay or FPS result.

### native entry witnesses

R41A ran two hand-built PE32+ programs via the optimized runtime's actual
CLI and native entry point. The only code difference was one immediate byte.
The returned values were 23317927 and 23317926, respectively. A bind-only
run did not execute the entry point; a missing entry point and an invalid PE
signature were rejected.

R41B ran hand-built PE32+ import fixtures in strict mode, calling the
console graphics virtual-memory interface through the IAT. A valid
configuration returned a nonzero ordered address range; a null argument
returned HRESULT 0x80070057. This establishes the tested ABI path, not
GPU queue creation, rendering, or gameplay.

R40A Thin LTO showed mixed CPU microbenchmark results and zero readback
mismatches across 22 physical GPU copy fixtures. It remains experimental.
PGO has not been tested. No FPS comparison or playable release is claimed.

### local R42C experiment (not published source)

a user-run R41A session exposed long waits for title memory remapping,
dropped draws and incomplete world rendering. no gameplay pass is claimed.

R42C locally tests contiguous physical alias mapping in one host view
instead of one view per 64 KiB page. it is opt-in only. the controlled
Windows fixture with 32 pages and 128 remaps per sample measured a median
30.720 ms for the original path and 9.163 ms for the grouped path,
nine paired wins out of nine. the workspace regression was 687 passed,
0 failed and 41 ignored; an independent physical GPU copy fixture
returned 1 MiB with zero mismatches. these results are not game FPS.

the R42C implementation and executable are local candidate artifacts,
not part of the public branch. no new derivative code is published while
inherited source licensing remains unresolved.

### local R43 diagnostics checkpoint (not published source)

the legacy user directory contained 794 files but no persistent gameplay
trace. the existing tracing subscriber sent events only to stderr.
R43 adds a bounded per-process diagnostic log alongside stderr, with UTC
and monotonic timestamps, session and process identity, Rust thread IDs,
severity and subsystem. the default log directory is
`%LOCALAPPDATA%\NEPTUNE\logs`; `NEPTUNE_LOG_DIR` overrides it.
`NEPTUNE_LOG` takes precedence over the legacy `VICTORY_LOG`.
cache and persistent title data stay in their existing locations.

local verification: 689 workspace tests passed, 0 failed, 41 ignored.
a physical D3D12 copy fixture read back 1 MiB with zero mismatches.
a bind-only PE fixture produced four persistent tracing records.
the old user directory's 794 file hashes remained unchanged.

the log sink is synchronous, with a 64 MiB per-session limit and a
loss warning. stdout is not captured by this sink. the normal-return
footer does not establish successful title shutdown. gameplay logging
overhead, complete frame correlation, world rendering, pipeline
correctness and controlled gameplay FPS are still unverified.

the R43 implementation remains local. no new derivative code or
executable is published under the unresolved CC0-only licensing claim.

### local R44 pipeline boundary verification (not published source)

the stream parser previously accepted a zero-length description and did
not check the full size of known subobjects before reading their payload.
R44 locally validates the known prefix before decoding it. malformed
known extents return E_INVALIDARG. unknown subobject compatibility
behavior remains unchanged and is explicitly logged.

the focused regression covers 440 truncated lengths across four
subobject kinds and seven incomplete trailing headers, plus existing
valid-stream tests. GPU crate regression: 254 passed, 0 failed, 28 ignored.
a separate physical D3D12 fixture copied 1 MiB with zero mismatches.
these tests do not establish title pipeline creation or rendering parity.

the NVIDIA fork is a separate reference, not the NEPTUNE runtime.
frame generation throughput must not be reported as native FPS.
no new derivative source or executable has been published.

### local R45 diagnostic accounting (not published source)

the previous collector drained approximately every second but printed only
on a five-second reporting interval. R45 retains observations until the
report, bounds retained reason keys to 128 and each key to 512 bytes, and
counts overflow and reasons omitted from the top 40 separately. unknown
causes remain unknown. diagnostic observations are not unique draw counts.

local release workspace: 691 passed, 0 failed, 41 ignored. separate
physical RTX 4060 D3D12 copy fixture: 1 MiB, zero mismatches.
diagnostic pipeline tests: 6 passed. full diagnostic regression failed
with STATUS_ACCESS_VIOLATION in the profiler stack-walk test. isolated
R44 and R45 repetitions of that test passed 60,000 walks each; the
failure remains unresolved and is not attributed to the new collector.

no gameplay A/B, world-rendering parity or full CC0-only relicensing
claim. no new derivative source or executable distributed.

### local R46 native x64 unwind bounds (not published source)

a deterministic fixture exposed a saved-RBX read outside a 512-byte stack
copy: the previous guard accepted offset 512, width 8. R46 checks near
and far GPR/XMM save offsets, multi-slot operand lengths, and conservative
stack bounds before the OS unwinder. Eight focused cases passed.

local Windows release regression: 691 passed, 0 failed, 41 ignored.
GPU diagnostics regression: 276 passed, 0 failed, 27 ignored. Separate
profiler stress: 60,000 walks, 291,307 frames. Physical RTX 4060 copy
fixture: 1 MiB, zero mismatches. The earlier access violation is not
conclusively attributed to this defect; full stack-walk safety and
gameplay remain unverified. No performance improvement is claimed.

### local R47–R48 forensic logging (not published source)

R47 adds the Windows process and native thread IDs to timed records.
R48 seals the persistent sink under its existing mutex before writing the
terminal session marker. A live writer after close no longer appends
bytes to the file; late writes are counted and reported on stderr.
The footer describes pre-close losses, not subsequent stderr events.

local Windows release regression: 693 passed, 0 failed, 41 ignored.
GPU diagnostics regression: 276 passed, 0 failed, 27 ignored.
Separate RTX 4060 copy/readback fixture: 1 MiB, zero mismatches.
Both local executable builds passed. No new dependency or logging worker.
Historical session provenance, actual gameplay, world rendering and
performance remain unverified. The source licensing boundary is unchanged.

### local R49 pipeline variant selection (not published source)

The 64-entry target-format variant chain previously returned the original
pipeline on exhaustion, despite the incompatible requested format.
A synthetic selection regression reproduces this at the 65th distinct
format. R49 rejects that selection explicitly, records the pipeline key
and formats in a bounded warning, and counts the diagnostic observation.
Existing variants remain selectable. This does not expand variant capacity
or establish that any title reached the limit.

local Windows release regression: 694 passed, 0 failed, 41 ignored.
GPU diagnostics regression: 277 passed, 0 failed, 27 ignored.
RTX 4060 copy/readback fixture: 1 MiB, zero mismatches.
The existing depth-bounds PSO cache and render/readback test passed in
a separate run without a skip message. Both local executable builds passed.
No claim of gameplay, world rendering, or performance improvement.
Source licensing and publication boundary unchanged.

### local R50 bounded pipeline admission (not published source)

The early-to-requested promotion now transfers its queue reference instead
of retaining a second copy. Pending queue entries are capped at 4096.
Speculative early work is deferred at capacity; new demand work is claimed
for inline compilation outside the queue lock, rather than discarded due
to admission pressure. The first and power-of-two overflow counts are
logged. This bounds pending entries, not active compiles or memory bytes.
Inline compilation can increase title-thread latency; no FPS gain claimed.

Native Windows release regression: 697 passed, 0 failed, 41 ignored.
GPU diagnostics regression: 280 passed, 0 failed, 27 ignored.
Eight-thread promotion stress: 4096 distinct entries, each claimed once.
Physical RTX 4060 copy/readback: 1 MiB, zero byte mismatches.
Both local executable builds passed. Actual saturation through the title,
worker shutdown, world rendering and gameplay remain unverified.
Source licensing and publication boundary unchanged.

### local R51/R52 diagnostic investigation (not a release)

R51 native worker lifecycle fixtures observed six pipeline worker threads
before final save and zero after it. The full diagnostics regression still
aborted with access violation 0xc0000005. R50 remains the accepted local
checkpoint.

R52 reproduced a guard defect using the installed Windows RPC runtime's
chained x64 unwind metadata. A program counter on the second byte of a
multi-byte POP instruction is interpreted as POP RSP; the existing guard
accepted that partial epilogue at the end of a runtime-function range.
A conservative isolated candidate refused it. The same candidate also
refused a valid instruction boundary whose epilogue crosses that range.
Six standalone guard tests and one native metadata-lookup fixture passed.
No unsafe OS unwind was attempted by those fixtures. Full integration,
diagnostics regression, profile coverage and crash elimination are not
verified. No new gameplay or FPS result.

## tree

| path | purpose |
| --- | --- |
| `apps/victory` | native command line executable |
| `crates/victory-loader` | PE mapping, binding, execution |
| `crates/victory-hle` | console ABI and platform services |
| `crates/victory-gpu` | D3D12 objects, submission, memory, fences |
| `crates/victory-shader` | GPU instruction decoding, IR, DXIL generation |
| `crates/victory-formats` | texture layouts, detiling, codecs |
| `crates/victory-pipeline` | conversion and content-addressed cache |
| `crates/victory-pe` | executable and import-library inspection |
| `crates/victory-core` | configuration, logging, asset guards |
| `crates/victory-game` | title-specific interoperability |
| `xtask` | repository asset checks |

internal crate names, binary name and environment variables retain the
VIctory names for compatibility. no cosmetic rename of the ABI.

## build and verify

Windows x64. Rust toolchain pinned in [rust-toolchain.toml](rust-toolchain.toml).
D3D12 GPU with shader model 6.6; mesh shaders required for the world path.
hardware support is not a compatibility guarantee.

```powershell
cargo xtask install-hooks
cargo test --locked --release --workspace -- --test-threads=1
cargo build --locked --release -p victory
target\release\victory.exe --version
target\release\victory.exe --help
cargo xtask policy
```

add `--offline` to Cargo build and test commands when all dependencies are
already cached. ordinary synthetic tests do not require game files. ignored
tests are not passes; run the appropriate physical fixture separately.

For architecture and configuration see [architecture](docs/architecture.md)
and [example configuration](victory.example.toml).
Keep title files, cache and data outside the repository. the runtime is not
a security sandbox. do not execute untrusted images or use irreplaceable
original data as writable test input. use only files you are entitled to use.

## engineering rules

- fence completion before reclamation or descriptor publication
- bounded queues and explicit resource ownership
- actual native execution before a runtime claim
- scalar parity before ISA specialization; measure setup cost too
- no claimed speedup without paired measurements and raw samples
- preserve the known-good artifact and the rollback path
- no release label until rendering, gameplay, frame pacing and stability
  have been tested on hardware

R36 descriptor lifetime; R37 completion and retirement; R38 asynchronous
preparation; R39 SIMD; R40 build optimization; R41 integrated runtime.
A roadmap entry is not a completed feature.

## origin and license

NEPTUNE builds on [VIctory](https://github.com/Marvisak/VIctory) by Marvisak
and contributors, and the prior VIctory fork work. It is independent of
the original game's developers and publisher.

Preserved attribution from the inherited README:

- [VIctory](https://github.com/Marvisak/VIctory): loader, platform services,
  D3D12 backend, shader recompiler; GPL-3.0-or-later.
- [XCL](https://github.com/ivall/xcl): reference implementation, GPL-2.0-only;
  the inherited README describes its inspired fixes as written anew.
- myokex, [victory-amd](https://github.com/myokex/victory-amd) commit
  `c6dc4d8`, with contributions by Spexivus, joroyt and tightfall:
  memory-view guards; Joshua Odom, commit `10ea38e`: read-beside fix.
- inherited fork changes were developed with Claude Code, as recorded by
  the original author.

The [inherited README at R39C](https://github.com/redcubessockers/NEPTUNE/blob/7ed56c1f27d7f2237c2cc37f7ac810d574278a1c/README.md)
preserves the full credits, historical measurements and upstream notes.
Those measurements are not NEPTUNE results.

The repository's [LICENSE](LICENSE) is the GNU GPL version 3 text, and
the current `Cargo.toml` identifies `GPL-3.0-only`. Imported historical
VIctory components cannot be relicensed by README text. Inherited VIctory
code retains
its original licensing and required attribution. No CC0 relicensing of inherited
code is asserted. Third-party components retain their own licenses.

BCPack format tables are **not licensed by this repository's GPLv3 notice**.
R84 removes the previously embedded table data from the current source tree
and makes table loading opt-in via the locally supplied
`VICTORY_BCPACK_TABLES_PATH`. BCPack decoding fails closed if tables are absent.
[Asset policy](docs/asset-policy.md) explains this boundary. Prior Git commits
may retain the table file; source-tree cleanup is **not** history clearance.
Public source-history redistribution and release remain BLOCKED pending
provenance review and any needed authorized history remediation.

This repository is intended for original runtime source and synthetic tests,
not game files or derived game assets. Asset-policy PASS is not a rights grant.

No game downloads or executable game distributions are provided here.
