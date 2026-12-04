# R324 — Two native Present textures and intermittent WARP heap-lifetime failure

Date: 2026-12-04 Asia/Bangkok.
Phase: INVESTIGATION; exact public baseline
`31a1af31ade49b99f0c7e48453a637c5fcb07c695a7a5da2edcf74454f61c77f`.
Original GPL Victory source stays on owner Windows system, not copied
into public `neptune-pe`. No game bytes, shader assets, output
images, executable, or raw private log are published.

## A. Same-frame GPU Present planes observed on physical Windows x64

Source `D:\Projects\NEPTUNE\investigation\R315-PRESENT-PLANE-20261204`
at owner-local commit
`68b04865e76d107dd398604ba246f52ea6d2e2c8`.
Diagnostic-only source change observes both guest PresentX
resource descriptors using the bounded guest-address read path.
It does not select a different plane or modify resource state.

Owner title binary SHA256
`C40FD2DF044FFC5DB3026256FCC5009BC8BC40378578613475BCE5AB435D171A`.
Owner-authorized title input unchanged after execution, SHA256
`E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.
Private output directory:
`D:\Projects\NEPTUNE\investigation\R323-OWNER-BOTH-SHAPES-20261204`.

Actual owner-native Win64 game process PID **12240** began
`2026-12-04T08:57:59.0332033Z` and ended
`2026-12-04T09:00:02.8596427Z`, approximately **123.83s**.
Time-bound cooperative WM_CLOSE accepted, process EXIT **0**,
no forced termination and `INPUT_SHA256_UNCHANGED=PASS`.
Private state SHA256
`A33A85AAAD824B23ACB804A36D9C3E7A3D39720E94BFC8388FB09C45CE99682E`.
Private stderr SHA256
`4E2FD4E9DCC36DE4028E952BB3037F6480CBC7F094B5616CBB3937E50F779BAD`;
stdout SHA256
`CD4439ED56B2CBA6F390A41818608D451BFA1135C7F51C77C6DD6D687C3F1F9A`.

Parsed all 38 first-plane descriptor events and all 38 second-plane
descriptor events from the exact private log after ANSI stripping;
matched by same frame number. 38/38 matched frame IDs; no unmatched
events. All **38/38** pairs differed in *dimensions*:

| Boundary | Dimension | Width x Height | DXGI format |
| --- | --- | --- | --- |
| Selected guest plane[0] | TEXTURE2D (3) | 1920 x 1080 | 28 / R8G8B8A8_UNORM |
| Guest plane[1] | TEXTURE2D (3) | 3840 x 2160 | 28 / R8G8B8A8_UNORM |

**This is native resource metadata, not pixel/color evidence.**
First-plane captured images are 960x540 because the source-capture
diagnostic downsamples. Twelve PNGs were byte-identical with hash
`1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3`,
consistent with earlier verified selected-source all-black pixels.
The second plane has **not** been pixel-read. Do not claim the
4K resource contains a playable 4K scene.

24 sampled private-memory values; observed peak **5,926,326,272 bytes**,
post-warm last-minus-first delta **-6,389,760 bytes**.
A bounded 124-second run is not a long-term memory-leak proof.

## B. Source-identity controlled GPU regression

Unmodified original legacy WARP source:
`R319-WARP-RIG-LIFETIME-20261204` commit
`3a17fd395c91ccfcd76fe8e323cc1a388a271983`.
R321 source with one extra PresentX metadata regression:
`R321-PRESENT-PLANE-METADATA-20261204` commit
`b6dec653e4e3655e844a248d725537da97e90a66`.
R321 queue.rs exact SHA256
`D812C9A50A51F75C18EDD7FCAD1CD1436C845D6BF7D29865BFA1874BA7DE8DE6`.
Its inplace.rs WARP fixture exact SHA256
`60D000434F849A21FA5A7D6836F7BA3A3BC48577BD136DED78227BA5FB592568`.

The shared `CARGO_TARGET_DIR` test output gave an invalid
296-pass/34-ignored R321 result missing the new regression.
The independently built isolated `CARGO_TARGET_DIR` is
`C:\Users\DEADBYTE\AppData\Local\NEPTUNE\r323-r321-isolated-cargo-20261204`.
Its test executable hash SHA256
`D79150580E84FF5BA68E8BAD728FFC5827CF827DCEC70082E7165E2178E46805`,
different from the shared target harness SHA256
`3A1FD19CAAC4F59573FB4C4861EB0FB9B33B223058C46522D0F6FEAEDF465349`.

Using **exact R321 isolated source and test harness**:

```powershell
$env:CARGO_TARGET_DIR='C:\Users\DEADBYTE\AppData\Local\NEPTUNE\r323-r321-isolated-cargo-20261204'
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 2 -- --test-threads=4
```

- First full run: exit0, **297 passed / 0 failed / 34 ignored**,
  named R321 regression observed; private stdout SHA256
  `25AC394E6F93E68434A8AB3BB32DE5A45B5D8CF645BC04618AC94D79B4B55FFB`.
- Replay 1: exit0, 297/0/34; private stdout SHA256
  `91667BC10A54440611C76D12B8BB2FA252A8E2CBEE8E48431E418E6DC83008B0`.
- Replay 2: **exit101**, **296 passed / 1 failed / 34 ignored**,
  named R321 regression observed; stdout SHA256
  `7EA0DEA39001899CB1BDB3656B4E4B790DE3625FBC71E20A6AFA8AB2DFFA9270`,
  stderr SHA256
  `CF14DB4EB4C57DDCDF30F1F683A9423A6D507FD6A85FE109AD2841B5732A9C4F`.
  First named failure:
  `inplace::tests::warp_a_title_buffer_in_place_shows_its_bytes_at_its_offset`
  at original `crates/victory-gpu/src/inplace.rs:1395`.
  After `drop(rig)` and `drop(placed)`, test attempts
  `VirtualFree(base + 2*64KiB, 64KiB, MEM_DECOMMIT)`.
  Expected nonzero; actual return **0**, Win32
  `ERROR_INVALID_PARAMETER (87)`.
  Before releasing the host heap the same decommit is deliberately
  rejected and test asserts error87. The delayed post-release failure
  is therefore the observed WARP resource-lifetime boundary.

Targeted exact test executed **alone**, `--test-threads=4`:
```powershell
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 2 inplace::tests::warp_a_title_buffer_in_place_shows_its_bytes_at_its_offset -- --exact --test-threads=4
```
Repeated five separate native executions: all **exit0**, 1 pass,
330 filtered; stdout SHA256 first:
`B66DD060AE57AD544F498613DD565EEE81D3A777990F6F6726C88DD3B3BA1971`,
subsequent:
`6D5D91A4E36E6A6D6CCB90D02262B98E354FC0F1912B1E8A590979A0AFE148D4`.
Five isolated passes plus intermittent full-suite failure are
consistent with parallel interference or deferred WARP COM lifetime,
but neither mechanism is independently proven.

Relevant local source: `inplace.rs:614-631` defines Rig, whose
Drop closes the event handle; COM queue, allocator, command list,
fence and device fields are dropped by Rust field teardown.
`inplace.rs:648-665` performs GPU work and waits on a D3D12
fence before returning. A completed GPU fence alone does not
guarantee all COM heap references have been destroyed.

**Do not** hide the defect by disabling WARP test, adding blind
sleep/retry, increasing timeouts, treating 296/34 stale test output
as 297/34 proof, or force-dropping owner GPU resources.

## C. Next evidence gate

DIVERGENCE STATUS: FAIL
EVENT: native full GPU suite replay 2, failed WARP test
SUBSYSTEM: D3D12 WARP address-backed resource lifetime
EXPECTED: MEM_DECOMMIT succeeds once all references to opened heap
  and placed resource have actually been released
ACTUAL: VirtualFree returns 0 with Win32 error 87 intermittently
FIRST DIFFERENCE: `inplace.rs:1395` (after explicit drop)
REPRO COMMAND: full `cargo test --test-threads=4` above
ARTIFACT: owner-private stdout/stderr checksums above
REGRESSION TEST: warp_a_title_buffer_in_place_shows_its_bytes_at_its_offset

Now isolate which other native WARP test or COM reference can
keep the heap pages pinned. Inspect exact reference lifetimes,
try test grouping with minimal concurrent subsets and instrument
COM ref ownership where safely possible. Only after a reproducible
minimal pair exists should a fix be implemented and green/fail
compared against identical source and workload.

A separate future GPU scene step must validate a known-color
synthetic `TEXTURE2D` readback with D3D12 COPY_SOURCE, 256-byte
row-pitch alignment, 512-byte placement alignment and **completed
GPU fence before ID3D12Resource::Map**. GPU `Map` does not
synchronize. The 3840x2160 plane[1] must not be substituted for
plane[0] based on dimensions.

**Verdict:** owner-native title process and both PresentX resource
descriptors PASS; first-plane selected-source scene FAIL (black);
plane[1] pixel content and gameplay UNKNOWN; WARP full-parallel
regression FAIL intermittently; production release BLOCKED;
playable ETA UNKNOWN.

Rollback: for public docs, `git revert` the eventual PR squash
SHA, never reset main or remove sealed R50/GAME. No legacy runtime
source or protected binary was modified to create this report.
