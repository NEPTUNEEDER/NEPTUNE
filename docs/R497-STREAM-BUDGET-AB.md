# R497 - stream-budget crash comparison

2026-12-07. Owner-local native Windows research only. Not shipped by public \`main\`.

## Fixed inputs

- Runtime: R488, SHA-256 \`1c33b30f48ec1f8c65ed7648981839ca83d0652031e0e122b12d06cf31fb4f9e\`
- Original title EXE: SHA-256 \`e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993\`
- R458 known-good preserved: SHA-256 \`cbb5b74bebbb0b8b8c83386254f18e6cb3d635ea30c3f9afb23d86470adf1466\`
- Same executable and input script in both runs. Runner differences were output name, recorded test label and stream-budget argument.

## Observed results

| Run | Stream budget | Native lifetime | Native exit | Peak private bytes | 540 s soak |
| --- | ---: | ---: | --- | ---: | --- |
| R493 | 2500 MB | 179.535 s | \`0xC0000005\` | 16,208,416,768 | FAIL |
| R496 | 3000 MB | 409.436 s | \`0x887A0005\` | 20,159,520,768 | FAIL |

R493 produced an access violation at a title-image null-write fatal-trap path (RVA \`0x02215C35\`). Its title crash log reported prestream state and a near-full 2500 MB TileHeap.

R496 terminated with \`DXGI_ERROR_DEVICE_REMOVED\`. The crash log did not provide usable DRED breadcrumbs. This is **not** evidence of a completed soak or a stable GPU.

Both processes exited before the requested 540 seconds; neither exceeded the 20 GiB private-memory guard. The scene sequences were not aligned, so longer native lifetime at 3000 MB does not establish a causal improvement.

## Evidence boundary

Owner-local R497 verifier rehashed the two state files, stderr, stdout, crash logs, game EXE, R488 runtime EXE and R458 known-good EXE.

- Local receipt: \`D:\Projects\NEPTUNE\private-evidence\R497-CRASH-AB-AUDIT-20261207.TXT\`
- Receipt SHA-256: \`ca348abc1dc2f71b7e0d800d15a6d3cb88e25613ebb1aa179dc58fab0036cc8c\`
- Same-workload frame comparison: **UNVERIFIED**
- Player-controlled gameplay: **UNVERIFIED**
- Stable 30 FPS: **FAIL**
- Production readiness: **BLOCKED**

Next verification: capture the failing D3D12 queue and fence state, DRED breadcrumbs and page-fault output, resource residency and per-frame CPU/GPU timestamps before another stream-budget change.

No commercial title assets, shader caches, decrypted data, private screenshots or proprietary executable bytes are included in the public repository.
