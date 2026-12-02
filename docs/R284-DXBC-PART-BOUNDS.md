# R284 — fail-closed DXBC part boundaries

Date: 2026-12-03
Base: ef2c9198a87bf3738c3389ad3f6a95790e150acff561e26a3985fd8fd6b29cda
Class: EXPERIMENTAL original DXIL cache structural admission
Title execution: BLOCKED; gameplay / FPS / title soak: NOT TESTED

## First difference

Existing R280 cache checked DXBC magic, matching SHA-256 manifest,
the 32-byte container header, declared container size and table count.
It did not inspect the 32-bit part offsets or the 8-byte part headers.

Owner synthetic DXC output: length 2892 bytes, PartCount 7, first
part offset 60, first part size 8. In an owned TEMP cache, overwrite
the first part offset with length - 4 and recompute the .sha256
manifest. Original cache wrongly returned HIT.

Test-first RED: exit 1 with
R284_DXBC_PART_OFFSET_FORGED_ACCEPTED.

## Repair and differential

Read the bounded part offset table; for every offset, require an
entire eight-byte part header beyond the table and inside the file.
Read each part's 32-bit payload size; require the full payload to
end within the physical container. Use 64-bit arithmetic for sums.
The existing 1MiB artifact limit and 128-part cap remain unchanged.

Two synthetic negative controls now reject:
1. out-of-bounds part header offset
2. in-bounds header with forged oversized payload length

GREEN test output R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2
and full focused cache script exit 0. Existing R271/R272/R279/R280
controls remain green. This is not a DXIL semantic validator:
overlapping chunks, duplicate offsets, timing-of-check issues and
untrusted code acceptance require separate coverage.

## CI binding

After requiring the new R284 marker in source-policy, RepoRoot
failed before CI workflow was updated: exit 1,
R271_NATIVE_CI_GUARD_MISSING R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2.
After fixing the workflow, SelfTest exit 0, RepoRoot exit 0,
R271_NATIVE_CI_NEGATIVES_PASS cases=14, diff check exit 0.
Hosted CI exact new source NOT TESTED at this document checkpoint.

## Reproduce

pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline

References:
https://github.com/microsoft/DirectXShaderCompiler/blob/main/include/dxc/DxilContainer/DxilContainer.h
https://llvm.org/docs/DirectX/DXContainer.html

## Postcommit owner-native receipt — R284

Clean code commit: 36067365fe0e93ab1edae29d3385ffd86b7abbf63ce813e4265162ae37896c70
Windows x86-64, Rust 1.100.0, NVIDIA adapter vendor=10de device=2882.
Temporary local logs: %TEMP%\NEPTUNE-R284-FULL-20261203\
Full Rust suite: 230 passed, 0 failed, 5 ignored, exit 0.
Rustfmt exit 0, strict Clippy exit 0, offline build exit 0.
Physical DXIL compute GPU oracle: 256 words and fence=1, exit 0.
Physical D3D12 resource lifetime: 4 loops, 16384 GPU copy bytes, exit 0.
Owned title run-verified: exit 2, R247_UNSUPPORTED_TITLE_NO_EXECUTION.
GAME SHA-256 unchanged E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993.

Raw log SHA-256 (private Windows artifacts; not game output):
tests.log 9A980CC7BF578A4D302DB5C93A4CDEBF0323B782049F317BE7BEADAAC6EFC75A
clippy.log 771C56CDA31FA4F01830778FC846F06612EE2AD117168331BD96DB7DC6B717C3
build.log B0620DB3A8A25CD6BA2745CF1DBF71351747EC7F2A4D7F2500F69E5036DD14AC
r259-physical.log 8E1B0E61619B4A93F64F3174637121FD112B80BABFBD391190D8229CE5EC7FFD
r240-physical.log 02E242167F0D732EF99293C6E571C5173C8B1D7DC2F4006058E1E9225326F28B

PR #141 https://github.com/NEPTUNEEDER/NEPTUNE/pull/141
Opened against main ef2c919. Initial pull_request check list empty:
no eligible exact-HEAD hosted CI observed at this checkpoint.
Do not use earlier main or PR runs as evidence for #141.
This extra documentation commit does not change production source logic.
A synchronizing PR check must be run on the new final head before merge.

## Rollback

Revert only the R284 commit on a dedicated branch, then rerun
the source, cache and Windows CI checks. No game bytes, title
shaders, keys, ref, R50, teammate branches or protected files
were copied or altered. Production title compatibility is NOT proven.
