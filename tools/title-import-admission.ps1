# R245 read-only first-hop import admission. NEVER invokes the inspected PE or a DLL.
[CmdletBinding()]
param(
    [string]$RepoRoot = (Join-Path $PSScriptRoot '..'),
    [Parameter(Mandatory = $true)][string]$TargetFile,
    [string]$CliPath,
    [ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedSha256
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

$root = [IO.Path]::GetFullPath($RepoRoot)
if ([string]::IsNullOrWhiteSpace($CliPath)) {
    $CliPath = Join-Path $root 'target\debug\neptune-pe.exe'
}
$arguments = @{
    RepoRoot = $root
    TargetFile = $TargetFile
    CliPath = $CliPath
}
if ($PSBoundParameters.ContainsKey('ExpectedSha256')) {
    $arguments.ExpectedSha256 = $ExpectedSha256
}
$receipt = @(& (Join-Path $PSScriptRoot 'title-preflight.ps1') @arguments)
if (@($receipt | Where-Object { $_ -ceq 'R243_PREFLIGHT_PASS' }).Count -ne 1) {
    throw 'R245_R243_PREFLIGHT_WITNESS_MISSING'
}
$hashLines = @($receipt | Where-Object { $_ -cmatch '^R243_INPUT_SHA256=[0-9A-F]{64}$' })
if ($hashLines.Count -ne 1) { throw 'R245_SOURCE_IDENTITY_MISSING' }
$boundHash = $hashLines[0] -replace '^R243_INPUT_SHA256=', ''
$cliHashLines = @($receipt | Where-Object { $_ -cmatch '^R243_CLI_SHA256=[0-9A-Fa-f]{64}$' })
if ($cliHashLines.Count -ne 1) { throw 'R245_CLI_IDENTITY_MISSING' }
$boundCliHash = ($cliHashLines[0] -replace '^R243_CLI_SHA256=', '').ToUpperInvariant()

$inputFile = Get-Item -LiteralPath $TargetFile -Force
$targetDirectory = $inputFile.DirectoryName
$before = (Get-FileHash -LiteralPath $inputFile.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
if ($before -cne $boundHash) { throw 'R245_SOURCE_CHANGED_AFTER_PREFLIGHT' }
$initialLength = $inputFile.Length

$cli = Get-Item -LiteralPath $CliPath -Force
$cliBefore = (Get-FileHash -LiteralPath $cli.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
if ($cliBefore -cne $boundCliHash) { throw 'R245_CLI_CHANGED_AFTER_PREFLIGHT' }
$output = @(& $cli.FullName imports $inputFile.FullName)
$exit = $LASTEXITCODE
if ($exit -ne 0) { throw ('R245_IMPORT_SCAN_FAILED exit=' + $exit) }
$countLines = @($output | Where-Object { $_ -cmatch '^imports_count ([0-9]+)$' })
if ($countLines.Count -ne 1) { throw 'R245_IMPORT_COUNT_MISSING' }
$declared = [uint64]($countLines[0] -replace '^imports_count ', '')
$moduleLines = @($output | Where-Object { $_ -cmatch '^import_module ' })
if ($declared -ne [uint64]$moduleLines.Count -or $output.Count -ne ($moduleLines.Count + 1)) {
    throw 'R245_IMPORT_WITNESS_INCONSISTENT'
}

# R251: the pre-existing bounded Rust scanner must validate all import
# name/ordinal thunks on the SAME hash-bound input before any admission
# counts can be emitted. Never print title symbol or module strings.
$cliBeforeSymbols = (Get-FileHash -LiteralPath $cli.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
if ($cliBeforeSymbols -cne $boundCliHash) { throw 'R251_CLI_CHANGED_BEFORE_SYMBOL_SCAN' }
$symbolLines = @(& $cli.FullName symbols $inputFile.FullName)
$symbolExit = $LASTEXITCODE
if ($symbolExit -ne 0) { throw ('R251_SYMBOL_SCAN_FAILED exit=' + $symbolExit) }
$labels = @('symbols_modules', 'symbols_named', 'symbols_ordinal', 'symbols_total', 'symbols_executed')
if ($symbolLines.Count -ne $labels.Count) { throw 'R251_SYMBOL_WITNESS_SHAPE_MISMATCH' }
$counts = @{}
for ($i = 0; $i -lt $labels.Count; $i++) {
    $label = $labels[$i]
    if ($symbolLines[$i] -cnotmatch ('^' + $label + ' ([0-9]+)$')) {
        throw ('R251_SYMBOL_WITNESS_INVALID_' + $label)
    }
    $counts[$label] = [uint64]$Matches[1]
}
if ($counts.symbols_modules -ne $declared) { throw 'R251_MODULE_COUNT_MISMATCH' }
if ($counts.symbols_total -gt 8192 -or $counts.symbols_named -gt 8192 -or $counts.symbols_ordinal -gt 8192) {
    throw 'R251_SYMBOL_BUDGET_EXCEEDED'
}
if (($counts.symbols_named + $counts.symbols_ordinal) -ne $counts.symbols_total) {
    throw 'R251_SYMBOL_TOTAL_MISMATCH'
}
if ($counts.symbols_executed -ne 0) { throw 'R251_NONZERO_EXECUTION_WITNESS' }

$localCount = 0
$systemCount = 0
$contractCount = 0
$missingCount = 0
$systemRoot = Join-Path $env:WINDIR 'System32'
foreach ($line in $moduleLines) {
    $name = $line.Substring('import_module '.Length)
    if ($name -cnotmatch '^[A-Za-z0-9._-]{1,128}\.[dD][lL][lL]$') {
        throw 'R245_UNSAFE_MODULE_NAME'
    }
    # API-set contracts are logical names. On-disk absence is not proof of failure.
    if ($name -imatch '^(api|ext)-ms-win-') {
        $contractCount++
    }
    elseif (Test-Path -LiteralPath (Join-Path $targetDirectory $name) -PathType Leaf) {
        $localCount++
    }
    elseif (Test-Path -LiteralPath (Join-Path $systemRoot $name) -PathType Leaf) {
        $systemCount++
    }
    else {
        $missingCount++
    }
}

$finalItem = Get-Item -LiteralPath $inputFile.FullName -Force
$after = (Get-FileHash -LiteralPath $inputFile.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
$cliAfter = (Get-FileHash -LiteralPath $cli.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
if ($cliAfter -cne $boundCliHash) { throw 'R245_CLI_CHANGED_DURING_CLASSIFICATION' }
if ($initialLength -ne $finalItem.Length -or $after -cne $boundHash) {
    throw 'R245_SOURCE_CHANGED_DURING_CLASSIFICATION'
}
Write-Output ('R245_INPUT_BYTES=' + $initialLength)
Write-Output ('R245_IMPORT_DESCRIPTORS=' + $declared)
Write-Output ('R245_PACKAGE_PHYSICAL=' + $localCount)
Write-Output ('R245_SYSTEM32_PHYSICAL=' + $systemCount)
Write-Output ('R245_APISET_UNRESOLVED=' + $contractCount)
Write-Output ('R245_MISSING_PHYSICAL=' + $missingCount)
Write-Output 'R245_INPUT_UNCHANGED=1'
Write-Output 'R245_TITLE_EXECUTED=0'
# Presence of every first-hop DLL file still proves no export binding,
# Xbox ABI compatibility, API-set resolution or safe title entry.
# An unimplemented boot path must never become an affirmative admission.
Write-Output 'R245_BOOT_GATE=BLOCKED'
# A successful bounded symbol scan is still NOT a bound guest service.
# Neither a Windows DLL filename nor a matching thunk proves Xbox ABI.
Write-Output ('R251_SYMBOL_MODULES=' + $counts.symbols_modules)
Write-Output ('R251_SYMBOL_NAMED=' + $counts.symbols_named)
Write-Output ('R251_SYMBOL_ORDINAL=' + $counts.symbols_ordinal)
Write-Output ('R251_SYMBOL_TOTAL=' + $counts.symbols_total)
Write-Output 'R251_VERIFIED_GUEST_BINDINGS=0'
Write-Output 'R251_TITLE_EXECUTED=0'
Write-Output 'R251_BOOT_GATE=BLOCKED'
