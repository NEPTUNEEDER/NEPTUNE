# R298 — Legacy Victory loader evidence admission

Date: 2026-12-03
Class: INTEGRATION, read-only metadata verifier
Target: Windows x86-64, Rust 1.100.0
Reference checkout: local owner Victory-derived NEPTUNE, Git HEAD
`a4d6749a553b1213c7818ca84860781833122ae7` (tracked clean).

## First architectural difference

GitHub `main` contains the original small `neptune-pe` command with bounded
synthetic-only `run-verified`. The older local Victory-derived NEPTUNE source
still contains the real loader/HLE/GPU/shader crates and
`apps/victory/src/run.rs`, which offers two distinct entry paths:

- `victory run <authorized-title>` prepares, maps and binds but does not
  execute guest instructions
- `victory run <authorized-title> --execute` enters a native guest
  thread, with additional runtime/graphics obligations

Do not mistake the new small main's 0 validated guest bindings for a claim
that the historical full runtime cannot bind imports. Also do not assume a
successful historical bind is a safe or playable title execution.

## Observed owner-local Windows evidence

The exact legacy Git checkout was read-only in Git-tracked contents.
Owner built the original full Victory-derived workspace with:

    cargo build --release --locked --offline --jobs 2 -p victory

`CARGO_TARGET_DIR` pointed to a new isolated investigation directory.
Observed native build exit 0 (141.986 s), binary 9,110,016 bytes, SHA256:
`DE460C1F561D644FC45B01C5AE356B641CC1A2A3E01332A27589B588AC2709C3`.
Owner coding receipt ID: `df277416b07a5f8a883d9b8c`.

The same pinned runner mapped the unchanged authorized owner title and
reported five successful bind groups with a final explicit
`not executing` marker. It was invoked WITHOUT `--execute`.
The raw transcript remains PRIVATE on the owner's machine. Its SHA256:
`71074FA22BA2237D53DC28C503E8028E8127CD821D14F709EF90D06D57CA62D4`.

```text
IMAGES 5
HLE 134
HOST 718
TITLE 72
MISSING 0
BIND PROCESS EXIT 0
GUEST EXECUTED 0
GAMEPLAY NOT TESTED
```

Runner and title SHA256 verified equal to their pre-test identities after
the bind. Owner signed coding receipt: `3af65e19da5ed57f8c6575bc`.
No proprietary title contents, images, names, log lines, shader binaries,
runtime cache, build executables, or derived game bytes were uploaded.

## Tool and negative controls

`tools/r298-legacy-bind-evidence.ps1` accepts one <=1MiB UTF-8
private text file and a mandatory expected SHA256. It reports counts only,
checks the hash both before and after reading, checks the original runtime's
exact bind-only marker, rejects malformed/missing/overflowed bind records,
any missing imports, and execution markers. It does not spawn a process.

    pwsh -NoProfile -NonInteractive -File ./tools/r298-legacy-bind-evidence.ps1 -SelfTest
    pwsh -NoProfile -NonInteractive -File ./tools/r298-legacy-bind-evidence.ps1 -LogPath '<OWNER-PRIVATE-LOG>' -ExpectedLogSha256 '<EXPECTED-LOG-SHA256>'

Synthetic positive and six synthetic negatives passed on owner Windows.
The owner-private real transcript also passed this new read-only
classifier. No log bytes are embedded in the test.

Owner R298 negative receipt: `cd743f04f7272b682ca054d9`.
Owner R298 real transcript classifier receipt:
`c392d4bf78dacb4df77c0228`.

The existing GitHub `windows-native` job must independently run the
`-SelfTest` mode on the exact final PR head. This is **transcript
classification** evidence, not proof that every bound HLE call is correct.

## Gameplay and process boundary

An owner-local, SHA-pinned `R297-GAME-LAUNCH.ps1` was prepared and its
PowerShell AST, output-collision guard, runner/title hashes and disk budget
passed. The launch script HAS NOT BEEN EXECUTED.

DEADBYTE Host execution uses a Windows kill-on-close job for process
containment. Its bounded timeout cannot be treated as an unrestricted
long-soak launcher: it could terminate a still-running game. A guarded
Desktop launch attempt was denied after foreground-window identity changed.
We did not override that guard or forcibly close unrelated processes.

Actual title entry, graphics parity, gameplay FPS, 120-second or longer
title soak, frame generation and F1 overlay: NOT TESTED. Completion ETA:
UNKNOWN.

## License and source migration boundary

The legacy workspace declares `GPL-3.0-or-later`; the new main crate
declares `GPL-3.0-only`. The legacy asset policy warns of historical
BCPack table data whose redistribution rights are not established.
Do not wholesale-copy legacy Git history or proprietary data. Require
explicit source provenance/licensing inventory and scoped clean source
migration before claiming a single unified production runtime.

The older 9-crate runtime and its diagnostics remain owner-local.
The current GitHub `main` has not gained the historical loader.

## Rollback

Revert ONLY the R298 GitHub squash commit on a clean integration branch
and rerun both mandatory CI jobs. Preserve owner R50 checkpoint,
GAME, ref, dev, historical worktrees and the owner-private receipts.
