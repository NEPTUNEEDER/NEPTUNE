# R297 original negative contract for owner-only GPU log replay.
# CI never submits a GPU job or opens a title executable.
[CmdletBinding()]
param([string]$RepoRoot = (Join-Path $PSScriptRoot '..'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = [IO.Path]::GetFullPath($RepoRoot)
$replay = Join-Path $root 'tools\r297-owner-gpu-replay.ps1'
if (-not (Test-Path -LiteralPath $replay -PathType Leaf)) { throw 'R297_REPLAY_SCRIPT_MISSING' }
$expected = @(& git -C $root rev-parse HEAD)
if ($LASTEXITCODE -ne 0 -or $expected.Count -ne 1 -or
    $expected[0] -cnotmatch '^[0-9a-f]{64}$') { throw 'R297_EXPECTED_SHA_MISSING' }

$own = Join-Path ([IO.Path]::GetTempPath()) ('neptune-r297-gpu-negative-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $own -ErrorAction Stop | Out-Null
function MustReject([string]$Case, [string]$Path, [string]$Head, [string]$Hash, [string]$Reason) {
    try {
        & $replay -RepoRoot $root -ExpectedHead $Head -EvidencePath $Path -ExpectedTraceSha256 $Hash
        throw ('R297_NEGATIVE_ACCEPTED ' + $Case)
    } catch {
        if ($_.Exception.Message -cne $Reason) {
            throw ('R297_WRONG_FIRST_DIFFERENCE ' + $Case + ' ' + $_.Exception.Message)
        }
    }
    Write-Output ('R297_REPLAY_NEGATIVE_PASS ' + $Case)
}
try {
    $fake = Join-Path $own 'fake.txt'
    [IO.File]::WriteAllText($fake, ("not a hardware witness" + [Environment]::NewLine), (New-Object Text.UTF8Encoding($false)))
    $digest = (Get-FileHash -LiteralPath $fake -Algorithm SHA256).Hash
    MustReject 'digest' $fake $expected[0] ('0' * 64) 'R297_TRACE_DIGEST_MISMATCH'
    MustReject 'head' $fake ('0' * 64) $digest 'R297_SOURCE_HEAD_MISMATCH'
    MustReject 'missing' (Join-Path $own 'missing.txt') $expected[0] $digest 'R297_EVIDENCE_MISSING'
    MustReject 'repository-path' (Join-Path $root 'README.md') $expected[0] $digest 'R297_EVIDENCE_INSIDE_REPO'
    MustReject 'fake-physical-witness' $fake $expected[0] $digest 'R297_PHYSICAL_WITNESS_MISSING'
    $empty = Join-Path $own 'empty.txt'
    [IO.File]::WriteAllText($empty, '')
    $emptyHash = (Get-FileHash -LiteralPath $empty -Algorithm SHA256).Hash
    MustReject 'empty' $empty $expected[0] $emptyHash 'R297_LOG_SIZE_INVALID'
} finally {
    $item = Get-Item -LiteralPath $own -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'R297_TEMP_REPARSE_REFUSED' }
    if (@(Get-ChildItem -LiteralPath $own -Recurse -Force -Attributes ReparsePoint).Count -ne 0) {
        throw 'R297_TEMP_LINK_REFUSED'
    }
    Remove-Item -LiteralPath $own -Recurse -Force -ErrorAction Stop
}
Write-Output 'R297_GPU_REPLAY_NEGATIVES_PASS cases=6'
