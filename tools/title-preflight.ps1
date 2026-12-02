# R243 local-only PE preflight. Never starts the inspected executable.
[CmdletBinding()]
param(
    [string]$RepoRoot = (Join-Path $PSScriptRoot '..'),
    [Parameter(Mandatory = $true)][string]$TargetFile,
    [string]$CliPath,
    [ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedSha256,
    [ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedCliSha256
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
# Native nonzero exits are checked explicitly below.
$PSNativeCommandUseErrorActionPreference = $false

$root = [IO.Path]::GetFullPath($RepoRoot)
if (-not (Test-Path -LiteralPath $TargetFile -PathType Leaf)) {
    throw 'R243_INPUT_MISSING'
}
$inputFile = Get-Item -LiteralPath $TargetFile -Force
if (($inputFile.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
    throw 'R243_INPUT_REPARSE_REFUSED'
}
if ($inputFile.Length -lt 512 -or $inputFile.Length -gt 536870912) {
    throw 'R243_INPUT_SIZE_OUT_OF_RANGE'
}
if ([string]::IsNullOrWhiteSpace($CliPath)) {
    $CliPath = Join-Path $root 'target\debug\neptune-pe.exe'
}
if (-not (Test-Path -LiteralPath $CliPath -PathType Leaf)) {
    throw 'R243_NATIVE_CLI_MISSING'
}
$cli = Get-Item -LiteralPath $CliPath -Force
if (($cli.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
    throw 'R243_CLI_REPARSE_REFUSED'
}
$cliBefore = (Get-FileHash -LiteralPath $cli.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
if (-not [string]::IsNullOrWhiteSpace($ExpectedCliSha256) -and
    $cliBefore -cne $ExpectedCliSha256.ToUpperInvariant()) {
    throw 'R289_EXPECTED_CLI_SHA256_MISMATCH'
}

$initialLength = $inputFile.Length
$before = (Get-FileHash -LiteralPath $inputFile.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
if (-not [string]::IsNullOrWhiteSpace($ExpectedSha256) -and
    $before -cne $ExpectedSha256.ToUpperInvariant()) {
    throw 'R243_EXPECTED_SHA256_MISMATCH'
}

$version = @(& $cli.FullName --version)
if ($LASTEXITCODE -ne 0 -or $version.Count -ne 1 -or
    $version[0] -cne 'neptune-pe 0.1.0') {
    throw 'R243_CLI_IDENTITY_UNEXPECTED'
}
$inspection = @(& $cli.FullName inspect $inputFile.FullName)
$inspectExit = $LASTEXITCODE
if ($inspectExit -ne 0) {
    throw ('R243_INSPECT_FAILED exit=' + $inspectExit)
}
if (@($inspection | Where-Object { $_ -ceq 'kind exe-machine-amd64-pe32plus' }).Count -ne 1) {
    throw 'R243_PE32PLUS_WITNESS_MISSING'
}
foreach ($pattern in @(
    '^image_base 0x[0-9a-f]{16}$',
    '^entry_rva 0x[0-9a-f]{8}$',
    '^sections [1-9][0-9]*$'
)) {
    if (@($inspection | Where-Object { $_ -cmatch $pattern }).Count -ne 1) {
        throw ('R243_INSPECT_FIELD_MISSING ' + $pattern)
    }
}

$imports = @(& $cli.FullName imports $inputFile.FullName)
$importsExit = $LASTEXITCODE
if ($importsExit -ne 0) {
    throw ('R243_IMPORTS_FAILED exit=' + $importsExit)
}
$counts = @($imports | Where-Object { $_ -cmatch '^imports_count ([0-9]+)$' })
if ($counts.Count -ne 1) { throw 'R243_IMPORT_COUNT_MISSING' }
$count = [uint64]($counts[0] -replace '^imports_count ', '')
$observedModules = @($imports | Where-Object { $_ -cmatch '^import_module ' }).Count
if ($count -ne [uint64]$observedModules) {
    throw 'R243_IMPORT_MODULE_COUNT_MISMATCH'
}
if (@($imports).Count -ne ($observedModules + 1)) {
    throw 'R243_UNEXPECTED_IMPORT_OUTPUT'
}

$finalLength = (Get-Item -LiteralPath $inputFile.FullName -Force).Length
$after = (Get-FileHash -LiteralPath $inputFile.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
if ($initialLength -ne $finalLength -or $before -cne $after) {
    throw 'R243_INPUT_CHANGED_DURING_READ'
}
$cliAfter = (Get-FileHash -LiteralPath $cli.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
if ($cliBefore -cne $cliAfter) {
    throw 'R289_CLI_CHANGED_DURING_PREFLIGHT'
}

Write-Output ('R243_INPUT_BYTES=' + $initialLength)
Write-Output ('R243_INPUT_SHA256=' + $before)
Write-Output ('R243_CLI_SHA256=' + $cliAfter)
Write-Output 'R243_INSPECT_EXIT=0'
Write-Output 'R243_IMPORTS_EXIT=0'
Write-Output ('R243_IMPORT_MODULES=' + $count)
Write-Output 'R243_INPUT_UNCHANGED=1'
Write-Output 'R243_PREFLIGHT_PASS'
