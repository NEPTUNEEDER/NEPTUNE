# R234 — Original synthetic PE32+ Win64 host-service import differential

Date: 2026-12-02
Classification: INVESTIGATION
Repository: NEPTUNEEDER/NEPTUNE
Baseline main: 10478ae6b7bedc7fe0dbc1979b9f98d075ccc972a5d69fc957dea9ee11704642
Platform: physical Windows 11 x64, Rust 1.100.0, MSVC ABI
Gameplay / GPU / FPS / long soak: NOT TESTED
Release / inherited provenance: BLOCKED

## One proven boundary

R234 uses the existing R228 bounded PE32+ import-name parser, R220
data-only image mapper, and R230 owner-controlled Windows allocation APIs.
Only a **single exact 1536-byte independently authored synthetic PE**
is accepted. It has two 512-byte raw sections, .text and .idata, mapped
at guest RVAs 0x1000 and 0x2000, one import descriptor and its terminator,
one IMAGE_THUNK_DATA64 lookup/IAT entry, and the exact names
NEPTUNE_HOST.DLL / NeptuneSubU32.

Machine bytes in .text:
4c 8d 1d f9 0f 00 00 49 8b 03 48 83 ec 28 ff d0
48 83 c4 28 c3

Reviewed Win64 interpretation:
LEA R11,[RIP+0xFF9] -> second page IAT slot
MOV RAX,[R11]
SUB RSP,40 -> 32-byte home/shadow space and 16-byte call-site alignment
CALL RAX
ADD RSP,40
RET

The original 1536-byte fixture is compared byte-for-byte before import
metadata parsing or executable allocation. R228 then independently extracts
exactly one DLL name. R220 maps the PE data-only to a bounded Vec and R234
compares the actual mapped code and unbound 64-bit IAT value (0x20D0).

R234 allocates two adjacent *private*, 4096-byte Windows pages. It copies
only the reviewed 21-byte caller into the first page and binds the sole
IAT slot in the second RW page to one in-process original
`extern "system" fn NeptuneSubU32` implementation (unsigned wrapping subtraction).
After VirtualProtect, code page is RX; IAT page remains RW. VirtualQuery
validates both page protections and allocation ownership. The instruction
cache is flushed. Only that fixed caller executes on the physical CPU.
VirtualFree(MEM_RELEASE) completes before success is returned.
The source PE remains unchanged. The mapped Vec is **never executed**.

Crucial limitation: this is a synthetic *lowering* into private code/IAT
pages, not arbitrary guest image-base mapping, not a native Windows loader,
not Xbox HLE. It does not call LoadLibrary, GetProcAddress or title code,
parse general imports, resolve API sets, register guest unwind metadata,
run guest TLS, dispatch guest exceptions or submit GPU commands.
A one-function in-process allowlist is not game compatibility.

## Test-first and falsification

R234 RED commit cc4d8a08e7c384d11d022e8808ffb6dabdd0613da04c6a69d4fef35d4edd9beb:
`cargo test --locked --offline --test import_bridge -- --nocapture --test-threads=1`
failed E0432 (unresolved function), exit 101. The error was caused by
the intentionally missing implementation.

R234 GREEN commit 05d208ee95a168f6cbf617b7fb3df15928d3e409a245fc188a69f558cd5642b7:
same Windows command passed 6/6 tests, 0 ignored, exit 0:

- R234_NATIVE_IMPORT_ABI_PASS cases=6 — distinct wrapping subtraction
  cases; RCX/RDX ABI order; source bytes unchanged; code RW->RX; IAT RW
- R234_IMPORT_NAME_AND_THUNK_MUTANTS_REJECTED — DLL/function name,
  lookup thunk and unbound source IAT pointer mutants
- R234_MACHINE_AND_LAYOUT_MUTANTS_REJECTED — altered code byte,
  entry RVA, unexpectedly writable executable section, descriptor
  terminator, nonzero raw code tail
- R234_IMPORT_DIRECTORY_BOUNDS_REJECTED — truncated/oversized file,
  descriptor length and directory count
- R234_PRIVATE_IAT_LIFETIME_PASS iterations=256 — fresh two-page
  allocation and release with scalar oracle on each iteration
- R234_INDEPENDENT_IMPORT_PAGES_PASS workers=4 calls=128 —
  simultaneous separately owned allocations, no guest state shared

No injected fault or exception was thrown through the native
unwindless caller. This test does NOT prove arbitrary exception safety.
The callback contains no panicking operations.

CI policy RED commit 51f82d6243261b2ab78270a2cb434e23f4b00e36a6c13e16fd529a4e8cdf916f
made R234 a mandatory Windows-native step. The existing workflow failed
`R211_NATIVE_CI_INCOMPLETE` exit 1 while R234 was absent.
SelfTest independently rejected 13 removed-step mutants (11 prior + two
R234 step/invocation). CI step GREEN commit
cfcc8867365233698419a5664082c641892a27b57e99105b7db8fac62f4a046e
runs the real test and requires all six outputs before declaring
`R234_REAL_WIN64_SYNTHETIC_IMPORT_CI_PASS`.

## Reproduction

```powershell
git rev-parse HEAD
pwsh -NoProfile -NonInteractive -File ./tests/ci-identity.ps1 -ExpectedCommit (git rev-parse HEAD) -ExpectedRustVersion '1.100.0'
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -SelfTest
pwsh -NoProfile -NonInteractive -File ./tests/source-policy.ps1 -RepoRoot .
pwsh -NoProfile -NonInteractive -File ./tests/git-blob-pair-tests.ps1
cargo fmt --all -- --check
cargo clippy --all-targets --locked --offline -- -D warnings
cargo test --locked --offline --test import_bridge -- --nocapture --test-threads=1
cargo test --locked --offline -- --test-threads=1
cargo build --locked --offline
pwsh -NoProfile -NonInteractive -File ./tests/r222-native-loader.ps1 -RepoRoot .
```

Owner full-run verification / exact PR SHA and exact postmerge main SHA
must be recorded as separate receipts. A test's exit 0 is not a game
frame or a runtime release.

## Boundaries / rollback

R50 remains protected. No GAME bytes, private assets, proprietary SDKs,
old dev-worktree changes or leaked repository history are integrated.
The only published executable code is original synthetic Rust source
and fixed independently authored x86-64 machine bytes.

Before merge: abandon the R234 investigation branch without touching
unrelated worktrees. After merge: reviewed revert of the R234 code/CI
squash commit, then full source-bound Windows CI. Do not force push.
Do not remove a failed RED receipt.

Next safe action: bounded synthetic host-service failure-path differential
with explicit import resolution errors before extending the import allowlist.
No gameplay-completion ETA is supportable with current evidence.
