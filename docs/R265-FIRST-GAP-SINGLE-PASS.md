# R265 — single-pass first-gap host-name observation

Date: 2026-12-02. Base: main `7023d2f6eea61e5be0621daffef03436809a7e66eb53b7d3e392eb1e77ae2e2e`.

R263 classified the first unsupported import in one complete parser traversal,
then scanned the PE again to obtain its name. Equal import counts do not prove
that both traversals observed the same bytes. A source changing between passes
could make the classification and host export-name lookup disagree.

R265 captures the bounded first-gap name in the same `scan_import_symbols_with`
traversal that classifies the gap. The existing parser still validates all
remaining thunks before either result escapes. The public audit still returns
counts and coordinates only. Host lookup remains name-presence only; no guest
binding, title execution, or Xbox ABI inference was added.

Test-first evidence: `r265_first_gap_name_is_read_once` used a read-only
`Read + Seek` wrapper that fails on a second read of the synthetic symbol.
Before source change it failed with `R265_SECOND_SYMBOL_SCAN` (exit 101).
After source change it passed with exactly one symbol read. The full
`import_contracts` suite passed 19/19; strict Clippy, all-target Cargo tests,
source-policy self-test and repository policy, and offline release build exited
zero on this Windows host. These are source and synthetic PE tests, not physical
GPU or gameplay verification. No FPS claim is made.

The first owner GAME gap was locally identified as `CreateThread` at import
module 1, thunk 0 by read-only PE metadata inspection. Microsoft's public
Win32 documentation defines its six-parameter signature and handle/thread
lifecycle. That does not establish the title API-set's provider or Xbox service
semantics, so title binding remains blocked.

References:

- https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createthread
- https://learn.microsoft.com/en-us/windows/win32/apiindex/windows-apisets

Rollback: revert the R265 source/test/doc commit only, then rerun the Windows
tests. Preserve GAME, R50, old logs, ref, and the separate R264 worktree.
The inherited repository license remains GPL-3.0-only; a CC0-only release
cannot be asserted without resolving ownership and provenance.
