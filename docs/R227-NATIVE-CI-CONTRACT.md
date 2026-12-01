# R227 — Native Windows loader CI contract

Status: INVESTIGATION (R227 CI contract PASS; exact-source GitHub PR/main CI PASS; title execution NOT TESTED; release BLOCKED)
Date: 2026-12-02
Base: main 202d7721a37da87f500c00457da666bc9d43e812f370653ece073923c45899ed

## Failure

The R222 native MSVC DLL differential is a mandatory Windows CI step. The previous tests/source-policy.ps1 Assert-NativeCi function required source identity, format, Clippy, ordinary Rust tests and executable smoke, but did not require the R222 step or invocation. Removing R222 from the workflow could leave the publication-policy job green and silently omit real Windows LoadLibraryExW/TLS oracle coverage.

## RED

Commit 3e66fd72ba386289dcf7633e3e2ab5e39db97c3b2fd919372b740936dd18fe9a added two removal mutants to the existing synthetic workflow contract. Owner-local PowerShell self-test failed as expected:

```text
R216_MISSING_NATIVE_GATE_ACCEPTED       - name: R222 native Windows import TLS differential
RED_EXIT=1
```

## Correction

Assert-NativeCi now requires both the exact R222 step label and the executable PowerShell invocation line. The existing synthetic fixture includes both. Removal of either must fail closed. The owner-local self-test now reports six mutation controls instead of four.

An intermediate branch edit at 9747878 introduced a PowerShell syntax error because JavaScript String.replace interpreted the replacement substring `$'` as the entire match suffix. That edit was not integrated or accepted. Commit c5e35cb0 restored the last known-good R227 test source and used a callback replacement, yielding a bounded three-line implementation correction. A fresh owner-local verification succeeded afterward. These intermediate branch commits are not separate production approvals.

## Windows machine checks

Target: Windows x64, Rust/Cargo 1.100.0 and MSVC x64 installed on owner workstation. Exact verified source HEAD at this stage: c5e35cb0f2fdf9095345921437067c1f59411a4292d364eceef00665a22e0d5b.

```powershell
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
```

Observed: all above exit 0. Six native CI contract removal negatives rejected. Ordinary Rust test runner intentionally ignores the two native MSVC DLL fixtures; separate R222 script explicitly ran both (2/2 PASS). Script observed Win32 loader import binding, TLS callback-before-DllMain ordering, per-thread TLS isolation, missing DLL/export rejection, callback-order mutant rejection and owned scratch cleanup. This is an actual Windows synthetic DLL reference, not guest title code execution.

## GitHub integration proof (observed 2026-12-02)

- PR #23: https://github.com/NEPTUNEEDER/NEPTUNE/pull/23
- Exact PR source SHA-256: 49620bb4cd6a5292d48fd9c4904da07b0833e88fd239733fe56f8b792220b5b5
- PR run: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46773577871 — publication-policy SUCCESS and windows-native SUCCESS. Raw log includes R227 six removal-negative marker, R222 Windows loader differential, required negative controls and native CLI smoke.
- Squash integration main: e82d59904b1edf0777e3fd1f9b7993d69796339400d6e684be87c04520d2dbd5
- Post-merge main run: https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46773995458 — publication-policy SUCCESS and windows-native SUCCESS on that exact main SHA. Independently read raw logs including R227 six removal negatives, R222 Win32 differential PASS, missing-DLL/export and event-order negatives, owned scratch cleanup and native executable smoke.
- GitHub readback: main points to the squash commit, no force-push. Independent human reviewer approval is not asserted.

Both successful CI runs prove only that source-bound synthetic Windows tests ran. The new repo still does not execute game entry code, translate Xbox GPU commands, render frames or produce a title gameplay/FPS/soak receipt. Old runtime source provenance remains BLOCKED.

## Boundaries

- The CI contract is static: its regex lines are not a full YAML semantic verifier. Actual Windows native execution is independently observed by CI jobs and the script's required markers.
- No GAME executables, assets or leaked SDK material read into the repository. No proprietary payloads were published.
- R50, inherited source, title execution, physical GPU renderer, gameplay, FPS and long-session soak were not changed or verified.
- Legacy source-history rights remain BLOCKED.
- GitHub PR/main CI outcomes and independent review cannot be inferred from owner-local tests; record only exact-source results after observation.

Rollback: revert the final R227 squash commit after integration following review, or discard this investigation branch before merge. Preserve source-bound CI and retained R50 known-good binary.
