# R260 — Original x64 minidump exception and module identity

Date: 2026-12-02 Asia/Bangkok
Repository: NEPTUNEEDER/NEPTUNE
Start main: 81a49a00d54a2b8992d87b7321226d382c09d76f06c8d2035c348c28ac1f41c9
Mode: INVESTIGATION to INTEGRATION
Target: Windows x86-64, Rust 1.100.0 MSVC, NVIDIA RTX 4060
Owner and external crash root cause: UNKNOWN
NEPTUNE title boot: BLOCKED
Real game gameplay/FPS/soak: NOT TESTED
Production provenance: BLOCKED
Calendar deadline: UNKNOWN

## Purpose and scope

R258 parsed only Windows Error Reporting text metadata. The owner PC
has ten private victory_loader *.dmp files in its CrashDumps directory.
cdb, windbg, WinDbgX, dumpchk and dumpbin are not available in PATH
or common Windows Kits locations. R260 performs original local static
minidump inspection without adding dependencies or running guest code.

src/minidump.rs parses a maximum of 2 MiB of untrusted bytes:
MINIDUMP header and bounded stream directory, AMD64 system-info,
unique exception and module-list streams, exact 1232-byte x64 CONTEXT
with checked exception RIP, the faulting module base and image RVA,
PE timestamp, sanitized module basename, and CodeView RSDS raw
16-byte GUID plus PDB age. Private PDB paths are never decoded,
loaded or printed. A malformed or unsupported record returns error
before any positive output. A public read-only CLI command is exposed
as neptune-pe dump-fault <private-path>.

This is not a stack unwinder or a PDB/debug-symbol resolver.
Neither the dump bytes nor derived game data are committed.

Microsoft source references:
https://learn.microsoft.com/en-us/windows/win32/api/minidumpapiset/ns-minidumpapiset-minidump_exception_stream
https://learn.microsoft.com/en-us/windows/win32/api/minidumpapiset/ns-minidumpapiset-minidump_module
https://learn.microsoft.com/en-us/windows/win32/api/winnt/ns-winnt-context
https://learn.microsoft.com/en-us/cpp/build/exception-handling-x64

## Exact owner physical dump observations

Native owner-local CLI checked SHA-256 before and after for all ten
existing .dmp inputs. All ten parse successfully, all ten hashes
were unchanged, and no executable was loaded from their content.

COUNT 7
  IMAGE victory_loader-9ff34b44fb74d23d.exe
  EXCEPTION c0000409 parameter0=7
  FAULT RVA 00027a95
  MODULE PE TIMESTAMP 6b0f2c15
  CODEVIEW RAW GUID BYTES 10baefe1ea794940bdcb4c696d863b9f
  PDB AGE 4

COUNT 2
  IMAGE victory_loader-9ff34b44fb74d23d.exe
  EXCEPTION c0000409 parameter0=7
  FAULT RVA 00027bc5
  MODULE PE TIMESTAMP 6b0f2226
  CODEVIEW RAW GUID BYTES 10baefe1ea794940bdcb4c696d863b9f
  PDB AGE 3

COUNT 1
  IMAGE victory_loader-805f394c84022195.exe
  EXCEPTION c0000409 parameter0=7
  FAULT RVA 0004cf65
  MODULE PE TIMESTAMP 6b0f228b
  CODEVIEW RAW GUID BYTES 4512b2e40f32994fb109a6bee55ef854
  PDB AGE 1

Critical finding: identical executable basenames do not prove
identical executable builds. The -9ff34b44 name occurs with different
RSDS ages and PE timestamps. These are BUILD METADATA identities,
not cryptographic executable digests. PDB GUID bytes above are raw,
not conventional dashed GUID strings.

The 0x27A95 group is consistent with WER RVA metadata from R258;
R258 had 15 WER reports, whereas only 7 of the 10 available dumps
are in that group. Different inventories are NOT expected to have
equal counts. The R258 82-report historical WER cluster at 0x19A92
has no corresponding dump in this ten-file inventory.

## Reproducible tests

Test-first RED: cargo test --locked --offline --test minidump_fault
failed exit101 with Rust E0432: unresolved import minidump.

Parser GREEN:
R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8
R260_MINIDUMP_PATH_REDACTION_PASS
Strict Clippy reported three new warnings. Fixed these by using
is_multiple_of, as_chunks, and RangeInclusive.contains.
No warnings were suppressed.

CLI GREEN:
R260_MINIDUMP_CLI_ROUNDTRIP_PASS
R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS
Synthetic test fixture created under owner temp, then removed by
test-owned cleanup. No private source files are created by CI.

Native CI omission RED: adding the required R260 step to existing
PowerShell source policy correctly failed while workflow omitted it.
Native CI GREEN: distinct Windows-native step directly runs the
synthetic Rust test with no early exit, checked child result, exact
positive and malformed negative witnesses, and mandatory failure
throw. PowerShell AST guard rejects seven fail-open mutants:
missing step, command, each of three markers, throw and disabled
step. R260_MINIDUMP_NATIVE_CI_NEGATIVES_PASS cases=7.

Full owner Rust suite, hardware recheck, GitHub exact-source PR and
post-merge main CI are required separately before integration PASS.
This first documentation snapshot is NOT a claim that hosted CI ran.

## Divergence receipt

DIVERGENCE STATUS: BLOCKED
EVENT: archived owner external victory_loader fail-fast
SUBSYSTEM: host process exception and native AMD64 unwind
EXPECTED: exact executable+PDB identity and verified first-fault stack
ACTUAL: exception context RIP, code, parameter 0, module RVA, PE
  timestamp, RSDS GUID+age validated for all ten private dump files
FIRST DIFFERENCE: same Rust executable basename with two differing
  PDB ages, PE timestamps and fault RVAs
REPRO COMMAND: neptune-pe.exe dump-fault <owner-private-dump-path>
ARTIFACT: owner private Windows CrashDumps, no Git object
REGRESSION TEST: tests/minidump_fault.rs; tests/source-policy.ps1

Exception RIP is not a call stack. Exception 0xC0000409 and data 7
is fail-fast, not proof of stack corruption, GPU memory fault,
shader overload, game runtime boot, or native gameplay.

## Provenance and rollback

Consult docs/R257-VICTORY-BACKEND-SOURCE-INVENTORY.md and
docs/SOURCE-PROVENANCE-GATE.md. Existing external VIctory forks
are only reference evidence; do not copy restricted BCPack tables,
unauthorized binaries, title assets, shader caches, compiled dumps
or external proprietary data. Original R260 source uses std only.

Protect R50, GAME, dev, ref, existing WER/dumps and teammate
worktrees. Rollback after integration: reviewed revert of the exact
R260 squash merge commit on an isolated branch, rerun exact-source
Windows CI, and preserve artifacts. No forced push.

NEXT SAFE ACTION:
Read-only locate the exact owner-authorized victory_loader binary
and compatible PDB matching one observed RSDS+timestamp identity,
then perform a symbol-aware debugger unwind. Without exact symbols,
first-fault stack remains UNKNOWN.
