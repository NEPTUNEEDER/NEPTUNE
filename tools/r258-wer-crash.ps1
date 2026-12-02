# R258: bounded, read-only WER signature grouping. No launch, dump, registry or game reads.
# Input is untrusted Windows Report.wer text, never executable instructions.
[CmdletBinding()]
param(
    [string]$ReportRoot,
    [ValidateRange(1, 512)][int]$MaxReports = 128,
    [switch]$SelfTest
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Read-R258Record([string[]]$Lines) {
    if ($null -eq $Lines -or $Lines.Count -eq 0 -or $Lines.Count -gt 1024) { return $null }
    $eventCount = 0
    $event = ''
    $sigs = @{}
    foreach ($line in $Lines) {
        # Windows Report.wer may contain long, unrelated diagnostic metadata.
        # The whole file is capped at 64 KiB before parsing; oversized
        # identity/signature fields must still fail closed.
        if ($line.Length -gt 4096) {
            if ($line.StartsWith('EventType=') -or $line.StartsWith('Sig[')) {
                return $null
            }
            continue
        }
        if ($line -match '^EventType=(.*)$') {
            $eventCount++
            $event = $Matches[1]
            continue
        }
        if ($line -match '^Sig\[(\d{1,3})\]\.(Name|Value)=(.*)$') {
            $idx = $Matches[1]
            $field = $Matches[2]
            $value = $Matches[3]
            if (-not $sigs.ContainsKey($idx)) { $sigs[$idx] = @{} }
            if ($sigs[$idx].ContainsKey($field)) { return $null }
            $sigs[$idx][$field] = $value
            if ($sigs.Count -gt 64) { return $null }
        }
        elseif ($line.StartsWith('Sig[')) { return $null }
    }
    if ($eventCount -ne 1 -or $event -cnotin @('BEX64', 'APPCRASH')) { return $null }

    $fields = @{}
    foreach ($pair in $sigs.Values) {
        if (-not $pair.ContainsKey('Name') -or -not $pair.ContainsKey('Value')) { return $null }
        $name = [string]$pair['Name']
        if ($fields.ContainsKey($name)) { return $null }
        $fields[$name] = [string]$pair['Value']
    }
    foreach ($name in @('Application Name', 'Fault Module Name',
            'Exception Offset', 'Exception Code', 'Exception Data')) {
        if (-not $fields.ContainsKey($name)) { return $null }
    }
    $app = $fields['Application Name']
    $module = $fields['Fault Module Name']
    $offset = $fields['Exception Offset'].ToLowerInvariant()
    $code = $fields['Exception Code'].ToLowerInvariant()
    $data = $fields['Exception Data'].ToLowerInvariant()
    if ($app -cnotmatch '(?i)^victory(?:[_-][a-z0-9-]{1,80})?\.exe$' -or
        $module -cnotmatch '(?i)^[a-z0-9_.-]{1,96}\.(?:exe|dll)$' -or
        $offset -cnotmatch '^[0-9a-f]{16}$' -or
        $code -cnotmatch '^[0-9a-f]{8}$' -or
        $data -cnotmatch '^[0-9a-f]{16}$') {
        return $null
    }
    $app = $app.ToLowerInvariant()
    $module = $module.ToLowerInvariant()
    $key = "$app|$module|$code|$offset|$data"
    return [pscustomobject]@{
        App = $app
        Module = $module
        Code = $code
        Offset = $offset
        Data = $data
        Key = $key
    }
}

if ($SelfTest) {
    $example = @(
        'EventType=BEX64'
        'Sig[0].Name=Application Name'
        'Sig[0].Value=victory_loader-test.exe'
        'Sig[3].Name=Fault Module Name'
        'Sig[3].Value=victory_loader-test.exe'
        'Sig[6].Name=Exception Offset'
        'Sig[6].Value=0000000000027a95'
        'Sig[7].Name=Exception Code'
        'Sig[7].Value=c0000409'
        'Sig[8].Name=Exception Data'
        'Sig[8].Value=0000000000000007'
    )
    $one = Read-R258Record $example
    if ($null -eq $one -or $one.Code -cne 'c0000409' -or
        $one.Offset -cne '0000000000027a95' -or $one.Data -cne '0000000000000007') {
        throw 'R258_BEX64_PARSE_WRONG'
    }
    Write-Output 'R258_WER_PARSE_BEX64_PASS'

    $missing = @($example | Where-Object { $_ -notmatch '^Sig\[6\]\.' })
    if ($null -ne (Read-R258Record $missing)) { throw 'R258_MISSING_OFFSET_ACCEPTED' }
    Write-Output 'R258_WER_NO_OFFSET_REJECTED_PASS'

    $dup = $example + @('Sig[11].Name=Exception Code', 'Sig[11].Value=c0000409')
    if ($null -ne (Read-R258Record $dup)) { throw 'R258_DUPLICATE_CODE_ACCEPTED' }
    Write-Output 'R258_WER_DUPLICATE_REJECTED_PASS'

    $spoof = @($example | ForEach-Object {
        if ($_ -ceq 'Sig[0].Value=victory_loader-test.exe') {
            'Sig[0].Value=C:\private\victory_loader-test.exe'
        } else { $_ }
    })
    if ($null -ne (Read-R258Record $spoof)) { throw 'R258_UNTRUSTED_IMAGE_ACCEPTED' }
    Write-Output 'R258_WER_UNTRUSTED_IMAGE_REJECTED_PASS'

    $wrong = @($example | ForEach-Object {
        if ($_ -ceq 'EventType=BEX64') { 'EventType=UNKNOWN' } else { $_ }
    })
    if ($null -ne (Read-R258Record $wrong)) { throw 'R258_UNKNOWN_EVENT_ACCEPTED' }
    Write-Output 'R258_WER_WRONG_EVENT_REJECTED_PASS'

    $oversizedSignature = @($example | ForEach-Object {
        if ($_ -ceq 'Sig[0].Value=victory_loader-test.exe') {
            'Sig[0].Value=' + ('X' * 8192)
        } else { $_ }
    })
    if ($null -ne (Read-R258Record $oversizedSignature)) {
        throw 'R258_LONG_IDENTITY_ACCEPTED'
    }
    Write-Output 'R258_WER_LONG_CRITICAL_REJECTED_PASS'

    $groups = @(@($one, (Read-R258Record $example)) | Group-Object Key)
    if ($groups.Count -ne 1 -or $groups[0].Count -ne 2) {
        throw 'R258_GROUPING_WRONG'
    }
    Write-Output 'R258_WER_GROUPING_PASS'
    Write-Output 'R258_WER_SELFTEST_PASS'
    exit 0
}

if ([string]::IsNullOrWhiteSpace($ReportRoot)) {
    throw 'R258_WER_REPORT_ROOT_REQUIRED'
}
if (-not (Test-Path -LiteralPath $ReportRoot -PathType Container)) {
    throw 'R258_WER_REPORT_ROOT_MISSING'
}
$rootInfo = Get-Item -LiteralPath $ReportRoot -ErrorAction Stop
if (($rootInfo.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
    throw 'R258_WER_REPARSE_ROOT_REJECTED'
}
$folders = @(Get-ChildItem -LiteralPath $ReportRoot -Directory -Force |
    Where-Object { $_.Name -match '(?i)^AppCrash_victory' -and
        ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0 } |
    Sort-Object -Property LastWriteTimeUtc, Name -Descending |
    Select-Object -First $MaxReports)
if ($folders.Count -eq 0) { throw 'R258_WER_NO_MATCHING_REPORTS' }

$valid = New-Object 'System.Collections.Generic.List[object]'
$rejected = 0
foreach ($folder in $folders) {
    $file = Join-Path $folder.FullName 'Report.wer'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { $rejected++; continue }
    $item = Get-Item -LiteralPath $file
    if ($item.Length -eq 0 -or $item.Length -gt 65536 -or
        ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
        $rejected++
        continue
    }
    try {
        $lines = @(Get-Content -LiteralPath $file -ErrorAction Stop)
        $record = Read-R258Record $lines
    }
    catch {
        $record = $null
    }
    if ($null -eq $record) { $rejected++; continue }
    $valid.Add($record)
}
if ($valid.Count -eq 0) { throw 'R258_WER_NO_VALID_REPORTS' }
Write-Output ('R258_VALID_REPORTS=' + $valid.Count)
Write-Output ('R258_REJECTED_REPORTS=' + $rejected)
$groups = @($valid | Group-Object Key | Sort-Object -Property Count, Name -Descending)
Write-Output ('R258_DISTINCT_SIGNATURES=' + $groups.Count)
foreach ($group in $groups) {
    $one = $group.Group[0]
    Write-Output ('R258_SIGNATURE count=' + $group.Count +
        ' app=' + $one.App + ' module=' + $one.Module +
        ' code=' + $one.Code + ' offset=' + $one.Offset + ' data=' + $one.Data)
}
Write-Output 'R258_READONLY_REPORT_SCAN_PASS'
exit 0
