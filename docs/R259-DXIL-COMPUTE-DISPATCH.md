# R259 synthetic DXIL compute dispatch

Status: INVESTIGATION. Owner RTX 4060 physical fixture PASS. Hosted PR and main CI NOT TESTED at this source snapshot. Title graphics translation, rendering, gameplay and release remain BLOCKED or NOT TESTED as applicable.

## Boundary proved

Original CC0-1.0 HLSL is compiled by the installed Windows SDK DXC to a Shader Model 6.0 DXIL container. An original CC0-1.0 C++17 program selects PCI 10DE:2882, creates a D3D12 device, one UAV descriptor heap and root signature, a compute PSO, one 1024-byte default buffer and one readback buffer. It dispatches four groups of 64 threads, inserts a UAV barrier and a COPY_SOURCE transition, submits one compute command list, waits for fence value 1 with a 10-second bound, and compares all 256 readback words with a CPU oracle. After submission, uncertain fence state terminates the fixture process before COM owner destruction. All temporary compiled artifacts are removed from an owned, checked scratch directory.

The first owner-local test of the harness failed with `R259_NATIVE_SOURCE_MISSING`, exit 1. Before the workflow addition, source policy failed with `R211_NATIVE_CI_INCOMPLETE` for the R259 step. The policy selftest rejects missing name, missing invocation and disabled gate. The fixture also rejects an unsupported CLI argument with exit 2 and a missing DXIL file with exit 20. `/W4 /WX` MSVC compilation passed.

## Owner hardware receipt

- Source commit: `b4a2f5c3a993900c05a5915bee71dfb0797e6bbd259e27119c93cf9f910f231f`
- Source tree: `a3efb06809c5ac7428fc5d7845076334d98ade7d645327cf9bbdb7b27140a87b`
- Hardware: NVIDIA GeForce RTX 4060, driver 621.01, Windows NT 10.0.26300.0, DXC Windows SDK 10.0.26100.0 x64.
- DXIL SHA-256: `7A1F135C20FBFC157AD4B992825D10454F9D1AB0D1F0ECBC92B817454EABEDB5`.
- Exact final scratch EXE SHA-256: `E4E0351510C6961740E18A53732D388D9CCD618FB30631ADAEA85D779C2D2A8F`. The executable was deleted after the run.
- `R259_DXIL_COMPUTE_PSO_CREATED_PASS`
- `R259_GPU_FENCE_COMPLETED_PASS value=1`
- `R259_GPU_DISPATCH_ORACLE_PASS words=256 bytes=1024`
- `R259_PHYSICAL_DXIL_COMPUTE_PASS`
- Raw receipt: `D:\Projects\NEPTUNE\investigation\R259-DXIL-COMPUTE-EVIDENCE-20261202\physical-final.txt`, SHA-256 `15D110924CBFA5513A3A6A3ED2E0A181521315561FC854DD0101563EEE4E9A01`.

The existing R240 GPU copy/fence fixture was rerun first and passed four 4096-byte readback cycles. It already subsumed the independent R238 copy fixture, so R238 was retained as an investigation branch rather than merged as duplicate code. R259 advances the first physical compute PSO and dispatch boundary; it does not connect to the `neptune-pe` runtime or translate an Xbox shader.

## Commands

```powershell
pwsh -NoProfile -NonInteractive -File .\tests\r259-dxil-compute.ps1 -RepoRoot . -ProbeHardware
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
```

The hosted Windows CI step runs compile and selftest only. A hosted runner is not a physical RTX 4060 witness. No FPS, frame time, texture, graphics pipeline, draw, presentation, game execution or long-session stability claim follows from this fixture. No game bytes, R50 binary, legacy logs or ref source were modified. The public repository still carries inherited GPL-3.0 material; a CC0-only project release remains BLOCKED pending rights and provenance resolution. Rollback is a reviewed revert of the scoped R259 commits from the investigation branch or later integration commit; preserve the raw receipt and protected artifacts.
