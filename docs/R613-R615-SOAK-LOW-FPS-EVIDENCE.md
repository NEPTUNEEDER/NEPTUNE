# R613–R615 native low-FPS soak gate

Scope: test runner and evidence, **not** a rendering optimization. Do not merge a production runtime based on these tests.

## Why

The owner-supplied NEPTUNE STATUS screenshot shows 6 FPS at 173.3 ms/frame, GPU BUSY 28%, RAM COMMIT 17.0 GB, and 333 stutters >=50 ms.

R605 native stderr reports at 2026-12-07 17:58:55Z: 6.6 FPS, 152.1 ms/frame, 1101 draws/frame, 0 dropped for missing PSO and 0 PSOs being built. D3D12 graphics queue is 26.75 ms/frame but **submission not yet sent** consumes 126.04 ms/frame. These are telemetry windows, not identical to the uploaded screenshot frame. They indicate CPU-side delivery delays, not proof that GPU shader throughput is the dominant limiter. The GPU and submission timings may overlap.

The R605 stdout/stderr and state remain **private**. The exact R605 closed-state SHA-256 is `1911918b74c3c61d9e80923b1083ea344fd40763d03e15ac9e08dbca20dbf702`. Read-only trace source check R612 receipt `467870dee2e9e2528a53d38e`.

## Change

`tools/R613-FPS-WATCHDOG.ps1` implements a bounded, standalone watchdog:

- Accept **only** completed native `larp_gpu::host` FPS reporting lines with UTC timestamp, FPS, frame time and draw count. It tolerates tracing ANSI color codes. Do not derive FPS from the overlay screenshot or GPU utilization.
- Startup grace = **180 seconds**, low threshold = **FPS < 10**, sustained duration >=**30 seconds**, minimum **4 consecutive native reports**, reset after FPS >=10 or native report gap >20 seconds.
- Ignore out-of-order or duplicate timestamps. A log gap without a new FPS report is unknown, not proof of FPS zero; the time-bound and original resource guards still apply.
- Read append-only log bytes incrementally, require complete newline-terminated records, with 4 MiB per-poll bound and exact offset tracking. Evaluate the **latest completed FPS report each poll**, so buffered old low-FPS reports do not kill a recovered scene. Explicit log truncation becomes monitor error.
- The watchdog has no authority to act on arbitrary PIDs. Only the enclosing native runner owns a process/window and checks its creation identity.

`tools/R615-FPS-ABORT-NATIVE-575S.ps1` pins the exact watch SHA-256 `a18541236bed6a57c19633dbec88a51a5b2b65ea386d315921e89c0a3e12329e` and integrates it into the existing 575-second native runner without weakening resource guards. On sustained low FPS, the runner cooperatively posts SC_CLOSE to its own verified native window, waits for exit, and records:

- `FPS_WATCHDOG_TRIP_UTC`, last FPS, elapsed low interval and report count;
- `CLOSE_REASON=SUSTAINED_LOW_FPS` and `SC_CLOSE_ACCEPTED`;
- `NATIVE_EXIT_CODE`, hashes of both raw logs and original game, and `DIAGNOSTIC_SOAK_VERDICT=LOW_FPS_ABORT`.

Any nonzero native exit takes precedence over a low-FPS verdict. A telemetry read or parse exception becomes `MONITOR_INVALID`, not a successful soak. `RESOURCE_GUARD`, `NATIVE_EXIT_NONZERO`, `PREMATURE_EXIT` and `TIME_BOUND` semantics remain distinct.

## Reproducible checks

Owner-local Windows PowerShell 5.1 under standing coding lease:

```powershell
& 'D:\Projects\NEPTUNE\private-evidence\R613-FPS-WATCHDOG.ps1' -SelfTest
& 'D:\Projects\NEPTUNE\private-evidence\R615-FPS-ABORT-NATIVE-LF.ps1' -SelfTest
```

- R613 parser, ANSI prefix, spoof, malformed data, startup grace, exactly 10 FPS recovery, sustained duration, report count, stale gap, duplicate/out-of-order, partial write, truncate, fail-to-trip mutant: **PASS**. Signed selftest receipt `70280d1fbbc4da12b899d9e9`.
- A real R605 log replay parsed **107 FPS reports**, reached `SUSTAINED_LOW_FPS` at `2026-12-07T17:52:55.2255340Z` after 7 low reports lasting 32.274 sec and last sample 6.9 FPS. Signed receipt `0f3f0e5e0c898e3a7015f266`. This is **offline replay, not a native process-termination test**.
- Canonical LF native runner selftest: 11/11 verdict cases plus R613 watchdog selftest. SHA-256 `2272b07421dabd8a1c87b716f37c551c3431a22dae32be2c882628e2fc98ef28`. Signed receipt `c661d818ae6637017612d9cf` independently signature-verified.
- Native R615 test under the new gate: **PENDING**, initially blocked by another owner-local NEPTUNE process. No separate game launch was attempted while another session owned it.

The main executable used for the eventual test is **not rebuilt** here: staged R607 `NEPTUNE.exe`, SHA-256 `c1bb00ca01f2f7b5f89083fd380da4152dc1d2729a60e7302e4e0546ee3845dd`. Original game SHA-256 `e95020b2fa4a721db3df59fdecf75621730ac559d8835252f6c3b658d5a08993`. The new runner preserves strict hash preconditions and does not replace the R607 executable, cached shaders, driver profile or game files.

## Remaining

- The R605 CPU submission gap is a measurable problem. Need correlated CPU frame and GPU queue samples before changing synchronization or adding more preload threads.
- Dynamic VRAM governor policy must reuse existing budget/query paths; no new framework or unmeasured 4/6/8 GB thresholds.
- Render/fidelity correctness, 30 FPS stability, cinematic skip, player-controlled gameplay, and external RTX 4050 tests remain **UNVERIFIED**.
- No Scheduled Tasks, GPU driver profile changes, main merge or production activation.
