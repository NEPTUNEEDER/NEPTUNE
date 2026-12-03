# R314 — Host::present source-texture readback identity

Date: 2026-12-04 Asia/Bangkok. Classification: INVESTIGATION.
Historical Victory native source HEAD `a4d6749a553b1213c7818ca84860781833122ae7`.
Source `crates/victory-gpu/src/host.rs` SHA256:
`3EC859FD57C9B29C98716B30C9289B631F5E22E2EF157C9FC6BDD340CA1936D0`.
Source `crates/victory-gpu/src/capture.rs` SHA256:
`5F46043F52CAC42D07B682676B170BE9A45394ACBD35B551D46DA3AB12E307A4`.
These hashes were read on the original owner Windows filesystem. No GPL source, shader bytes or proprietary game data copied to GitHub by this evidence record.

## Direct source proof: capture is from the *source* texture

`host.rs:10558–10565`: `Host::present(&self, texture: &ID3D12Resource, state: u32, frame: u64)` receives `texture` as the source title output. In `present_now`, the following exact call relationships were inspected:

- `host.rs:10641–10648`: transition **source `texture`** to `D3D12_RESOURCE_STATE_COPY_SOURCE`, swapchain `back` from PRESENT to COPY_DEST
- `host.rs:10649`: `list.CopyResource(&back, texture)`
- `host.rs:10652`: `fpsbox::draw(..., &back, ...)` modifies swapchain backbuffer only, not `texture`
- `host.rs:10654–10656`: `capture::read_back(&self.device, list, texture)` passes **the source `texture`**, not `&back`
- `capture.rs:317–345`: creates `D3D12_HEAP_TYPE_READBACK` buffer, sets `D3D12_TEXTURE_COPY_LOCATION` from **the same `texture`**, and queues `CopyTextureRegion` into readback
- `host.rs:10661–10676`: restores source/back resource states and submits the command list
- `host.rs:10677–10680`: `capture::save_read_back(frame,&buffer,&footprint)` maps the readback and writes PNG
- `host.rs:10684`: only then calls `p.swap_chain.Present(0,DXGI_PRESENT(0))`

Therefore `R313-CORRELATED-SHOT-20261204/capture/frame-2367.png` being all black demonstrates **black pixels in the captured source texture / source-readback path**; it does **not** directly sample the swapchain backbuffer. It cannot be used to prove that `CopyResource(&back, texture)` or DXGI Present *turned* a nonblack source into black. Those operations happen on the other path and have no same-frame backbuffer pixel oracle in this evidence.

## Same-run owner D3D12 facts it explains

Signed owner run from R313, title PID3944 and natural exit0, stage shot at frame2367 `done`, 21 snapshots, 12 nonblack, 9 fully black. Two RGBA8 `D3D12_RESOURCE_STATE_RENDER_TARGET (0x4) -> COPY_SOURCE (0x800)` 1280×720 stage targets are 100% nonblack. The `texture` passed into Host::present at the **same frame2367** produces a fully black 960×540 PNG at SHA256 `1D732A97D842004B253B50809FFB69612406394EF5A2E2A5DABE8E2DBADE7FA3`. Stage metadata SHA256 `0BFC67506E4E1ECCBDD58100CCB033002EBFFB8A8FEDBCADC89F7DA7BDE619E4`.

Original R313 strict Windows native SHA-pinned pixel replay, 1 synthetic positive/6 negative controls, signed receipt `2787f6064427545be919a282` for private real input. The exact source/final behavior is narrower than a claim of scene color: any nonblack stage could be debugging, depth visualization, a disabled RT builder fallback, or unrelated rendering.

## Competing falsifiable first divergence hypotheses

1. The guest output surface chosen as `Host::present(texture)` is **not the same resource** as either nonblack RGBA8 stage output, by correct title semantics or by a mapping bug
2. A later graphics/compute composition pass intended to write the presented source texture is **missing or dropped**; source-bound R313 shot records 2,233 dropped draw/dispatch operations, but none yet correlated to the presented texture
3. The presented guest source texture has incorrect aliasing/resource lifetime or state, reading a cleared/stale surface
4. The source-copy/readback path itself is wrong even when other independent stage captures are nonblack (requires direct source texture oracle)

No hypothesis is proven from source inspection alone. Production and gameplay remain BLOCKED / NOT TESTED.

## Next observation (single safe step)

Instrument **only at the existing guest-present-to-`Host::present(texture)` boundary**, inside an authorized owner diagnostics branch, to emit a bounded correlation between: (a) guest surface identity, (b) host resource identity, (c) last writer/transition and command list/fence and (d) any earlier 1280×720 RGBA8 stage target. Never log raw GPU virtual addresses or shader binaries publicly. Preserve existing title, GPU and cache evidence. Add a negative test for an intentionally stale/aliased output surface **before** patching semantics.

Rollback: revert this original documentation addition with the R313 PR squash commit only; prior R50 and GAME binaries stay untouched. No native runtime was changed in R314.
