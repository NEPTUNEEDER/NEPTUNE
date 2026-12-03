# R302 synthetic negatives for title warning-only classification.
# No game launch, process control, proprietary data or network.
[CmdletBinding()]
param([string]$RepoRoot = (Join-Path $PSScriptRoot '..'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath($RepoRoot)
$audit = Join-Path $root 'tools\r302-title-warning-audit.ps1'
if (-not (Test-Path -LiteralPath $audit -PathType Leaf)) { throw 'R302_IMPLEMENTATION_MISSING' }
$testRoot = Join-Path ([IO.Path]::GetTempPath()) ('neptune-r302-warnings-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testRoot -ErrorAction Stop | Out-Null
$utf8 = New-Object System.Text.UTF8Encoding($false, $true)
function Write-Synthetic([string]$Name, [string]$Text) {
    $path = Join-Path $testRoot $Name
    [IO.File]::WriteAllText($path, $Text, $utf8)
    return $path
}
function Get-Digest([string]$Path) { return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash }
function MustReject([string]$Case, [string]$Path, [string]$Digest, [string]$Expected) {
    try {
        $null = @(& $audit -LogPath $Path -ExpectedLogSha256 $Digest)
        throw ('R302_FALSE_ACCEPT ' + $Case)
    } catch {
        if ($_.Exception.Message -cne $Expected) {
            throw ('R302_WRONG_REJECTION ' + $Case + ': ' + $_.Exception.Message)
        }
    }
    Write-Output ('R302_NEGATIVE_PASS ' + $Case)
}
try {
    $e = [char]27
    $gpuA = ($e.ToString() + '[2m2026-12-03T00:00:00.100Z' + $e + '[0m WARN victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline slot=0x218 calls=1')
    $gpuB = '2026-12-03T00:00:00.200Z WARN victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline slot=0x1c8 calls=1'
    $bcp = '2026-12-03T00:00:02.100Z WARN victory_hle::modules::dstorage: dstorage: BCPack requests fail: BCPack tables not bundled'
    $fixture = ($gpuA, $gpuB, $bcp) -join [Environment]::NewLine
    $good = Write-Synthetic 'positive.txt' ($fixture + [Environment]::NewLine)
    $digest = Get-Digest $good
    $observed = @(& $audit -LogPath $good -ExpectedLogSha256 $digest)
    if ($observed -cnotcontains 'R302_PIPELINE_SLOT_0218_WARNINGS=1' -or
        $observed -cnotcontains 'R302_PIPELINE_SLOT_01C8_WARNINGS=1' -or
        $observed -cnotcontains 'R302_BCPACK_WARNINGS=1' -or
        $observed -cnotcontains 'R302_FIRST_PIPELINE_TO_BCPACK_MS=2000' -or
        $observed -cnotcontains 'R302_BLACK_FRAME_CAUSE=UNKNOWN' -or
        $observed -cnotcontains 'R302_WARNINGS_AUDIT_PASS') {
        throw ('R302_POSITIVE_DIFFERENCE ' + ($observed -join '|'))
    }
    Write-Output 'R302_SYNTHETIC_POSITIVE_PASS'
    MustReject 'digest' $good ('0' * 64) 'R302_LOG_SHA_MISMATCH'
    MustReject 'missing' (Join-Path $testRoot 'absent.txt') $digest 'R302_LOG_NOT_FOUND'
    $empty = Write-Synthetic 'empty.txt' ''
    MustReject 'zero' $empty (Get-Digest $empty) 'R302_LOG_SIZE_INVALID'
    $wrongSlot = Write-Synthetic 'wrong-slot.txt' ($fixture -replace 'slot=0x218','slot=0x3f8')
    MustReject 'unknown-slot' $wrongSlot (Get-Digest $wrongSlot) 'R302_UNKNOWN_PIPELINE_SLOT'
    $badTime = Write-Synthetic 'bad-time.txt' ($fixture -replace '2026-12-03T00:00:00.100Z','NOT_A_TIMESTAMP')
    MustReject 'bad-time' $badTime (Get-Digest $badTime) 'R302_TIMESTAMP_INVALID'
    $quiet = Write-Synthetic 'quiet.txt' ('2026-12-03T00:00:00Z INFO harmless' + [Environment]::NewLine)
    MustReject 'no-events' $quiet (Get-Digest $quiet) 'R302_NO_TARGET_WARNINGS'
    $nul = Write-Synthetic 'embedded-nul.txt' ($fixture + [char]0)
    MustReject 'embedded-nul' $nul (Get-Digest $nul) 'R302_LOG_NUL'
    $invalid = Join-Path $testRoot 'invalid-utf8.bin'
    [IO.File]::WriteAllBytes($invalid, [byte[]]@(0xff, 0xfe, 0x80))
    MustReject 'invalid-utf8' $invalid (Get-Digest $invalid) 'R302_LOG_UTF8_INVALID'
    Write-Output 'R302_SYNTHETIC_NEGATIVES_PASS cases=8'
} finally {
    $d = Get-Item -LiteralPath $testRoot -Force
    if ($d.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'R302_TEST_REPARSE_REFUSED' }
    if (@(Get-ChildItem -LiteralPath $testRoot -Recurse -Force -Attributes ReparsePoint).Count -ne 0) { throw 'R302_TEST_LINK_REFUSED' }
    Remove-Item -LiteralPath $testRoot -Recurse -Force -ErrorAction Stop
}
Write-Output 'R302_WARNING_CONTRACT_PASS'
