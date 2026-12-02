# R265 — Complete MINIDUMP_SYSTEM_INFO admission

Date: 2026-12-02
Repository: NEPTUNEEDER/NEPTUNE
Base: 7023d2f6eea61e5be0621daffef03436809a7e66eb53b7d3e392eb1e77ae2e2e
Branch: integration/r265-minidump-structure-20261202
Scope: Original read-only minidump parser, not game execution

## First difference

The existing R260 src/minidump.rs accepted a SystemInfoStream containing
only two bytes. Those bytes were enough to read ProcessorArchitecture=9
and produce a successful FaultReport from an incomplete stream.
MINIDUMP_SYSTEM_INFO contains a 32-byte fixed prefix and a 24-byte
CPU_INFORMATION union, totaling 56 bytes on Windows.

The smallest correction changes only the required SystemInfoStream
extent from 2 to 56. Parsing still requires architecture AMD64.
The 2 MiB total dump size cap and all existing bounds checks remain.
No new dependency, dump loader, symbol resolver or code execution.

## Reproducible test-first evidence

Baseline fixture: exact 56-byte synthetic system stream in a 4096-byte
original synthetic minidump with AMD64 exception, context, module, RSDS.
RED test source commit: b9ea870.
RED command:
  cargo test --locked --offline --test minidump_fault r265_ -- --nocapture --test-threads=1
RED observed: exit 101, 0/1 PASS. The new test received FaultReport
instead of the required rejection for stream size 2.

GREEN after changing the bound: existing R260 synthetic CLI and parser
controls plus two R265 targeted tests: 4/4 PASS.
Witness: R265_MINIDUMP_SYSTEM_INFO_BOUNDS_PASS negatives=4 positive=1
Witness: R265_MINIDUMP_CLI_SHORT_SYSTEM_REJECTED_PASS
Negative stream lengths: 0, 1, 2, 55 bytes. All must return
"system stream short". Exact 56-byte control must produce FaultReport.
The full cargo test suite completed exit 0 on owner Windows.
This is synthetic structure validation, not a real crash root-cause proof.

Reference:
  https://learn.microsoft.com/en-us/windows/win32/api/minidumpapiset/ns-minidumpapiset-minidump_system_info
  https://github.com/libyal/libmdmp/blob/main/documentation/Minidump%20(MDMP)%20format.asciidoc

## Boundaries

No owner GAME, minidump, R50, ref, dev, prior worktree or GPU fixture
was modified. No private dump bytes or PDB paths were committed.
This change cannot fix an actual 0xC0000409 failure by itself.
Crash stack/root cause UNKNOWN. NEPTUNE native Xbox title boot BLOCKED.
Gameplay, title frame output, FPS and game long soak NOT TESTED.
Provenance/production release BLOCKED. Completion ETA UNKNOWN.

Rollback: revert only the R265 implementation/doc commits from a clean
successor branch, preserve the test-first witness, rerun all native CI.
