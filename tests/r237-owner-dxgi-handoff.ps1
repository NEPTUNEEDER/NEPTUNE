# R237 read-only owner-local physical process DXGI sample -> Rust synthetic gate.
# The child probe is a separate process. Its usage is NOT NEPTUNE runtime usage.
[CmdletBinding()]
param([string]$RepoRoot = (Join-Path $PSScriptRoot '..'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath($RepoRoot)
$observed = @(& pwsh -NoProfile -NonInteractive -File (Join-Path $root 'tests\r236-dxgi-budget.ps1') -RepoRoot $root -ProbeHardware)
if ($LASTEXITCODE -ne 0) { throw 'R237_PHYSICAL_R236_PROBE_FAILED' }
if ($observed -cnotcontains 'R236_PHYSICAL_DXGI_QUERY_PASS adapter=10de:2882 segments=2') {
    throw 'R237_R236_HARDWARE_WITNESS_MISSING'
}
$lines = @($observed | Where-Object { $_ -cmatch '^R236_DXGI_SEGMENT ' })
if ($lines.Count -ne 2) { throw 'R237_NOT_EXACTLY_TWO_GROUPS' }
function Parse-Segment([string]$line, [string]$expectedGroup) {
    $kv = @{}
    foreach ($piece in ($line -split ' ')) {
        if ($piece -cnotmatch '^([a-z][a-z0-9_]*)=(.+)$') { continue }
        $k = $Matches[1]
        if ($kv.ContainsKey($k)) { throw ('R237_DUPLICATE_FIELD ' + $k) }
        $kv[$k] = $Matches[2]
    }
    foreach ($key in @('vendor_id','device_id','luid_high','luid_low','node','group',
                       'budget_bytes','current_usage_bytes','available_for_reservation_bytes',
                       'current_reservation_bytes')) {
        if (-not $kv.ContainsKey($key)) { throw ('R237_MISSING_DXGI_FIELD ' + $key) }
    }
    if ($kv.vendor_id -cne '0x10de' -or $kv.device_id -cne '0x2882' -or
        $kv.node -cne '0' -or $kv.group -cne $expectedGroup -or
        $kv.luid_high -cne '0x00000000') {
        throw ('R237_DXGI_TARGET_MISMATCH ' + $expectedGroup)
    }
    foreach ($key in @('budget_bytes','current_usage_bytes','available_for_reservation_bytes',
                       'current_reservation_bytes')) {
        [ulong]$value = 0
        if (-not [ulong]::TryParse($kv[$key], [ref]$value)) {
            throw ('R237_NON_DECIMAL_DXGI_VALUE ' + $key)
        }
    }
    return $kv
}
$local = Parse-Segment $lines[0] 'local'
$nonlocal = Parse-Segment $lines[1] 'non_local'
if ($local.luid_low -cne $nonlocal.luid_low) { throw 'R237_CROSS_GROUP_LUID_MISMATCH' }
$luid = [Convert]::ToUInt32($local.luid_low.Substring(2), 16)
$values = @{
    'R237_OWNER_LUID_LOW' = [string]$luid
    'R237_OWNER_LOCAL_BUDGET' = $local.budget_bytes
    'R237_OWNER_LOCAL_USAGE' = $local.current_usage_bytes
    'R237_OWNER_LOCAL_AVAILABLE' = $local.available_for_reservation_bytes
    'R237_OWNER_LOCAL_RESERVATION' = $local.current_reservation_bytes
    'R237_OWNER_NONLOCAL_BUDGET' = $nonlocal.budget_bytes
    'R237_OWNER_NONLOCAL_USAGE' = $nonlocal.current_usage_bytes
    'R237_OWNER_NONLOCAL_AVAILABLE' = $nonlocal.available_for_reservation_bytes
    'R237_OWNER_NONLOCAL_RESERVATION' = $nonlocal.current_reservation_bytes
}
$previous = @{}
foreach ($name in $values.Keys) {
    $previous[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
}
try {
    foreach ($name in $values.Keys) {
        [Environment]::SetEnvironmentVariable($name, $values[$name], 'Process')
    }
    Push-Location -LiteralPath $root
    try {
        $actual = @(& cargo.exe test --locked --offline --test dxgi_live_sample -- --ignored --nocapture --test-threads=1)
        if ($LASTEXITCODE -ne 0) { throw 'R237_RUST_PHYSICAL_TRANSPORT_FAILED' }
        if (($actual -join "`n") -cnotmatch 'R237_OWNER_DXGI_TO_RUST_GATE_PASS ') {
            throw 'R237_RUST_GATE_MARKER_MISSING'
        }
        $actual | ForEach-Object { Write-Output $_ }
    } finally {
        Pop-Location
    }
} finally {
    foreach ($name in $values.Keys) {
        [Environment]::SetEnvironmentVariable($name, $previous[$name], 'Process')
    }
}
Write-Output 'R237_OWNER_LIVE_SAMPLE_HANDOFF_PASS source=separate_probe_process'
