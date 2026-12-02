param(
    [Parameter(Mandatory = $true)][string]$RunnerPath,
    [Parameter(Mandatory = $true)][string]$TitlePath,
    [Parameter(Mandatory = $true)][ValidatePattern('^[a-fA-F0-9]{64}$')][string]$ExpectedRunnerSha256,
    [Parameter(Mandatory = $true)][ValidatePattern('^[a-fA-F0-9]{64}$')][string]$ExpectedTitleSha256,
    [Parameter(Mandatory = $true)][string]$EvidenceDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $RunnerPath -PathType Leaf)) { throw 'R288_RUNNER_MISSING' }
if (-not (Test-Path -LiteralPath $TitlePath -PathType Leaf)) { throw 'R288_TITLE_MISSING' }
if (Test-Path -LiteralPath $EvidenceDirectory) { throw 'R288_EVIDENCE_PATH_EXISTS' }
if ((Get-Item -LiteralPath $TitlePath).Length -le 1024) { throw 'R288_TITLE_FIXTURE_NOT_ALLOWED' }
if ([IO.Path]::GetFullPath($RunnerPath) -ieq [IO.Path]::GetFullPath($TitlePath)) {
    throw 'R288_RUNNER_EQUALS_TITLE'
}
$runnerHash = (Get-FileHash -LiteralPath $RunnerPath -Algorithm SHA256).Hash
$titleHash = (Get-FileHash -LiteralPath $TitlePath -Algorithm SHA256).Hash
if ($runnerHash -ine $ExpectedRunnerSha256) { throw 'R288_RUNNER_HASH_MISMATCH' }
if ($titleHash -ine $ExpectedTitleSha256) { throw 'R288_TITLE_HASH_MISMATCH' }

# This runner only reads title metadata. Never start the title executable.
$ErrorActionPreference = 'Continue'
$help = @(& $RunnerPath --help 2>&1)
$helpExit = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
if ($helpExit -ne 0 -or
    -not ($help -match 'neptune-pe coverage <path>') -or
    -not ($help -match 'neptune-pe triage <path>') -or
    -not ($help -match 'neptune-pe run-verified <path>')) {
    throw 'R288_RUNNER_CLI_CONTRACT_MISSING'
}

New-Item -ItemType Directory -Path $EvidenceDirectory -ErrorAction Stop | Out-Null
function Invoke-TitleMetadata([string]$Mode) {
    $ErrorActionPreference = 'Continue'
    $lines = @(& $RunnerPath $Mode $TitlePath 2>&1 | ForEach-Object { $_.ToString() })
    $exitCode = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $lines | Set-Content -LiteralPath (Join-Path $EvidenceDirectory ($Mode + '.log')) -Encoding UTF8
    return [pscustomobject]@{
        ExitCode = $exitCode
        Text = ($lines -join "`n")
    }
}

function Assert-Line([string]$Text, [string]$Pattern, [string]$Failure) {
    if ($Text -cnotmatch $Pattern) { throw $Failure }
}

Write-Output 'R288_OWNER_TITLE_ADMISSION_BEGIN'
Write-Output ('R288_RUNNER_SHA256=' + $runnerHash)
Write-Output ('R288_TITLE_SHA256_BEFORE=' + $titleHash)
try {
    $coverage = Invoke-TitleMetadata 'coverage'
    if ($coverage.ExitCode -ne 0) { throw 'R288_COVERAGE_FAILED' }
    Assert-Line $coverage.Text '(?m)^R283_TOTAL_UNRESOLVED=[1-9][0-9]*$' 'R288_UNRESOLVED_COUNT_MISSING'
    Assert-Line $coverage.Text '(?m)^R283_GUEST_EXECUTED=0$' 'R288_COVERAGE_EXECUTION_STATE_WRONG'
    Assert-Line $coverage.Text '(?m)^R283_BOOT_GATE=BLOCKED$' 'R288_COVERAGE_BOOT_GATE_WRONG'

    $triage = Invoke-TitleMetadata 'triage'
    if ($triage.ExitCode -ne 0) { throw 'R288_TRIAGE_FAILED' }
    Assert-Line $triage.Text '(?m)^R284_VERIFIED_GUEST_BINDINGS=0$' 'R288_TRIAGE_BINDINGS_WRONG'
    Assert-Line $triage.Text '(?m)^R284_BOOT_GATE=BLOCKED$' 'R288_TRIAGE_BOOT_GATE_WRONG'

    $gap = Invoke-TitleMetadata 'first-uncovered'
    if ($gap.ExitCode -ne 0) { throw 'R288_FIRST_GAP_FAILED' }
    Assert-Line $gap.Text '(?m)^R255_TITLE_EXECUTED=0$' 'R288_GAP_EXECUTION_STATE_WRONG'

    $api = Invoke-TitleMetadata 'probe-first-gap-apiset'
    if ($api.ExitCode -ne 0) { throw 'R288_APISET_PROBE_FAILED' }
    Assert-Line $api.Text '(?m)^R264_GUEST_ABI_VERIFIED=0$' 'R288_APISET_ABI_STATE_WRONG'
    Assert-Line $api.Text '(?m)^R264_GUEST_BOUND=0$' 'R288_APISET_BINDING_STATE_WRONG'
    Assert-Line $api.Text '(?m)^R264_GUEST_EXECUTED=0$' 'R288_APISET_EXECUTION_STATE_WRONG'

    $admission = Invoke-TitleMetadata 'run-verified'
    if ($admission.ExitCode -ne 2 -or
        $admission.Text -notmatch 'R247_UNSUPPORTED_TITLE_NO_EXECUTION') {
        throw 'R288_TITLE_EXECUTION_GATE_CHANGED'
    }
}
finally {
    $afterHash = (Get-FileHash -LiteralPath $TitlePath -Algorithm SHA256).Hash
    Write-Output ('R288_TITLE_SHA256_AFTER=' + $afterHash)
    if ($afterHash -ine $titleHash) { throw 'R288_TITLE_MUTATED' }
    # R297: The runner is also executable input. A correctly hashed runner
    # on entry is insufficient if the command file is replaced during probes.
    # Hash after the last probe and before any success marker.
    $runnerAfter = (Get-FileHash -LiteralPath $RunnerPath -Algorithm SHA256).Hash
    Write-Output ('R297_RUNNER_SHA256_AFTER=' + $runnerAfter)
    if ($runnerAfter -ine $runnerHash) { throw 'R297_RUNNER_CHANGED_DURING_ADMISSION' }
}
Write-Output 'R288_NATIVE_OWNER_ADMISSION_PASS probes=5 title_executed=0'
