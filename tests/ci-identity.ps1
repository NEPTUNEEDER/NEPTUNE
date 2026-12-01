# R214 source identity and negative controls
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidatePattern('^(?:[0-9a-fA-F]{40}|[0-9a-fA-F]{64})$')][string]$ExpectedCommit,
    [Parameter(Mandatory = $true)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$ExpectedRustVersion
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
function Assert-Identity {
    param([string]$ActualCommit, [string]$RequestedCommit, [string]$ActualRust, [string]$RequestedRust, [bool]$Dirty)
    if ($ActualCommit -cne $RequestedCommit) { throw 'R214_SOURCE_SHA_MISMATCH' }
    if ($ActualRust -cne $RequestedRust) { throw 'R214_RUST_TOOLCHAIN_MISMATCH' }
    if ($Dirty) { throw 'R214_DIRTY_WORKTREE' }
}
function Require-Rejection {
    param([scriptblock]$Probe, [string]$Expected)
    $observed = $null
    try { & $Probe } catch { $observed = $_.Exception.Message }
    if ($observed -cne $Expected) {
        throw "R214_NEGATIVE_FAILED expected=$Expected observed=$observed"
    }
}
$wrong = if ($ExpectedCommit.StartsWith('0')) { '1' + $ExpectedCommit.Substring(1) } else { '0' + $ExpectedCommit.Substring(1) }
Require-Rejection {
    Assert-Identity $wrong $ExpectedCommit $ExpectedRustVersion $ExpectedRustVersion $false
} 'R214_SOURCE_SHA_MISMATCH'
Require-Rejection {
    Assert-Identity $ExpectedCommit $ExpectedCommit '0.0.0' $ExpectedRustVersion $false
} 'R214_RUST_TOOLCHAIN_MISMATCH'
Require-Rejection {
    Assert-Identity $ExpectedCommit $ExpectedCommit $ExpectedRustVersion $ExpectedRustVersion $true
} 'R214_DIRTY_WORKTREE'
$sha = (& git rev-parse --verify HEAD | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $sha -notmatch '^(?:[a-fA-F0-9]{40}|[a-fA-F0-9]{64})$') { throw 'R214_NO_GIT_HEAD' }
$line = (& rustc --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $line -notmatch '^rustc (\d+\.\d+\.\d+) \(') { throw 'R214_NO_RUSTC' }
$rust = $Matches[1]
& git diff --quiet HEAD --
if ($LASTEXITCODE -ne 0) { throw 'R214_TRACKED_SOURCE_MODIFIED' }
$unknown = @(& git ls-files --others --exclude-standard)
if ($LASTEXITCODE -ne 0) { throw 'R214_UNTRACKED_QUERY_FAILED' }
Assert-Identity $sha $ExpectedCommit $rust $ExpectedRustVersion ($unknown.Count -ne 0)
Write-Output "R214_CI_IDENTITY_PASS sha=$sha rust=$rust negatives=3/3"
