# R216 — independent PE foundation and R211 CI integration

Status: R216 independent PE32+ inspection foundation integrated into main. GitHub Actions exact PR run 46740117991 PASS (both jobs); post-merge main run 46740456764 PASS (both jobs). Earlier run 46739490864 FAIL on propagated LASTEXITCODE=2 after asserted negative; fixed. Scope is PE parser/CLI only. Production: BLOCKED.

## Baseline

New remote GitHub SHA-256 repository: NEPTUNEEDER/NEPTUNE.
Candidate base: main at fe353b6c9fc98f3e9783f6430a5c3e92e9992cc9261f6825bf007c39a713b061.
Independent source: R214 owner-local code only, nine path allowlist. Old Git history not imported.
Protected R50 binary SHA-256: FC3C8F9BE91BC81140C60ED1023698FB21843947997DBD1E0471B86E3B119F0A.

## First failure and regression

Original R211 publication policy explicitly rejected Cargo.toml without a native build/test gate:
R211_RUNTIME_SOURCE_PRESENT_WITHOUT_NATIVE_CI. Confirmed on committed R216 candidate before any policy changes, exit 1. Owner-local failure output:
C:\NEPTUNE-R216-COMMITTED-RED-20261202.log (SHA-256 1D8B83F57738A2B8D071E4CAF71C427D0B675A405410B718B2F426C22248BF09).

Change: preserve the R211 first job scanning the current Git index, reachable history and source bytes; require an additional Windows-native job dependent on publication-policy. If Cargo.toml is present without the required native CI stages, fail closed.

Negative tests: R211's existing malformed/private-path cases remain. R216 added three native-gate removal mutations: remove dependency, Rust test stage, or executable smoke stage. Every mutant must fail.

## New executable boundary

Fresh native Rust 1.100.0 x86-64 MSVC build produces neptune-pe.exe. It bounds PE32+ inspection to AMD64 headers and valid raw-section ranges; the CLI caps file reads to 64 MiB plus one byte and distinguishes malformed input from I/O errors. It DOES NOT implement an Xbox PE loader, emulate console services, run game code, translate shaders or manage GPU commands.

Acceptance: cargo fmt --check; strict all-target Clippy; 13 Rust tests including 6 PE, 5 native CLI and 2 capped-stream cases; source SHA negative controls; real executable positive self-inspection and malformed README rejection. Public CI runs must be measured at the exact merge SHA and post-merge main SHA. Owner-local positive checks cannot substitute for a failing GitHub runner.

## Historical rights gate

Prior R90 documentation identified an inherited 77,982-byte BCPack binary in the old Git history whose redistribution rights remain unresolved. No old commits, game files, private title logs or shaders may be moved by this change. SOURCE REUSE remains BLOCKED until per-component provenance review.

## Exit criteria

Observed: publication-policy and windows-native passed on exact PR merge SHA and subsequent main SHA at f24706c1743b8fd6a4952854b67be74effa1aa0ba037fa387ca22127ca44a235. GitHub default branch remains main. No independent human PR review was recorded before integration; do not count CI or this document as such. R50 and old source remain protected. Release, title execution and full compatibility gates remain BLOCKED or NOT TESTED.

No gameplay, FPS or title soak evidence exists for this new PE-only substrate. Completion ETA UNKNOWN.
