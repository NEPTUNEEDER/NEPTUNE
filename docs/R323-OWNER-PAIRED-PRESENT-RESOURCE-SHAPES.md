# R323 — Owner-native paired Present resource shape evidence

Date: 2026-12-04, Asia/Bangkok. Status: INVESTIGATION.
Public repository: `NEPTUNEEDER/NEPTUNE`, default branch `main`.
Original inherited GPL Victory source remains **owner-local**. No game binaries, shaders, shader caches, title logs, or title assets were uploaded.

## Baseline and change

- Continued the original bounded PresentX diagnostics on the same isolated Windows source branch `investigation/r315-plane-identity-20261204`, not a new runtime.
- Parent: `455d06f108e33685f09bc2dbb825ec8f76c1d40a` (R322).
- R323 commit: `68b04865e76d107dd398604ba246f52ea6d2e2c8`.
- Modified solely `crates/victory-gpu/src/queue.rs` (+18 lines). Existing PresentX array stride `0x48`; scalar header `0x18`.
- Characterization test adds bounded first-plane read assertions to the existing two-plane fixture. Diagnostic emits `first_shape` through the same bounded Windows `ReadProcessMemory` path used by R322. Original second-plane logging remains unchanged.
- **No compositor plane swap, GPU copy, GPU resource creation, shader mutation, or guest memory write**.

## Native Windows execution evidence

- Windows x64 / NVIDIA GeForce RTX 4060 / Rust and Cargo 1.100.0.
- Focused `second_plane_copy_is_bounded_and_rejects_bad_guest_addresses`: 1 passed / 0 failed on native Win64.
- Full post-mutation GPU serial suite: **297 passed / 0 failed / 34 ignored**.
- Exact command: `cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 -- --test-threads=1`.
- Full stdout SHA256: `6B9A78C00856E77681453F05412A32DC7AD8F2EA135F65D66AD06C4971C57DBD`.
- Native executable build `cargo build -p victory --features diagnostics --locked --offline --jobs 1`: exit **0**; executable **22,374,912 bytes**, SHA256 `C40FD2DF044FFC5DB3026256FCC5009BC8BC40378578613475BCE5AB435D171A`.
- Owner-only bounded launcher: `investigation/R323-OWNER-BOTH-SHAPES-LAUNCH.ps1`, SHA256 `45EF27BA469C1D3736CA6034A9BD0A7E81CFD259C20AF5298747EF48D00733B3`.

## Authorized owner-title observation

- Exact title started at `2026-12-04T08:57:59.0332033Z`, exited `2026-12-04T09:00:02.8596427Z`, PID **12240**, ~123.826 seconds.
- Cooperative `WM_CLOSE_ACCEPTED=1`, exit **0**, protected input hash readback unchanged. No forced termination.
- **38/38** frames have all four matched R315/R316/R322/R323 telemetry records, paired by frame ID. Zero duplicates, zero missing events, zero unreadable/unparsed fields.
- **38/38 first-plane** descriptions: `Some((3, 1920, 1080, 28))` = Texture2D / 1920x1080 / DXGI_FORMAT_R8G8B8A8_UNORM.
- **38/38 second-plane** descriptions: `Some((3, 3840, 2160, 28))` = Texture2D / 3840x2160 / same format.
- **38/38** selected first-plane opaque resource identities differ from second-plane identities within the same process and frame. IDs and pointers are not published.
- All 12 selected-source capture PNGs share SHA256 `1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3`; an independent Win32 System.Drawing decode of frame512 (960x540) found **0 of 518,400 nonblack RGB pixels**. These PNGs are not captures of the second plane and are not verified swapchain backbuffer captures.
- 24 Win32 private-memory samples: peak **5,926,326,272 bytes**; seconds 21–116 private delta **-6,389,760 bytes**. This is NOT a leak-freedom or long-term stability claim.
- Private stderr log SHA256: `4E2FD4E9DCC36DE4028E952BB3037F6480CBC7F094B5616CBB3937E50F779BAD`. Raw logs, original title and captured PNG bytes remain owner-local.

## First divergence and limitations

**PASS:** Windows x64 native title process execution, bounded two-plane object metadata reads, and paired frame/resource identity observations.

**FAIL:** verified captured selected source pixels remain black.

**UNKNOWN:** whether second plane contains a scene, compositor plane semantics, the last GPU writer of either plane, correct gameplay imagery, any gameplay FPS, and long-session stability.

**BLOCKED:** production release and integration of inherited GPL backend into public `main` without complete licensing/provenance. Public `main` still only supports the original `neptune-pe` fixture runtime. The historic R321 four-thread GPU test crashed with `0xC0000005`; R323 serial tests and title execution do not resolve that defect. Playable ETA UNKNOWN.

The key new observed boundary is the **distinct guest Present source resource descriptions** (1920x1080 versus 3840x2160). Different dimensions do not prove that changing planes will restore a game image.

## Rollback / next experiment

Local code rollback point: `455d06f108e33685f09bc2dbb825ec8f76c1d40a`, kept in the independent owner-local branch. Do not reset dirty `dev` or other worktrees. Public documentation rollback: revert the eventual documentation-only squash commit.

One next safe experiment: correlate both Present resource identities against the last **actually recorded GPU render-target writer** in the same frame, without mutating compositor behavior or interpreting source-capture pixels as gameplay.
