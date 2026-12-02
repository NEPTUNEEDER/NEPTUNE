# R286 — Disjoint PE32+ import address tables

Date: 2026-12-03
Base: ff926961d52491fbef302b95852de64a533ace0b858e262ba7a22c92edcff7be
Scope: owner-authored synthetic PE32+ import scanner; no game execution

## Defect

Two DLL import descriptors may claim the same FirstThunk IAT range.
R246 validated each descriptor's OriginalFirstThunk against its own IAT
but never compared writable IAT ranges across descriptors.
One crafted file returned modules=2, named=2, ordinal=0 although both
descriptors referred to the same IAT cells. Such claims are ambiguous
for eventual loader patching and must not be accepted as valid contracts.

## Fix

Remember each completed IAT half-open RVA range [start,end), including
the eight-byte zero terminator. Reject every intersecting pair before
publishing the aggregate. The number of descriptors is already capped
at 256. Adjacent non-overlapping tables remain accepted.
No import is resolved, executed, or bound by this change.

## Fresh evidence

RED: cargo test --locked --offline --test import_symbols
rejects_aliased_iat_ranges_between_import_descriptors
observed failure with Ok(ImportSymbolCounts { modules: 2, named: 2, ordinal: 0 })
exit 101, before implementation.

GREEN after implementation: same focused test passed, exit 0.
Native CLI test also checks exit 2, no symbols_total, no input mutation.
Full import_symbols test suite 12/12 passed after test amendment.
Full repository run before commit failed in r273_dispatch_identity:
4 tests require a clean tracked-source checkout (R214_TRACKED_SOURCE_MODIFIED).
Do not treat that pre-commit run as a functional regression.
Full post-commit validation and hosted CI must be recorded separately.

Reference: https://learn.microsoft.com/en-us/windows/win32/debug/pe-format
