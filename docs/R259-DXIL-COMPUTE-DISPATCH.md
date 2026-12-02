# R259 synthetic DXIL compute dispatch

Status: INVESTIGATION integrated to main for the bounded synthetic fixture. Owner RTX 4060 physical fixture PASS. PR CI 46896118416 and post-main CI 46896577979 PASS for hosted compile/selftest and repository gates. Title graphics translation, rendering, gameplay and release remain BLOCKED or NOT TESTED as applicable.

## Boundary proved

Original CC0-1.0 HLSL is compiled by the installed Windows SDK DXC to a Shader Model 6.0 DXIL container. An original CC0-1.0 C++17 program selects PCI 10DE:2882, creates a D3D12 device, one UAV descriptor heap and root signature, a compute PSO, one 1024-byte default buffer and one readback buffer. It dispatches four groups of 64 threads, inserts a UAV barrier and a COPY_SOURCE transition, submits one compute command list, waits for fence value 1 with a 10-second bound, and compares all 256 readback words with a CPU oracle. After submission, uncertain fence state terminates the fixture process before COM owner destruction. All temporary compiled artifacts are removed from an owned, checked scratch directory.

The first owner-local test of the harness failed with `R259_NATIVE_SOURCE_MISSING`, exit 1. Before the workflow addition, source policy failed with `R211_NATIVE_CI_INCOMPLETE` for the R259 step. The policy selftest rejects missing name, missing invocation and disabled gate. The fixture also rejects an unsupported CLI argument with exit 2 and a missing DXIL file with exit 20. `/W4 /WX` MSVC compilation passed.

## Owner hardware receipt

- Source commit: `4fa3c541b05e91a3588b2a167445e69b8be2ea6ba87c89500ba1958ff3dad9fb`
- Source tree: `6115a3d42ab50b6270cdf045400b82a9995651c2f8d7f7db6d72dd7ab4162bfa`
- Hardware: NVIDIA GeForce RTX 4060, driver 621.01, Windows NT 10.0.26300.0, DXC Windows SDK 10.0.26100.0 x64.
- DXIL SHA-256: `7A1F135C20FBFC157AD4B992825D10454F9D1AB0D1F0ECBC92B817454EABEDB5`.
- Exact post-MSVC-fix scratch EXE SHA-256: `89121E98EA4E8B58B38ADE8C33BBB5DA0CB16F430B204A73259371092E817CC2`. The executable was deleted after the run.
- `R259_DXIL_COMPUTE_PSO_CREATED_PASS`
- `R259_GPU_FENCE_COMPLETED_PASS value=1`
- `R259_GPU_DISPATCH_ORACLE_PASS words=256 bytes=1024`
- `R259_PHYSICAL_DXIL_COMPUTE_PASS`
- Raw receipt: `D:\Projects\NEPTUNE\investigation\R259-DXIL-COMPUTE-EVIDENCE-20261202\physical-msvc-fix.txt`, SHA-256 `1868A627A74741BFEE57B25F44B8406BC4B5C1B682A8947946EFC3FE34F2C7B6`.

Hosted PR CI initially failed twice at the R259 compiler step. The first run omitted compiler diagnostics, and the second still captured them inside the workflow before throwing. A third run exposed MSVC warning C4127 at the constant selftest `if`, treated as error under `/WX`. The code now uses `static_assert` for that compile-time invariant. [Corrected PR Actions 46894805324](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46894805324) completed SUCCESS for both `publication-policy` and `windows-native` on head `26f99ee9c1bf4be088ddcd793051206c96fc1939c6798156563e4c948e88b8ee`. Decoded native log includes `R259_NATIVE_DXIL_CI_PASS`, and hosted DXIL hash `6B049218467EB6FC3C963D97771464913D3C404253C72117F8D7E3B8FE0C8283`; the hosted DXC output differs from owner DXC output and is recorded separately. The hosted runner performed no physical GPU dispatch.

After R261 main reconciliation, [PR Actions 46896118416](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46896118416) passed both required jobs on exact head `7a7bbe8b5226402d6c3583c764f0e20c2180940667bd64371c7b4d6369ef2057`. PR #91 was squash merged to main `d00af6b4edc6cf7c9f1721153270e740cecc2cfad6a569da9ae7c00a57958967`; [post-main Actions 46896577979](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46896577979) passed both required jobs, and decoded native log contained `R259_NATIVE_DXIL_CI_PASS`, the scalar oracle, bad-argument and missing-DXIL negative markers. These hosted checks do not execute on a physical RTX 4060.

The existing R240 GPU copy/fence fixture was rerun first and passed four 4096-byte readback cycles. It already subsumed the independent R238 copy fixture, so R238 was retained as an investigation branch rather than merged as duplicate code. R259 advances the first physical compute PSO and dispatch boundary; it does not connect to the `neptune-pe` runtime or translate an Xbox shader.

## Commands

```powershell
pwsh -NoProfile -NonInteractive -File .\tests\r259-dxil-compute.ps1 -RepoRoot . -ProbeHardware
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
```

The hosted Windows CI step runs compile and selftest only. A hosted runner is not a physical RTX 4060 witness. No FPS, frame time, texture, graphics pipeline, draw, presentation, game execution or long-session stability claim follows from this fixture. No game bytes, R50 binary, legacy logs or ref source were modified. The public repository still carries inherited GPL-3.0 material; a CC0-only project release remains BLOCKED pending rights and provenance resolution. Rollback is a reviewed revert of the scoped R259 commits from the investigation branch or later integration commit; preserve the raw receipt and protected artifacts.
