# R303 — RTX 4060 native shader-visible descriptor capacity

Date: 2026-12-03
Scope: ORIGINAL physical D3D12 API measurement / investigation
Base main: `6960cf6e5b9f6c74b4ae3c47d332d27e0582a6d33c14b75dc68f72c00153912d`
Native owner OS: Windows 11 Pro build 26300
Adapter: NVIDIA GeForce RTX 4060, PCI vendor `0x10DE`, device `0x2882`
WMI driver: `32.0.16.2101`
`D3D12_FEATURE_D3D12_OPTIONS.ResourceBindingTier = 3`

## Why R303 exists

R301 captured a real native process running with `--execute`,
surviving 206.129 seconds but showing a black window outside the HUD.
R302 classified its SHA-pinned private stderr: title asked for 1,245,184
shader-visible CBV/SRV/UAV descriptors while legacy Victory warned that
the host view heap was capped at 1,000,000.
The warning itself did not prove whether the limit was hardware,
driver, or merely an unprobed assumption in the legacy runtime.

R303 directly asks the owner GPU through `ID3D12Device::CreateDescriptorHeap`.
No title, shader, cache, guest instruction, GPU command queue, draw,
frame, or game file is touched. It enumerates the specific RTX 4060
through DXGI, refuses other devices, creates/releases one heap per
requested capacity, and records raw HRESULTs.

## Exact owned source and test

`tests/R303-D3D12-CAPACITY.c`: original C source. SHA-256:
`5E3896057ACD698D60101BDCF143F90307B6CC593F4E9FD4F8846B4E99FCAD36`

`tests/R303-D3D12-CAPACITY.ps1`: builds using MSVC x64
`cl.exe /W4 /WX /wd4201 /TC /c` then `link.exe` against
`d3d12.lib dxgi.lib dxguid.lib`.
`/wd4201` scopes suppression to unnamed SDK structs/unions.
All generated objects, executable and command/stdio files stay in one
random owned scratch path under TEMP, refused if reparse points appear,
then are removed. The source SHA-256 is checked before and after.

Owner PowerShell file SHA-256 of latest tested PS1:
`62319F94B29286772F3BC926A893AE1936391CD12F77DE3C8647CA12087D9189`.

Initial compile attempt failed with MSVC C2220/C4005 and incorrectly
passed `d3d12.lib` as C source. It was not a D3D12 hardware test.
The source fixture remained unchanged. The minimal toolchain fix split
compile/link phases and eliminated duplicate `WIN32_LEAN_AND_MEAN`.
Second attempt produced successful owner native execution.

The successful signed DEADBYTE coding-command receipt:
`7c413ad81ca37f341bc17e63`
verified with `coding_receipt_verify`: `signature_valid=true`.
Observed native EXE SHA-256 before deletion:
`EA625AAFDF4649D50FD240B191BBA3B2289D222EBF7B6B6F42514F95D4144FF8`.

## Raw physical observations

```text
R303_SCALAR_COUNTS_AND_ABI_PASS
R303_ARGUMENT_NEGATIVE_PASS
R303_ADAPTER vendor=10DE device=2882 tier=3
R303_HEAP count=999999 hr=0x00000000 ok=1
R303_HEAP count=1000000 hr=0x00000000 ok=1
R303_HEAP count=1000001 hr=0x80070057 ok=0
R303_HEAP count=1245184 hr=0x80070057 ok=0
R303_HEAP count=1507328 hr=0x80070057 ok=0
R303_HEAP count=2097152 hr=0x80070057 ok=0
R303_PROBE_COMPLETE_NO_GPU_SUBMISSION
R303_PHYSICAL_CAPACITY_OBSERVED
R303_OWNED_SCRATCH_CLEANED
```

`0x80070057` is HRESULT `E_INVALIDARG`.
These counts establish that the *tested device and driver* accepted
1,000,000, but rejected 1,000,001 and the four larger tested counts.
This does not prove behavior of every device, every driver version,
or different resource types. Resource Binding Tier 3 permits
higher limits on some devices but is not a promise that every
Tier 3 device accepts more than a million descriptors.

Reference: Microsoft
[Direct3D 12 hardware support](https://learn.microsoft.com/en-us/windows/win32/direct3d12/hardware-support)
and [shader-visible descriptor heaps](https://learn.microsoft.com/en-us/windows/win32/direct3d12/shader-visible-descriptor-heaps).

## Correlation to legacy title runtime

Source inspected at `D:\Projects\NEPTUNE\github-workspace` HEAD
`a4d6749a553b1213c7818ca84860781833122ae7`.

`crates/victory-gpu/src/descriptor/host.rs`:
`probe_view_limit()` tries `2^21` descriptors and otherwise uses the
portable 1,000,000 bound, then `HostHeap::new` logs a cap and
reserves `1<<18` dynamic slots. The owner log warning
`count=1245184` now agrees with an independently measured
host capacity rejection. That explains the host-side cap warning,
**not** the black frame.

`crates/victory-gpu/src/device.rs`:
PSO slots `0x1c8` and `0x218` intentionally return `E_NOTIMPL`.
The source says the title can later use `create_stream` to build
pipelines. Those warnings alone are not proof of missing final PSOs.
This behavior should be verified through a real first-draw/first-Present
timeline rather than inferred from warning count.

BCPack provenance remains unresolved. No `VICTORY_BCPACK_TABLES_PATH`
was set in the observed game execution. Do not restore undocumented
binary tables to silence the missing decode warning.

## CI and rerun

CI on GitHub Windows runs only the C ABI self-test and malformed CLI
negative, **never** the owner-specific physical path. This test
compiles native Windows D3D12 headers and links a real executable,
but does not create a graphics device on CI.

Owner exact command:

```powershell
powershell.exe -NoProfile -NonInteractive -File "D:\Projects\NEPTUNE\investigation\R303-D3D12-CAPACITY.ps1"
```

For regression without a device probe:

```powershell
powershell.exe -NoProfile -NonInteractive -File "D:\Projects\NEPTUNE\investigation\R303-D3D12-CAPACITY.ps1" -SelfTestOnly
```

## Verdict and next action

PHYSICAL RTX 4060 DEVICE ADMISSION: PASS (bounded observations)
HOST ACCEPTS 1,245,184 VISIBLE DESCRIPTORS: FAIL
GAME BLACK FRAME ROOT CAUSE: UNKNOWN
RENDERER FPS, GRAPHICS PARITY AND GAMEPLAY: NOT TESTED
GTA VI PRODUCTION COMPATIBILITY: BLOCKED
CALENDAR COMPLETION DATE: UNKNOWN

Next safe action: collect one bounded owner native descriptor binding /
first GPU submission / Present trace and identify the first actual
out-of-range guest descriptor access, if any. A guest-title index
above the host limit is only a correctness defect if actually used;
a successful heap creation alone does not establish remapping parity.

Rollback: revert only the R303 squash merge, preserving R50, GAME,
legacy workspaces, private logs and native receipts. Owner scratch
objects have already been removed. Do not copy third-party game data.

## R303 final cross-MSVC regression (2026-12-03)

First PR native Windows job 144116662175 **FAIL** under MSVC C4127: constant conditional expression at original C source line 22. Other steps passed. The original owner MSVC had accepted the condition. Instead of suppressing MSVC C4127, the exact scalar ABI check now uses volatile expected values for sizeof(D3D12_DESCRIPTOR_HEAP_DESC) and 6 test counts. Exact C source SHA-256 `5E3896057ACD698D60101BDCF143F90307B6CC593F4E9FD4F8846B4E99FCAD36`. Updated PS1 pins that hash. A fresh owner physical native replay passed exit 0, signed DEADBYTE coding receipt `d31809938a8b67fe99225ddb` with independently verified Ed25519 signature. Native built EXE hash `0283CB4AEC24D537956DB053330193EB777FFA724956A9FA386D8D43051AA14B`. All six GPU HRESULTs **identical** to the prior physical run. Source unchanged after test, no GPU queues or guest executable loaded, randomized generated scratch removed. CI rerun for exact final PR source remains required before merge. The initial C/PS1 hashes, EXE hash and receipt above describe the historical first physical run, not the latest final source.
