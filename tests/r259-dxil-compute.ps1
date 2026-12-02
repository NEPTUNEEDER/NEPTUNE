# SPDX-License-Identifier: CC0-1.0
[CmdletBinding()]
param(
    [string]$RepoRoot = (Join-Path $PSScriptRoot '..'),
    [switch]$ProbeHardware
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$root = [IO.Path]::GetFullPath($RepoRoot)
$source = Join-Path $root 'tests\r259-dxil-compute.cpp'
$shader = Join-Path $root 'tests\r259-dxil-compute.hlsl'
if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw 'R259_NATIVE_SOURCE_MISSING' }
if (-not (Test-Path -LiteralPath $shader -PathType Leaf)) { throw 'R259_SHADER_SOURCE_MISSING' }
$vcvars = $null
foreach ($version in @('18','2026','2022')) {
    foreach ($edition in @('Community','Professional','Enterprise','BuildTools')) {
        $candidate = Join-Path 'C:\Program Files\Microsoft Visual Studio' ($version + '\' + $edition + '\VC\Auxiliary\Build\vcvars64.bat')
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { $vcvars = $candidate; break }
    }
    if ($vcvars) { break }
}
if (-not $vcvars) { throw 'R259_MSVC_X64_MISSING' }
# R271: source/tool-identity keyed precompile output outside the repository.
$precompiler = Join-Path $root 'scripts\precompile-dxil.ps1'
if (-not (Test-Path -LiteralPath $precompiler -PathType Leaf)) { throw 'R271_PRECOMPILER_MISSING' }
$scratch = Join-Path ([IO.Path]::GetTempPath()) ('neptune-r259-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $scratch -ErrorAction Stop | Out-Null
try {
    $dxil = Join-Path $scratch 'compute.dxil'
    $prewarm = @(& pwsh -NoProfile -NonInteractive -File $precompiler -ShaderPath $shader 2>&1 | ForEach-Object { $_.ToString() })
    $prewarmExit = $LASTEXITCODE
    $prewarm | ForEach-Object { Write-Output $_ }
    if ($prewarmExit -ne 0) { throw ('R271_DXIL_PREWARM_FAILED exit=' + $prewarmExit) }
    $paths = @($prewarm | Where-Object { $_.StartsWith('R271_DXIL_PATH=') })
    $hashes = @($prewarm | Where-Object { $_.StartsWith('R271_DXIL_SHA256=') })
    if ($paths.Count -ne 1 -or $hashes.Count -ne 1) { throw 'R271_DXIL_PREWARM_RECEIPT_MISSING' }
    $cachedPath = $paths[0].Substring('R271_DXIL_PATH='.Length)
    $expectedHash = $hashes[0].Substring('R271_DXIL_SHA256='.Length)
    if ($expectedHash -cnotmatch '^[0-9A-F]{64}$' -or -not (Test-Path -LiteralPath $cachedPath -PathType Leaf)) {
        throw 'R271_DXIL_CACHE_RECEIPT_REJECTED'
    }
    Copy-Item -LiteralPath $cachedPath -Destination $dxil -ErrorAction Stop
    if ((Get-FileHash -LiteralPath $dxil -Algorithm SHA256).Hash -cne $expectedHash) {
        throw 'R271_DXIL_CACHE_COPY_DIVERGED'
    }
    Write-Output 'R271_R259_DXIL_CACHE_CONSUMED_PASS'
    $exe = Join-Path $scratch 'r259-dxil-compute.exe'
    $build = Join-Path $scratch 'build.cmd'
    $lines = @(
        '@echo off',
        ('call "' + $vcvars + '" >nul'),
        'if errorlevel 1 exit /b 81',
        ('cl.exe /nologo /W4 /WX /EHsc /std:c++17 /Fo"' + (Join-Path $scratch 'r259.obj') + '" /Fe"' + $exe + '" "' + $source + '" d3d12.lib dxgi.lib dxguid.lib'),
        'if errorlevel 1 exit /b 82'
    )
    [IO.File]::WriteAllLines($build, $lines, [Text.Encoding]::ASCII)
    $compileOut = Join-Path $scratch 'compile.stdout'
    $compileErr = Join-Path $scratch 'compile.stderr'
    & $env:ComSpec /d /c $build 1> $compileOut 2> $compileErr
    $compileExit = $LASTEXITCODE
    foreach ($log in @($compileOut, $compileErr)) {
        if (Test-Path -LiteralPath $log) {
            $lines = @(Get-Content -LiteralPath $log)
            $lines | Select-Object -First 40 | ForEach-Object { Write-Output ('R259_COMPILER ' + $_) }
            if ($lines.Count -gt 40) { Write-Output ('R259_COMPILER_LINES_OMITTED count=' + ($lines.Count - 40)) }
        }
    }
    if ($compileExit -ne 0 -or -not (Test-Path -LiteralPath $exe)) {
        throw ('R259_NATIVE_COMPILE_FAILED exit=' + $compileExit)
    }
    Write-Output ('R259_DXIL_SHA256=' + (Get-FileHash -LiteralPath $dxil -Algorithm SHA256).Hash)
    Write-Output ('R259_EXE_SHA256=' + (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash)
    & $exe --self-test
    if ($LASTEXITCODE -ne 0) { throw 'R259_SELFTEST_FAILED' }
    Write-Output 'R259_NATIVE_SELFTEST_PASS'
    $badArgs = Join-Path $scratch 'bad-args.stderr'
    & $exe --invalid 2> $badArgs
    if ($LASTEXITCODE -ne 2 -or
        (Get-Content -LiteralPath $badArgs -Raw) -cnotmatch 'R259_UNSUPPORTED_ARGUMENT') {
        throw 'R259_BAD_ARGUMENT_ACCEPTED'
    }
    Write-Output 'R259_BAD_ARGUMENT_REJECTED exit=2'
    $badShader = Join-Path $scratch 'missing.dxil'
    $badDxilError = Join-Path $scratch 'bad-dxil.stderr'
    & $exe --probe $badShader 2> $badDxilError
    if ($LASTEXITCODE -ne 20 -or
        (Get-Content -LiteralPath $badDxilError -Raw) -cnotmatch 'R259_DXIL_INPUT_REJECTED') {
        throw 'R259_MISSING_DXIL_ACCEPTED'
    }
    Write-Output 'R259_MISSING_DXIL_REJECTED exit=20'
    if ($ProbeHardware) {
        & $exe --probe $dxil
        if ($LASTEXITCODE -ne 0) { throw 'R259_PHYSICAL_PROBE_FAILED' }
        Write-Output 'R259_PHYSICAL_DXIL_COMPUTE_PASS'
    }
} finally {
    if (Test-Path -LiteralPath $scratch) {
        if (@(Get-ChildItem -LiteralPath $scratch -Recurse -Force -Attributes ReparsePoint).Count -ne 0) { throw 'R259_SCRATCH_REPARSE_REFUSED' }
        Remove-Item -LiteralPath $scratch -Recurse -Force
    }
    Write-Output 'R259_OWNED_SCRATCH_CLEANED'
}
