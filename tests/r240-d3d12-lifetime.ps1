# R240 original bounded D3D12 buffer-copy/fence/readback verification.
# Windows runner: native compile and deterministic negative selftests only.
# -ProbeHardware: owner RTX 4060, read-only DXGI telemetry + 4 x 4096B GPU copies.
[CmdletBinding()]
param(
    [string]$RepoRoot = (Join-Path $PSScriptRoot '..'),
    [switch]$ProbeHardware
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = [IO.Path]::GetFullPath($RepoRoot)
$source = Join-Path $root 'tests\r240-d3d12-lifetime.cpp'
if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
    throw 'R240_CPP_SOURCE_MISSING'
}
$vcvars = $null
foreach ($version in @('18', '2026', '2022')) {
    foreach ($edition in @('Community', 'Professional', 'Enterprise', 'BuildTools')) {
        $candidate = Join-Path 'C:\Program Files\Microsoft Visual Studio' ($version + '\' + $edition + '\VC\Auxiliary\Build\vcvars64.bat')
        if (Test-Path -LiteralPath $candidate -PathType Leaf) {
            $vcvars = $candidate
            break
        }
    }
    if ($null -ne $vcvars) { break }
}
if ($null -eq $vcvars) { throw 'R240_MSVC_X64_SDK_MISSING' }

$scratch = Join-Path ([IO.Path]::GetTempPath()) ('neptune-r240-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $scratch -ErrorAction Stop | Out-Null

function Invoke-R240Child([string]$Program, [string[]]$Arguments, [string]$Label) {
    $stdout = Join-Path $scratch ($Label + '.stdout')
    $stderr = Join-Path $scratch ($Label + '.stderr')
    $process = Start-Process -FilePath $Program -ArgumentList $Arguments -WorkingDirectory $scratch -PassThru -Wait -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $out = @()
    $err = @()
    if (Test-Path -LiteralPath $stdout) { $out = @(Get-Content -LiteralPath $stdout) }
    if (Test-Path -LiteralPath $stderr) { $err = @(Get-Content -LiteralPath $stderr) }
    return [pscustomobject]@{ ExitCode = $process.ExitCode; StdOut = $out; StdErr = $err }
}

try {
    $build = Join-Path $scratch 'build.cmd'
    $exe = Join-Path $scratch 'r240-d3d12-lifetime.exe'
    $obj = Join-Path $scratch 'r240-d3d12-lifetime.obj'
    $lines = @(
        '@echo off',
        ('call "' + $vcvars + '" >nul'),
        'if errorlevel 1 exit /b 81',
        ('cl.exe /nologo /W4 /WX /EHsc /std:c++17 /Fo"' + $obj + '" /Fe"' + $exe + '" "' + $source + '" d3d12.lib dxgi.lib dxguid.lib'),
        'if errorlevel 1 exit /b 82'
    )
    [IO.File]::WriteAllLines($build, $lines, [Text.Encoding]::ASCII)
    $compile = Invoke-R240Child $env:ComSpec @('/d', '/c', $build) 'compile'
    if ($compile.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) {
        $compile.StdOut | ForEach-Object { Write-Output ('R240_COMPILER_STDOUT ' + $_) }
        $compile.StdErr | ForEach-Object { Write-Output ('R240_COMPILER_STDERR ' + $_) }
        throw ('R240_NATIVE_MSVC_COMPILATION_FAILED exit=' + $compile.ExitCode)
    }
    Write-Output ('R240_NATIVE_EXE_SHA256=' + (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash)

    $self = Invoke-R240Child $exe @('--self-test') 'selftest'
    if ($self.ExitCode -ne 0) {
        $self.StdErr | ForEach-Object { Write-Output ('R240_SELFTEST_STDERR ' + $_) }
        throw ('R240_NATIVE_SELFTEST_FAILED exit=' + $self.ExitCode)
    }
    foreach ($marker in @(
        'R240_FENCE_REMOVAL_SENTINEL_REJECTED',
        'R254_BUDGET_SCALAR_NEGATIVES_PASS cases=13',
        'R240_FIRST_DIFFERENCE_MUTANT_REJECTED byte=127',
        'R240_SYNTHETIC_PATTERN_PASS iterations=4 bytes=4096',
        'R240_NATIVE_CPP_SELFTEST_PASS'
    )) {
        if ($self.StdOut -cnotcontains $marker) {
            throw ('R240_NATIVE_SELFTEST_WITNESS_MISSING ' + $marker)
        }
    }
    $self.StdOut | ForEach-Object { Write-Output $_ }

    # A deliberately invalid command line must exit 2 and print its rejection.
    # Start-Process captures stderr without PowerShell promoting it to a fatal
    # error before the expected exit code can be inspected.
    $negative = Invoke-R240Child $exe @('--invalid-negative-control') 'bad-args'
    if ($negative.ExitCode -ne 2 -or $negative.StdErr -cnotcontains 'R240_UNSUPPORTED_MODE') {
        throw ('R240_ARGUMENT_NEGATIVE_FAILED exit=' + $negative.ExitCode)
    }
    Write-Output 'R240_ARGUMENT_NEGATIVE_REJECTED exit=2'

    # R244 deterministic child-process failure paths. These modes do not
    # create a GPU queue or submit GPU work, so they cannot hang hardware.
    $injected = @(
        @{ Mode = 'timeout'; Marker = 'R244_INJECTED_TIMEOUT_FAIL_CLOSED exit=54' },
        @{ Mode = 'premature'; Marker = 'R244_INJECTED_PREMATURE_FAIL_CLOSED exit=54' },
        @{ Mode = 'removed'; Marker = 'R244_INJECTED_REMOVED_FAIL_CLOSED exit=54' },
        @{ Mode = 'wait-failed'; Marker = 'R244_INJECTED_WAIT_FAILED_FAIL_CLOSED exit=54' }
    )
    foreach ($case in $injected) {
        $probe = Invoke-R240Child $exe @(('--inject-fence-' + $case.Mode)) ('r244-' + $case.Mode)
        if ($probe.ExitCode -ne 54) {
            throw ('R244_FAILURE_PATH_EXIT_MISMATCH case=' + $case.Mode +
                   ' expected=54 actual=' + $probe.ExitCode)
        }
        if (-not @($probe.StdErr | Where-Object {
                $_ -cmatch ('^R244_FENCE_FAIL_CLOSED case=' + $case.Mode + ' ')
            }).Count) {
            throw ('R244_FAILURE_PATH_WITNESS_MISSING case=' + $case.Mode)
        }
        if ($probe.StdErr -ccontains 'R244_OWNER_DESTRUCTOR_RAN') {
            throw ('R244_RESOURCE_OWNER_RELEASED_UNDER_UNCERTAIN_FENCE case=' + $case.Mode)
        }
        Write-Output $case.Marker
    }
    $ready = Invoke-R240Child $exe @('--inject-fence-ready') 'r244-ready'
    if ($ready.ExitCode -ne 0 -or
        $ready.StdOut -cnotcontains 'R244_INJECTED_READY_SAFE_RELEASE_PASS' -or
        $ready.StdErr -cnotcontains 'R244_OWNER_DESTRUCTOR_RAN') {
        throw ('R244_READY_PATH_MISMATCH exit=' + $ready.ExitCode)
    }
    Write-Output 'R244_INJECTED_READY_SAFE_RELEASE_PASS'
    Write-Output 'R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'
    Write-Output 'R240_NATIVE_D3D12_CI_SELFTEST_PASS'

    if ($ProbeHardware) {
        $actual = Invoke-R240Child $exe @('--probe-nvidia-4060') 'physical'
        if ($actual.ExitCode -ne 0) {
            $actual.StdOut | ForEach-Object { Write-Output ('R240_HARDWARE_STDOUT ' + $_) }
            $actual.StdErr | ForEach-Object { Write-Output ('R240_HARDWARE_STDERR ' + $_) }
            throw ('R240_PHYSICAL_EXECUTION_FAILED exit=' + $actual.ExitCode)
        }
        $complete = 'R240_PHYSICAL_D3D12_PASS adapter=10de:2882 loops=4 bytes_per_buffer=4096 gpu_copy_bytes=16384'
        if ($actual.StdOut -cnotcontains $complete) { throw 'R240_PHYSICAL_END_WITNESS_MISSING' }
        $budgets = @($actual.StdOut | Where-Object { $_ -cmatch '^R240_DXGI_SAME_PROCESS ' })
        if ($budgets.Count -ne 18) {
            throw ('R240_DXGI_SAMPLE_COUNT_MISMATCH actual=' + $budgets.Count)
        }
        foreach ($phase in @('before','live','after_release')) {
            $expectedLines = if ($phase -eq 'before') { 2 } else { 8 }
            $actualLines = @($budgets | Where-Object { $_ -cmatch ('^R240_DXGI_SAME_PROCESS phase=' + $phase + ' ') })
            if ($actualLines.Count -ne $expectedLines) {
                throw ('R240_BUDGET_PHASE_MISMATCH phase=' + $phase)
            }
        }
        foreach ($iteration in 1..4) {
            # Pre-allocation DXGI budget admission must precede the legacy
            # post-allocation live observation for this same GPU iteration.
            $beforePattern = '^R254_DXGI_PREALLOCATION_ADMITTED iteration=' + $iteration +
                ' aligned_buffer=[1-9][0-9]* batch_charge=[1-9][0-9]* margin_per_group=8388608 '
            $before = @($actual.StdOut | Where-Object { $_ -cmatch $beforePattern })
            $live = @($actual.StdOut | Where-Object {
                $_ -cmatch ('^R240_DXGI_SAME_PROCESS phase=live iteration=' + $iteration + ' group=local ')
            })
            if ($before.Count -ne 1 -or $live.Count -ne 1) {
                throw ('R254_BUDGET_ADMISSION_MISSING iteration=' + $iteration)
            }
            $beforeLine = [Array]::IndexOf([string[]]$actual.StdOut, [string]$before[0])
            $liveLine = [Array]::IndexOf([string[]]$actual.StdOut, [string]$live[0])
            if ($beforeLine -lt 0 -or $liveLine -lt 0 -or $beforeLine -ge $liveLine) {
                throw ('R254_BUDGET_ADMISSION_ORDER_INVALID iteration=' + $iteration)
            }
            foreach ($pattern in @(
                ('^R240_GPU_FENCE_COMPLETED iteration=' + $iteration + ' submitted=' + $iteration + ' completed=[0-9]+$'),
                ('^R240_GPU_READBACK_EXACT iteration=' + $iteration + ' bytes=4096$'),
                ('^R240_GPU_READBACK_MUTANT_REJECTED iteration=' + $iteration + ' first_byte=127$'),
                ('^R240_GPU_RESOURCE_OWNERS_RELEASED iteration=' + $iteration + '$')
            )) {
                if (-not @($actual.StdOut | Where-Object { $_ -cmatch $pattern }).Count) {
                    throw ('R240_PHYSICAL_FIRST_DIFFERENCE_MISSING ' + $pattern)
                }
            }
        }
        $actual.StdOut | ForEach-Object { Write-Output $_ }
        Write-Output 'R240_OWNER_PHYSICAL_D3D12_PASS gpu_copy_bytes=16384 loops=4'
    }
} finally {
    if (Test-Path -LiteralPath $scratch) {
        $node = Get-Item -LiteralPath $scratch -Force
        if ($node.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw 'R240_SCRATCH_REPARSE_REFUSED'
        }
        $links = @(Get-ChildItem -LiteralPath $scratch -Recurse -Force -Attributes ReparsePoint -ErrorAction Stop)
        if ($links.Count -ne 0) { throw 'R240_LINKED_SCRATCH_REFUSED' }
        Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction Stop
    }
    if (Test-Path -LiteralPath $scratch) { throw 'R240_SCRATCH_STILL_EXISTS' }
    Write-Output 'R240_OWNED_SCRATCH_CLEANED'
}
