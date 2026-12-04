# R269 — Exact native CI witness contract

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Baseline main: 7b7e384b3bfddaebe5b760dd152b3c154ca04ed66a1804660c3bec8973d411bf
Local implementation: 231f62c75d469ca45264efc85689eecc97c38e740e222287822f32a0b45f7f1d
Classification: INVESTIGATION, native CI correctness
Title boot: BLOCKED
Gameplay, FPS, title long soak: NOT TESTED
Release: BLOCKED
ETA: UNKNOWN

## First difference

The R268 step joined native Cargo output and used a wildcard suffix
after cases=10. On owner Windows PowerShell a fabricated cases=100
text matched the required cases=10 wildcard. A green child exit could
therefore satisfy a wrong-count success marker.

Actual output from the three owner Windows native tests:

test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10
test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12
test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32

The workflow now requires exact, case-sensitive array membership for
all three full harness lines plus successful child exit. The
source-policy AST gate requires each expression inside the required
single fail-closed condition, not in a comment or detached helper.
Two new mutations replace the witness with cases=100 or the old
wildcard comparison. Both must be rejected.

## Reproduction and owner Windows checks

Baseline full Rust suite before changing CI: exit 0.
Baseline wildcard vs cases=100: True.
Policy RED on missing exact witness: exit 1.

After change, all the following commands exited 0:

    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
    cargo test --locked --offline --test six_arg_import -- --nocapture --test-threads=1
    cargo fmt --all -- --check
    cargo clippy --all-targets --locked --offline -- -D warnings
    cargo test --locked --offline -- --test-threads=1
    cargo build --locked --offline
    git diff --check

Selftest emitted R269_EXACT_WITNESS_NEGATIVES_PASS cases=2.
The three exact Cargo output lines were present. No Rust machine code
or runtime logic was changed.

## GAME admission evidence

Owner input path remains private and untouched. Bounded read-only
neptune-pe inspect/contracts/first-uncovered/API-set preflight observed:
PE32+ AMD64; 184995840 virtual-image bytes; 68 import modules;
563 named imports, 24 ordinals, 584 unresolved contracts, first
unsupported module index 1/thunk index 0. Windows provider API-set
lookup found host KERNEL32 export present; guest ABI verified=0,
guest bound=0, title executed=0. run-verified returned exit 2:
R247_UNSUPPORTED_TITLE_NO_EXECUTION.
The private 120181760-byte input SHA-256 matched before and after.
No title executable, assets, shaders, keys or data were published.

## Integration and rollback

GitHub Actions run [46923351380](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46923351380) completed successfully on exact integrated main `afbc0dbe6fedc3e291590f5d7bdbb6a6f2160655de5f1f332011f677939d215c`. Both `publication-policy` (job 143611038189) and `windows-native` (job 143611291238) report `success`. This confirms hosted CI for that source SHA only, not title boot, gameplay or FPS.
Local synthetic native tests do not imply title compatibility.
Exact output is intentionally fail-closed if the harness format changes.

Rollback: revert the R269 integration commit from the then-current
main and rerun native/source-policy gates. No forced ref update.
Preserve R50, GAME, ref, dev and teammate worktrees.
