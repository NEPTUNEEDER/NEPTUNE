# R309 original test-first native Windows PNG readback classifier
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$tool=Join-Path (Split-Path -Parent $PSScriptRoot) 'tools/r309-capture-pixels.ps1'
if(-not (Test-Path -LiteralPath $tool -PathType Leaf)){throw 'R309_RED_IMPLEMENTATION_MISSING'}
$lines=@(& (Join-Path $PSHOME 'powershell.exe') -NoLogo -NoProfile -NonInteractive -File $tool -SelfTest)
if($LASTEXITCODE -ne 0 -or $lines -cnotcontains 'R309_SYNTHETIC_POSITIVES_PASS cases=2' -or $lines -cnotcontains 'R309_SYNTHETIC_NEGATIVES_PASS cases=5' -or $lines -cnotcontains 'R309_SCRATCH_CLEANED'){
    throw ('R309_SELFTEST_FAILED exit='+$LASTEXITCODE+' output='+($lines -join '|'))
}
$lines
Write-Output 'R309_TESTS_COMPLETE'
