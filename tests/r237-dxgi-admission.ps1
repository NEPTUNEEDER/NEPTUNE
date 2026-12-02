# R237: replay R236 read-only DXGI probe output into R235 planned-charge oracle.
# A probe-process budget is NOT the NEPTUNE renderer's residency budget.
[CmdletBinding()]
param([Parameter(Mandatory = $true)][string]$RepoRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $RepoRoot).Path
$probe = Join-Path $root 'tests\r236-dxgi-budget.ps1'
$test = Join-Path $root 'tests\r237_dxgi_budget.rs'
if (-not (Test-Path -LiteralPath $probe -PathType Leaf) -or
    -not (Test-Path -LiteralPath $test -PathType Leaf)) {
    throw 'R237_SOURCE_MISSING'
}
$observation = @(& pwsh -NoProfile -NonInteractive -File $probe -RepoRoot $root -ProbeHardware)
if ($LASTEXITCODE -ne 0) { throw 'R237_PHYSICAL_DXGI_PROBE_FAILED' }
if ($observation -cnotcontains 'R236_PHYSICAL_DXGI_QUERY_PASS adapter=10de:2882 segments=2') {
    throw 'R237_PHYSICAL_PROBE_WITNESS_MISSING'
}
$lines = @($observation | Where-Object { $_ -cmatch '^R236_DXGI_SEGMENT ' })
if ($lines.Count -ne 2) { throw ('R237_SEGMENT_COUNT actual=' + $lines.Count) }
$rx = '^R236_DXGI_SEGMENT adapter_index=([0-9]+) vendor_id=0x([0-9a-f]{4}) device_id=0x([0-9a-f]{4}) luid_high=0x([0-9a-f]{8}) luid_low=0x([0-9a-f]{8}) node=([0-9]+) group=(local|non_local) budget_bytes=([0-9]+) current_usage_bytes=([0-9]+) available_for_reservation_bytes=([0-9]+) current_reservation_bytes=([0-9]+) headroom_bytes=([0-9]+) over_budget=([01])$'
$adapterKey = $null
$groups = @()
$fields = @()
foreach ($line in $lines) {
    $matchResult = [regex]::Match($line, $rx)
    if (-not $matchResult.Success) { throw ('R237_SEGMENT_FORMAT_INVALID ' + $line) }
    $g = $matchResult.Groups
    $key = $g[1].Value + ':' + $g[2].Value + ':' + $g[3].Value + ':' + $g[4].Value + ':' + $g[5].Value + ':' + $g[6].Value
    if ($g[2].Value -cne '10de' -or $g[3].Value -cne '2882' -or $g[6].Value -cne '0') {
        throw 'R237_WRONG_PHYSICAL_ADAPTER'
    }
    if ($null -ne $adapterKey -and $key -cne $adapterKey) { throw 'R237_SEGMENTS_DIFFERENT_ADAPTER' }
    $adapterKey = $key
    $group = $g[7].Value
    if ($groups -ccontains $group) { throw 'R237_DUPLICATE_SEGMENT' }
    $groups += $group
    $values = @()
    foreach ($slot in 8..13) {
        $raw = $g[$slot].Value
        try { $values += [ulong]::Parse($raw, [Globalization.CultureInfo]::InvariantCulture) }
        catch { throw ('R237_UINT64_OVERFLOW field=' + $slot) }
    }
    $fields += ,@($group, $values)
}
if (-not ($groups -ccontains 'local' -and $groups -ccontains 'non_local')) {
    throw 'R237_SEGMENT_GROUP_MISSING'
}
$keys = @(
    'NEPTUNE_R237_GROUP',
    'NEPTUNE_R237_BUDGET',
    'NEPTUNE_R237_CURRENT_USAGE',
    'NEPTUNE_R237_AVAILABLE_FOR_RESERVATION',
    'NEPTUNE_R237_CURRENT_RESERVATION',
    'NEPTUNE_R237_REPORTED_HEADROOM',
    'NEPTUNE_R237_REPORTED_OVER'
)
$previous = @{}
foreach ($key in $keys) { $previous[$key] = [Environment]::GetEnvironmentVariable($key, 'Process') }
try {
    foreach ($entry in $fields) {
        $group = [string]$entry[0]
        [ulong[]]$v = $entry[1]
        [Environment]::SetEnvironmentVariable($keys[0], $group, 'Process')
        for ($i = 0; $i -lt 6; ++$i) {
            [Environment]::SetEnvironmentVariable($keys[$i + 1], $v[$i].ToString([Globalization.CultureInfo]::InvariantCulture), 'Process')
        }
        $out = @(& cargo.exe test --locked --offline --test r237_dxgi_budget -- --ignored --exact observed_dxgi_snapshot_matches_queue_admission_oracle --nocapture --test-threads=1)
        if ($LASTEXITCODE -ne 0) { throw ('R237_CPU_ORACLE_EXECUTION_FAILED group=' + $group) }
        if (($out -join [char]10) -cnotmatch ('R237_OBSERVED_SNAPSHOT_QUEUE_ORACLE_PASS group=' + $group + ' ')) {
            throw ('R237_CPU_ORACLE_WITNESS_MISSING group=' + $group)
        }
        $out | Where-Object { $_ -cmatch 'R237_OBSERVED_SNAPSHOT_QUEUE_ORACLE_PASS' } | ForEach-Object { Write-Output $_ }
        Write-Output ('R237_DXGI_TO_CPU_DIFFERENTIAL_PASS group=' + $group)
    }
} finally {
    foreach ($key in $keys) { [Environment]::SetEnvironmentVariable($key, $previous[$key], 'Process') }
    Write-Output 'R237_ENVIRONMENT_RESTORED'
}
Write-Output 'R237_TWO_SEGMENT_CPU_ADMISSION_PASS gpu_allocations=0'
