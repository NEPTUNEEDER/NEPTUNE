# R357L — Larp per-PSO blob tests on native RTX 4060

Evidence date: 2026-12-06, Asia/Bangkok. Stage: INVESTIGATION. Source origin and license: https://github.com/gamingwithhomie/larp, GPL-3.0-or-later.

## Evidence boundary

The donor implementation was tested on the owner's physical Windows x86-64 RTX 4060. This verifies the donor per-PSO disk cache under synthetic and native D3D12 compute workloads. It does NOT mean the NEPTUNE/Victory title runtime has been switched to this cache, or that gameplay, RAM use or FPS improved.

Donor source pinned to exact commit:

    459db1396fe1703265add4bccf81753bbd016c0c

Read-only provenance of the locally checked-out exact commit:

    D:/Projects/NEPTUNE/investigation/R357-LARP-SOURCE-20261206

Original prior donor snapshot at 0f03265ae8737cad7e2825d9c4ca9c166af70a11 was preserved. Detached donor worktree remained clean.

- Donor LICENSE SHA-256: 230184F60BAE2FEAF244F10A8BAC053C8FF33A183BCC365B4D8B876D2B7F4809.
- Physical test source crates/larp-gpu/src/pipeline/blobs/hardware_test.rs SHA-256 FB835D503F3C4A8483C4113F4F62BB5A694878EC44217B73E2FBC4B051AAB53B.
- Pinned Cargo.lock SHA-256 3B8F53787BCC292B45BB25DA12B1CCF79636D1512AA6E589BC4AB7D1E638BE12.
- Rust toolchain 1.98.1, Windows MSVC, offline locked Cargo.
- Generated target was kept at E:/NEPTUNE-R357-LARP-TARGET to avoid filling D:.

## Donor synthetic negative tests

Source tests: crates/larp-gpu/src/pipeline/blobs/tests.rs

Command observed from another owner's local Cargo process:

    cargo +1.98.1 test -p larp-gpu --features diagnostics
      --lib --locked --offline --jobs 2 pipeline::blobs::tests
      -- --test-threads=1

6 passed / 0 failed / 0 ignored / 32 filtered out.

Tested failure surfaces:
- Adapter identity A -> B -> A must preserve independent disk entries.
- Driver identity A -> B -> A must never mix cached blobs.
- PIX instrumentation mode must scope cache identity.
- Incomplete Windows driver identity must fall back to process-local memory only.
- Corrupt payload/hash and host rejection must fall back to compilation and repair only the offending entry.
- Legacy Wine cache paths must remain compatible with their original scope.

These six test cases are synthetic. The test command was started by another authorized process; its actual stdout/stderr were independently inspected on the machine. It was not executed by this agent and does not have our own signed command receipt.

Private raw test directory:

    D:/Projects/NEPTUNE/private-evidence/R357-LARP-BLOB-TEST-20261206

- stdout SHA-256 AD431B7BDB68017A6359F11CF24026DE23A7DE7B71C4437C4B6413C0CB12B910
- stderr SHA-256 C872632637AF9BD4CD5C9D90DDB50DEE04A90A224AF1ABF603054B85CA2D5ABA

## Physical D3D12 cold/warm differential

An independently hash-pinned PowerShell runner selected the donor's previously ignored hardware test explicitly. Before running it verified the exact source HEAD, hardware test SHA-256, Cargo.lock SHA-256, a clean source worktree, the existing isolated E: Cargo target, no competing title/cargo process, and disk/physical-memory guards.

Runner:

    D:/Projects/NEPTUNE/tools/R357-LARP-GPU-COLDWARM.ps1

Runner SHA-256:

    6E16B5B857F2A864F597FD961F8D7AF0ECB88FEE3EF99DD9EA935ADD96F41F30

Script creation signed receipt: 623a91549ad804d908caddf3.

Command run through DEADBYTE MCP:

    root_id=projects
    command_id=powershell_script
    script_path=NEPTUNE/tools/R357-LARP-GPU-COLDWARM.ps1
    script_sha256=6e16b5b857f2a864f597fd961f8d7af0ecb88fee3ef99dd9ea935add96f41f30
    cwd=NEPTUNE
    timeout_ms=180000
    execution_nonce=35735735735735735735735735735737

Under the hood the runner executed:

    cargo +1.98.1 test -p larp-gpu --features diagnostics
      --lib --locked --offline --jobs 2
      native_windows_compute_blob_dispatch
      -- --ignored --nocapture --test-threads=1

Native fixture: pipeline::blobs::hardware_test::native_windows_compute_blob_dispatch

Result:

    1 passed; 0 failed; 0 ignored; 37 filtered out

Physical device and driver reported by the fixture:

    D3D12 adapter: NVIDIA GeForce RTX 4060
    D3D12 driver version: 0020000000100835

Observed semantics:
- Cold creation compiled a compute PSO without a disk blob.
- The fixture dispatched it and verified GPU readback.
- The new driver blob was written into a scoped disk cache.
- The same descriptor was reopened on a new Store and the host accepted that blob on its first warm attempt.
- A second dispatch with the warm PSO produced the same exact 64-element u32 oracle: 1, 4, ..., 190.
- The fixture cleaned up its temporary files after completion.

Runner exit code 0, stdout matched the test name and PASS summary, stderr reported 64/64 readback parity. Runner elapsed_ms=1014, signed coding command elapsed_ms=1496.001, timed_out=false.

Signed command receipt:

    8874b8a12613406e718c613f

Receipt SHA-256:

    fbf6909913166059ee7f87c3e6be2f359d487862a74dfcb5b2658d03a634ed02

Independent signed receipt verification returned signature_valid=true.

Private raw evidence:

    D:/Projects/NEPTUNE/private-evidence/R357-LARP-GPU-COLDWARM-20261206

- state.private.txt SHA-256 89EC75AE7CD035757315F3234C30A04594B2C4FE7F8686493021999AE43B4C0C
- gpu.stdout.txt SHA-256 2F8B80AF6EF6AACD893FE455DF6EC31A5969F356D4A6FAAE9C57B52440445A36
- gpu.stderr.txt SHA-256 1D7EB0F97A67021066DB964C4018D49EF29C05A6A4AEEDCC61AC832618A6D79E

Local Victory research ledger addendum:

    eca6ec6181ef1a9ac4c363f06f2ef85ce53f6f7b

Public original NEPTUNE main contains an original Win64 PE32+ and D3D12 synthetic fixture substrate, NOT the inherited GPL Victory/larp runtime. No donor source code, title executable, shader, cache blob, screenshot, key or proprietary derived bytes were included in this public evidence commit.

## Implementation boundary and rollback

Source-inspected donor approach:
- crates/larp-gpu/src/pipeline/blobs.rs stores each PSO's driver/adapter-scoped hash-validated binary blob independently. It avoids whole-library serialization.
- crates/larp-gpu/src/pipeline/make.rs releases speculative unused graphics PSO objects after caching their blobs, while compute PSOs have a separate lifetime.

The original Victory research backend still uses monolithic D3D12 Pipeline Library serialization; the last R357 title run successfully loaded 95 host PSOs but still created 541 more. A failed or misidentified blob may require host fallback; native driver cached blob acceptance never guarantees shader correctness, memory benefit, VRAM budget or world compatibility.

Do not switch the default backend without:
1. A GPL-compatible integration and provenance review against the actual source.
2. Corrupt/partial/wrong-driver cache negative regressions.
3. Explicit resource lifetime and GPU fence verification.
4. Matched Windows hardware cold/warm A/B with raw samples and no performance claims beyond measured noise.
5. Signed authorized title run with frame/visual and memory guards.

Rollback: do not activate the donor cache on production; this document is evidence-only. Preserve both donor source snapshots, R50, known-good Victory binary, title input, and owner-private receipts. Public rollback is an ordinary revert commit, never a force push.

Status: donor synthetic tests PASS, donor physical D3D12 cache PASS, NEPTUNE integration NOT TESTED, gameplay NOT TESTED, FPS/RAM advantage UNKNOWN.

Production ETA: UNKNOWN.
