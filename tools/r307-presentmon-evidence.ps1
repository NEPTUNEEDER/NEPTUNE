[CmdletBinding()]
param(
    [string]$InputPath = '',
    [string]$ExpectedSha256 = '',
    [int]$TargetPid = 0,
    [string]$ExpectedProcess = 'victory.exe',
    [switch]$SelfTest
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Measure-R307PresentCsv([string]$Text, [int]$ProcessId, [string]$ProcessName) {
    if ($Text.Length -eq 0 -or $Text.Length -gt 8388608 -or $Text.IndexOf([char]0) -ge 0) {
        throw 'R307_CSV_TEXT_BOUNDS'
    }
    $lines = @($Text -split '\r?\n')
    if ($lines.Count -lt 3 -or $lines.Count -gt 50001) {
        throw 'R307_CSV_LINE_BOUNDS'
    }
    $headers = @($lines[0] -split ',')
    if ($headers.Count -ne @($headers | Select-Object -Unique).Count) {
        throw 'R307_DUPLICATE_HEADERS'
    }
    foreach ($needed in @('Application', 'ProcessID', 'SwapChainAddress', 'PresentRuntime', 'PresentMode', 'MsBetweenPresents')) {
        if (-not ($headers -ccontains $needed)) {
            throw 'R307_REQUIRED_COLUMN_MISSING'
        }
    }
    $rows = @($lines | ConvertFrom-Csv)
    $intervals = New-Object 'System.Collections.Generic.List[double]'
    $swaps = New-Object 'System.Collections.Generic.HashSet[string]'
    $targetRows = 0
    foreach ($row in $rows) {
        if ($null -eq $row) { continue }
        if ($row.ProcessID -notmatch '^[0-9]{1,10}$') { throw 'R307_INVALID_PROCESS_ID' }
        if ([long]$row.ProcessID -ne $ProcessId) { continue }
        if ($row.Application -cne $ProcessName) { throw 'R307_PROCESS_IDENTITY_MISMATCH' }
        if ($row.PresentRuntime -cne 'DXGI') { throw 'R307_NON_DXGI_RUNTIME' }
        if ([string]::IsNullOrWhiteSpace($row.PresentMode)) { throw 'R307_PRESENT_MODE_MISSING' }
        if ($row.SwapChainAddress -cnotmatch '^0x[0-9A-Fa-f]+$') { throw 'R307_SWAPCHAIN_INVALID' }
        [void]$swaps.Add($row.SwapChainAddress.ToLowerInvariant())
        $targetRows++
        if ($row.MsBetweenPresents -ceq 'NA') { continue }
        [double]$value = 0
        if (-not [double]::TryParse($row.MsBetweenPresents, [Globalization.NumberStyles]::Float,
            [Globalization.CultureInfo]::InvariantCulture, [ref]$value) -or
            [double]::IsNaN($value) -or [double]::IsInfinity($value) -or
            $value -le 0 -or $value -gt 1000000000) {
            throw 'R307_PRESENT_INTERVAL_INVALID'
        }
        $intervals.Add($value)
    }
    if ($targetRows -eq 0 -or $intervals.Count -eq 0) { throw 'R307_NO_TARGET_INTERVALS' }
    $sorted = $intervals.ToArray()
    [array]::Sort($sorted)
    $n = $sorted.Length
    [double]$sum = 0
    foreach ($v in $sorted) { $sum += $v }
    $mean = $sum / $n
    return [pscustomobject]@{
        Rows = $targetRows
        Samples = $n
        SwapChains = $swaps.Count
        MeanMs = $mean
        P50Ms = $sorted[[int][math]::Ceiling($n * 0.50) - 1]
        P95Ms = $sorted[[int][math]::Ceiling($n * 0.95) - 1]
        P99Ms = $sorted[[int][math]::Ceiling($n * 0.99) - 1]
        MinMs = $sorted[0]
        MaxMs = $sorted[$n - 1]
        NominalHz = 1000.0 / $mean
    }
}

if ($SelfTest) {
    $h = 'Application,ProcessID,SwapChainAddress,PresentRuntime,PresentMode,MsBetweenPresents'
    $ok = $h + [char]10 + 'victory.exe,42,0xA1,DXGI,Composed,33.0' +
        [char]10 + 'victory.exe,42,0xA1,DXGI,Composed,34.0' +
        [char]10 + 'other.exe,19,0xB2,DXGI,Composed,50.0'
    $result = Measure-R307PresentCsv $ok 42 'victory.exe'
    if ($result.Rows -ne 2 -or $result.Samples -ne 2 -or
        $result.SwapChains -ne 1 -or $result.MeanMs -ne 33.5 -or
        $result.P50Ms -ne 33.0 -or $result.P95Ms -ne 34.0) {
        throw 'R307_POSITIVE_ORACLE_FAILED'
    }
    $negatives = @(
        @($ok, 41, 'victory.exe'),
        @($ok.Replace('33.0', 'NaN'), 42, 'victory.exe'),
        @($ok.Replace('34.0', '-1.0'), 42, 'victory.exe'),
        @($ok.Replace('0xA1', 'bad'), 42, 'victory.exe'),
        @($ok.Replace('victory.exe,42', 'other.exe,42'), 42, 'victory.exe'),
        @($ok.Replace('DXGI', 'Vulkan'), 42, 'victory.exe'),
        @($ok.Replace('33.0', 'NA').Replace('34.0', 'NA'), 42, 'victory.exe'),
        @(('Application,' + $h + [char]10 + 'victory.exe,42,0xA1,DXGI,Composed,33.0'), 42, 'victory.exe'),
        @($h + [char]10 + 'victory.exe,42,0xA1,DXGI,Composed,0' +
            [char]10 + 'victory.exe,42,0xA1,DXGI,Composed,34.0', 42, 'victory.exe')
    )
    $rejected = 0
    foreach ($case in $negatives) {
        $didReject = $false
        try { [void](Measure-R307PresentCsv ([string]$case[0]) ([int]$case[1]) ([string]$case[2])) }
        catch { $didReject = $true }
        if (-not $didReject) { throw ('R307_NEGATIVE_ACCEPTED_' + $rejected) }
        $rejected++
    }
    Write-Output 'R307_PRESENTMON_SYNTHETIC_POSITIVE=PASS'
    Write-Output ('R307_PRESENTMON_SYNTHETIC_NEGATIVES=' + $rejected)
    exit 0
}
if ($TargetPid -le 0 -or [string]::IsNullOrWhiteSpace($ExpectedProcess) -or
    $ExpectedSha256 -cnotmatch '^[0-9a-fA-F]{64}$' -or
    -not [IO.Path]::IsPathRooted($InputPath) -or
    [IO.Path]::GetExtension($InputPath) -cne '.csv') {
    throw 'R307_INVALID_EVIDENCE_ARGUMENTS'
}
$item = Get-Item -LiteralPath $InputPath -ErrorAction Stop
if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 -or
    $item.Length -le 0 -or $item.Length -gt 8388608) {
    throw 'R307_UNSAFE_EVIDENCE_FILE'
}
$bytes = [IO.File]::ReadAllBytes($item.FullName)
$sha = [Security.Cryptography.SHA256]::Create()
try { $actual = ([BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '') }
finally { $sha.Dispose() }
if ($actual -cne $ExpectedSha256.ToUpperInvariant()) { throw 'R307_EVIDENCE_SHA_MISMATCH' }
$utf8 = New-Object System.Text.UTF8Encoding($false, $true)
$text = $utf8.GetString($bytes)
$report = Measure-R307PresentCsv $text $TargetPid $ExpectedProcess
if ((Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash -cne $actual) {
    throw 'R307_EVIDENCE_CHANGED_DURING_READ'
}
$inv = [Globalization.CultureInfo]::InvariantCulture
Write-Output ('R307_INPUT_SHA256=' + $actual)
Write-Output ('R307_TARGET_PID=' + $TargetPid)
Write-Output ('R307_DXGI_PRESENT_ROWS=' + $report.Rows)
Write-Output ('R307_VALID_INTERVALS=' + $report.Samples)
Write-Output ('R307_SWAPCHAINS=' + $report.SwapChains)
foreach ($name in @('MeanMs', 'P50Ms', 'P95Ms', 'P99Ms', 'MinMs', 'MaxMs', 'NominalHz')) {
    Write-Output ('R307_' + $name.ToUpperInvariant() + '=' + $report.$name.ToString('F3', $inv))
}
Write-Output 'R307_NOT_GAMEPLAY_PROOF=1'
