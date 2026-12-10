# R1445-R1450: bounded eager graphics PSO experiment

Status: experimental source change, **not promoted**. This source snapshot is not a Git checkout. No commit or gameplay FPS gain is claimed.

## Change and reason

R1420's preloader queued 83,617 recorded pipelines and 13,732 speculative quad variants, then released cached graphics PSOs. Its gameplay log still recorded 114 PSO waits of at least 250 ms. R1445 adds opt-in `NEPTUNE_EAGER_GRAPHICS_KEYS=<file>` in `crates/larp-gpu/src/pipeline/make.rs`. The file accepts at most 64 distinct lowercase 32-hex keys and 4,096 bytes. Only listed graphics PSOs with selected keys are made from cache and kept resident before input is released. Unlisted title-created selected graphics PSOs follow the same policy. Compute PSOs, absent keys and default behavior are unchanged. No draw is intentionally dropped by this change. Key file SHA-256: `101CB6ED9430F358BA5D6688B3D56CDE6BCFF5FD0177A7B20A35EF457653FC5A`, selected in first occurrence order from R1420 PSO stall log.

Source `make.rs` SHA-256: `7ED324D7157D2DA54D1B3F169FFC510721B74161A3D3DD94E8ED39B591B323AD`; rollback copy `E:/NEPTUNE-R1445-make.rs.rollback` SHA-256 `1BB1B79AE1272CB3E55718517657521C555497B5355E9D0F7C1FD3567EF4985D`. Build: `cargo build --release --locked --offline -p larp --target-dir E:/NEPTUNE-R1360-CARGO-TARGET`, PASS. GPU library test: `cargo test -p larp-gpu --features diagnostics,mip-tap --locked --offline --lib -- --test-threads=1`, 66 passed, 0 failed, 1 ignored. Executable SHA-256: `9960676F6379607BDE2EF4377557A6057831D84319BFC52FE141992FE61CC812`.

## Physical GPU trials

Hardware: i5-12400F 6C/12T, RTX 4060, driver 32.0.16.2101, Windows 11 Pro 26300. Both runs used native D3D12, 1664x936, frame cap 30, nine PSO workers, the existing shader and pipeline cache, a fresh isolated SARC0015 staging directory, and scripted sticks only. No A press.

R1445 run: native PID 19888, 179.700 s, exit 0 after a window-close lifecycle event; 300 s soak FAIL. The window became minimized near T125, invalidating visual and frame A/B comparison. Full runner exit 1 after insufficient census coverage. It did prove the key file loaded (64 keys), 54 keys matched the prior list, and 64 selected graphics PSOs were resident before input.

R1446 run: native PID 16252, 303.017 s, cooperative `SC_CLOSE`, native exit 0, native duration PASS; 10 capture files, eight memory census files, 58 frame summary reports. The independent R1450 verifier checked executable, GAME, original save, raw logs, all captured images and census hashes. Verified receipt SHA-256: `4A87CA1B9A42BD476B245F1F8BD55714B8BB8B5063BAC4F44B84B36BFA8485E4`. Full runner exit 1 because it still required `NEPTUNE_MIP_REDEMAND_TRACE` from a release build without that feature; this is a verifier configuration failure and is not converted to PASS. R1450 records that failure separately.

R1446 again loaded 64 selected keys, matched 54 in the prior list, and reported `eager_graphics_resident=64` when input was released. It logged 34 PSO waits >=250 ms in 300 s; none named a selected key. R1420 logged 73 waits in its first 300 s, but the runs did not traverse the same scene at the same times, so this is **not** a PSO-wait reduction claim. The selected keys may not all have been drawn. R1446's final rolling 60 s report was 17.64 FPS, 1% low 3.36 FPS, 0.1% low 0.97 FPS, 643 intervals >=50 ms. Those are rolling-window figures, not full-session gameplay statistics. Host log showed zero dropped draws for missing PSOs in the last sampled windows; it does not prove zero for every frame.

## Rendering correctness failure

R1446 T210 and T240 captures show night gameplay (cycling outside and character by a house). T270 capture SHA-256 `DC058F86F4C5BA2B01E48BA87DAF3F6FBE95BEF64771C6ED9E06FE9AAF668077` shows large green block corruption over the world image. The user independently captured the same visible failure and reports colored fringes when focus changes, purple in morning scenes and yellow in dark scenes. Rendering correctness is **FAIL**. Do not promote eager preload as a performance result or production default until image correctness is understood and a matched A/B test passes.

At 09:11:48.519Z, near the T270 anomaly, `larp_gpu::regions` logged a title-memory window overlapping a GPU-owned buffer, asked from `descriptor/host.rs:2133` (frame 5701). R1446 had three such errors; R1420 also had two, despite a normal T270 image in a different scene. This supports a memory-coherence defect but does **not** prove it caused the green frame or the focus-dependent fringes. `shadow.rs::loose` explicitly logs this overlap and still creates a mirrored window. Further work must correlate the exact resource and frame, preserve GPU-owned bytes, and separately test TAA2/presentation on focus changes. The current logs have no focus transition event tap or release-build MIP frame tap.

GAME SHA-256 after run: `E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993`. Original SARC0015 Data/Header SHA-256: `67B259C7193159AEB0044A6B1CE918B878FA62918ECE24CAD369FC9D5511EB4E` / `E6123C837689DCFA49935E57A9D85911C03DA970256A01BD125D12F024612F10`. Original data was not changed. Raw outputs: `E:/NEPTUNE-R1445-EAGER-PSO-300S-20261210` and `E:/NEPTUNE-R1446-EAGER-PSO-300S-20261210`. Source rollback is the preserved `make.rs` copy; runtime rollback is the preserved R1420 executable.

