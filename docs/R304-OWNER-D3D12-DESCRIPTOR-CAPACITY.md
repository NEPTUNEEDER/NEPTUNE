# R304 — RTX 4060 shader-visible descriptor heap admission

Date: 2026-12-03
Phase: INVESTIGATION / INTEGRATION
Repository: NEPTUNEEDER/NEPTUNE
Baseline before R304: main 008903ad80591af5899ca5d60200fd1a14c27d2a505f40b540c57d037ebe706b
Hardware observed: NVIDIA GeForce RTX 4060, PCI vendor 0x10DE,
device 0x2882. D3D12 ResourceBindingTier=3 in the live query.
Windows x64, Visual Studio MSVC C toolchain.

## Finding

The owner's previously observed title stderr had
R302_DESCRIPTOR_CAPPED=1 REQUEST=1245184 HOST_LIMIT=1000000.
This R304 native Windows experiment independently tested the actual
ID3D12Device::CreateDescriptorHeap API on the RTX 4060 host.

The original C implementation and PS5.1 harness are published byte-for-byte
from the owner-tested, clean synthetic source, not imported from Victory,
console SDKs, GAME or any title-derived shader.

Direct hardware API observations, one shader-visible CBV/SRV/UAV heap
alive at a time, released immediately before each next allocation:

  count       HRESULT    successful object
  999999      00000000   1
  1000000     00000000   1
  1000001     80070057   0
  1245184     80070057   0
  1507328     80070057   0
  2097152     80070057   0

The 1,245,184 count is the exact title-side request reported in R302.
The direct call for that count failed with E_INVALIDARG on this hardware.
This is a concrete GPU descriptor-admission incompatibility for that
request, not proof that the descriptor warning alone causes a black
frame. The experiment does not issue any GPU command list, draw or
Present. It does not create any game-scene work.

These probes sample six values, not a mathematical proof of every
possible capacity or a driver-independent D3D12 limit. In particular
ResourceBindingTier=3 does not guarantee that a shader-visible
CBV/SRV/UAV heap above one million entries can be created here.

## Exact tested source bytes

  tools/R303-D3D12-CAPACITY.c
  SHA256 5E3896057ACD698D60101BDCF143F90307B6CC593F4E9FD4F8846B4E99FCAD36
  tools/R303-D3D12-CAPACITY.ps1
  SHA256 62319F94B29286772F3BC926A893AE1936391CD12F77DE3C8647CA12087D9189

The file names retain R303 because this physical fixture was created
during the concurrent R303 investigation. R304 is the integration
milestone publishing and verifying the exact tested bytes.

## Commands — owner Windows

Synthetic native scalar and malformed-argument controls:
    powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\R303-D3D12-CAPACITY.ps1 -SelfTestOnly

Actual bounded RTX 4060 API test:
    powershell.exe -NoLogo -NoProfile -NonInteractive -File .\tools\R303-D3D12-CAPACITY.ps1

Both commands use the same SHA-pinned C source, compile a native x64
executable under an owned transient scratch directory, check results,
reject unsupported CLI modes, then remove only that owned scratch.

Owner native scalar-only execution:
    EXIT=0
    R303_SCALAR_COUNTS_AND_ABI_PASS
    R303_ARGUMENT_NEGATIVE_PASS
    R303_OWNED_SCRATCH_CLEANED
    Signed coding receipt ID a8bef1287bc8f8d0a20e9f2c
    Receipt SHA256 179807E498E4432B5F9010B86C878C5B8FA30EF CF58F5558D9CC97412A8F0C49

Owner physical API execution:
    EXIT=0
    ELAPSED_MS=5147.128
    R303_ADAPTER vendor=10DE device=2882 tier=3
    R303_PHYSICAL_CAPACITY_OBSERVED
    R303_PROBE_COMPLETE_NO_GPU_SUBMISSION
    R303_OWNED_SCRATCH_CLEANED
    Signed coding receipt ID 8884b71f1a1ef66da99b287f
    Receipt SHA256 E680020E984E9FE63AC89BA7664F832F470E09E B575B47B8AE9406C13A1B549

Note: the two receipt SHA strings above are printed with one readability
space; remove the space to compare bytes. Receipt IDs are canonical.

A stale invocation using the old script hash failed with
EBUSY at realpath while another engineer updated the source hash pin.
After re-reading the actual on-disk revision, both direct original
coding-plane commands passed. The initial blocked attempt was NOT
counted as a successful native test.

## CI coverage

The hosted Windows job is extended with one extra strict
R304 native D3D12 descriptor ABI selftest. It compiles the original
fixture under MSVC and runs scalar positive plus invalid-CLI negative.
It does NOT assume a GPU exists on a hosted CI worker and does NOT
run --probe-rtx4060 there. Native physical evidence is owner-only.

Publication-policy and windows-native exact-PR-head checks must pass
before merge. Verify post-merge exact-main push CI separately.
No compile or CI success is represented as game boot.

## First divergence contract

DIVERGENCE STATUS: FAIL
EVENT: physical descriptor-capacity admission of 1245184 descriptors
SUBSYSTEM: D3D12 shader-visible CBV/SRV/UAV descriptor heap
EXPECTED: a successful heap creation is required before binding all
          requested descriptor indices without remapping or partitioning
ACTUAL: ID3D12Device::CreateDescriptorHeap returned E_INVALIDARG (0x80070057)
FIRST DIFFERENCE: HRESULT for NumDescriptors=1245184
REPRO COMMAND: powershell.exe -NoProfile -File .\tools\R303-D3D12-CAPACITY.ps1
ARTIFACT: owner signed coding receipt 8884b71f1a1ef66da99b287f
REGRESSION TEST: R303_SCALAR_COUNTS_AND_ABI_PASS and Windows CI
                 R304_NATIVE_DESCRIPTOR_ABI_WINDOWS_CI_PASS

The expected semantic requirement is the caller's request, not a claim
that Windows promises to create 1,245,184 descriptors.
Current actual title descriptor indexing beyond the cap is UNKNOWN.
Do not pretend silently clamping preserves shader binding semantics.

## Remaining blockers and rollback

R301 visible scene progress: FAIL.
Correct guest graphics descriptor remapping/splitting: NOT TESTED.
Correct PSO creation, wave semantics, BCPack data, Present and gameplay:
NOT TESTED / UNKNOWN.
Current-main GTA VI title boot and 120s gameplay: BLOCKED.
Release date: UNKNOWN.

Rollback: revert only the R304 integration squash commit on a new branch;
rerun hosted required CI. All protected GAME/ref/dev/R50 artifacts and
private game logs are unchanged.

NEXT SAFE ACTION: Instrument first actual guest descriptor index/reference
above 1,000,000 on an authorized native GPU path. Determine whether the
legacy runtime clamps, partitions or drops that binding before changing
resource allocation. A larger heap size cannot be assumed to work here.
