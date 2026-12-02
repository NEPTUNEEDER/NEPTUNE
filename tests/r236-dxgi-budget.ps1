# R236 original DXGI 1.4 read-only budget probe. No game data, GPU allocations,
# reservations or legacy-project code. MSVC-only Windows SDK compiler path.
[CmdletBinding()]
param(
    [string]$RepoRoot = (Join-Path $PSScriptRoot '..'),
    [switch]$ProbeHardware
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath($RepoRoot)
$source = Join-Path $root 'tests\r236-dxgi-budget.cpp'
if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
    throw 'R236_NATIVE_SOURCE_MISSING'
}
$vsRoots = @(
    'C:\Program Files\Microsoft Visual Studio\18',
    'C:\Program Files\Microsoft Visual Studio\2026',
    'C:\Program Files\Microsoft Visual Studio\2022'
)
$vcvars = $null
foreach ($version in $vsRoots) {
    foreach ($edition in @('Community', 'Professional', 'Enterprise', 'BuildTools')) {
        $p = Join-Path $version ($edition + '\VC\Auxiliary\Build\vcvars64.bat')
        if (Test-Path -LiteralPath $p -PathType Leaf) {
            $vcvars = $p
            break
        }
    }
    if ($null -ne $vcvars) { break }
}
if ($null -eq $vcvars) { throw 'R236_MSVC_X64_TOOLCHAIN_MISSING' }
$scratch = Join-Path ([IO.Path]::GetTempPath()) ('neptune-r236-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $scratch -ErrorAction Stop | Out-Null
try {
    $build = Join-Path $scratch 'build.cmd'
    $exe = Join-Path $scratch 'r236-dxgi-budget.exe'
    $obj = Join-Path $scratch 'r236-dxgi-budget.obj'
    $lines = @(
        '@echo off',
        ('call "' + $vcvars + '" >nul'),
        'if errorlevel 1 exit /b 81',
        ('cl.exe /nologo /W4 /WX /EHsc /std:c++17 /DWIN32_LEAN_AND_MEAN /Fo"' + $obj + '" /Fe"' + $exe + '" "' + $source + '" dxgi.lib'),
        'if errorlevel 1 exit /b 82'
    )
    [IO.File]::WriteAllLines($build, $lines, [Text.Encoding]::ASCII)
    Push-Location $scratch
    try {
        & $env:ComSpec /d /c $build
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) {
            throw ('R236_NATIVE_COMPILATION_FAILED exit=' + $LASTEXITCODE)
        }
        Write-Output ('R236_NATIVE_EXE_SHA256=' + (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash)
        $self = @(& $exe --self-test)
        if ($LASTEXITCODE -ne 0) { throw ('R236_NATIVE_SELFTEST_FAILED exit=' + $LASTEXITCODE) }
        foreach ($marker in @(
            'R236_BUDGET_OVERAGE_MUTANT_REJECTED',
            'R236_UINT64_HEADROOM_BOUNDARY_PASS',
            'R236_RAW_SEGMENT_FIELDS_PASS',
            'R236_NO_RESERVATION_OR_GPU_ALLOCATION_PASS'
        )) {
            if ($self -cnotcontains $marker) { throw ('R236_SELFTEST_MARKER_MISSING ' + $marker) }
        }
        $self | ForEach-Object { Write-Output $_ }
        Write-Output 'R236_DXGI_NATIVE_SELFTEST_PASS'
        if ($ProbeHardware) {
            $observed = @(& $exe --probe-nvidia-4060)
            $code = $LASTEXITCODE
            if ($code -ne 0) { throw ('R236_GPU_PROBE_FAILED exit=' + $code) }
            $segments = @($observed | Where-Object { $_ -cmatch '^R236_DXGI_SEGMENT ' })
            if ($segments.Count -ne 2) { throw 'R236_EXPECTED_TWO_DXGI_SEGMENTS' }
            if ($segments[0] -cnotmatch ' group=local ' -or $segments[1] -cnotmatch ' group=non_local ') {
                throw 'R236_SEGMENT_ORDER_OR_ID_MISMATCH'
            }
            foreach ($s in $segments) {
                foreach ($key in @('budget_bytes','current_usage_bytes','available_for_reservation_bytes','current_reservation_bytes')) {
                    if ($s -cnotmatch (' ' + $key + '=[0-9]+(?: |$)')) {
                        throw ('R236_FIELD_MISSING ' + $key)
                    }
                }
            }
            $observed | ForEach-Object { Write-Output $_ }
            Write-Output 'R236_PHYSICAL_DXGI_QUERY_PASS adapter=10de:2882 segments=2'
        }
    } finally {
        Pop-Location
    }
} finally {
    # Only this unique scratch under the OS temp directory.
    if (Test-Path -LiteralPath $scratch) {
        Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction Stop
    }
    if (Test-Path -LiteralPath $scratch) { throw 'R236_OWNED_SCRATCH_NOT_CLEANED' }
    Write-Output 'R236_OWNED_SCRATCH_CLEANED'
}
