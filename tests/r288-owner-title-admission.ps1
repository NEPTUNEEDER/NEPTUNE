# R288 owner admission: negative proof that a final title mutation cannot
# leak a PASS marker. Fake runner and bytes exist only in owned temp scratch.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scratch = Join-Path ([IO.Path]::GetTempPath()) ('NEPTUNE-R288-NEG-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $scratch -ErrorAction Stop | Out-Null
try {
    $runner = Join-Path $scratch 'synthetic-runner.cmd'
    $title = Join-Path $scratch 'synthetic-title.bin'
    $logDir = Join-Path $scratch 'evidence'
    $sourceScript = Join-Path $PSScriptRoot '..\scripts\r288-owner-title-admission.ps1'
    $script = @'
@echo off
if /i "%~1"=="--help" (
  echo neptune-pe coverage ^<path^>
  echo neptune-pe triage ^<path^>
  echo neptune-pe run-verified ^<path^>
  exit /b 0
)
if /i "%~1"=="coverage" (
  echo R283_TOTAL_UNRESOLVED=1
  echo R283_GUEST_EXECUTED=0
  echo R283_BOOT_GATE=BLOCKED
  exit /b 0
)
if /i "%~1"=="triage" (
  echo R284_VERIFIED_GUEST_BINDINGS=0
  echo R284_BOOT_GATE=BLOCKED
  exit /b 0
)
if /i "%~1"=="first-uncovered" (
  echo R255_TITLE_EXECUTED=0
  exit /b 0
)
if /i "%~1"=="probe-first-gap-apiset" (
  echo R264_GUEST_ABI_VERIFIED=0
  echo R264_GUEST_BOUND=0
  echo R264_GUEST_EXECUTED=0
  exit /b 0
)
if /i "%~1"=="run-verified" (
  echo MUTATION>>"%~2"
  1>&2 echo R247_UNSUPPORTED_TITLE_NO_EXECUTION
  exit /b 2
)
exit /b 9
'@
    [IO.File]::WriteAllText($runner, $script, [Text.Encoding]::ASCII)
    [IO.File]::WriteAllBytes($title, [byte[]]::new(2048))
    $runnerHash = (Get-FileHash -LiteralPath $runner -Algorithm SHA256).Hash
    $titleHash = (Get-FileHash -LiteralPath $title -Algorithm SHA256).Hash
    $ErrorActionPreference = 'Continue'
    $output = @(& pwsh -NoProfile -NonInteractive -File $sourceScript -RunnerPath $runner -TitlePath $title -ExpectedRunnerSha256 $runnerHash -ExpectedTitleSha256 $titleHash -EvidenceDirectory $logDir 2>&1 | ForEach-Object { $_.ToString() })
    $actualExit = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $observed = $output -join [Environment]::NewLine
    if ($actualExit -ne 1) { throw ('R288_MUTATION_EXIT_UNEXPECTED ' + $actualExit) }
    if ($observed -match 'R288_NATIVE_OWNER_ADMISSION_PASS') { throw 'R288_FALSE_PASS_LEAKED' }
    if ($observed -notmatch 'R288_TITLE_MUTATED') { throw 'R288_MUTATION_NOT_CAUGHT' }
    Write-Output 'R288_FINAL_HASH_MUTATION_NEGATIVE_PASS'

    # R297 RED: the original script hashes the runner only before the
    # five probes. A runner replaced during the final probe must not pass.
    $runnerMutation = $script.Replace('echo MUTATION>>"%~2"', 'echo R297_RUNNER_CHANGED>>"%~f0"')
    if ($runnerMutation -ceq $script) { throw 'R297_MUTANT_SETUP_FAILED' }
    [IO.File]::WriteAllText($runner, $runnerMutation, [Text.Encoding]::ASCII)
    [IO.File]::WriteAllBytes($title, [byte[]]::new(2048))
    $runnerBefore = (Get-FileHash -LiteralPath $runner -Algorithm SHA256).Hash
    $titleBefore = (Get-FileHash -LiteralPath $title -Algorithm SHA256).Hash
    $runnerLogDir = Join-Path $scratch 'runner-evidence'

    $ErrorActionPreference = 'Continue'
    $runnerOutput = @(& pwsh -NoProfile -NonInteractive -File $sourceScript -RunnerPath $runner -TitlePath $title -ExpectedRunnerSha256 $runnerBefore -ExpectedTitleSha256 $titleBefore -EvidenceDirectory $runnerLogDir 2>&1 | ForEach-Object { $_.ToString() })
    $runnerExit = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $runnerText = $runnerOutput -join [Environment]::NewLine
    $runnerAfter = (Get-FileHash -LiteralPath $runner -Algorithm SHA256).Hash
    if ($runnerAfter -ieq $runnerBefore) { throw 'R297_RUNNER_MUTATION_NOT_EXERCISED' }
    if ($runnerExit -ne 1) { throw ('R297_MUTATED_RUNNER_ACCEPTED exit=' + $runnerExit) }
    if ($runnerText -match 'R288_NATIVE_OWNER_ADMISSION_PASS') { throw 'R297_MUTATED_RUNNER_FALSE_PASS' }
    if ($runnerText -notmatch 'R297_RUNNER_CHANGED_DURING_ADMISSION') {
        throw 'R297_RUNNER_MUTATION_NOT_CAUGHT'
    }
    Write-Output 'R297_RUNNER_MUTATION_NEGATIVE_PASS'
}
finally {
    Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction Stop
}
