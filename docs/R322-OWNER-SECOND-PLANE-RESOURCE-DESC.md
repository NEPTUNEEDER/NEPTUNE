# R322 — Owner-native second Present resource description

Date: 2026-12-04 (Asia/Bangkok). Classification: INVESTIGATION.
Public project: `NEPTUNEEDER/NEPTUNE`, default branch `main`.

## Exact local source and build

- Original inherited GPL Victory backend, owner-local isolated branch `investigation/r315-plane-identity-20261204`.
- Local source commit `455d06f108e33685f09bc2dbb825ec8f76c1d40a` (59 diagnostic-only added lines in `queue.rs` and `resource.rs`).
- Diagnostics examine the second Present plane by checking a bounded resource object vtable and copying the scalar `ResourceDesc` with Win32 `ReadProcessMemory`. No new D3D12 texture allocation, descriptor mutation, or plane selection.
- Native Windows x64 Rust/Cargo 1.100.0 focused regression `resource::tests::r322_resource_descriptor_snapshot_rejects_foreign_and_unreadable_objects`: **1 passed, 0 failed**. The fixture rejects null, unreadable, address-overflow, foreign table, invalid dimension and zero width.
- Previously recorded native `victory-gpu` full serial suite: **297 passed, 0 failed, 34 ignored**. This is not a concurrency/physical GPU proof.
- `cargo build -p victory --features diagnostics --locked --offline --jobs 1`: exit **0**, dev profile, executable **22,373,376 bytes**.
- Executable SHA256: `4BF40FB7D891187FC2B8A5DF2B139966388177D1E94168D72FC0552E7F6A534B`.

## Physical owner-title execution

- Owner Windows x64 / NVIDIA GeForce RTX 4060; existing locally authorized title input. No game binary or data uploaded.
- Bounded run 2026-12-04 **08:35:20.938–08:37:24.646 UTC**, PID **2968**, ~123.708 seconds.
- `WM_CLOSE_ACCEPTED=1`, cooperative `EXIT_CODE=0`, input executable hashes verified unchanged after execution.
- Sampled **38** Present events and **38** matching second-plane resource-descriptor events.
- All 38 second-plane descriptor reads returned `Some((3, 3840, 2160, 28))`, corresponding to Texture2D, 3840x2160, DXGI format 28 (R8G8B8A8_UNORM). Zero unparsed events after stripping ANSI terminal escape codes.
- Source-capture PNG files: 12/12 identical SHA256 `1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3`. Decoding the 960x540 frame-512 PNG yielded **518,400 pixels, 0 nonblack RGB pixels**. These are selected **source** captures, not verified swapchain backbuffer captures and not reads of plane[1].
- 24 sampled private-memory values, peak **5,941,047,296 bytes**. Sample second21 to second116 delta **-6,258,688 bytes**, not a long-term memory-leak verdict.
- Private stderr SHA256: `7762F854614C101F66E6DF3925C0875E0858368A01BD20400490F97D00B1EC6E`. Owner-private state and images remain outside GitHub.
- Before native run, deleted only generated `target/debug/incremental` and `target/debug/build` directories, after checking no cargo/rustc/victory process. Executable SHA256 and Git source unchanged; D: free recovered from 2,678,018,048 to 5,661,634,560 bytes.

## Verdict and next gate

**PASS:** bounded resource description and owner-native title process execution.
**FAIL:** selected source captures still show zero nonblack pixels.
**UNKNOWN:** whether second-plane pixels contain the scene, last writer identity, composition semantics, gameplay FPS, and long-term stability.
**BLOCKED:** production release and inherited GPL source integration into original `main`; public `neptune-pe` does not boot the title.

R321 parallel GPU test previously ended in `0xC0000005`; this R322 serial test and game run do not close that concurrency failure.

Next single investigation: instrument first-plane and second-plane resource identities/descriptions at the same Present event, then correlate with the last observed render-target writer before changing any compositor behavior. Do not switch planes by guess or claim gameplay from descriptor metadata.

## Rollback and repeat

Local source rollback is parent commit `369892a73ac79913eb0af471d3efe52e864957f7`, in a separate checkout, without resetting user-owned worktrees.

Focused command:

```powershell
cargo test -p victory-gpu --features diagnostics --locked --offline --jobs 1 r322_resource_descriptor_snapshot_rejects_foreign_and_unreadable_objects -- --test-threads=1
```

Native build command:

```powershell
cargo build -p victory --features diagnostics --locked --offline --jobs 1
```

Owner-only launcher: `investigation/R322-OWNER-DESC-SOAK-LAUNCH.ps1`, SHA256 `EC73809C29DD97299A2B2A32808079D35262D2ABA6A1478863BF50987528C7C0`. It pins runner and protected input hashes, enforces disk and RAM guards, owns the launched PID, and uses cooperative window close.
