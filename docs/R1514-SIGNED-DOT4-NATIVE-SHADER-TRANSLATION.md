# R1514 — signed packed dot4 translation in NEPTUNE

2026-12-11 Thailand. **Isolated native source candidate**; not merged into production.

## Actual source

- Baseline: `E:\NEPTUNE-R1490-SIGNED-DOT4-CANDIDATE`, with `v_dot4c_i32_i8` support.
- New source: `E:\NEPTUNE-R1510-DOT4-BOTH-CANDIDATE`
- Modified `crates/larp-shader/src/emit/lower.rs`, SHA-256 `C24520D96A40156DD8BAC09EB94D99CDEA5948CF3F617D5D857BEEA94A120F5D`. R1490 preimage SHA-256 `F5733482F564709199B0D2F8F8C9A576117004B109FEA17B99A7B5E6DF5E0401`.
- Modified `crates/larp-hle/src/settings.rs`, SHA-256 `2158FE2AE05140887B728254B853AD5C206E09C6A888AACBEAA40E9CDA891A86`, correcting stale comment; existing user env/file overrides still take priority over 1920×1080 default.
- Signed arithmetic reference: `crates/larp-shader/tests/r1490_dot4c_signed.rs`, SHA-256 `0E30D28B9CAC2020E23011F4BAD2B1BCE3F315F87CCA51CCBA5E099B011A7917`.
- The new dot4 operations share one emitter match arm. `v_dot4c_i32_i8` (VOP2) accumulates into the old VGPR destination; `v_dot4_i32_i8` (VOP3) explicitly sources its accumulator from operand 2. Individual packed bytes are sign extended from 8 bits and multiplied and summed modulo 2^32; no float approximation or draw-dropping workaround.

```rust
"v_dot4_i32_i8" | "v_dot4c_i32_i8" => {
    let (a, b) = (s(self, 0)?, s(self, 1)?);
    let acc = if name == "v_dot4_i32_i8" {
        s(self, 2)?
    } else {
        let Some(Operand::Vector { reg, .. }) = v.dst else {
            return Err("a dot4 accumulator outside a VGPR");
        };
        let old = inst.read(Reg::V(reg)).ok_or("an unread dot4 accumulator")?;
        self.i32_of(old)?
    };
    let hi = self.s.m.i32(24);
    let mut total = acc;
    for shift in [0, 8, 16, 24] {
        let sh = self.s.m.i32(shift);
        let xa = self.s.m.bin(c, Bin::LShr, a, sh);
        let xb = self.s.m.bin(c, Bin::LShr, b, sh);
        let sa = self.s.m.bin(c, Bin::Shl, xa, hi);
        let sb = self.s.m.bin(c, Bin::Shl, xb, hi);
        let ia = self.s.m.bin(c, Bin::AShr, sa, hi);
        let ib = self.s.m.bin(c, Bin::AShr, sb, hi);
        let product = self.s.m.bin(c, Bin::Mul, ia, ib);
        total = self.s.m.bin(c, Bin::Add, total, product);
    }
    int(self, total)
}
```

## Observed builds and real game tests

`cargo test --offline --locked -p larp-shader --test r1490_dot4c_signed` = 2 passed, 0 failed (including 100,000 deterministic packed signed operands).

`cargo test --offline --locked -p larp-shader --lib` = 2 passed, 0 failed (existing Wave64 lane decisions).

`cargo build --offline --locked --release -p larp --bin NEPTUNE` = exit 0. Last independently rebuilt executable SHA-256 `92FD9625D21A4482FFFFE532B6FFF8922EC37F0AD40706A29FC54AC48B09E818`, path `E:\NEPTUNE-R1511-DOT4-BOTH-TARGET\release\NEPTUNE.exe`. Unrelated warnings remain.

### Native pipeline failure comparison

R1500 native timed run: PID 7952, 578.038s, exit 0, checksum verifier R1502 confirmed 37/37 PNG, 14/14 census, 2/2 logs. Graphics after a long preloader period, mostly loading artwork. **Do not interpret the 30 FPS preloader screen as gameplay**. Final 60s 1% low 0.49 FPS and 0.1% low 0.12 FPS. R1502 verified JSON SHA-256 `CE39C431954D2EC5869B44EAAAD08B2078AA30D34E709D8BCC0A2AC50DC48780`.

R1514 native run PID 18896, original GAME and isolated continuation SARC0015 v8, requested output 1920×1080, independently observed Win32 process started. At t~263s: shader translation warnings **16 → 9**. All eight original `v_dot4_i32_i8 is not supported` warnings disappeared. Shader hash `6a51068f7bb4f482` now fails later on a root descriptor at offset 0x34e8 rather than at the dot4 at 0x3488. Thus source coverage measurably increased but **shader output correctness remains unverified**. Remaining warnings: root/unbuilt descriptor, lane-mask-read-as-data, special operand, packed 16-bit operation and 16-bit image atomic.

**R1514 terminal run completed and independently verified**. The separate post-run verifier R1515 checked every screenshot, census and log hash. Native exit0 was observed. The substantive remaining failures are output parity, shader coverage, 1-to-1 presentation, frame pacing and input-to-actor causality.

### R1514 final 575s native evidence

| Witness | Observation |
| --- | --- |
| Game process | PID **18896**, launched with the original GAME, separate runtime and continued SARC0015 v8 |
| Real wall time and exit | **578.353 s**, TIME_BOUND, SC_CLOSE accepted, native Win32 **exit 0** |
| Post-run integrity | **37/37 PNG**, **14/14 Win32 memory census**, **2/2 raw logs** hash verified |
| Scripted input | 4 steps confirmed, **actor-motion causality UNVERIFIED** |
| World images | T420: character at doorway, T465: character walking near house, exterior plants and game HUD; live real 3D output was observed |
| Confirmed failing shader compilation | 9 translation errors after change versus 16 baseline; unsupported `v_dot4_i32_i8`: **0** versus 8 |
| Host heavy windows (>=3,000 draws) | 34 sampled windows, FPS P50 **13.9** |
| Graphics GPU queue, t >= 400 s | 33 timestamped windows, P50 **40.67 ms**, P95 **49.83 ms** |
| Compute GPU queue, t >= 400 s | P50 **4.53 ms** |
| CPU prep | P95 **24.8 ms** across the run's 111 host reports; preloader contributes |
| Last rolling 60s FPS | **17.4865** |
| Last rolling 60s 1% / 0.1% low | **2.4653 / 1.1428 FPS** |
| Stutters >=50ms | **1,911 total**, 561 in final rolling 60s |
| GPU/PSO diagnostic | 84 PSO waits, 5 present stall reports, 8 host pipeline-drop windows |
| Peak Win32 private bytes | **18,308,247,552** |
| Minimum free physical RAM | **10,115,064 KiB** |
| Last observed GPU resident resources | **5,593 MB** on-card, **1,719 MB** streamed textures |
| MIP missing P50 / P95 | **UNAVAILABLE**, tap disabled |
| Requested output | 1920×1080; actual Win32 window rectangle **1834×1032**, fullscreen 1:1 **UNVERIFIED** |

The 30 FPS all-window median is **preloader-contaminated** and must NOT be advertised as gameplay. World graphics work at P50 40.67ms is **over** the 33.33ms per-frame budget for stable 30 FPS. R1500 and R1514 entered different world scenes at different times; **not** matched-scene causal A/B. Further output checks are required before accepting any rendering optimization.

Evidence state SHA-256 `A4D27D54B068880E4559DBFBB00A0294761A088DF782D61524F85B195990861D`.
Independent verifier `D:\Projects\NEPTUNE\integration\NEPTUNE-R1515-VERIFY-R1514-DOT4.ps1`, SHA-256 `B08EABF4CA92BB91FBF618ED65A837676651EC6A4FE4285F2CEE71208F496416`.
Verified evidence JSON SHA-256 `90BBA6672978B18FB5295C48A96F174DC57FB1C6308B2D6F84B713388EE40234`.
Owner-local gameplay receipt `D:\Projects\NEPTUNE\private-evidence\NEPTUNE-GAMEPLAY-RECEIPT-R1514-20261211.TXT`, SHA-256 `B07DBE84B92B6B76F9F0C251A974FB5F381C55D5357E23360F3D848EA6801135`; signed write receipt ID `424221a12a9b6054b10a7924`, Ed25519 signature verified. The signed write authenticates file provenance, **not** game rendering parity.

**Verdict:** native process integrity/duration PASS; reduced unsupported dot4 translation warnings OBSERVED; complete shader translation FAIL (9 remaining); stable 30 FPS FAIL; render pixel parity UNVERIFIED; gameplay input causality UNVERIFIED; production release BLOCKED.


## Preservation and limits

- Original GAME SHA-256: `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`.
- Original SARC data SHA-256: `67B259C7193159AEB0044A6B1CE918B878FA62918ECE24CAD369FC9D5511EB4E`.
- Original SARC header SHA-256: `E6123C837689DCFA49935E57A9D85911C03DA970256A01BD125D12F024612F10`.
- Save continuation from R1500 v8 at isolated `E:\NEPTUNE-R1514-SARC0015-V8-20261211`, initial v8 blob SHA-256 `2BC1559BEB7AFE82720B8FE1705148EF63773042BFC4019F8F29C217A77CCE60`.
- No game binaries, private save bytes, screenshots, GPU cache or user machine data pushed to GitHub.
- Production unchanged. Native renderer parity, 1:1 fullscreen pixels, mouse/pad-to-actor causal path, stable 30 FPS **UNVERIFIED/FAIL** pending acceptance checks. Root descriptor and other shader translation failures remain.
- GitHub main only contains a different, minimal source layout; this docs-branch candidate is **not an applied source commit on main**.
