# R493 native repeat test — failure record

Date: 2026-12-07. Scope: owner-local experimental runtime, not public `main`.

## Input identity

- original title executable SHA-256: `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`
- candidate R488 executable SHA-256: `1c33b30f48ec1f8c65ed7648981839ca83d0652031e0e122b12d06cf31fb4f9e`
- source HEAD: `85036fc0e766f5608061cb437ff02b21189ef74d`
- run harness SHA-256: `b004792b4e7b1e1caca4a2f19b2eee036eea927e699b99aad66236afef20a86a`

## Observed

- Native Windows x86-64 title process started as PID 11040.
- Five owned-window capture checkpoints recorded through ~147 seconds. Capture hashes alone do not establish gameplay or player control.
- Process exited after 179.535 seconds against a 540-second requested soak.
- Native exit code: `-1073741819`, Windows exception `0xC0000005`.
- Log reported attempted write at address zero, module `larp-image-b99f876b74d4a77f.dll`, RVA `0x02215C35`.
- Before exit, watchdog reported no frame begun for ~20 seconds at frame 3735.
- Sampled private memory rose to 16,208,416,768 bytes (~15.10 GiB) without crossing the 20 GiB guard.
- A diagnostic interval reported 758 pipelines made, 748 by title threads, 778 waits and longest wait 2.2 seconds. It is not a session-wide distribution.
- Local stderr, screenshots and game-derived data were not published.

## Verdict

`NATIVE_PROCESS_STARTED=PASS`

`LONG_SOAK_540S=FAIL`

`NATIVE_STABILITY=FAIL`

`STABLE_30FPS=UNVERIFIED`

`PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED`

The harness emitted a zero shell exit despite the native access violation. Therefore `coding_command_run=passed` only proves the harness shell returned zero, NOT that the title passed. `GUARD=TIME_BOUND` was also incorrect for premature native exit. Fix the harness classification before trusting the next soak verdict. The null-write root cause has not been localized; no blame is assigned to FastHeap without a binary instruction and pointer-lifetime trace.

## Receipts and boundaries

- signed harness write: `8d5b7bc55484fbf749c4896a`
- signed harness execution: `6176e5261dbbc609abf96d62`
- private evidence: `D:\\Projects\\NEPTUNE\\private-evidence\\R493-FASTHEAP-REPEAT-PAD-540S-20261207`
- known-good R458 SHA-256: `cbb5b74bebbb0b8b8c83386254f18e6cb3d635ea30c3f9afb23d86470adf1466`

These signed action receipts attest to recorded operations, not the correctness of gameplay. No source from the separately licensed derived runtime, game binaries, keys, or private captures is included here.
