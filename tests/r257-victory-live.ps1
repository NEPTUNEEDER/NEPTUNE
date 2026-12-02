# R257 RED/GREEN contract for the external, read-only ReVIctory observer.
# Pure synthetic inputs. No game files, GPU process or title data.
[CmdletBinding()]
param([string]$RepoRoot = (Join-Path $PSScriptRoot '..'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script = Join-Path ([IO.Path]::GetFullPath($RepoRoot)) 'tools\r257-victory-live.ps1'
if (-not (Test-Path -LiteralPath $script -PathType Leaf)) {
    throw 'R257_OBSERVER_IMPLEMENTATION_MISSING'
}
$out = @(& $script -SelfTest)
if ($LASTEXITCODE -ne 0) { throw 'R257_OBSERVER_SELFTEST_CHILD_NONZERO' }
$required = @(
    'R257_OVERLAY_PARSE_VALID_PASS'
    'R257_OVERLAY_REJECT_MALFORMED_PASS'
    'R257_OVERLAY_REJECT_OVERFLOW_PASS'
    'R257_NEAREST_RANK_PASS'
    'R257_SELFTEST_PASS'
)
foreach ($marker in $required) {
    if (@($out | Where-Object { $_ -ceq $marker }).Count -ne 1) {
        throw ('R257_OBSERVER_WITNESS_MISSING ' + $marker)
    }
}
Write-Output 'R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5'
