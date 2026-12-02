# R297 owner-only replay of a previously captured physical R240 GPU trace.
# Does not submit GPU work, start a game, copy shader data, or change title files.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$RepoRoot,
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedHead,
    [Parameter(Mandatory = $true)][string]$EvidencePath,
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedTraceSha256
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

$root = [IO.Path]::GetFullPath($RepoRoot).TrimEnd('\')
$evidence = [IO.Path]::GetFullPath($EvidencePath)
if ($evidence.StartsWith($root + '\', [StringComparison]::OrdinalIgnoreCase)) {
    throw 'R297_EVIDENCE_INSIDE_REPO'
}
if (-not (Test-Path -LiteralPath $evidence -PathType Leaf)) {
    throw 'R297_EVIDENCE_MISSING'
}
foreach ($path in @($root, [IO.Path]::GetDirectoryName($evidence))) {
    $dir = Get-Item -LiteralPath $path -Force
    if (-not $dir.PSIsContainer -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'R297_UNTRUSTED_DIRECTORY'
    }
}
$log = Get-Item -LiteralPath $evidence -Force
if ($log.Attributes -band [IO.FileAttributes]::ReparsePoint) {
    throw 'R297_EVIDENCE_LINK_REFUSED'
}
if ($log.Length -eq 0 -or $log.Length -gt 65536) { throw 'R297_LOG_SIZE_INVALID' }
$actualHash = (Get-FileHash -LiteralPath $evidence -Algorithm SHA256).Hash.ToUpperInvariant()
if ($actualHash -cne $ExpectedTraceSha256.ToUpperInvariant()) {
    throw 'R297_TRACE_DIGEST_MISMATCH'
}
$head = @(& git -C $root rev-parse HEAD)
if ($LASTEXITCODE -ne 0 -or $head.Count -ne 1 -or
    $head[0] -cne $ExpectedHead.ToLowerInvariant()) { throw 'R297_SOURCE_HEAD_MISMATCH' }
$dirty = @(& git -C $root status --porcelain=v1)
if ($LASTEXITCODE -ne 0 -or $dirty.Count -ne 0) { throw 'R297_SOURCE_DIRTY' }

$raw = [IO.File]::ReadAllText($evidence, [Text.Encoding]::UTF8)
if ($raw.Contains([char]0)) { throw 'R297_INVALID_LOG_BYTES' }
$lines = @($raw -split '\r?\n')
if (@($lines | Where-Object {
    $_ -ceq 'R240_PHYSICAL_D3D12_PASS adapter=10de:2882 loops=4 bytes_per_buffer=4096 gpu_copy_bytes=16384'
}).Count -ne 1) { throw 'R297_PHYSICAL_WITNESS_MISSING' }
foreach ($case in @(
    @{Pattern='^R254_DXGI_PREALLOCATION_ADMITTED iteration='; Count=4},
    @{Pattern='^R240_GPU_FENCE_COMPLETED iteration='; Count=4},
    @{Pattern='^R240_GPU_READBACK_EXACT iteration='; Count=4},
    @{Pattern='^R240_GPU_RESOURCE_OWNERS_RELEASED iteration='; Count=4},
    @{Pattern='^R240_DXGI_SAME_PROCESS '; Count=18}
)) {
    if (@($lines | Where-Object { $_ -cmatch $case.Pattern }).Count -ne $case.Count) {
        throw 'R297_GPU_EVENT_COUNT_MISMATCH'
    }
}

$priorLog = [Environment]::GetEnvironmentVariable('NEPTUNE_R256_GPU_LOG', 'Process')
$priorTarget = [Environment]::GetEnvironmentVariable('CARGO_TARGET_DIR', 'Process')
try {
    $env:NEPTUNE_R256_GPU_LOG = $evidence
    Remove-Item Env:CARGO_TARGET_DIR -ErrorAction SilentlyContinue
    Push-Location -LiteralPath $root
    try {
        $previousErrorAction = $ErrorActionPreference
        try {
            # Windows PowerShell 5.1 promotes redirected native stderr to
            # NativeCommandError under Stop even when cargo exits zero.
            # Exit status, not informational stderr, is the authority.
            $ErrorActionPreference = 'Continue'
            $results = @(& cargo test --workspace --locked --offline --jobs 2 --test r256_gpu_fence_trace owner_real_gpu_receipt_replays_r235_ledger -- --ignored --exact --nocapture --test-threads=1 2>&1)
            $cargoExit = $LASTEXITCODE
        } finally {
            $ErrorActionPreference = $previousErrorAction
        }
        if ($cargoExit -ne 0) {
            $results | ForEach-Object { Write-Output $_ }
            throw 'R297_R235_REPLAY_FAILED'
        }
        if (@($results | Where-Object {
            $_ -cmatch 'R256_R235_OWNER_GPU_EVENT_LEDGER_PASS jobs=4 high_water=196608 bytes=16384'
        }).Count -ne 1 -or @($results | Where-Object {
            $_ -cmatch '^test result: ok\. 1 passed; 0 failed;'
        }).Count -ne 1) { throw 'R297_R235_WITNESS_MISSING' }
    } finally { Pop-Location }
} finally {
    if ($null -eq $priorLog) { Remove-Item Env:NEPTUNE_R256_GPU_LOG -ErrorAction SilentlyContinue }
    else { $env:NEPTUNE_R256_GPU_LOG = $priorLog }
    if ($null -eq $priorTarget) { Remove-Item Env:CARGO_TARGET_DIR -ErrorAction SilentlyContinue }
    else { $env:CARGO_TARGET_DIR = $priorTarget }
}
if ((Get-FileHash -LiteralPath $evidence -Algorithm SHA256).Hash.ToUpperInvariant() -cne $actualHash) {
    throw 'R297_TRACE_CHANGED'
}
if ((@(& git -C $root rev-parse HEAD))[0] -cne $head[0] -or
    @(& git -C $root status --porcelain=v1).Count -ne 0) {
    throw 'R297_SOURCE_CHANGED'
}
Write-Output ('R297_PINNED_SOURCE=' + $head[0])
Write-Output ('R297_TRACE_SHA256=' + $actualHash)
Write-Output ('R297_TRACE_BYTES=' + $log.Length)
Write-Output 'R297_OWNER_GPU_LEDGER_REPLAY_PASS jobs=4 high_water=196608 gpu_copy_bytes=16384'
Write-Output 'R297_SOURCE_CLEAN_PASS'
