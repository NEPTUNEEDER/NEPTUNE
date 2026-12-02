# R258 RED/GREEN: bounded, read-only Windows Error Reporting signature triage.
# All WER fixtures below are original synthetic text. No game code or dump reads.
[CmdletBinding()]
param([string]$RepoRoot = (Join-Path $PSScriptRoot '..'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$tool = Join-Path ([IO.Path]::GetFullPath($RepoRoot)) 'tools\r258-wer-crash.ps1'
if (-not (Test-Path -LiteralPath $tool -PathType Leaf)) {
    throw 'R258_WER_IMPLEMENTATION_MISSING'
}
$witness = @(& $tool -SelfTest)
if ($LASTEXITCODE -ne 0) { throw 'R258_WER_SELFTEST_CHILD_NONZERO' }
$required = @(
    'R258_WER_PARSE_BEX64_PASS'
    'R258_WER_NO_OFFSET_REJECTED_PASS'
    'R258_WER_DUPLICATE_REJECTED_PASS'
    'R258_WER_UNTRUSTED_IMAGE_REJECTED_PASS'
    'R258_WER_WRONG_EVENT_REJECTED_PASS'
    'R258_WER_LONG_CRITICAL_REJECTED_PASS'
    'R258_WER_GROUPING_PASS'
    'R258_WER_SELFTEST_PASS'
)
foreach ($mark in $required) {
    if (@($witness | Where-Object { $_ -ceq $mark }).Count -ne 1) {
        throw ('R258_WER_WITNESS_MISSING ' + $mark)
    }
}

$root = Join-Path ([IO.Path]::GetTempPath()) ('neptune-r258-wer-' + [Guid]::NewGuid().ToString('N'))
try {
    [void](New-Item -ItemType Directory -Path $root)
    $fixture = @(
        'EventType=BEX64'
        'Sig[0].Name=Application Name'
        'Sig[0].Value=victory_loader-test.exe'
        'Sig[3].Name=Fault Module Name'
        'Sig[3].Value=victory_loader-test.exe'
        'Sig[6].Name=Exception Offset'
        'Sig[6].Value=0000000000027a95'
        'Sig[7].Name=Exception Code'
        'Sig[7].Value=c0000409'
        'Sig[8].Name=Exception Data'
        'Sig[8].Value=0000000000000007'
        # Real WER reports contain unrelated 9 KiB lines. They must not
        # invalidate a bounded report when the Sig fields are well-formed.
        ('UnrelatedDiagnostic=' + ('X' * 8192))
    )
    foreach ($name in @('AppCrash_victory_alpha', 'AppCrash_victory_beta')) {
        $folder = Join-Path $root $name
        [void](New-Item -ItemType Directory -Path $folder)
        [IO.File]::WriteAllLines((Join-Path $folder 'Report.wer'), [string[]]$fixture)
    }
    $invalid = Join-Path $root 'AppCrash_victory_invalid'
    [void](New-Item -ItemType Directory -Path $invalid)
    [IO.File]::WriteAllLines((Join-Path $invalid 'Report.wer'),
        [string[]]@('EventType=BEX64', 'Sig[0].Name=Application Name',
            'Sig[0].Value=victory_loader-test.exe'))
    $out = @(& $tool -ReportRoot $root -MaxReports 4)
    if ($LASTEXITCODE -ne 0) { throw 'R258_SYNTHETIC_WER_SCAN_FAILED' }
    foreach ($mark in @(
        'R258_VALID_REPORTS=2'
        'R258_REJECTED_REPORTS=1'
        'R258_SIGNATURE count=2 app=victory_loader-test.exe module=victory_loader-test.exe code=c0000409 offset=0000000000027a95 data=0000000000000007'
        'R258_READONLY_REPORT_SCAN_PASS'
    )) {
        if (@($out | Where-Object { $_ -ceq $mark }).Count -ne 1) {
            throw ('R258_SCAN_WITNESS_MISSING ' + $mark)
        }
    }
    if (($out -join "\n") -match [regex]::Escape($root)) {
        throw 'R258_PRIVATE_PATH_LEAK'
    }
    Write-Output 'R258_WER_TEMP_SCAN_PASS'
}
finally {
    if (Test-Path -LiteralPath $root) {
        Remove-Item -LiteralPath $root -Recurse -Force
    }
}
Write-Output 'R258_NATIVE_WER_CONTRACT_PASS cases=9'
