# SPDX-License-Identifier: CC0-1.0
# R271 independent negative controls for one original synthetic compute shader.
[CmdletBinding()]
param([string]$RepoRoot = (Join-Path $PSScriptRoot '..'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$root = [IO.Path]::GetFullPath($RepoRoot)
$compiler = Join-Path $root 'scripts\precompile-dxil.ps1'
$shader = Join-Path $root 'tests\r259-dxil-compute.hlsl'
$scratch = Join-Path ([IO.Path]::GetTempPath()) ('neptune-r271-tests-' + [Guid]::NewGuid().ToString('N'))
$cache = Join-Path $scratch 'cache'
New-Item -ItemType Directory -Path $scratch -ErrorAction Stop | Out-Null
try {
    $source = Join-Path $scratch 'source.hlsl'
    Copy-Item -LiteralPath $shader -Destination $source -ErrorAction Stop
    # PowerShell 5.1 emits native stderr as ErrorRecords. Expected DXC
    # failures must be observed, not promoted to terminating parent errors.
    function Invoke-ExpectedFailure([string]$inputShader, [string]$cacheRoot) {
        $previousAction = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            $recorded = @(& pwsh -NoProfile -NonInteractive -File $compiler -ShaderPath $inputShader -CacheRoot $cacheRoot 2>&1 |
                ForEach-Object { $_.ToString() })
            $exitCode = $LASTEXITCODE
        } finally {
            $ErrorActionPreference = $previousAction
        }
        return [pscustomobject]@{ Lines = $recorded; ExitCode = $exitCode }
    }
    function Compile([string]$inputShader) {
        $lines = @(& pwsh -NoProfile -NonInteractive -File $compiler -ShaderPath $inputShader -CacheRoot $cache 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0) { throw ('R271_PREWARM_COMMAND_FAILED ' + ($lines -join ' | ')) }
        $paths = @($lines | Where-Object { $_.StartsWith('R271_DXIL_PATH=') })
        if ($paths.Count -ne 1) { throw 'R271_MISSING_CACHE_OUTPUT_PATH' }
        $artifact = $paths[0].Substring('R271_DXIL_PATH='.Length)
        if (-not (Test-Path -LiteralPath $artifact -PathType Leaf)) { throw 'R271_CACHE_OUTPUT_NOT_FOUND' }
        return @{ Output=$lines; Path=$artifact; Hash=(Get-FileHash -LiteralPath $artifact -Algorithm SHA256).Hash }
    }
    $first = Compile $source
    if ($first.Output -cnotcontains 'R271_DXIL_PRECOMPILE_MISS_PASS') { throw 'R271_MISS_NOT_OBSERVED' }
    # Force a known timestamp. A disguised rebuild may yield identical SHA256
    # but changes the artifact's last-write time. A real cache hit does not.
    $sentinelUtc = [DateTime]::SpecifyKind([DateTime]'2003-01-02T03:04:05', [DateTimeKind]::Utc)
    [IO.File]::SetLastWriteTimeUtc($first.Path, $sentinelUtc)
    $second = Compile $source
    if ($second.Output -cnotcontains 'R271_DXIL_PRECOMPILE_HIT_PASS' -or $second.Hash -cne $first.Hash -or $second.Path -cne $first.Path) {
        throw 'R271_REUSE_OR_HASH_DIVERGENCE'
    }
    if ([IO.File]::GetLastWriteTimeUtc($second.Path) -ne $sentinelUtc) {
        throw 'R271_HIT_REWROTE_CACHE_OBJECT'
    }
    Write-Output 'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'
    Write-Output 'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'

    # Attack cache bytes while leaving the claimed digest untouched.
    [IO.File]::WriteAllBytes($second.Path, [byte[]](0..31))
    $rebuild = Compile $source
    if ($rebuild.Output -cnotcontains 'R271_DXIL_PRECOMPILE_REPAIRED_PASS' -or $rebuild.Hash -cne $first.Hash) {
        throw 'R271_CORRUPT_CACHE_NOT_REBUILT'
    }
    # The digest file must also be checked; a stale digest cannot admit bytes.
    $manifest = [IO.Path]::ChangeExtension($rebuild.Path, '.sha256')
    [IO.File]::WriteAllText($manifest, ('0' * 64) + [Environment]::NewLine, [Text.Encoding]::ASCII)
    $fixedManifest = Compile $source
    if ($fixedManifest.Output -cnotcontains 'R271_DXIL_PRECOMPILE_REPAIRED_PASS' -or
        $fixedManifest.Hash -cne $first.Hash) { throw 'R271_CORRUPT_MANIFEST_NOT_REBUILT' }

    # A matching artifact digest does not prove the artifact is executable
    # DXIL. Recompute the claimed digest over a deliberately bad DXBC magic.
    # This is an original synthetic cache fixture, never title shader bytes.
    $forgedBytes = [IO.File]::ReadAllBytes($fixedManifest.Path)
    [Array]::Copy([Text.Encoding]::ASCII.GetBytes('FAKE'), $forgedBytes, 4)
    [IO.File]::WriteAllBytes($fixedManifest.Path, $forgedBytes)
    $forgedDigest = (Get-FileHash -LiteralPath $fixedManifest.Path -Algorithm SHA256).Hash
    [IO.File]::WriteAllText($manifest, $forgedDigest + [Environment]::NewLine, [Text.Encoding]::ASCII)
    $magicRebuild = Compile $source
    if ($magicRebuild.Output -cnotcontains 'R271_DXIL_PRECOMPILE_REPAIRED_PASS' -or
        $magicRebuild.Hash -cne $first.Hash) {
        throw 'R279_FORGED_DXIL_MAGIC_ACCEPTED'
    }
    Write-Output 'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'

    # R280: matching checksum and intact DXBC magic cannot admit a forged
    # container-size field. This synthetic cache object is never game data.
    $spoofBytes = [IO.File]::ReadAllBytes($magicRebuild.Path)
    if ($spoofBytes.Length -lt 36) { throw 'R280_DXBC_HEADER_TOO_SHORT' }
    [BitConverter]::GetBytes([uint32]($spoofBytes.Length + 4096)).CopyTo($spoofBytes, 24)
    [IO.File]::WriteAllBytes($magicRebuild.Path, $spoofBytes)
    $spoofDigest = (Get-FileHash -LiteralPath $magicRebuild.Path -Algorithm SHA256).Hash
    [IO.File]::WriteAllText($manifest, $spoofDigest + [Environment]::NewLine, [Text.Encoding]::ASCII)
    $sizeRebuild = Compile $source
    if ($sizeRebuild.Output -cnotcontains 'R271_DXIL_PRECOMPILE_REPAIRED_PASS' -or
        $sizeRebuild.Hash -cne $first.Hash) {
        throw 'R280_DXBC_CONTAINER_SIZE_FORGED_ACCEPTED'
    }
    Write-Output 'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'

    # R284: matching digest, magic, size and table count still admit
    # a part header offset beyond the container's readable bytes.
    $offsetBytes = [IO.File]::ReadAllBytes($sizeRebuild.Path)
    if ($offsetBytes.Length -lt 40) { throw 'R284_DXBC_PART_TABLE_MISSING' }
    $firstOffset = [BitConverter]::ToUInt32($offsetBytes, 32)
    if (([uint64]$firstOffset + 8) -gt [uint64]$offsetBytes.Length) {
        throw 'R284_BASELINE_PART_OFFSET_INVALID'
    }
    [BitConverter]::GetBytes([uint32]($offsetBytes.Length - 4)).CopyTo($offsetBytes, 32)
    [IO.File]::WriteAllBytes($sizeRebuild.Path, $offsetBytes)
    $digest = (Get-FileHash -LiteralPath $sizeRebuild.Path -Algorithm SHA256).Hash
    [IO.File]::WriteAllText($manifest, $digest + [Environment]::NewLine, [Text.Encoding]::ASCII)
    $offsetRebuild = Compile $source
    if ($offsetRebuild.Output -cnotcontains 'R271_DXIL_PRECOMPILE_REPAIRED_PASS' -or
        $offsetRebuild.Hash -cne $first.Hash) {
        throw 'R284_DXBC_PART_OFFSET_FORGED_ACCEPTED'
    }

    # A valid offset with an oversized part payload must also be rejected.
    $lengthBytes = [IO.File]::ReadAllBytes($offsetRebuild.Path)
    $firstOffset = [BitConverter]::ToUInt32($lengthBytes, 32)
    [BitConverter]::GetBytes([uint32]$lengthBytes.Length).CopyTo($lengthBytes, [int]$firstOffset + 4)
    [IO.File]::WriteAllBytes($offsetRebuild.Path, $lengthBytes)
    $digest = (Get-FileHash -LiteralPath $offsetRebuild.Path -Algorithm SHA256).Hash
    [IO.File]::WriteAllText($manifest, $digest + [Environment]::NewLine, [Text.Encoding]::ASCII)
    $lengthRebuild = Compile $source
    if ($lengthRebuild.Output -cnotcontains 'R271_DXIL_PRECOMPILE_REPAIRED_PASS' -or
        $lengthRebuild.Hash -cne $first.Hash) {
        throw 'R284_DXBC_PART_LENGTH_FORGED_ACCEPTED'
    }
    Write-Output 'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'

    # R285: matching digest, bounds and count must not admit two table
    # entries pointing at the same physical part.
    $duplicateBytes = [IO.File]::ReadAllBytes($lengthRebuild.Path)
    if ([BitConverter]::ToUInt32($duplicateBytes, 28) -lt 2) {
        throw 'R285_DXBC_TWO_PARTS_REQUIRED'
    }
    $firstOffset = [BitConverter]::ToUInt32($duplicateBytes, 32)
    [BitConverter]::GetBytes([uint32]$firstOffset).CopyTo($duplicateBytes, 36)
    [IO.File]::WriteAllBytes($lengthRebuild.Path, $duplicateBytes)
    $digest = (Get-FileHash -LiteralPath $lengthRebuild.Path -Algorithm SHA256).Hash
    [IO.File]::WriteAllText($manifest, $digest + [Environment]::NewLine, [Text.Encoding]::ASCII)
    $duplicateRebuild = Compile $source
    if ($duplicateRebuild.Output -cnotcontains 'R271_DXIL_PRECOMPILE_REPAIRED_PASS' -or
        $duplicateRebuild.Hash -cne $first.Hash) {
        throw 'R285_DXBC_DUPLICATE_PART_ACCEPTED'
    }

    # A second valid in-range header embedded inside the first part payload
    # must not alias its byte range. Both sizes fit the physical container.
    $overlapBytes = [IO.File]::ReadAllBytes($duplicateRebuild.Path)
    $firstOffset = [BitConverter]::ToUInt32($overlapBytes, 32)
    $firstLength = [BitConverter]::ToUInt32($overlapBytes, [int]$firstOffset + 4)
    if ($firstLength -lt 8 -or ([uint64]$firstOffset + 16) -gt [uint64]$overlapBytes.Length) {
        throw 'R285_BASELINE_PART_PAYLOAD_TOO_SHORT'
    }
    $innerOffset = [int]$firstOffset + 8
    [Text.Encoding]::ASCII.GetBytes('OVLP').CopyTo($overlapBytes, $innerOffset)
    [BitConverter]::GetBytes([uint32]0).CopyTo($overlapBytes, $innerOffset + 4)
    [BitConverter]::GetBytes([uint32]$innerOffset).CopyTo($overlapBytes, 36)
    [IO.File]::WriteAllBytes($duplicateRebuild.Path, $overlapBytes)
    $digest = (Get-FileHash -LiteralPath $duplicateRebuild.Path -Algorithm SHA256).Hash
    [IO.File]::WriteAllText($manifest, $digest + [Environment]::NewLine, [Text.Encoding]::ASCII)
    $overlapRebuild = Compile $source
    if ($overlapRebuild.Output -cnotcontains 'R271_DXIL_PRECOMPILE_REPAIRED_PASS' -or
        $overlapRebuild.Hash -cne $first.Hash) {
        throw 'R285_DXBC_OVERLAPPING_PART_ACCEPTED'
    }
    Write-Output 'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'

    # Source mutation must create a fresh key, not reuse unrelated compiled bytes.
    Add-Content -LiteralPath $source -Value '// R271 independent comment mutation'
    $changed = Compile $source
    if ($changed.Output -cnotcontains 'R271_DXIL_PRECOMPILE_MISS_PASS' -or $changed.Path -ceq $first.Path) {
        throw 'R271_SOURCE_MUTATION_CACHE_COLLISION'
    }
    Write-Output 'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'

    $invalid = Join-Path $scratch 'bad.hlsl'
    [IO.File]::WriteAllText($invalid, 'this cannot compile as HLSL', [Text.Encoding]::ASCII)
    $beforeCount = @(Get-ChildItem -LiteralPath $cache -Filter '*.dxil' -File).Count
    $failure = Invoke-ExpectedFailure $invalid $cache
    $badLines = $failure.Lines
    $badCode = $failure.ExitCode
    if ($badCode -eq 0 -or
        ($badLines -join [Environment]::NewLine) -notmatch 'R271_DXC_COMPILE_FAILED' -or
        @(Get-ChildItem -LiteralPath $cache -Filter '*.dxil' -File).Count -ne $beforeCount) {
        throw 'R271_INVALID_SHADER_ACCEPTED'
    }
    $oversized = Join-Path $scratch 'oversized.hlsl'
    [IO.File]::WriteAllBytes($oversized, (New-Object byte[] (1048577)))
    $failure = Invoke-ExpectedFailure $oversized $cache
    $badLines = $failure.Lines
    $badCode = $failure.ExitCode
    if ($badCode -eq 0 -or ($badLines -join [Environment]::NewLine) -notmatch 'R271_SOURCE_SIZE_REJECTED') {
        throw 'R271_OVERSIZED_SHADER_ACCEPTED'
    }
    $missing = Join-Path $scratch 'absent.hlsl'
    $failure = Invoke-ExpectedFailure $missing $cache
    $badLines = $failure.Lines
    $badCode = $failure.ExitCode
    if ($badCode -eq 0 -or ($badLines -join [Environment]::NewLine) -notmatch 'R271_SOURCE_NOT_FOUND') {
        throw 'R271_MISSING_SOURCE_ACCEPTED'
    }
    $failure = Invoke-ExpectedFailure $source $root
    $badLines = $failure.Lines
    $badCode = $failure.ExitCode
    if ($badCode -eq 0 -or ($badLines -join [Environment]::NewLine) -notmatch 'R271_CACHE_OUTSIDE_TEMP_REJECTED') {
        throw 'R271_OUTSIDE_TEMP_WRITES_ACCEPTED'
    }
    Write-Output 'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'

    # R272: an external HLSL include is not part of the R271 source-only
    # content key. Until include dependencies are hashed, reject directives.
    $includeSource = Join-Path $scratch 'body.hlsl'
    Copy-Item -LiteralPath $shader -Destination $includeSource -ErrorAction Stop
    $wrapper = Join-Path $scratch 'wrapper.hlsl'
    [IO.File]::WriteAllText($wrapper, '#include "body.hlsl"' + [Environment]::NewLine)
    $withMacro = Join-Path $scratch 'macro.hlsl'
    [IO.File]::WriteAllText(
        $withMacro, '#define R272_TEST_MACRO 1' + [Environment]::NewLine +
        [IO.File]::ReadAllText($shader))
    foreach ($blockedSource in @($wrapper, $withMacro)) {
        $countBefore = @(Get-ChildItem -LiteralPath $cache -Filter '*.dxil' -File).Count
        $failure = Invoke-ExpectedFailure $blockedSource $cache
        $lines = $failure.Lines
        $status = $failure.ExitCode
        if ($status -eq 0 -or
            (-not (($lines -join [Environment]::NewLine).Contains('R272_UNTRACKED_PREPROCESSOR_REJECTED'))) -or
            @(Get-ChildItem -LiteralPath $cache -Filter '*.dxil' -File).Count -ne $countBefore) {
            throw ('R272_SOURCE_DIRECTIVE_FAIL_OPEN ' + (Split-Path $blockedSource -Leaf))
        }
    }
    Write-Output 'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'
    Write-Output 'R271_DXIL_PRECOMPILE_TEST_PASS'
} finally {
    if (Test-Path -LiteralPath $scratch) {
        if (@(Get-ChildItem -LiteralPath $scratch -Force -Recurse -Attributes ReparsePoint).Count -ne 0) { throw 'R271_TEST_SCRATCH_REPARSE_REFUSED' }
        Remove-Item -LiteralPath $scratch -Recurse -Force
    }
    Write-Output 'R271_OWNED_TEST_SCRATCH_CLEANED'
}
