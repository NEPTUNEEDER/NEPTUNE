# R1522 — command-list-only GPU timestamps, native 1080p timed soak

Tested 2026-12-11 Thailand. Native Windows x86-64 / D3D12 / RTX 4060. Full result is an isolated source candidate and real native experiment, **not a production/main merge**.

## 1. Finding: instrumenting every GPU draw is intrusive

R1514 used `LARP_CARD_TIMES=1` throughout world gameplay and measured graphics queue P50 **40.67 ms** (t≥430s). The exact `cardzones.rs` code records a timestamp before many pipeline/target changes. Upstream [larpcity/larp issue #4172](https://github.com/larpcity/larp/issues/4172) reported independent A/B evidence on an **RTX 2060 SUPER**, approximately 21.5ms/frame added by full GPU timestamps, while list-only timestamps cost roughly 2.2ms/frame. **These are not measurements on NEPTUNE's RTX 4060.**

The small NEPTUNE-specific change provides a narrow alternative mode to the already-existing profiler. It does **not** reduce game draw calls, discard texture loads, relax shader correctness, or change any render target output.

Original `E:\NEPTUNE-R1510-DOT4-BOTH-CANDIDATE\crates\larp-gpu\src\cardzones.rs` SHA-256 `DF628E25DCC6F144600F903D22C596F95703C15FAA6A661E284CA8C8C3423604`.

Patched `E:\NEPTUNE-R1520-LIST-CARD-TIMES-CANDIDATE\crates\larp-gpu\src\cardzones.rs` SHA-256 `90E0DC04E27A8F54B8F7EEE0F4DE6A8DD03A9E071CDAD18685C8617ACC96A759`.

With `LARP_CARD_TIMES=1` and `NEPTUNE_CARD_LIST_ONLY=1`, `cardzones::limit()` takes one timestamp per list before the close's timestamp. All other modes remain their prior behavior (`4095` marks when normal full card times, `255` when off). This counts command-list boundaries; it does **not** provide truthful per-pipeline GPU cost.

[Canonical R1520 source patch](patches/R1520-LIST-CARD-TIMES.patch), SHA-256 `9B61731B8CE99A3CDB03F26DF72A9DA516FBC2D99362F068486CACB6F51B331C`.

**Patch validation**: `git apply --check` exit 0 against exactly pinned R1510; applied to a separate scratch copy, post-apply source SHA-256 **exactly** `90E0DC04...`; `git apply --reverse` on scratch exit 0 and yielded exactly the pinned original SHA-256 `DF628E25...`. Baseline source never modified.

## 2. Build and tests

```text
cargo test --offline --locked -p larp-gpu --lib
  60 passed, 0 failed, 1 ignored

cargo test --offline --locked -p larp-shader --test r1490_dot4c_signed
  2 passed, 0 failed

cargo test --offline --locked -p larp-shader --lib
  2 passed, 0 failed

cargo build --offline --locked --release -p larp --bin NEPTUNE
  exit 0
```

Built binary: `E:\NEPTUNE-R1521-LIST-CARD-TIMES-BUILD\release\NEPTUNE.exe`, 15,247,360 bytes, SHA-256 **`5AE3835F97FF1AEF7473A9CB40836C1D4FDFFC4FE1E1B16D0FCEAAF01C6459AA`**. The signed-dot4 shader changes from R1514 are preserved unchanged.

## 3. Native R1522 575-second acceptance evidence

Original GAME: `D:\Projects\NEPTUNE\GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe`, SHA-256 `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`. Original save data and header SHA-256 unchanged.

The staged save was a **hash-checked copy of R1514's continued SARC0015 v10**, not a new game: `E:\NEPTUNE-R1522-LIST-CARD-TIMES-SARC-20261211`. Native runtime PID **14216**, parent PowerShell runner PID **12492**. Native launcher connector returned an internal error but Win32 PID, process command, game screenshots and terminal state provide independent launch evidence.

| Measurement / witness | Observed |
| --- | --- |
| Timed native process | **578.056 seconds**, TIME_BOUND, cooperative SC_CLOSE, exit **0** |
| Screenshots | **37/37** original PNG SHA-256 verified |
| Win32 memory census | **14/14** SHA-256 verified |
| Raw stderr/stdout logs | **2/2** SHA-256 verified |
| Scripted inputs | **4** accepted; actor movement causality UNVERIFIED |
| Requested output | **1920×1080**; Win32 window rect **1834×1032** |
| World rendering | Observed from T430 onward; e.g. T430 house/water/vegetation, T465 character/HUD/interior, T510 character/interior |
| Visible defects | Strong white staircase/block edges in brightly lit sections at T465 and T510; **render parity UNVERIFIED** |
| Shader translation refusals | **9**, unchanged from R1514 |
| Graphics queue P50/P95 (t≥430s, 28 reporting windows) | **27.59 / 43.71 ms** |
| GPU timestamp kinds P50 (t≥430s) | **6**, versus R1514's 1,443 |
| Host FPS P50 (28 heavy windows, t≥430s, ≥3,000 draws) | **17.6** |
| Host prep P95 across full run | **21 ms** |
| Last rolling 60s FPS | **15.79595** |
| Last rolling 60s 1% / 0.1% low | **1.82065 / 0.59452 FPS** |
| Stutters above 50ms | **1,378 overall**, 616 in the last rolling minute |
| Pipeline-drop windows / PSO waits / Present stalls | **3 / 46 / 5** |
| Peak Win32 private bytes | **18,018,811,904** |
| Minimum free physical RAM | **10,310,428 KiB** |
| Last reported on-card resources / streamed textures | **5,203 MB / 1,560 MB** |
| MIP missing/frame P50/P95 | **UNAVAILABLE**; MIP tap was disabled |

T375 and T385 captured loading artwork; T400 transition and T420 black background preloader; **30 FPS during preloader must not be counted as gameplay**. The source budget and resolution setting were preserved. The staged SARC advanced from v10 to v12 while preserving original owner data.

### Important measurement boundary

R1514 (full per-pipeline instrumentation, t≥430s) recorded graphics queue **40.67ms P50 / 49.83ms P95**, 1,443 kinds P50 and heavy-host FPS 15.2 P50. R1522 (list-only instrumentation, t≥430s) recorded **27.59ms / 43.71ms**, 6 kinds P50 and heavy-host FPS 17.6 P50. **This is not matched-scene A/B**: the game state, preload work and rendered scene differed, and instrumentation conditions differ. The 13.08ms graphics-queue P50 delta cannot be attributed solely to the instrumentation change. The result supports cutting invasive timestamp count but **does not prove normal-play FPS improvement**.

Same-source uninstrumented native control R1530 (`LARP_CARD_TIMES=0`) is a separate test. No result from that test was available at the time of the R1522 write.

## 4. Evidence and limitations

- Runner: `D:\Projects\NEPTUNE\integration\NEPTUNE-R1522-LIST-CARD-TIMES-1080P-575S.ps1` SHA `6E237AC2FB81A9C4CF50BC78E812ADDED18323882349B1A90054C9E280057CC5`.
- Final state SHA `D929C085E5036D8F991C7E846FB656416845B2FB8CD399D8A4A0C14B0701011E`.
- Independent post-run verifier: `D:\Projects\NEPTUNE\integration\NEPTUNE-R1523-VERIFY-R1522-LIST-CARD-TIMES.ps1`, SHA `B6160B2088123F8A823CF0D32226A5096399F3C90DE2A6F84D05401F9A8F2CFA`.
- SHA-256 of independently verified JSON receipt `4585046E9B7650015D506402C39334112D77D8EE5B4E52D368532E228B87905D`.
- Local forensics receipt `D:\Projects\NEPTUNE\private-evidence\NEPTUNE-GAMEPLAY-RECEIPT-R1522-20261211.TXT`, SHA-256 `03198D9642ABE834C5014B23F2F7CCE67A1331D6CE32A149C425BBB93D550EAC`. Signature on write receipt `f080837b36be4694bb24c600` verified; the signature covers file provenance, not visual correctness.
- 90 inactive npm cache files (1,455,377,090 bytes) were archived with per-file SHA and last-write-time preservation to `E:\NEPTUNE-R1522-NPM-ARCHIVE-20261211`; manifest SHA `BFB8E9E99D38407C0C32FA80398C99C74988B020E8CA29CA06E34A594A1AE69C`. No GPU cache or GAME content removed.

**Verdict:** Native stability PASS. Timestamp source cut and exact rollback PASS. World rendering OBSERVED but visible defect remains. Stable 30 FPS FAIL. Shader coverage FAIL (9 refused), MIP and per-pixel output parity UNVERIFIED, causal controller-to-actor gameplay UNVERIFIED. Production BLOCKED. No source copied into an incompatible GitHub main layout; no game/save/binary or screenshots pushed.
