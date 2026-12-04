# R315 owner-native log parser synthetic Windows 5.1 regression
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$impl=Join-Path (Split-Path -Parent $PSScriptRoot) 'tools\r315-plane-log.ps1'
if(-not (Test-Path -LiteralPath $impl -PathType Leaf)){throw 'R315_RED_LOG_PARSER_MISSING'}
$result=@(& (Join-Path $PSHOME 'powershell.exe') -NoProfile -NonInteractive -File $impl -SelfTest)
if($LASTEXITCODE -ne 0 -or
   $result -cnotcontains 'R315_SYNTHETIC_POSITIVE_PASS cases=1' -or
   $result -cnotcontains 'R315_SYNTHETIC_NEGATIVES_PASS cases=8' -or
   $result -cnotcontains 'R315_OWNED_SCRATCH_CLEANED'){
   throw ('R315_PARSER_REGRESSION_FAILED exit='+$LASTEXITCODE+' lines='+($result -join '|'))
}
$result
Write-Output 'R315_WINDOWS_NATIVE_LOG_TEST_PASS'
