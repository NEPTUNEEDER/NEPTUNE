# R313 exact same-run shader target vs presented image regression gate
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$impl=Join-Path (Split-Path -Parent $PSScriptRoot) 'tools/r313-stage-final-contrast.ps1'
if(-not (Test-Path -LiteralPath $impl -PathType Leaf)){throw 'R313_RED_IMPLEMENTATION_MISSING'}
$lines=@(& (Join-Path $PSHOME 'powershell.exe') -NoLogo -NoProfile -NonInteractive -File $impl -SelfTest)
if($LASTEXITCODE -ne 0 -or
   $lines -cnotcontains 'R313_SYNTHETIC_POSITIVES_PASS cases=1' -or
   $lines -cnotcontains 'R313_SYNTHETIC_NEGATIVES_PASS cases=6' -or
   $lines -cnotcontains 'R313_OWNED_SCRATCH_CLEANED'){
    throw ('R313_SELFTEST_FAILED exit='+$LASTEXITCODE+' output='+($lines -join '|'))
}
$lines
Write-Output 'R313_SYNTHETIC_NATIVE_CI_PASS'
