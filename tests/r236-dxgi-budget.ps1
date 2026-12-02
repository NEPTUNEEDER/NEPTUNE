[CmdletBinding()]
param([Parameter(Mandatory = $true)][string]$RepoRoot, [switch]$SelfTestOnly)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Need([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
}
$root = (Resolve-Path -LiteralPath $RepoRoot).Path
$source = Join-Path $root 'tests\r236-dxgi-budget.c'
Need (Test-Path -LiteralPath $source -PathType Leaf) 'R236_SOURCE_MISSING'
$expectedSha = '0994f03e98c7eff1e3e78ec5da1d33b3e1f99615753a7717c57816ce2b5e1f5f'
Need ((Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -ieq $expectedSha) 'R236_SOURCE_HASH_DRIFT'
$vswhere = 'C:\Program Files (x86)\Microsoft Visual Studio\Installer\vswhere.exe'
Need (Test-Path -LiteralPath $vswhere -PathType Leaf) 'R236_VSWHERE_MISSING'
$vs = @(& $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath)
Need ($LASTEXITCODE -eq 0 -and $vs.Count -eq 1 -and [bool]$vs[0]) 'R236_MSVC_NOT_FOUND'
$vcvars = Join-Path $vs[0] 'VC\Auxiliary\Build\vcvars64.bat'
Need (Test-Path -LiteralPath $vcvars -PathType Leaf) 'R236_VCVARS_MISSING'
$scratchParent = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { [IO.Path]::GetTempPath() }
Need (Test-Path -LiteralPath $scratchParent -PathType Container) 'R236_TEMP_PARENT_MISSING'
$scratch = Join-Path $scratchParent ('NEPTUNE-R236-' + [Guid]::NewGuid().ToString('N'))
Need (-not (Test-Path -LiteralPath $scratch)) 'R236_SCRATCH_COLLISION'
[void][IO.Directory]::CreateDirectory($scratch)
try {
    Push-Location $scratch
    try {
        $cmd = 'call "' + $vcvars + '" >nul && cl.exe /nologo /W4 /WX /Od /MD /TC /GS ' +
            '/Fo:r236-probe.obj /Fe:r236-probe.exe "' + $source +
            '" /link /INCREMENTAL:NO dxgi.lib dxguid.lib'
        # Redirect to owned files. A CI parent may capture stdout and hide
        # all MSVC diagnostics when this script fails before returning.
        # Stream the original compiler output on failure via stderr.
        $compileStdout = Join-Path $scratch 'compile.stdout'
        $compileStderr = Join-Path $scratch 'compile.stderr'
        $PSNativeCommandUseErrorActionPreference = $false
        & $env:ComSpec /d /c $cmd 1> $compileStdout 2> $compileStderr
        $compileExit = $LASTEXITCODE
        $compileOutput = @(Get-Content -LiteralPath $compileStdout -ErrorAction SilentlyContinue)
        $compileErrors = @(Get-Content -LiteralPath $compileStderr -ErrorAction SilentlyContinue)
        if ($compileExit -ne 0) {
            foreach ($line in @($compileOutput) + @($compileErrors)) {
                [Console]::Error.WriteLine([string]$line)
            }
            throw ('R236_NATIVE_MSVC_BUILD_FAILED exit=' + $compileExit)
        }
        $compileOutput | ForEach-Object { Write-Output $_ }
        $exe = Join-Path $scratch 'r236-probe.exe'
        Need (Test-Path -LiteralPath $exe -PathType Leaf) 'R236_NATIVE_EXE_MISSING'
        Write-Output ('R236_NATIVE_EXE_SHA256=' + (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash)
        $tests = @(& $exe --selftest)
        Need ($LASTEXITCODE -eq 0 -and $tests -ccontains 'R236_SDK_STRUCT_CONTRACT_PASS fields=4 bytes=32 groups=0,1') 'R236_ABI_SELFTEST_FAIL'
        $tests | ForEach-Object { Write-Output $_ }
        $badOut = Join-Path $scratch 'bad.stdout'
        $badErr = Join-Path $scratch 'bad.stderr'
        & $exe --invalid 1> $badOut 2> $badErr
        $negativeExit = $LASTEXITCODE
        Need ($negativeExit -eq 2) 'R236_INVALID_ARG_ACCEPTED'
        Need ((Get-Content -LiteralPath $badErr -Raw) -match 'R236_BAD_ARGUMENT') 'R236_WRONG_ARGUMENT_REJECTION'
        Write-Output 'R236_BAD_ARGUMENT_NEGATIVE_PASS exit=2'
        if ($SelfTestOnly) {
            Write-Output 'R236_CI_COMPILE_ONLY_PASS'
        } else {
        $observed = @(& $exe --probe)
        Need ($LASTEXITCODE -eq 0) 'R236_PHYSICAL_GPU_QUERY_FAILED'
        $counts = @($observed | Where-Object { $_ -match '^R236_READ_ONLY_DXGI_QUERY_PASS adapters=([0-9]+)$' })
        Need ($counts.Count -eq 1) 'R236_PHYSICAL_MARKER_MISSING'
        $count = [int]($counts[0].Split('=')[-1])
        Need ($count -ge 1 -and $count -le 16) 'R236_ADAPTER_COUNT_BOUNDS'
        $segments = @($observed | Where-Object { $_ -match '^R236_SEGMENT ' })
        Need ($segments.Count -eq 2 * $count) 'R236_SEGMENT_ROW_MISMATCH'
        $rx = '^R236_SEGMENT adapter=([0-9]+) group=(local|nonlocal) budget_bytes=([0-9]+) current_usage_bytes=([0-9]+) available_for_reservation_bytes=([0-9]+) current_reservation_bytes=([0-9]+)$'
        foreach ($segment in $segments) {
            Need ($segment -match $rx) 'R236_SEGMENT_FORMAT_INVALID'
        }
        $observed | ForEach-Object { Write-Output $_ }
        Write-Output ('R236_PHYSICAL_GPU_DXGI_PASS adapters=' + $count)
        }
        Need ((Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -ieq $expectedSha) 'R236_SOURCE_MUTATED_DURING_TEST'
    } finally {
        Pop-Location
    }
} finally {
    if (Test-Path -LiteralPath $scratch -PathType Container) {
        $dir = Get-Item -LiteralPath $scratch -Force
        Need (-not [bool]($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) 'R236_SCRATCH_LINK_REFUSE_DELETE'
        Need (@(Get-ChildItem -LiteralPath $scratch -Recurse -Force -Attributes ReparsePoint).Count -eq 0) 'R236_SCRATCH_CHILD_LINK_REFUSE_DELETE'
        Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction Stop
        Need (-not (Test-Path -LiteralPath $scratch)) 'R236_SCRATCH_REMAINS'
        Write-Output 'R236_OWNED_SCRATCH_CLEANED'
    }
}
