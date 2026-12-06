# R361 — Shadow idle-release gate, adversarial test, native build

Date: 2026-12-06 (Asia/Bangkok)  
Stage: INVESTIGATION  
Source owner: GPL-derived Victory research tree. This public document contains **original evidence only**. It does not import, relicense, publish or build the inherited runtime into NEPTUNE's original `main` `neptune-pe` crate.

## Change and exact source

Source parent `29adeb591b2d81efb91b888460cb4cc3ee39ab1d`. Separate, clean private Git worktree:
`D:\Projects\NEPTUNE\investigation\R361-SHADOW-RECLAIM-INVARIANT-20261206`
branch `investigation/r361-shadow-reclaim-invariant-20261206`.

- `357823acf2b3dfbf7b3a62e1783f57bf2ce846c3` — extracted the exact short-circuit predicate used by `let_go_idle()` into an inline testable helper, plus two negative-boundary tests.
- `db5026cb3adee246d6092e9d564d3b7c15d3a8de` — signed Windows regression receipt ledger.
- `96ccd7a7a79d6a54ec1d84a8bde265029fd67b26` — native PE32+ build and missing-command-receipt observation.
- Only Rust source change is `crates/victory-gpu/src/shadow.rs`; before SHA256 `543258926716FD7E25FDFB69ED329FBFF38F38BFCF645E7540E462EFEFD39DFB`, after SHA256 `790C5A1D3CD4425E51F76750690686C92C50F0805544603B94AE258563101C6E`.

The gate in existing runtime code remains equivalent:
```text
Arc::strong_count(shadow) == 1
&& idle_age_ok(shadow)
&& host_COM_references(shadow.buffer) == 1
```

The COM-count check is short-circuited until the earlier checks pass. The change **does not** accelerate eviction, alter default memory budgets, bypass descriptor ownership or free GPU work before fence completion.

## Repro and synthetic negative evidence

Toolchain: Windows x64 MSVC Rust/Cargo 1.100.0, `--locked --offline`. Build output isolated at `E:\NEPTUNE-R361-CARGO-TARGET`. Test script `D:\Projects\NEPTUNE\tools\R361-SHADOW-RECLAIM-VERIFY.ps1` SHA256 `5FDFF3256B04C099C7B0A663FD878761D21F4DB9E441E57F5FAADC9191037CB5`.

| Exact check | Observation | Status |
| --- | --- | --- |
| Focused `idle_window_release_tests` | 2 passed / 0 failed / 407 filtered | PASS |
| Mutate `COM_refs == 1` to unsafe `COM_refs >= 1` | 1 passed / **1 failed**; exit101; counterexample caught | PASS for negative-test sensitivity |
| Restore source and rerun focused | 2 passed / 0 failed / 407 filtered | PASS |
| Full `cargo test -p victory-gpu --features diagnostics --locked --offline -- --test-threads=1` | **372 passed / 0 failed / 37 ignored**, exit0 | PASS |
| `cargo fmt --all -- --check` | Existing repo-wide formatting drift; exit1, log 2.17 MB | FAIL |
| `git diff --check` | Clean source diff | PASS |

Exact signed receipts from DEADBYTE Coding plane, each independently verified with `signature_valid=true`:

- Original focused: `6c987fbdb372381627748da0`; receipt SHA256 `26b3fc9f1726c245a0f963732ca822ee8e012f9f10f03b46fbd9d14d7692b161`.
- Injected unsafe mutation: `ab5a81f6c0206bf62a60116c`; receipt SHA256 `9e32f5c4b5ef1dd5d62b073fe2dca4232892d86b209ae48b84e9bca7633b8a28`.
- Post-restore fresh focused: `7f6d306241300c71cd6a0f9b`; receipt SHA256 `7e7c5e1f1b9a53d2fa86bdeea141e83409ae7977256e9bd58d0e737aaf567ac2`.
- Full GPU diagnostics: `887820a51a6c12f9501dc2d6`; receipt SHA256 `eef79a36b7d7a51387e1fad9067437a61fc9abf1b4b7e1f421f08052dfc1a337`.
- Test stdout SHA256 `1135A1581B9BCD046B4C440EE078BF01F50B253857EF31D48630A816320FB9B3`.

All raw outputs and private metadata are retained under owner-only `D:\Projects\NEPTUNE\private-evidence\R361-SHADOW-RECLAIM-20261206`. Signed receipts prove the recorded commands and output identity; they do **not** prove device-resource correctness outside tested fixtures.

## Separate native executable check

A native Win64 app build was observed in an isolated E: Cargo target. Its initial DEADBYTE command request failed **internally after possible execution**, so **no signed command success receipt exists for this build**. It was not replayed blindly.

Read-only follow-up observed completed Cargo build log, 2,312 bytes, SHA256 `BA7C7463D27A0B3E55665B91CF6D22D5003ED94885D95F4C5E51DEEEF3636B61`, with final line reporting dev-profile completion. Exact private candidate `E:\NEPTUNE-R361-CARGO-TARGET\debug\victory.exe`:

- 23,184,384 bytes, SHA256 `C37EF1C7C0D2DFDF5D9362D892147AEC1C1F237FB1BF622A2B70B5A90D4787A6`.
- Fresh raw binary header check: MZ `4D5A`, PE signature `00004550`, COFF `8664` AMD64, optional header `020B` PE32+.
- Fresh native `--version` returned `neptune 0.1.0`, exit0.
- **No owner-authorized title run with this exact R361 candidate**. These checks do **not** constitute gameplay evidence or performance proof.

R50 known-good, R356C known-good executable and the owner's GAME input were not changed by the isolated build.

## Measured stability and divergence

Previous same-owner R358/R359 title long-soak tests still failed on memory guard. Their R358 frame2580 joint descriptor-slot + list ownership was 472 host windows, 2,126,512,128 bytes; the R359 smaller-grid trial also failed. Whether the references are stale, or must be held until a GPU fence completes, remains **UNKNOWN**.

```text
DIVERGENCE STATUS: UNKNOWN
EVENT: GPU list/slot reference drop after completed queue fence
SUBSYSTEM: Shadow window reclamation
EXPECTED: A window becomes eligible for idle eviction once all real Arc,
          descriptor-slot and GPU list references are released after idle age
ACTUAL: Synthetic predicate test passes; real GPU-fence lifecycle not observed
FIRST DIFFERENCE: resource release transition after GPU fence NOT TESTED
REPRO COMMAND: private R361-SHADOW-RECLAIM-VERIFY.ps1 -Mode suite
ARTIFACT: private-evidence/R361-SHADOW-RECLAIM-20261206
REGRESSION TEST: shadow::idle_window_release_tests
```

The R360A owner-local physical title run independently reached a *Terms & Policies* menu in a native foreground window, but it is not world gameplay. Legal acceptance remains a user action, not an automated test step.

## Rollback / release boundary

Private source rollback: `git -C D:\Projects\NEPTUNE\investigation\R361-SHADOW-RECLAIM-INVARIANT-20261206 revert 357823acf2b3dfbf7b3a62e1783f57bf2ce846c3` on the independent private branch only. Original canonical source and R50 remain preserved. Public rollback for this documentation is a new Git revert PR, not force-push.

- Windows synthetic release gate: PASS within stated scope.
- Actual native GPU fence-release differential: NOT TESTED.
- Owner-world gameplay: BLOCKED at owner-facing legal title UI.
- Long-term memory stability: FAIL in historical bounded owner runs.
- Production: BLOCKED. ETA: UNKNOWN.

Next safe action: native synthetic fence-completion fixture to prove the exact transition from in-flight GPU/list/descriptor ownership to safe idle reclamation. No automatic legal acceptance or unbounded title soak.
