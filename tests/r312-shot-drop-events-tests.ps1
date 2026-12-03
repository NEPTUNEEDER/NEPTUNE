# R312 original bounded GPU pipeline drop event classifier synthetic gate
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$impl=Join-Path (Split-Path -Parent $PSScriptRoot) 'tools/r312-shot-drop-events.ps1'
if(-not (Test-Path -LiteralPath $impl -PathType Leaf)){throw 'R312_RED_IMPLEMENTATION_MISSING'}
$result=@(& (Join-Path $PSHOME 'powershell.exe') -NoLogo -NoProfile -NonInteractive -File $impl -SelfTest)
if($LASTEXITCODE -ne 0 -or
   $result -cnotcontains 'R312_SYNTHETIC_POSITIVES_PASS cases=1' -or
   $result -cnotcontains 'R312_SYNTHETIC_NEGATIVES_PASS cases=5' -or
   $result -cnotcontains 'R312_OWNED_SCRATCH_CLEANED'){
    throw ('R312_SYNTHETIC_FAILED exit='+$LASTEXITCODE+' output='+($result -join '|'))
}
$result
Write-Output 'R312_WINDOWS_NATIVE_PARSER_PASS'
