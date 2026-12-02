# R247 — Title boot admission, not title execution

Date: 2026-12-02
Branch: integration/r247-title-boot-admission-20261202
Base main: 1553a24d65dca03a5a47d6628c089a73402dd5f0bfa89a90267cacc667acb00d
Classification: INVESTIGATION -> INTEGRATION
Title boot: BLOCKED
Gameplay / rendered frame / FPS / game soak: NOT TESTED
Production: BLOCKED (inherited source-provenance gate)
Completion ETA: UNKNOWN

## Source dependency reconciliation

R243 original title preflight PR #58 head 9dfdcc1eea7cd850bf0409a4bee479367f9f439fb1cbf0b3ef5d50e733977296.
R245 import module admission PR #61 head aa68088fcf85801af8ee1410a09cbbd479484d2b80e1abdfa8f202353ec2f873; includes R243 ancestry.
R246 bounded import symbol PR #64 head ac48de7cf230cb397d6949cd657b6bd49388357612e02e7d2cad91eb9efbb6d2.
The three existing branches were not changed. New branch based on exact verified main:
- merge 34c486e8f8d4e3ab2c768e576d851a04a39639396168f580d5b54009ea22f10b (R243/R245)
- merge 4c7c91223550754f2e1af3f6f4428b4dc5c58cd513a3738ae7262786313e0bdd (R246)
- fix a8130ed3edfd7a4adaa668a9186d7e2852e80cf5571918398e1771f22d11b3f3 (boot gate invariant)
Only README/timeline overlap resolution retained all current main R244 evidence plus source branch evidence. No game code, private names, imports, binaries or assets committed.

## Observed R247 defect

The original R245 tools/title-import-admission.ps1 returned R245_BOOT_GATE=UNVERIFIED when no first-hop physical DLL filenames were missing. In the required status vocabulary, UNVERIFIED is not a valid terminal verdict. More importantly, even having every first-hop DLL on disk cannot establish Xbox ABI, API set mapping, export availability, loader ownership or title entry safety.

RED on owner Windows:
    cargo test --locked --offline --test title_import_admission synthetic_imports_classify_four_distinct_first_hop_cases -- --exact --nocapture --test-threads=1

    cargo exit 101
    R247_BOOT_WITHOUT_ABI_GATE_FAIL witness=R245_BOOT_GATE=BLOCKED
    actual R245_BOOT_GATE=UNVERIFIED

The negative control removes both deliberately missing and API-set modules from the synthetic mock, leaves only one app-directory file and one System32 DLL, and requires:
    R245_MISSING_PHYSICAL=0
    R245_APISET_UNRESOLVED=0
    R245_BOOT_GATE=BLOCKED

GREEN with the single boot-gate decision repaired:
    import_symbols 8/8 PASS
    title_import_admission 4/4 PASS
    title_preflight 4/4 PASS

The synthetic mock proves the classifier's fail-closed path. It does not load a DLL or execute the title.

## Owner Windows private input observation

- Native CLI neptune-pe.exe v0.1.0 was built and executed on owner Windows x86-64.
- CLI SHA-256: 58724C6FD4A206368700A5DD956F4C3B5A8A1187137A6058E7166566EE291D73.
- Local authorized input size: 120,181,760 bytes.
- The SHA-256 of both input and CLI matched before and after inspections.
- R245_INPUT_UNCHANGED=1, R245_TITLE_EXECUTED=0, R245_BOOT_GATE=BLOCKED.
- Import descriptors: 68.
- Module file observations: 7 app-directory physical, 7 System32 physical, 47 unresolved API-set contracts, 7 absent physical names.
- Bounded read-only symbol counts: 563 names, 24 ordinals, total 587.
- symbols_executed 0.
- No proprietary code, imported names, paths, game assets or full import table is published here.

These counts are metadata and file-presence observations. They do not imply export resolution, executable validity, platform ABI support or loader correctness. In particular, API-set contracts are logical; missing on-disk DLLs alone do not determine Windows resolution behavior.

DIVERGENCE STATUS: BLOCKED
EVENT: 0 (pre-execution admission; no guest execution event exists)
SUBSYSTEM: PE import/service binding
EXPECTED: Every required title service symbol maps to an authorized host implementation with verified signature, memory lifetime and ABI.
ACTUAL: Aggregate 587 import-thunk records classified; zero Xbox title symbols verified as bound.
FIRST DIFFERENCE: No verified Xbox export/service binding or platform initialization path. This is a pre-execution blocker, not a measured instruction-level divergence.
REGRESSION TEST: synthetic_imports_classify_four_distinct_first_hop_cases
ARTIFACT: owner-local read-only title witness, path redacted

## Full owner regression

    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo test --locked --offline -- --test-threads=1
    cargo build --locked --offline
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
    pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware

All above exited 0 on owner Windows. R222 explicitly enabled MSVC DLL/TLS 2/2 PASS. R240 physical RTX 4060: 4/4 GPU fence completions, 4/4 4096-byte exact readbacks, four byte-127 mutants rejected, COM resources released after fence completion. R244 native fault-injection tests retained PASS. The physical GPU fixture does not render title frames.

The source-bound hosted PR and exact post-merge main CI statuses must be added only when independently observed. Local pass is not hosted CI pass.

## Safety / rollback / next action

Do not directly launch an Xbox console executable as a normal Win32 process. This project has no reviewed title CPU loader, Xbox service bridge, transitive import resolution, GPU command translation or frame presenter. No hardware game boot or game soak was attempted.

Preserve the R50 known-good checkpoint, D:\Projects\NEPTUNE\GAME, dev, github-workspace and sibling worktrees. Use reviewed targeted revert of integrated merge commit(s) on a new branch. Do not force-reset main.

NEXT SAFE ACTION: Prove one correctly typed, synthetic Xbox-to-Windows service import binding and ABI differential at first call using only original authored code; reject unresolved services before enabling any title entry.
