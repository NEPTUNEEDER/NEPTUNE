# R288 — isolated Win64 title-admission replay
Date: 2026-12-03
Class: INVESTIGATION / owner-local Windows test
Repository: NEPTUNEEDER/NEPTUNE
Source: R287 clean worktree `0dc015fdd5f81f5053bc0658e563492e57df291422eac45489932c5bf414ab7f`
Current merged main at test start: `2fd8cc133dabb7799768907040b889761479d7f13c8d9540ffdda3b4cf60b5a5`

## First difference

The previously recorded R287 isolated EXE SHA-256 was
`1F42A0E9A3FD29B58C0E146B30A7394BC4379E4A98B8CD5BB1A65CB49D84E649`.
The EXE found later in the R287 target directory was
`938ACB77AF45202741A19B94E4E088833E20C0A6CA9F36D9FA6E54025BB238B4`.
The hash guard returned `R287_BINARY_PROVENANCE_MISMATCH` and stopped **before** title inspection.

This proves the current target file is not byte-identical to the previously
recorded artifact. Whether an external build changed the file, a stale target
was reused, or the same source compiled to different bytes is UNKNOWN.
Neither `cargo build` exit 0 nor a reused target directory alone proves
exact binary provenance.

## Independent build output directory

Clean worktree `git status --porcelain=v1`: empty.
Owner target: Windows x86-64 MSVC; `cargo 1.100.0`,
`rustc 1.100.0`.
Command run from the R287 worktree, with a new, previously absent output directory:

```powershell
cargo.exe build --locked --offline --jobs 1 --bin neptune-pe --target-dir "$env:LOCALAPPDATA\Temp\NEPTUNE-R288-ISOLATED-20261203"
```

Build exit 0; new EXE SHA-256:
`892C313D13809F39E3E919BBF73940F495D01DDB57717E8DB26686D06B1DBDC8`.
This hash is specific to the built artifact and does not purport to be
reproducible across directory paths or toolchains.

## Owner title check

The new hash-checked EXE ran `triage` against the private, user-authorized
`GAME` image in read-only mode:
- 68 import modules
- 146 imports across 35 Windows-candidate modules
- 15 imports across 2 console-HLE-candidate modules
- 426 imports across 31 other modules
- 583 unresolved imports; 0 guest bindings; 0 title instructions executed
- `triage` exit 0
- `run-verified` exit 2 with `R247_UNSUPPORTED_TITLE_NO_EXECUTION`
- GAME SHA-256 before and after identical

The game filename, import names, complete title digest and game bytes are
not included in this public document. No game file was copied or modified.
Synthetic GPU probes are not title renderer or gameplay proof.

PowerShell 5.1 redirected native stderr raised a `NativeCommandError`
under `ErrorActionPreference=Stop` on the expected exit 2; the first
attempt aborted before post-run hash readback. A second attempt using
`ErrorActionPreference=Continue` preserved explicit native `LASTEXITCODE`
checks and completed both file hashes. Do not confuse this PowerShell
behavior with a title crash.

## Acceptance boundary

- R287 source-bound PR #145 hosted `pull_request` run 46953723537:
  publication-policy SUCCESS and windows-native SUCCESS at exact head
  `0dc015fd`
- PR #145 squash merged to `main` at `2fd8cc13`, confirmed by GitHub
  branch ref readback
- R288 fresh owner build and read-only title admission: PASS as listed above
- Guest entry, service binding, renderer gameplay, FPS and long title soak:
  BLOCKED or NOT TESTED

Reproduction requires authorized local GAME files and an owner-clean
checkout at the recorded source commit. Fail closed if the EXE hash
changes between build and invocation. The original GAME and protected R50
were untouched.

Rollback: revert any R288 documentation commit from a separate branch;
do not reset main, clean source worktrees, or delete GAME/reference data.
Next safe action: establish one executable guest ABI/service-binding
differential with an original synthetic PE before widening the title gate.
