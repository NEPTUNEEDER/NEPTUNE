# NEPTUNE

independent Windows x86-64 compatibility research

Status 2026-12-02: independent PE32+ inspection foundation. This repository is NOT a game runtime, an Xbox emulator, a verified native game port, or a playable release.

## Implemented

`neptune-pe` is a zero-dependency Rust library and native CLI that bounds AMD64 PE32+ header and section inspection. It does not load images into memory, resolve imports, execute a title entry point, emit DXIL, translate GPU commands, or manage GPU residency.

The CLI reads at most 64 MiB + one byte, returns exit 1 for I/O errors and exit 2 for malformed, unsupported or over-limit input. There is no network requirement at runtime.

Build and test on Windows x86-64 MSVC with Rust 1.100.0:

```powershell
cargo fmt --all -- --check
cargo clippy --all-targets --locked -- -D warnings
cargo test --locked -- --test-threads=1
cargo build --locked
.\target\debug\neptune-pe.exe inspect .\target\debug\neptune-pe.exe
```

The [Windows CI workflow](.github/workflows/ci.yml) first checks out native SHA-256 Git objects and verifies exact `HEAD == GITHUB_SHA`, then checks compiler target, executable behavior, parser positive/negative cases and failure modes. Initial CI run [46737107831](https://github.com/NEPTUNEEDER/NEPTUNE/actions/runs/46737107831) failed before tests because `actions/checkout` created a SHA-1 repository; the R215 SHA-256 checkout repair requires its own fresh GitHub run. See the [CI contract](docs/CI-CONTRACT.md). A green CI run would establish ONLY those tested boundaries.

## Migration

The previous NEPTUNE source, R50 checkpoint and owner-local tests remain on the owner machine. The old source tree and its Git history are NOT mirrored here. R90 documented unresolved redistribution provenance for inherited historical data. See the [provenance gate](docs/PROVENANCE-GATE.md) before importing any old code or history.

No executable from the private installed game, leaked GDK file, shader cache, game assets, screenshots, private title traces, or protected checkpoint is shipped. The existing repository GPLv3 LICENSE remains in place; new source metadata specifies GPL-3.0-only.

## Evidence and milestone order

See [current engineering status](docs/ENGINEERING-STATUS.md). CPU native loader, platform ABI, GPU mapping, shader translation, residency, frame presentation, gameplay evidence and long-title soak are NOT TESTED in this independent foundation.

Production release: BLOCKED. Completion ETA: UNKNOWN.

Stability first. Correctness before speed. Never substitute synthetic checks for a gameplay receipt.
