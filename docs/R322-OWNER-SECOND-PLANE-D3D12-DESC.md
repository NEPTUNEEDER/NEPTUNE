# R322 — Owner-native second Present plane descriptor and title soak

Date: 2026-12-04 Asia/Bangkok. Classification: INVESTIGATION.
Repo: NEPTUNEEDER/NEPTUNE. Public baseline:
`cdde9611f8c42a383cc8b0d17c26bbd4f04a4e1607715676eb6d28648070263d`.
Public `main` is original `neptune-pe` PE32+ and synthetic native D3D12 fixtures.
The inherited GPL runtime stays in owner-local investigation, not public main.

## Exact owner-local source and artifacts

- Worktree: `D:\Projects\NEPTUNE\investigation\R315-PRESENT-PLANE-20261204`.
- Source commit: `455d06f108e33685f09bc2dbb825ec8f76c1d40a`
  (`Inspect second Present resource description without GPU mutation`).
- Preceding fixture: `369892a73ac79913eb0af471d3efe52e864957f7`
  (`Test read-only Present resource descriptor boundaries`).
- Native `victory.exe` SHA256:
  `4BF40FB7D891187FC2B8A5DF2B139966388177D1E94168D72FC0552E7F6A534B`.
- Owner-private launcher:
  `D:\Projects\NEPTUNE\investigation\R322-OWNER-DESC-SOAK-LAUNCH.ps1`;
  SHA256 `EC73809C29DD97299A2B2A32808079D35262D2ABA6A1478863BF50987528C7C0`.
- Raw output:
  `D:\Projects\NEPTUNE\investigation\R322-OWNER-DESC-SOAK-20261204`.
  Do NOT publish these private logs, game bytes, PNGs, shader assets or caches.
- Protected title input SHA256 verified unchanged after run:
  `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.

## Physical Windows x64 owner title execution

The observed Windows process `victory.exe` PID **2968** launched the
owner-supplied title. Source and runner identity were read back by host
command. Owner launcher `state.private.txt` gives start
`2026-12-04T08:35:20.9383882Z` and end
`2026-12-04T08:37:24.6463877Z` (approximately **123.71 s**).
Stop was a **cooperative WM_CLOSE**, accepted, process exit code **0**,
no forced termination. This is a bounded title execution, **NOT gameplay**.

24 process private-memory samples. Peak **5,941,047,296 bytes**.
After warm-up, last-vs-first chosen memory delta **-6,258,688 bytes**.
This bounded interval does not establish long-term leak-freedom.

Private stdout SHA256
`2F4840E0E86508DACC1D5BFCCB738089F4F34A2B90B0C9FF6B3244BC4A4B8925`.
Private stderr SHA256
`7762F854614C101F66E6DF3925C0875E0858368A01BD20400490F97D00B1EC6E`.
Owner recorded `INPUT_SHA256_UNCHANGED=PASS`.

**38 owner-native second-plane resource-description events**, all with
D3D12 `GetDesc` shape `(Dimension=3, Width=3840,
Height=2160, Format=28)`, i.e. `TEXTURE2D`,
`DXGI_FORMAT_R8G8B8A8_UNORM`. 38 checked second-plane metadata
events also present. Pointer addresses and game-derived content are
intentionally excluded from this public document.

**12** generated 960x540 PNG snapshots of the source texture selected
from plane[0], all byte-identical, SHA256
`1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3`.
One image was fully decoded and **518,400/518,400 pixels** were
`RGBA(0,0,0,255)`; all 12 have the same exact file hash. The
diagnostic captures the selected *source*, **not the swapchain
backbuffer after overlay and Present**. Thus backbuffer scene state is
unverified. Crucially **the 3840x2160 second plane was not pixel-read**;
its color, ownership semantics and possible scene remain UNKNOWN.

Owner stderr contained 35 case-insensitive `warn` occurrences and
zero `device removed`, `panicked`, or `a black frame after`
matches. Presence of logs is not proof that all graphics operations
succeeded.

## Reproduction and verification

Execute the hash-pinned owner launcher only when owner authority,
source commit, runner/title hashes, memory/disk guards and no
conflicting game/Cargo session are verified:

```powershell
& 'D:\Projects\NEPTUNE\investigation\R322-OWNER-DESC-SOAK-LAUNCH.ps1'
Get-FileHash 'D:\Projects\NEPTUNE\investigation\R322-OWNER-DESC-SOAK-20261204\stderr.private.log' -Algorithm SHA256
Get-Content 'D:\Projects\NEPTUNE\investigation\R322-OWNER-DESC-SOAK-20261204\state.private.txt' -Tail 6
```

**Do not blindly replay the script**: its output path already exists,
and owner authority and process ownership must be checked afresh.
The output is private; GitHub CI does not execute the owner title.

## Divergence and next gate

DIVERGENCE STATUS: UNKNOWN
EVENT: guest PresentX, two planes, 38 sampled descriptors
SUBSYSTEM: GPU Present plane / D3D12 resource
EXPECTED: both planes inspected according to actual guest 72-byte
  retail descriptor stride, without guessing pixel ownership
ACTUAL: plane[1] is a live 3840x2160 RGBA8 host texture while captured
  selected plane[0] source is 960x540 black
FIRST DIFFERENCE: **UNKNOWN**; distinct resource metadata does not
  identify the first incorrect draw, shader, resource write or copy
REPRO COMMAND: exact hash-pinned owner-private launcher above
ARTIFACT: private state and log SHA256 pinned above
REGRESSION: R315/R317/R321 metadata tests; no plane[1] pixel oracle yet

### Explicit verdict

- Owner process title boot and bounded cooperative exit: **PASS**
- Second-plane D3D12 descriptor observation: **PASS**
- Selected-source captured frames black: **FAIL** for visible scene
- Second-plane pixel colors / correct compositor semantics: **UNKNOWN**
- Native 4-thread GPU suite at R321: **FAIL** observed `0xC0000005`;
  root cause **UNKNOWN**. The separate untouched R319 baseline
  4-thread log has a `296 passed / 0 failed / 34 ignored` summary
  but no same-run exit-code receipt; not a proven fix.
- R322 release stability, 30 FPS gameplay, cross-hardware: **NOT TESTED**
- Production title compatibility: **BLOCKED**
- Gameplay delivery ETA: **UNKNOWN**, not a calendar promise

The design must favor **bounded GPU sampling with correct state/fence
ownership** to distinguish black scene from missing compositor layer;
never substitute plane[1] for plane[0] on the basis of dimensions alone.
Protect original R50, original GAME bytes, inherited GPL provenance,
owner-private artifacts and known-good diagnostics.

Rollback inherited source on its isolated branch with a reviewed
`git revert 455d06f108e33685f09bc2dbb825ec8f76c1d40a`.
Public documentation rollback is a Git revert of this PR's
squash commit, not a force-reset of `main`.

Next safe action: implement a **single sampled-frame second-plane
readback** through an existing GPU queue with explicit resource
state, fence and lifetime restoration; first verify on an owned
synthetic RGBA8 fixture (known black versus known color), then a
bounded owner title run. Do not declare gameplay until observed pixels
and composited presentation agree.
