# R257: read-only external runtime observer. Does not execute or control the title.
# Only sanitized window-title numeric telemetry and host process counters.
[CmdletBinding()]
param(
    [int]$ProcessId = 0,
    [ValidateRange(1, 60)][int]$Samples = 12,
    [ValidateRange(200, 5000)][int]$IntervalMs = 1000,
    [ValidatePattern('^[0-9A-Fa-f]{64}$')][string]$ExpectedImageSha256,
    [switch]$SelfTest
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$culture = [Globalization.CultureInfo]::InvariantCulture

function Read-R257Overlay([string]$Title) {
    if ([string]::IsNullOrWhiteSpace($Title)) { return $null }
    $pattern = 'VIctory\s+(?<fps>\d{1,4}(?:\.\d{1,3})?)\s+fps\s+(?<ms>\d{1,4}(?:\.\d{1,3})?)\s+ms/frame\s+(?<draws>\d{1,7})\s+draws/frame\s*$'
    $match = [regex]::Match($Title, $pattern,
        [Text.RegularExpressions.RegexOptions]::IgnoreCase)
    if (-not $match.Success) { return $null }
    $fps = [double]::Parse($match.Groups['fps'].Value, $culture)
    $ms = [double]::Parse($match.Groups['ms'].Value, $culture)
    $draws = [int]::Parse($match.Groups['draws'].Value, $culture)
    if ($fps -le 0 -or $fps -gt 2000 -or $ms -le 0 -or
        $ms -gt 1000 -or $draws -gt 1000000) { return $null }
    return [pscustomobject]@{ Fps = $fps; Ms = $ms; Draws = $draws }
}

function Get-R257NearestRank([double[]]$Values, [double]$Fraction) {
    if ($Values.Count -eq 0 -or $Fraction -le 0 -or $Fraction -gt 1) {
        throw 'R257_INVALID_PERCENTILE_INPUT'
    }
    $sorted = @($Values | Sort-Object)
    $index = [Math]::Max(0, ([int][Math]::Ceiling($sorted.Count * $Fraction) - 1))
    return [double]$sorted[$index]
}

if ($SelfTest) {
    $valid = Read-R257Overlay 'Americas | VIctory 220 fps 4.5 ms/frame 6 draws/frame'
    if ($null -eq $valid -or $valid.Fps -ne 220 -or
        $valid.Ms -ne 4.5 -or $valid.Draws -ne 6) { throw 'R257_VALID_REJECTED' }
    Write-Output 'R257_OVERLAY_PARSE_VALID_PASS'

    if ($null -ne (Read-R257Overlay 'VIctory 220 fps 4.5 ms/frame 6 draws/frame gameplay certified') -or
        $null -ne (Read-R257Overlay 'VIctory 220 fps six draws')) {
        throw 'R257_INVALID_OVERLAY_ACCEPTED'
    }
    Write-Output 'R257_OVERLAY_REJECT_MALFORMED_PASS'

    if ($null -ne (Read-R257Overlay 'VIctory 9999 fps 0.1 ms/frame 6 draws/frame') -or
        $null -ne (Read-R257Overlay 'VIctory 60 fps 16.6 ms/frame 9999999 draws/frame')) {
        throw 'R257_OVERFLOW_ACCEPTED'
    }
    Write-Output 'R257_OVERLAY_REJECT_OVERFLOW_PASS'

    $values = [double[]]@(2, 4, 6, 8, 10)
    if ((Get-R257NearestRank $values 0.5) -ne 6 -or
        (Get-R257NearestRank $values 0.95) -ne 10 -or
        (Get-R257NearestRank $values 0.99) -ne 10) {
        throw 'R257_PERCENTILE_WRONG'
    }
    Write-Output 'R257_NEAREST_RANK_PASS'
    Write-Output 'R257_SELFTEST_PASS'
    exit 0
}

if ($ProcessId -le 0) { throw 'R257_PROCESS_ID_REQUIRED' }
if ([string]::IsNullOrWhiteSpace($ExpectedImageSha256)) {
    throw 'R257_EXACT_IMAGE_SHA256_REQUIRED'
}
$wmi = Get-CimInstance Win32_Process -Filter ('ProcessId = ' + $ProcessId)
if ($null -eq $wmi) { throw 'R257_PROCESS_NOT_FOUND' }
if ($wmi.Name -cne 'victory.exe' -or
    [string]::IsNullOrWhiteSpace($wmi.ExecutablePath) -or
    [string]::IsNullOrWhiteSpace($wmi.CommandLine)) {
    throw 'R257_WRONG_PROCESS_IDENTITY'
}
if ($wmi.CommandLine -notmatch '(?i)\srun\s' -or
    $wmi.CommandLine -notmatch '(?i)(?:^|\s)--execute(?:\s|$)') {
    throw 'R257_TITLE_EXECUTE_FLAG_ABSENT'
}
$imageSha = (Get-FileHash -LiteralPath $wmi.ExecutablePath -Algorithm SHA256).Hash
if ($imageSha -cne $ExpectedImageSha256.ToUpperInvariant()) {
    throw 'R257_DISK_IMAGE_HASH_MISMATCH'
}
$first = Get-Process -Id $ProcessId -ErrorAction Stop
$creationUtc = $first.StartTime.ToUniversalTime().ToString('o', $culture)
$watch = [Diagnostics.Stopwatch]::StartNew()
$times = New-Object 'System.Collections.Generic.List[double]'
$initialPrivate = [int64]$first.PrivateMemorySize64
$lastPrivate = $initialPrivate
$highestPrivate = $initialPrivate
$recognized = 0
$unresponsive = 0
Write-Output ('R257_OBSERVED_HOST_PID=' + $ProcessId)
Write-Output ('R257_DISK_IMAGE_SHA256=' + $imageSha)
Write-Output ('R257_HOST_START_UTC=' + $creationUtc)
Write-Output 'R257_HOST_EXECUTE_FLAG=1'
for ($i = 0; $i -lt $Samples; $i++) {
    $process = Get-Process -Id $ProcessId -ErrorAction Stop
    if ($process.StartTime.ToUniversalTime().ToString('o', $culture) -cne $creationUtc) {
        throw 'R257_PID_REUSED'
    }
    $private = [int64]$process.PrivateMemorySize64
    $lastPrivate = $private
    $highestPrivate = [Math]::Max($highestPrivate, $private)
    if (-not $process.Responding) { $unresponsive++ }
    $overlay = Read-R257Overlay $process.MainWindowTitle
    $prefix = ('R257_SAMPLE index=' + $i +
        ' elapsed_ms=' + $watch.ElapsedMilliseconds +
        ' private_bytes=' + $private +
        ' working_set_bytes=' + [int64]$process.WorkingSet64)
    if ($null -eq $overlay) {
        Write-Output ($prefix + ' overlay=UNKNOWN')
    }
    else {
        $recognized++
        $times.Add($overlay.Ms)
        Write-Output ($prefix +
            ' overlay_fps=' + $overlay.Fps.ToString('0.###', $culture) +
            ' overlay_ms=' + $overlay.Ms.ToString('0.###', $culture) +
            ' draws=' + $overlay.Draws)
    }
    if ($i + 1 -lt $Samples) { Start-Sleep -Milliseconds $IntervalMs }
}
Write-Output ('R257_SAMPLES=' + $Samples)
Write-Output ('R257_OVERLAY_SAMPLES=' + $recognized)
Write-Output ('R257_UNRESPONSIVE_SAMPLES=' + $unresponsive)
Write-Output ('R257_PRIVATE_GROWTH_BYTES=' + ($lastPrivate - $initialPrivate))
Write-Output ('R257_PRIVATE_HIGH_WATER_BYTES=' + $highestPrivate)
$diskShaEnd = (Get-FileHash -LiteralPath $wmi.ExecutablePath -Algorithm SHA256).Hash
if ($diskShaEnd -cne $imageSha) { throw 'R257_DISK_IMAGE_CHANGED_DURING_OBSERVATION' }
Write-Output 'R257_DISK_IMAGE_UNCHANGED_PASS'
if ($times.Count -gt 0) {
    foreach ($point in @(@('P50', 0.50), @('P95', 0.95), @('P99', 0.99))) {
        $value = Get-R257NearestRank $times.ToArray() ([double]$point[1])
        Write-Output ('R257_OVERLAY_' + $point[0] + '_MS=' +
            $value.ToString('0.###', $culture))
    }
}
Write-Output 'R257_GAMEPLAY_STATUS=NOT_TESTED'
Write-Output 'R257_GUEST_INSTRUCTION_PROVEN=0'
Write-Output 'R257_READ_ONLY_OBSERVER_PASS'
