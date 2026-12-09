# R986 — R613 FPS watchdog 4 MiB backlog red/green repair

Date: 2026-12-09 UTC / 2026-12-10 Thailand. Status: owner-local **isolated test-harness candidate**, not merged into a new native game executable or 575-second runner. No FPS performance improvement claimed.

## Observed root cause

R965 physically launched the original title via the hash-pinned R960 NEPTUNE.exe, but the D3D12 debug layer produced a burst of diagnostic logs. Its unchanged hash-pinned R613 FPS watchdog threw R613_FPS_LOG_BACKLOG_EXCEEDS_4MIB when one polling interval had more than 4 MiB unread. That caused cooperative CLOSE_REASON=FPS_TELEMETRY_FAULT after 69.158 seconds and native exit code 0. The later runner's census-completeness exception was secondary, not the primary cause of the shutdown. See R980-D3D12-NATIVE-DEBUG-VALIDATION-FAILURES.md for the native error IDs and GPU correctness blockers.

## Minimal local source change

Original watcher: D:\Projects\NEPTUNE\private-evidence\R613-FPS-WATCHDOG.ps1
Original SHA-256: a18541236bed6a57c19633dbec88a51a5b2b65ea386d315921e89c0a3e12329e

Isolated watcher candidate: E:\NEPTUNE-R986-FPS-WATCHDOG-BOUNDED-BURST.ps1
Candidate SHA-256: 0404b866c31986c059c439b45944cd193cee868bf53a8ed476016d55b36502d1

The existing Read-R613HostFpsPoll function now processes unread log data in **4 MiB maximum read chunks**, preserving its LogOffset, Pending partial-line accumulator, newline filtering, and original low-FPS policy. No new telemetry subsystem and no changes to the normal host FPS log format. Truncated files and unterminated >8 KiB lines are still failures. An explicit synthetic >4 MiB burst test and no-double-read test were added; old R613 self tests were retained.

Because the UTF-8 decoder is instantiated per chunk in this minimum patch, non-ASCII text split at the chunk boundary could be replaced during parsing. The measured FPS report format is ASCII. This is a limitation for generic log fidelity and must be resolved if promoting this reader to a general-purpose Unicode log reader. It does not change original on-disk bytes.

## Fresh native-log red/green comparison

Exact same preexisting R965 stderr input (7,241,534 bytes), SHA-256 674f2aba97a3c425270eb235b1ead4c7bb57dca0b3af4f5f9e96c9053f61b78a. Original start time 2026-12-09T17:57:25.1817349Z.

| Evidence | Original R613 | Isolated R986 |
| --- | --- | --- |
| PowerShell script execution | exit 1 | exit 0 |
| Native-log replay | R613_FPS_LOG_BACKLOG_EXCEEDS_4MIB | PASS |
| Parsed host FPS reports | not completed | 12 |
| Derived sustained-low-FPS cause | not reached | NONE |
| Last FPS report | not reached | 7.6 |
| Startup grace | original policy | 180 seconds unchanged |
| Burst test >4 MiB | original reader intentionally rejects | new SelfTest PASS |
| Truncation negative control | present | preserved |

The resulting R986 LOW-FPS cause NONE is **not** proof of game performance: R965 ended within the 180-second startup grace and the debug layer itself can change throughput.

## Signed evidence

- Original R613 red failure receipt: 5020e5e8e3ee1cd1d400cdab. Ed25519 signature independently verified.
- R986 SelfTest PASS signed receipt: d467b5a01b8b7f26dc8264ec. Signature independently verified.
- R986 physical stderr replay PASS signed receipt: c42af1609412c2d67b73774e. SHA-256 efa660571780b4c26044826a42db67929f34d1186e6af82490bd3dc52da604d0. Signature independently verified.
- Local isolated script creation signed receipt: a72c52f1b2a920d32f9e1de6. Original R613 unchanged.

## Next gate

Before integrating the candidate with a new hash-pinned native runner, add adversarial split-UTF8 and interrupted-read tests if full Unicode integrity is required. Keep native watchdog low-FPS semantics and cooperative resource shutdown. A future 575-second run still requires original EXE/game/save identity, single process ownership, complete Win32 census and GPU/visual correctness gates. Existing R965 and R961 gameplay performance defects remain.

NEPTUNE doctrine: REDUCE / REUSE / RECYCLE; CORRECTNESS BEFORE PERFORMANCE; EVIDENCE BEFORE CLAIMS.

Public scope: documentation only. The owner-local script, copyrighted game, shader and save data, original logs, binaries and screenshots were not uploaded. No merge or release.
