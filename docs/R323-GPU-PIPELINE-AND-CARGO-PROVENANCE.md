# R323 — GPU pipeline stubs and Cargo test identity investigation

Date: 2026-12-04 Asia/Bangkok. Status: INVESTIGATION.
Public base commit:
`d76c35d0b686d0e9a306cd3d15b4161b21264ba1e5999851904901fee58eae12`.
This report describes owner-local inherited GPL Victory source and private
logs. It does not reproduce inherited source, game-derived bytes, shader
caches, addresses, or original screenshot files in the public repository.

## 1. Live source evidence: missing pipeline methods

The R322 Windows x64 native owner run used source
`455d06f108e33685f09bc2dbb825ec8f76c1d40a`.
Private stderr exact SHA-256:
`7762F854614C101F66E6DF3925C0875E0858368A01BD20400490F97D00B1EC6E`.

The 59,360-byte stderr had **35 WARN lines**; **29** contained
`a pipeline creation method that is not implemented`.
The owner-local `crates/victory-gpu/src/device.rs` maps:
`f[57]` = unknown pipeline method at **vtable offset 0x1c8**
and `f[67]` = unknown pipeline method at **0x218**.
Source SHA-256:
`8ACFB0FE310FACBD07A223D053C99D98C1E58E05F6F3D6A3561E9D8DA05D939F`.

Checked all four locally available references by source:
- `ref/VIctory/.../device.rs`: SHA
  `D2A367E6DE4E41B20B9915107569538EF05A881F38005F3771735916D09F1F92`
- `ref/VIctory-NVIDIA/.../device.rs`: SHA
  `5A7CEEF22E135ECCA2606C9B25B8D61D6F57F5CBC7EFA99B7F6BC91AAC475AA4`
- `ref/foxhound/.../device.rs`: SHA
  `2898EBC6A653B1200DB70F6A40486A6BC73AB3743F33C7317A2C3804BB2777C6`
- `ref/ReVIctory/.../device.rs`: SHA
  `62276DE7C85732CADC62F5D8B4EB89693CE67026B3A784BF4A738A05243B71E1`

All inspected versions still register unknown-pipeline handlers for
the same vtable offsets. Copying the apparent implementation from one
fork into another would **not** supply those missing methods.
Some forks' source comments propose that these calls are related to
pipeline precompilation and may occur only during early loading.
Those comments are hypotheses until correlated with actual GPU
draw and render-target writes.

The owner log also records the diagnostic
`host view heap capped at 1000000; views past it read a null slot`
with reported count **1,245,184**. This is a separate, testable
descriptor-heap risk, **not proof** that the final Present image
uses those missing views. One unrelated refused `rpcrt4.dll` DLL
and a console instruction-emulation warning were also observed.

## 2. Distinguish source black from final scene

The same physical R322 title run lasted **123.71 s**, exit 0 by
owner cooperative WM_CLOSE, and reported 38 second-plane descriptors
`TEXTURE2D 3840x2160 DXGI_FORMAT_R8G8B8A8_UNORM`.
Twelve owner-private, selected **plane[0] source** PNGs were identical,
SHA-256 `1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3`.
One decoded image was 960x540 and had **518,400 / 518,400**
fully opaque black pixels.
The second plane was **not** GPU pixel-read.
Neither the final composited backbuffer nor gameplay is established.
See [R322](R322-OWNER-SECOND-PLANE-RESOURCE-DESC.md).

## 3. Cargo test evidence anomaly: false green risk

Two observed Windows x64 worktrees:

| Worktree | Exact HEAD | Expected suite |
| --- | --- | --- |
| R319 WARP control | `3a17fd395c91ccfcd76fe8e323cc1a388a271983` | 296 passed + 34 ignored |
| R321 Present plane | `b6dec653e4e3655e844a248d725537da97e90a66` | 297 passed + 34 ignored |

The R321 source contains
`queue::tests::present_plane_metadata_rejects_missing_and_empty_secondary_plane`;
R319 source does not.
The same command was invoked in each worktree using a **shared**
`CARGO_TARGET_DIR`:

```powershell
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 2 -- --test-threads=4
```

R319 control returned **exit 0**, 296 pass / 34 ignored;
private stdout SHA256
`6EE5163E445E0B214BA79148B0ACEB6BA23181E551FB452C6933A30E9C68FA31`.

A subsequent R321 invocation returned **exit 0**, *also*
296 pass / 34 ignored; stdout SHA256
`68103AC4A3F05790D7D12383782DD0C895B2A29F98DBD5C0689B6A60BDFD8B98`.
The R321-specific new test was **absent from that output**.
Therefore this 296-pass result is **NOT** an R321 full regression
PASS. Shared target-directory artifact reuse is a candidate
explanation, not yet a fully isolated root-cause proof.

An independently observed C:-volume **isolated**
`r323-r321-isolated-cargo-20261204` target produced:
`present_plane_metadata_rejects_missing_and_empty_secondary_plane ... ok`,
1 passed, **330 filtered**; stdout SHA256
`00F84B3EDFC6F76E6CC7D277A5CE91A22A4F57DF79304AEB6A3E55B52472C0DE`.
Its build stderr SHA256
`748C3EA040E766C95D7A24442B2B71471F0E6F11F49E906CE12C2615A185891B`
identifies R321's actual source.
An independently captured exit-code receipt for **that focused
isolated invocation was not obtained**; the stdout is evidence of
test execution, not of a verified owner-controlled job exit.
R321's earlier direct full four-thread test ended with
`STATUS_ACCESS_VIOLATION 0xC0000005` and remains **FAIL**.
One valid serial PASS does not close an intermittent parallel crash.

Do not reuse a Cargo output root across competing source worktrees
for compatibility verification. Pin:
source HEAD, source-file SHA, target directory identity,
test binary path/SHA, exact test inventory, test exit code,
stdout/stderr SHA and required named regression tests.

## 4. Falsifiable hypotheses

1. **Present source writer omitted:** query which GPU queue/draw first
   writes the selected first plane; correlate missing writer IDs with
   pipeline, state transitions and resource ownership
2. **Pipeline ABI gap is causally used:** trace calls at 0x1c8 and 0x218
   to the first required draw for the final Present source. If none
   are on that dependency chain, they are not yet the rendering root
3. **Descriptor limit is reached on a required draw:** record view
   index and owning resource for the first observed out-of-range bind;
   never blindly increase the 1,000,000-view cap
4. **The scene resides in plane[1]:** use a bounded known-color
   synthetic RGBA8 GPU probe with explicitly correct COPY_SOURCE
   state, 256-byte row pitch, 512-byte placement alignment and a
   completed fence before readback `Map`. Only then test a single
   owner frame. Raw dimensions alone do not prove content
5. **Cargo provenance is broken by shared target output:** compare
   test inventories and exact executable SHA in clean independent
   Cargo target directories. A green log without its required
   regression test is a failing evidence gate

Microsoft's D3D12 documentation explicitly states readback heap
resources must be buffers, `Map` does not synchronize with the GPU,
and a fence must establish copy completion:
https://learn.microsoft.com/en-us/windows/win32/direct3d12/readback-data-using-heaps

## Verdict, rollback and next action

- Native owner title 123.71-second process: PASS, bounded only
- Physical second-plane D3D12 description: PASS, metadata only
- Selected plane[0] source nonblack: FAIL
- Actual plane[1] pixel content: UNKNOWN
- Required vtable methods at slots 0x1c8/0x218: MISSING in inspected backends
- Shared-target R321 296-case full-suite success as *R321 evidence*: FAIL
- R321 isolated focused test in actual C target: observed PASS text;
  standalone exit-code proof UNKNOWN
- GPU full parallel 4-thread correctness: FAIL previously observed
- Gameplay FPS, memory leak freedom, long-term scene stability: NOT TESTED
- Production compatibility and ETA: BLOCKED / UNKNOWN

There is **no code or proprietary data change** in this public
evidence report. Revert its single public Git commit to roll back
publication. Do not reset `main` or alter R50, GAME, dev, original
GPL source or protected owner logs.

**Next safe action:** run the full four-thread R321 GPU suite in the
verified isolated C: target, pin **331 total tests** including
ignored tests, the new regression name, exit code and raw log hashes;
repeat to establish whether the access violation is reproducible.
No hardware gameplay claim until that gate is closed.
