# R267 - Exact main native runtime and title-admission evidence

Recorded: 2026-12-02. Classification: INTEGRATION evidence, not a title release.
Source: NEPTUNEEDER/NEPTUNE main at 2033b24f6449b39a4c34a958ec1fafe0151739e24e7db52e000de6af2c7e3532.
Host: Windows NT 10.0.26300.0, x86-64, rustc 1.100.0, NVIDIA RTX 4060 (PCI 10de:2882).
Post-main hosted CI: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46910326114 (push workflow SUCCESS on exact source).
No game or reference files are incorporated into this repository.

Commands executed at the exact source HEAD (in an owner-only clean worktree):
```powershell
$env:CARGO_TARGET_DIR = Join-Path $env:TEMP 'NEPTUNE-R267-CARGO-TARGET-20261202'
cargo fmt --all -- --check
cargo test --locked --offline -- --test-threads=1
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File .\tests\r259-dxil-compute.ps1 -RepoRoot . -ProbeHardware
pwsh -NoProfile -NonInteractive -File .\tests\r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
$exe = Join-Path $env:CARGO_TARGET_DIR 'debug\neptune-pe.exe'
& $exe probe-first-gap-apiset $env:NEPTUNE_AUTHORIZED_TITLE_PE
& $exe run-verified $env:NEPTUNE_AUTHORIZED_TITLE_PE
```
The last two lines reconstruct the owner-only commands with the confidential input path replaced by a required local placeholder. The user-owned input was verified SHA-256-identical before and after. This placeholder is NOT evidence that the environment variable was used during the recorded execution.

Observed: rustfmt exit 0; 205 Rust test cases passed / 0 failed across 26 result summaries; strict Clippy exit 0; offline build exit 0; both source policy modes exit 0. Required native source-policy step and 140 tracked text files admitted, historic path inventory 1433. Physical RTX 4060 D3D12 DXIL compute PASS, GPU fence value 1 completed, 256/256 readback words equal scalar oracle. Physical D3D12 copy/fence/readback PASS 4 iterations * 4096 bytes = 16384 bytes, owned scratch cleaned. These are original synthetic workloads. No guest shader, draw or frame is demonstrated.

Built exact-main neptune-pe.exe SHA-256:
E319D66EC0002DEDF653D038655E5327CC7FD4EE7F586D6557B7A65DF8879565

Authorized owner GAME, read-only probe exit 0:
```text
R264_FIRST_MODULE_INDEX=1
R264_FIRST_THUNK_INDEX=0
R264_REVIEWED_APISET=1
R264_HOST_PROVIDER_MAPPED=1
R264_PROVIDER_IS_KERNEL32=1
R264_HOST_EXPORT_PRESENT=1
R264_GUEST_ABI_VERIFIED=0
R264_GUEST_BOUND=0
R264_GUEST_EXECUTED=0
R264_BOOT_GATE=BLOCKED
```
The exact-main `run-verified` command emitted `R247_UNSUPPORTED_TITLE_NO_EXECUTION`, exit code 2. The title PE SHA-256 before and after matched; private hashes and paths are not published. Title boot BLOCKED; actual gameplay/FPS/long-session title soak NOT TESTED. No estimate for completion. This observation must not be described as title execution or compatibility.

Owner-local raw log records (not copied into Git, stored under %TEMP%\NEPTUNE-R267-MAIN-EVIDENCE-20261202):
```text
cargo-test-main.txt         SHA256 760F83376AA1325C5082543C4730922090EAA9D04EA5831470620DCE9C299E11
cargo-clippy-main.txt       SHA256 04678F32C9FDA00FC391E85C58C482F2B14F7A9710AF77EE8D40123293B55746
cargo-build-main.txt        SHA256 ACE664806DBEB7BE19283716D8FA417775915F5542D9155CCE28798DE198B9C4
source-policy-selftest.txt  SHA256 16006B751A38329355C6C4472E64A81826FEBA258F3BC2DE41A7C171A3EFCADA
source-policy-repo.txt      SHA256 CC21522F0EF7B87F9F0A5C7C08EB6942E21C06013077B3FC04D6FDA245C3224F
dxil-physical.txt          SHA256 A0B8911E33FBE92044BBF2FC0E70013F11FED07810E533A2BB755448E0083B09
copy-physical.txt          SHA256 B4B6D7B4E24F28F294E326E8829C643B0263FC229BB554A46A6ACD2E181260A0
```
Log hashes are untrusted unless corresponding bytes can be read from the owner machine; they are content identifiers, not signed attestations. Hosted CI is separate evidence and does not run owner hardware/GAME.

Divergence:
```text
DIVERGENCE STATUS: BLOCKED
EVENT: first unsupported title import at module 1 / thunk 0
SUBSYSTEM: Win64 guest import admission
EXPECTED: a verified guest ABI and service binding before guest entry
ACTUAL: host API-set provider and export name present, guest ABI 0, bound 0, executed 0
FIRST DIFFERENCE: host export presence != validated Xbox guest service contract
REPRO COMMAND: neptune-pe.exe run-verified <authorized owner-only title PE>
ARTIFACT: %TEMP%\NEPTUNE-R267-MAIN-EVIDENCE-20261202 (local logs)
REGRESSION TEST: tests/import_contracts.rs; tests/source-policy.ps1
```
Risks: inherited-source provenance remains unresolved; no permitted proprietary title bytes in Git; current clean-room title loader does not implement requisite guest ABI/services. The reported host API-set mapping is public Win32 metadata only.
Rollback: revert only the R267 documentation commits, never reset or overwrite R50, GAME, ref, dev, or teammates' worktrees.
Next safe action: reproduce and test the first unsupported guest import ABI using a synthetic controlled executable and an independently grounded public contract; do not open the title execution gate before the contract exists.
