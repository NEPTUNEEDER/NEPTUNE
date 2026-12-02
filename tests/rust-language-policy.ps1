# Verify GitHub Linguist presentation attributes. Does not alter source languages.
[CmdletBinding()]
param([string]$RepoRoot = (Join-Path $PSScriptRoot '..'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath($RepoRoot)
$attrsPath = Join-Path $root '.gitattributes'
if (-not (Test-Path -LiteralPath $attrsPath -PathType Leaf)) {
    throw 'RUST_ONLY_LINGUIST_ATTRIBUTES_MISSING'
}
$lf = [string][char]10
$raw = [IO.File]::ReadAllText($attrsPath).Replace(([string][char]13 + $lf), $lf)

function Assert-RustOnlyPolicy([string]$Text) {
    $lines = @($Text.Split([char]10) | ForEach-Object { $_.Trim() })
    $deny = '* -linguist-detectable'
    $allow = '*.rs linguist-detectable'
    if (@($lines | Where-Object { $_ -ceq $deny }).Count -ne 1 -or
        @($lines | Where-Object { $_ -ceq $allow }).Count -ne 1) {
        throw 'RUST_ONLY_LINGUIST_POLICY_MISSING'
    }
    if ([Array]::IndexOf($lines, $deny) -ge [Array]::IndexOf($lines, $allow)) {
        throw 'RUST_ONLY_LINGUIST_OVERRIDE_ORDER_WRONG'
    }
}

Assert-RustOnlyPolicy $raw

# Three independent negative mutations; no protected repo files touched.
$mutants = @(
    $raw.Replace(('* -linguist-detectable' + $lf), ''),
    $raw.Replace(('*.rs linguist-detectable' + $lf), ''),
    $raw.Replace(('* -linguist-detectable' + $lf + '*.rs linguist-detectable'),
                 ('*.rs linguist-detectable' + $lf + '* -linguist-detectable'))
)
for ($i = 0; $i -lt $mutants.Count; $i++) {
    if ($mutants[$i] -ceq $raw) { throw ('RUST_ONLY_MUTANT_NOT_APPLIED case=' + $i) }
    $rejected = $false
    try { Assert-RustOnlyPolicy $mutants[$i] } catch { $rejected = $true }
    if (-not $rejected) { throw ('RUST_ONLY_MUTANT_ACCEPTED case=' + $i) }
}
Write-Output 'RUST_ONLY_LINGUIST_NEGATIVES_PASS cases=3'

# Git resolves actual attribute precedence, including future/untracked paths.
foreach ($case in @(
    @('src/lib.rs', 'set'),
    @('tests/dxgi_admission.rs', 'set'),
    @('tests/source-policy.ps1', 'unset'),
    @('tests/r240-d3d12-lifetime.cpp', 'unset'),
    @('tests/r222-native-dll.c', 'unset'),
    @('future/new-header.h', 'unset'),
    @('future/other-tool.py', 'unset'),
    @('README.md', 'unset')
)) {
    $file = [string]$case[0]
    $want = [string]$case[1]
    $actual = @(& git.exe -C $root check-attr linguist-detectable -- $file)
    if ($LASTEXITCODE -ne 0 -or $actual.Count -ne 1) {
        throw ('RUST_ONLY_GIT_ATTRIBUTE_QUERY_FAILED ' + $file)
    }
    if ($actual[0] -cne ($file + ': linguist-detectable: ' + $want)) {
        throw ('RUST_ONLY_FIRST_DIFFERENCE path=' + $file + ' actual=' + $actual[0])
    }
}
Write-Output 'RUST_ONLY_GIT_ATTRIBUTES_PASS rust=set non_rust=unset'
Write-Output 'RUST_ONLY_PRESENTATION_POLICY_PASS'
