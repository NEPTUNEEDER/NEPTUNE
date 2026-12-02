# SPDX-License-Identifier: CC0-1.0
# R271: original source-only DXIL precompile with content-addressed, bounded cache.
# This caches one HLSL -> DXIL compile. It is NOT GPU PSO serialization or title shader translation.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ShaderPath,
    [string]$CacheRoot = (Join-Path ([IO.Path]::GetTempPath()) 'neptune-r271-dxil-cache')
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$maxBytes = 1048576
$shader = [IO.Path]::GetFullPath($ShaderPath)
if (-not (Test-Path -LiteralPath $shader -PathType Leaf)) { throw 'R271_SOURCE_NOT_FOUND' }
$sourceInfo = Get-Item -LiteralPath $shader
if ($sourceInfo.Length -lt 1 -or $sourceInfo.Length -gt $maxBytes) { throw 'R271_SOURCE_SIZE_REJECTED' }
if (($sourceInfo.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw 'R271_SOURCE_REPARSE_REJECTED' }

# Only create cache artifacts under the owner TEMP directory. Nothing under GAME or ref.
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
$cache = [IO.Path]::GetFullPath($CacheRoot).TrimEnd('\')
if (-not $cache.StartsWith($tempRoot + '\', [StringComparison]::OrdinalIgnoreCase)) {
    throw 'R271_CACHE_OUTSIDE_TEMP_REJECTED'
}
$cursor = $cache
while ($cursor.Length -ge $tempRoot.Length) {
    if (Test-Path -LiteralPath $cursor) {
        $item = Get-Item -LiteralPath $cursor -Force
        if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw 'R271_CACHE_REPARSE_REJECTED'
        }
    }
    if ($cursor -ieq $tempRoot) { break }
    $parent = Split-Path -Path $cursor -Parent
    if (-not $parent -or $parent -eq $cursor) { throw 'R271_CACHE_PARENT_REJECTED' }
    $cursor = $parent
}

$dxcRoot = 'C:\Program Files (x86)\Windows Kits\10\bin'
if (-not (Test-Path -LiteralPath $dxcRoot -PathType Container)) { throw 'R271_WINDOWS_SDK_DXC_MISSING' }
$dxc = Get-ChildItem -LiteralPath $dxcRoot -Recurse -Filter dxc.exe -ErrorAction Stop |
    Where-Object { $_.FullName -match '\\x64\\dxc\.exe$' } |
    Sort-Object FullName -Descending | Select-Object -First 1
if (-not $dxc) { throw 'R271_WINDOWS_SDK_DXC_MISSING' }
# R272: source-only keying cannot account for HLSL preprocessor includes.
# Reject all '#' bytes, even in comments, rather than risk stale dependency
# reuse. This bounded contract deliberately supports no preprocessor input.
$sourceBytes = [IO.File]::ReadAllBytes($shader)
if ($sourceBytes.Length -lt 1 -or $sourceBytes.Length -gt $maxBytes) {
    throw 'R272_SOURCE_SIZE_CHANGED_REJECTED'
}
if ([Array]::IndexOf($sourceBytes, [byte]35) -ge 0) {
    throw 'R272_UNTRACKED_PREPROCESSOR_REJECTED'
}
$sourceSha = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($sourceBytes))
$compilerSha = (Get-FileHash -LiteralPath $dxc.FullName -Algorithm SHA256).Hash
$keyText = 'NEPTUNE-R271-v1|cs_6_0|main|' + $sourceSha + '|' + $compilerSha
$keyBytes = [Text.Encoding]::ASCII.GetBytes($keyText)
$key = [BitConverter]::ToString([Security.Cryptography.SHA256]::HashData($keyBytes)).Replace('-', '').ToLowerInvariant()
New-Item -ItemType Directory -Force -Path $cache -ErrorAction Stop | Out-Null
$artifact = Join-Path $cache ($key + '.dxil')
$manifest = Join-Path $cache ($key + '.sha256')

function Test-DxilCache([string]$Path, [string]$DigestPath) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf) -or
        -not (Test-Path -LiteralPath $DigestPath -PathType Leaf)) { return $false }
    foreach ($p in @($Path,$DigestPath)) {
        if (((Get-Item -LiteralPath $p).Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw 'R271_CACHE_FILE_REPARSE_REJECTED'
        }
    }
    $item = Get-Item -LiteralPath $Path
    if ($item.Length -lt 32 -or $item.Length -gt 1048576) { return $false }
    $record = [IO.File]::ReadAllText($DigestPath).Trim()
    if ($record -cnotmatch '^[0-9A-Fa-f]{64}$') { return $false }
    $stream = [IO.File]::OpenRead($Path)
    try {
        # DXBC container size is a 32-bit little-endian field at byte 24.
        # An attacker can forge the adjacent .sha256 manifest and retain DXBC
        # magic while corrupting this field. Reject before cache admission.
        $header = [byte[]]::new(32)
        if ($stream.Read($header, 0, $header.Length) -ne $header.Length -or
            [Text.Encoding]::ASCII.GetString($header, 0, 4) -cne 'DXBC') { return $false }
        $declaredSize = [BitConverter]::ToUInt32($header, 24)
        $partCount = [BitConverter]::ToUInt32($header, 28)
        if ($declaredSize -ne [uint32]$item.Length -or $partCount -eq 0 -or
            $partCount -gt 128 -or (32 + [uint64]$partCount * 4) -gt [uint64]$item.Length) {
            return $false
        }
        # R284: a bounded table is not enough. Every part offset must point
        # to a readable part header whose declared payload fits in the file.
        $offsetBytes = [byte[]]::new([int]$partCount * 4)
        if ($stream.Read($offsetBytes, 0, $offsetBytes.Length) -ne $offsetBytes.Length) {
            return $false
        }
        $tableEnd = 32 + [uint64]$offsetBytes.Length
        $partHeader = [byte[]]::new(8)
        # R285: fixed-size bounds, not a second copy of the container.
        # A part includes its eight-byte header and its payload. No byte
        # may belong to two parts, including duplicate part-table offsets.
        $partStart = [uint64[]]::new([int]$partCount)
        $partEnd = [uint64[]]::new([int]$partCount)
        for ($i = 0; $i -lt [int]$partCount; $i++) {
            $partOffset = [BitConverter]::ToUInt32($offsetBytes, $i * 4)
            if ([uint64]$partOffset -lt $tableEnd -or
                ([uint64]$partOffset + 8) -gt [uint64]$item.Length) { return $false }
            $stream.Position = [long]$partOffset
            if ($stream.Read($partHeader, 0, $partHeader.Length) -ne $partHeader.Length) {
                return $false
            }
            $partLength = [BitConverter]::ToUInt32($partHeader, 4)
            $end = [uint64]$partOffset + 8 + [uint64]$partLength
            if ($end -gt [uint64]$item.Length) { return $false }
            for ($j = 0; $j -lt $i; $j++) {
                if ([uint64]$partOffset -lt $partEnd[$j] -and $partStart[$j] -lt $end) {
                    return $false
                }
            }
            $partStart[$i] = [uint64]$partOffset
            $partEnd[$i] = $end
        }
    } finally { $stream.Dispose() }
    return ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ceq $record.ToUpperInvariant())
}

$hasAny = (Test-Path -LiteralPath $artifact) -or (Test-Path -LiteralPath $manifest)
if (Test-DxilCache $artifact $manifest) {
    Write-Output 'R271_DXIL_PRECOMPILE_HIT_PASS'
} else {
    $stage = Join-Path $cache ($key + '.' + [Guid]::NewGuid().ToString('N') + '.part')
    $digestStage = $stage + '.sha256'
    try {
        & $dxc.FullName -T cs_6_0 -E main -Fo $stage $shader 2>&1 | ForEach-Object { Write-Output ('R271_DXC ' + $_.ToString()) }
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $stage -PathType Leaf)) {
            throw 'R271_DXC_COMPILE_FAILED'
        }
        if ((Get-FileHash -LiteralPath $shader -Algorithm SHA256).Hash -cne $sourceSha) {
            throw 'R272_SOURCE_CHANGED_DURING_COMPILE'
        }
        $compiled = Get-Item -LiteralPath $stage
        if ($compiled.Length -lt 32 -or $compiled.Length -gt $maxBytes) { throw 'R271_DXIL_OUTPUT_SIZE_REJECTED' }
        $bytes = [IO.File]::ReadAllBytes($stage)
        if ([Text.Encoding]::ASCII.GetString($bytes,0,4) -cne 'DXBC') { throw 'R271_DXIL_MAGIC_REJECTED' }
        $sha = (Get-FileHash -LiteralPath $stage -Algorithm SHA256).Hash
        [IO.File]::WriteAllText($digestStage, $sha + [Environment]::NewLine, [Text.Encoding]::ASCII)
        [IO.File]::Move($stage, $artifact, $true)
        [IO.File]::Move($digestStage, $manifest, $true)
    } finally {
        foreach ($p in @($stage,$digestStage)) {
            if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force }
        }
    }
    if (-not (Test-DxilCache $artifact $manifest)) { throw 'R271_DXIL_POSTWRITE_VERIFY_FAILED' }
    if ($hasAny) { Write-Output 'R271_DXIL_PRECOMPILE_REPAIRED_PASS' }
    else { Write-Output 'R271_DXIL_PRECOMPILE_MISS_PASS' }
}
Write-Output ('R271_DXIL_SHA256=' + (Get-FileHash -LiteralPath $artifact -Algorithm SHA256).Hash)
Write-Output ('R271_DXIL_PATH=' + $artifact)
