# R600–R609 native copystat memory evidence

Status: diagnostic evidence only. Source performance optimization is not claimed.

## Provenance

- Local source base: `85036fc0e766f5608061cb437ff02b21189ef74d`, with 466 tracked files copied into a standalone isolated snapshot; copied sources were compared by SHA-256 before and after copying. The original Git worktree was not modified.
- Snapshot SHA-256 manifest: `3121a9f3e760f151738d6823c762c3ee947810ba9fd6cb664a8296ec958e915d`. Isolation receipt: `97c12920350dd8dd844427fb`.
- Diagnostic build used `-p larp -p larp-gpu --features larp-core/diagnostics,larp-gpu/diagnostics`, release + locked + offline. Compilation and AMD64 executable validation PASS. Build log SHA-256 `bfd95e173b947b21afc878efe38148add092468bd9f61a7e3fefb6188c3c77ae`, signed build receipt `150b4045f0d0939b2551cfd4`.
- Diagnostic EXE SHA-256: `8ecb28da85aebdb011bbe76babf8612bdc4b1bfee0038bb4cb9e92abde06a7be` (20,569,088 bytes). This build is not interchangeable with the production/FPS benchmark EXE.
- Game binary unchanged SHA-256: `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`.

## Corrected source finding

Initial source search silently missed oversized `host.rs`; `shadow::let_go_idle()` was mistakenly suspected to have no caller. Full source read confirmed `host::sweep()` invokes it at `host.rs:461`, with sweep call sites around 8509 and 8522. R598 signed read-only receipt `ad8f4886429094a48da896dc`. No duplicate reclaim call was introduced.

Current `host::ram_idle_ms` uses 10 seconds at normal available RAM and shortens it only below 4 GiB/2 GiB; runner guard tests available RAM near 8 GiB. This mismatch is observable in code, but the current session reports **zero windows outside buffers**, so changing the idle threshold would not target the dominant committed bytes. No speculative patch was made.

## R602 native diagnostic soak

- 1664×936, Series S, preloader 12 workers, 30 FPS cap, pipeline wait 8ms, native title executable. `copystat` Rust/global allocation and memory-region diagnostics enabled.
- Start UTC `2026-12-07T17:27:07.3512574Z`, observed wall `578.275` seconds, cooperative `TIME_BOUND` close accepted, process exited with code `0`.
- Raw closed state SHA-256 `1b6a4b5feb9beba3360a6274eb933a35911c0f10614a61eab19858ffac4a976e`.
- Raw stderr SHA-256 `aacabde56c58a20b3f17fa992bfb5f7571f93f8c52b11b4c312766e26d512f8a`; stdout SHA-256 `3e57c207719f8f25e9135d550749f9debd71f9606645502aad57a16f1734cfc6`.
- 114 process memory samples, 31 original PNG capture hashes validated against state; 17 memory-map classifications and 106 Rust allocation reports.
- Peak sampled private committed bytes `20,384,169,984` (guard `21,474,836,480`), minimum sampled free physical RAM `8,703,036 KiB` (guard `8,388,608 KiB`). The **private commit guard margin was about 1.02 GiB**, free RAM margin about 307 MiB.
- The native run tool reply failed internally after launch, leaving direct signed invocation outcome unknown. An independent **closed-file SHA-pinned audit** subsequently passed under coding authority, receipt `c7fb00e18ab017dd265b9fb7`, verified Ed25519 signature. The audit report SHA-256 is `294af9bfbfce12606ffefcbaa6717aef15ccb509a1af931f58904451803ae07d`. This is an independently signed **audit receipt**, not a recovered native launch receipt.

## Memory classifications (MiB as logged)

| Category | First sample | Last sample | Delta |
| --- | ---: | ---: | ---: |
| Write-combined mappings | 1,666 | 7,723 | +6,057 |
| Title heaps | 2,858 | 4,326 | +1,468 |
| Process heap segments | 1,011 | 2,744 | +1,733 |
| Other large private allocations | 2,084 | 3,628 | +1,544 |
| Private commit total | 4,978 | 18,758 | +13,780 |

- Rust allocation tracker: 901 → 2,481 MiB, its categories **overlap** the virtual-memory classifications. Shader translations: 39 → 828 MiB (also overlapping). Do not sum these separately.
- `shadow::memory` reports zero windows outside buffers at beginning/end. Retained snapshot buffer pool also zero in the sampled owner reports. This is **not** evidence that no other resource retains memory.
- `write-combined` is a Win32 virtual-memory region classification. It does **not** identify the allocating module or establish a memory leak. Some mapped memory is driver or title backing. Next verification must map live allocations to owner and lifetime before releasing any.
- R605 source-backed telemetry also showed GPU use around 6,854 MiB of a 7,160 MiB budget, about 141 MiB over the runtime target, and one report of thousands of kept mip textures dropped. This supports VRAM residency pressure, **not** a measured FPS improvement.

## Render, input and other tests

- R606 hash-checked screenshots at 145/240/330 s showed a very dark preloader frame, street scene and cinematic conversation. R609 hash-checked 450/510/548 s were still cinematic. Both audit outputs are local-private; no screenshots published.
- 23 scripted input log events observed, but no direct input-to-player-motion proof. Game progression is not player-controlled gameplay evidence.
- 29 `malformed shader: no DXIL part` **warning events** remain. Do not assume 29 distinct source shaders without correlating keys and raw containers.
- Independent R590B production candidate with 4 preloader workers exited at 249.136 s with `0xc0000005` in `nvwgf2umx.dll+0x455a93`; this is a separate run, not an A/B comparison against the diagnostics build.

## Next boundaries

1. Reuse existing `copystat`, `hostmem`, `wcheap`, `Gone`, `LARP_NOTE_BUFFERS` and D3D12 object accounting. Trace write-combined mapped slabs of 32/64/128 MiB through creation, host ownership and fence retirement before modifying lifetime.
2. Correlate GPU residency and streamed mip churn per frame to cold pipeline misses and submission gaps. Distinguish VRAM budget from system commit.
3. Verify an actual cutscene skip and player-controlled input-to-motion in a matched native capture. Collect an FPS benchmark only with diagnostics disabled, fixed scene/cache/resolution/hardware.
4. Keep RTX 4050 external organization testing separate from the RTX 4060 development host. No driver setting changes, no Scheduled Tasks, no original-game modifications, no production promotion.

## Gates

`NATIVE_DIAGNOSTIC_575S=PASS`
`SAMPLED_PRIVATE_MEMORY_CLASSIFICATION=OBSERVED`
`EXACT_MEMORY_OWNER_AND_LIFETIME=UNVERIFIED`
`GPU_MEMORY_PRESSURE=OBSERVED`
`STABLE_30_FPS=FAIL_OR_UNVERIFIED_FOR_DIAGNOSTIC`
`PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED`
`EXTERNAL_4050=UNVERIFIED`
`PRODUCTION_RELEASE=BLOCKED`

Reproducible local audit script: `tools/R608-CLOSED-COPYSTAT-AUDIT.ps1`. Private game binaries, logs, captures, dumps and caches have not been uploaded.