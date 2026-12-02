# R269 - Owned native thread through an original synthetic PE IAT

Date: 2026-12-02
Class: EXPERIMENTAL CPU/ABI integration
Baseline: NEPTUNEEDER/NEPTUNE main 7b7e384b3bfddaebe5b760dd152b3c154ca04ed66a1804660c3bec8973d411bf
Source commit: 67ec1224c903e208e9fa63c7f7795ba71c9bca2250f92c479dc5f91fb3dd54c0
Required CI/source-policy commit: 3b0f591567f6efa237022401c0f7935526a62dfa369a357ba4bf68c2f7c3534f
Workspace: D:\Projects\NEPTUNE\integration\NEPTUNE-R269-OWNED-THREAD-IAT-20261202
Windows x86-64; rustc 1.100.0; exact branch and executable checked on the owner machine.
NO title entry, no game gameplay, no rendering, no FPS, no title long soak.

## Boundary exercised

Original R268 0x600-byte synthetic PE32+ fixture and its byte-exact 38-byte
machine-code indirect IAT caller are retained; no new JIT, emulator, framework
or third-party source was imported. R269 changes only the import name to
"NeptuneThread" and binds the private IAT to one compiled fixed provider.

The six u64 words follow Win64 RCX, RDX, R8, R9 and the fifth/sixth stack
argument slots. They mean:
1. Attributes: exactly zero (no caller security pointer)
2. Stack: exactly 0x10000
3. Callback: 0x4e45505401000001 (opaque fixed token, never dereferenced)
4. Input: u32 only (the sole variable user test value)
5. Flags: exactly CREATE_SUSPENDED (4)
6. Output: 0x4e45505401000002 (opaque fixed token, never dereferenced)

Only these fixed 64-bit values, original PE bytes, original mapped code and
known owner provider can reach executable allocation. A guest pointer is NEVER
passed to Win32. R266 run_owned_create_thread_probe then creates one real
suspended native Windows thread, resumes, waits (bounded), verifies worker
callback/IDs/return value and closes the owned handle. The private provider
returns packed (observed Win32 thread ID << 32) | observed exit code.
A failed host observation is rejected, not recorded as successful execution.

R268's first code page is RW -> RX with FlushInstructionCache; IAT/unwind
page remains RW. Runtime function registration, lookup, RtlVirtualUnwind,
removal and private VirtualFree are all checked on the original fixed code.
Only the host-owned thread executes the compiled callback. This is a
synthetic host-service adapter, NOT an Xbox ABI implementation, not the
Win32 CreateThread import bound on an arbitrary guest, and not a title loader.

The public Win64 calling-convention and CreateThread contracts are described
by Microsoft at:
https://learn.microsoft.com/en-us/cpp/build/x64-calling-convention
https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createthread

## Reproduction

```powershell
Set-Location D:\Projects\NEPTUNE\integration\NEPTUNE-R269-OWNED-THREAD-IAT-20261202
$env:CARGO_TARGET_DIR = Join-Path $env:TEMP 'NEPTUNE-R267-CARGO-TARGET-20261202'
cargo test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1
cargo test --locked --offline -- --test-threads=1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File .\tests\source-policy.ps1 -RepoRoot .
```

Test-first RED: cargo test failed exit 101 with E0432 unresolved imports for
the two R269 API seams. After implementation the identical focused command
passed 3/3, with independent observations:
- R269_GUEST_IAT_OWNED_THREAD_PASS cases=4
- R269_GUEST_IAT_NEGATIVES_PASS cases=15
- R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32

Full owner Windows regression: 218 passed, 0 failed, 5 ignored across 30
harness summaries, exit 0. Ignored hardware/owner tests are NOT counted as
PASS. Format, strict Clippy and offline build exited 0.

Required GitHub Windows native CI step checks the command's exit code and
all three distinct native witnesses, then writes a success marker. The
PowerShell source-policy AST binds it to its exact named step, rejects early
success and tests eight missing/disabled/altered-step mutations:
R269_NATIVE_CI_NEGATIVES_PASS cases=8.
Before adding the workflow step, RepoRoot policy RED exit 1 with
R211_NATIVE_CI_INCOMPLETE. After the workflow step it passed (source-policy
SelfTest and RepoRoot both exit 0). Hosted exact-PR CI is a separate gate.

## Owner GAME admission repeated on the actual R269 binary

Exact owner-built neptune-pe.exe SHA-256:
8E497EA6F3EBCA92A3B928BED75BF3A057443D27A33D91687536FD7566B7DB31

The existing original GAME PE was inspected read-only, never loaded as code
by this command, never modified or copied to GitHub. Owner-only path and file
hashes remain local. The SHA-256 before/after matched exactly.
```text
R264_FIRST_MODULE_INDEX=1
R264_FIRST_THUNK_INDEX=0
R264_HOST_PROVIDER_MAPPED=1
R264_PROVIDER_IS_KERNEL32=1
R264_HOST_EXPORT_PRESENT=1
R264_GUEST_ABI_VERIFIED=0
R264_GUEST_BOUND=0
R264_GUEST_EXECUTED=0
R264_BOOT_GATE=BLOCKED
R247_UNSUPPORTED_TITLE_NO_EXECUTION
PROBE_EXIT=0
RUN_VERIFIED_EXIT=2
GAME_SHA256_UNCHANGED=TRUE
```

Owner-only raw log files in %TEMP%\NEPTUNE-R269-OWNED-THREAD-IAT-20261202:
```text
full-test.txt          SHA256 9367EFBD433E5FEDB6E0DE54FA1BAD39B0C0FD6D27386E235F8FF7E87FE506A3
clippy.txt             SHA256 93CB31AE23963EAA499F1BA7B16E5B6471F8F6AAC8188EF34B56FBC8F6FF930C
build.txt              SHA256 659DC42602B9684EF569C2A1B6ECBC8CCC65A98B28C288B6AAEDD461FBD1B0B5
game-probe.txt         SHA256 AF8510EE5E9BE3EFCD7CD48E221AD3EE63502DEA45082F9FA7291955915F4226
game-run-verified.txt  SHA256 2C3B1A9195A65B50C5C20605F53C623DA75A710E4B003C371CCFAE39E28A5E03
```
These are unsigned local content IDs, not signed remote/hardware attestation.

## Reference provenance and risk

Read-only reference inventory at this checkpoint:
- ref/VIctory at 64bd58f5: GPLv3 (nine dirty local paths)
- ref/ReVIctory at 925ac0a3: GPLv3
- ref/foxhound at 297f58ae: GPLv3
- dev at 52ac4ec0: GPLv3 and locally dirty
- Victory Diagnostics.exe SHA-256 5A7E187A65598715B261BEBC6C700C2266B64EAF123FD62B012BE24D811F8A82
  matches its bundled SHA256.txt, but Authenticode says NotSigned.
  It was NOT executed: no rendering title process exists to capture.
- mr Hydrate plain-text notes are untrusted assertions and include an alleged
  leaked SDK reference. No SDK or inferred proprietary source was used.

No reference source code or game-derived data was copied into R269.
Do not claim 5-to-50 FPS speedup or stable gameplay from this result.
Working set/residency savings, GPU command lowering and title-specific
graphics are not exercised here. Performance optimization has no measured
representative title baseline.

## Divergence

```text
DIVERGENCE STATUS: BLOCKED
EVENT: first unsupported import module 1 / thunk 0
SUBSYSTEM: owner title guest service ABI
EXPECTED: verified guest ABI contract and bound target before title entry
ACTUAL: host KERNEL32 provider/export present, guest ABI/bound/executed = 0
FIRST DIFFERENCE: host export name presence != guest ABI service binding
REPRO COMMAND: neptune-pe.exe run-verified <authorized local title PE>
ARTIFACT: owner-only %TEMP%/NEPTUNE-R269-OWNED-THREAD-IAT-20261202
REGRESSION TEST: tests/owned_thread_import.rs (synthetic only)
```

Status: synthetic Win64 IAT+host-thread PASS; title boot BLOCKED; gameplay,
native renderer FPS and title long soak NOT TESTED; release BLOCKED.
Calendar completion ETA UNKNOWN: subsequent gates include title import
semantics, thread/TLS, exceptions, graphics command/lifetime/shader
semantics, physical differential frames and stable title soak.

Rollback: preserve the initial 7b7e384 checkpoint and prior R50.
Revert only the R269 commits (code, CI and documentation) on a later
reviewed integration change; do not mutate GAME, ref, dev or other
worktrees. Do not force-push main.
Next action: use a separate exactly specified owned synthetic Windows
service import to test the first public API-set parameter contract,
then verify negative cases before admission.
