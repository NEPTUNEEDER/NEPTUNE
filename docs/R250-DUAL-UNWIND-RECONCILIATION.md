# R250 - Two exact Win64 stack layouts in native unwind differential

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Class: INVESTIGATION
Source: original authored synthetic PE32+ fixtures; no game bytes
Combined parent: e276ed7de3453c2f1a80b6030ee3348fbe29c15c9065e769ed931b47801472ae

## Controlled failure and root cause

The existing R250 RtlVirtualUnwind oracle reconstructed one fixed 21-byte Win64
indirect caller, which subtracts 40 bytes from RSP in its prolog.
Concurrent upstream R250 added an original 55-byte two-import caller that
subtracts 56 bytes. The original oracle still assumed a 40-byte frame for all
variants, including the dual caller.

First reproduction on the auto-merged real owner Windows x64 tree:

```
cargo test --locked --offline --test import_bridge -- --nocapture --test-threads=1
test result: FAILED. 16 passed; 2 failed
R250_VIRTUAL_UNWIND_FIRST_DIFFERENCE pc=10
  expected_rip=0x123456780001 actual_rip=0x0
```

No private game instructions executed. The mismatch was at the artificial
return address slot, not GPU execution, a shader issue, or missing Xbox APIs.

The fixed differential now accepts ONLY the two exact reviewed stack frames:
- Original 21-byte caller: SUB RSP,40; return-slot index 5; prolog/body/epilog
  control-PC offsets 10/14/16. A 40-byte frame produces caller RSP+48.
- Dual 55-byte caller: SUB RSP,56; return-slot index 7; prolog/body/epilog
  control-PC offsets 3/23/50. A 56-byte frame produces caller RSP+64.
- Pre-allocation prolog contexts recover caller RIP from slot 0 and RSP+8.
- Both cases check RIP, RSP and null handler through the *real* Windows
  RtlVirtualUnwind API and the *live* dynamic RUNTIME_FUNCTION metadata.
- Distinct return-address sentinels catch the first wrong stack slot.
- All other frame sizes reject as R250_UNREVIEWED_STACK_LAYOUT.

The test r250_dual_name_and_ordinal_bind_and_call_on_win64 now checks all three
virtual_unwind flags for six native arithmetic oracle cases.
Registered table and privately owned executable pages retain fail-closed
deletion/release order. No actual exception is thrown and no context is resumed.

## Reproduction and observed results

```powershell
cargo test --locked --offline --test import_bridge -- --nocapture --test-threads=1
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot . -ProbeHardware
```

Owner Windows observed:
- Post-fix GREEN 18/18 import_bridge; old 21-byte and dual 55-byte callbacks PASS.
- R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5.
- R250_TWO_IMPORT_WIN64_ABI_PASS cases=6.
- R250_TWO_IMPORT_MUTANTS_REJECTED cases=15.
- Full offline Rust tests, Rustfmt, strict Clippy, offline build PASS.
- Source policy SelfTest (six R250 CI negative gates) and repository policy PASS.
- MSVC Windows SDK CONTEXT layout 1232B/16B-aligned and deliberate wrong-offset
  compilation failure PASS; owned TEMP scratch removed.
- R222 real Windows DLL/TLS+ordinal+forwarder PASS.
- R240 physical owner RTX 4060 D3D12 copy, fence and readback of 16384B across
  four loops PASS; separate from hosted synthetic CI.
- Private owner GAME input 120181760B was passed read-only to the five exact
  native CLI admission modes. Every mode exited 2 before title execution;
  source SHA-256 before/after matched. No private bytes or hash committed.

Hosted CI on the final reconciled SHA: NOT TESTED at document creation. Earlier
PR #74 source cd420ead GitHub Windows Actions run 46868685688 PASSED, but does
not prove the later 56-byte dual-caller reconciliation. Fresh exact-head CI
remains mandatory for main integration.

## Boundaries and rollback

This proves synthetic native Win64 stack reconstruction for two exact callers,
not Xbox guest unwind, exception dispatch, game boot, rendering parity, FPS,
shader translation, VRAM residency or long-session game soak. These stay
BLOCKED / NOT TESTED; production BLOCKED. Completion date UNKNOWN.

No force pushes, no R50 reset, no private game assets, no inherited code copied.
Merge commit b2863430 integrates upstream e276ed7 without replacing either
history. Rollback must be a reviewed Git revert of the specific R250 change
after checking current main and re-running source-bound CI; never reset main.
