# R284 - Single-pass import family triage

Date: 2026-12-03 Asia/Bangkok
Class: EXPERIMENTAL, read-only PE32+ metadata
Code commit: 0498b55c6382c7304d21e2897acec16cf1b18b8a0a9978f5dd001c4ac629aca8
PR: https://github.com/NEPTUNEEDER/NEPTUNE/pull/139
Release/gameplay: BLOCKED / NOT TESTED

## Purpose

The R283 PE32+ bounded import contract audit now attaches one enum to
each descriptor with at least one symbol. R284 only adds public
module-family classification and read-only aggregate output.

CLI: neptune-pe triage <authorized-local-executable>
Source: src/import_contract.rs and src/main.rs
Tests: tests/import_contracts.rs, r284_ prefix

Classification is advisory, NOT an ABI signature, host pass-through,
Xbox HLE implementation, IAT binding, loader permission or execution.
An empty module is left unclassified. The existing bounded single scan
retains its 256-module / 8192-symbol limits and prints nothing unless
every import thunk validates. Names and data bytes are never retained
or printed in the report.

Families: exact case-insensitive known public Win32 module names and
api-ms-win-core prefix are WINDOWS CANDIDATE; three exact console
service DLL names are CONSOLE HLE CANDIDATE; all remaining nonempty
module names are OTHER. No actual host resolver is invoked. A prefix
or name candidate does not imply host API compatibility.

Reference studied, NOT copied:
DexNom/VIctory at 64bd58f5fb794216894bc0e33e03a3a64d19c347
crates/victory-loader/src/prepare.rs
crates/victory-hle/src/host.rs
crates/victory-hle/src/lib.rs
Reference workspace license GPL-3.0-or-later; NEPTUNE GPL-3.0-only.
The reference asset-policy excludes BCPack tables from GPL source.
No external source, binary, asset table, shader or game-derived file
was copied or committed.

## Reproduction

On owner Windows:
cargo test --locked --offline --test import_contracts r284_ -- --nocapture --test-threads=1

RED (before implementation): exit 101, 0/4, log SHA256
1E8668D65A8017004575D44E3480182F7583366CB63C9162F0CB91C039DFF993

GREEN (after implementation plus exact-name negative):
exit 0, 5/5, log SHA256
BEE97008830E84065A01B18AF9C44622827D3F51380791E42CFCD2731C01C868

Tests assert public Windows candidate, exact console candidate,
near-match rejection, empty-module handling, redaction and
late malformed ordinal failure with no partial stdout.

Owner authorized GAME triage was read-only. It exited 0, reported
classification totals internally consistent with preexisting R283
metadata, preserved exact original file SHA256 and printed no private
module/API names. Private raw log remains in owner %TEMP%.
This does NOT authorize title execution. No gameplay or FPS receipt.

Reference-loader comparison command:
cargo test --manifest-path <reference-Cargo.toml> -p victory-loader --locked --offline -- --test-threads=1
Exit 101: cargo registry lacked hidapi; no offline reference build.
Raw private reference failure log SHA256:
A47E2E1197802D381D750EDEFDCF4CEC5B087FFBB99C4C0FF44A0581D4701FD2

## Gate and rollback

After documentation commit, rerun source policy, rustfmt, the full
offline Rust suite, strict Clippy and native build on clean HEAD.
PR required publication-policy and windows-native pull_request
checks must run successfully on exact HEAD before squash merge.
GitHub protections must not be bypassed. No calendar ETA can be
supported before actual title boot, graphics and soak receipts.
Rollback: reviewed revert R284 code/doc commits on integration
branch; do not force update main or touch R50/GAME/ref/dev.
