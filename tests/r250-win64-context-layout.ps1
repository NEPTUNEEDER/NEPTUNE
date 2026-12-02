# R250 independent Windows SDK ABI layout oracle, owner/CI.
[CmdletBinding()]
param([string]$RepoRoot = (Join-Path $PSScriptRoot '..'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath($RepoRoot)
$source = Join-Path $root 'tests\r250-win64-context-layout.cpp'
if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw 'R250_SOURCE_MISSING' }
$vswhere = 'C:\Program Files (x86)\Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path -LiteralPath $vswhere -PathType Leaf)) { throw 'R250_VSWHERE_MISSING' }
$vs = @(& $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath)
if ($LASTEXITCODE -ne 0 -or $vs.Count -ne 1 -or -not $vs[0]) { throw 'R250_MSVC_NOT_FOUND' }
$vcvars = Join-Path $vs[0] 'VC\Auxiliary\Build\vcvars64.bat'
if (-not (Test-Path -LiteralPath $vcvars -PathType Leaf)) { throw 'R250_VCVARS64_NOT_FOUND' }
$scratch = Join-Path ([IO.Path]::GetTempPath()) ('neptune-r250-' + [Guid]::NewGuid().ToString('N'))
if (Test-Path -LiteralPath $scratch) { throw 'R250_SCRATCH_COLLISION' }
[void][IO.Directory]::CreateDirectory($scratch)
function Invoke-R250([string]$Executable, [string[]]$Arguments, [string]$Label) {
    $out = Join-Path $scratch ($Label + '.stdout')
    $err = Join-Path $scratch ($Label + '.stderr')
    $p = Start-Process -FilePath $Executable -ArgumentList $Arguments -WorkingDirectory $scratch -PassThru -Wait -RedirectStandardOutput $out -RedirectStandardError $err
    return [pscustomobject]@{
        ExitCode = $p.ExitCode
        StdOut = @(Get-Content -LiteralPath $out -ErrorAction SilentlyContinue)
        StdErr = @(Get-Content -LiteralPath $err -ErrorAction SilentlyContinue)
    }
}
try {
    $build = Join-Path $scratch 'build.cmd'
    $exe = Join-Path $scratch 'r250-layout.exe'
    $obj = Join-Path $scratch 'r250-layout.obj'
    [IO.File]::WriteAllLines($build, @(
        '@echo off',
        ('call "' + $vcvars + '" >nul'),
        'if errorlevel 1 exit /b 81',
        ('cl.exe /nologo /W4 /WX /EHsc /std:c++17 /Fo"' + $obj + '" /Fe"' + $exe + '" "' + $source + '" /link /INCREMENTAL:NO'),
        'if errorlevel 1 exit /b 82'
    ), [Text.Encoding]::ASCII)
    $compile = Invoke-R250 $env:ComSpec @('/d', '/c', $build) 'build'
    if ($compile.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) {
        $compile.StdOut | ForEach-Object { Write-Output ('R250_MSVC_STDOUT ' + $_) }
        $compile.StdErr | ForEach-Object { Write-Output ('R250_MSVC_STDERR ' + $_) }
        throw ('R250_CONTEXT_ABI_COMPILE_FAILED exit=' + $compile.ExitCode)
    }
    $positive = Invoke-R250 $exe @() 'positive'
    if ($positive.ExitCode -ne 0 -or $positive.StdOut -cnotcontains 'R250_WIN64_CONTEXT_LAYOUT_PASS bytes=1232 flags=0x100003') {
        throw ('R250_CONTEXT_ABI_RUNTIME_FAILED exit=' + $positive.ExitCode)
    }
    $positive.StdOut | ForEach-Object { Write-Output $_ }
    $negativeBuild = Join-Path $scratch 'negative.cmd'
    [IO.File]::WriteAllLines($negativeBuild, @(
        '@echo off',
        ('call "' + $vcvars + '" >nul'),
        'if errorlevel 1 exit /b 81',
        ('cl.exe /nologo /W4 /WX /EHsc /std:c++17 /c /DR250_MUTATED_CONTEXT_RSP /Fo"' + (Join-Path $scratch 'mutant.obj') + '" "' + $source + '"'),
        'if errorlevel 1 exit /b 82'
    ), [Text.Encoding]::ASCII)
    $negative = Invoke-R250 $env:ComSpec @('/d', '/c', $negativeBuild) 'negative'
    if ($negative.ExitCode -eq 0 -or
        (($negative.StdOut + $negative.StdErr) -join "\n") -notmatch 'R250_MUTATED_CONTEXT_OFFSET_MUST_FAIL') {
        throw ('R250_LAYOUT_MUTANT_NOT_CAUGHT exit=' + $negative.ExitCode)
    }
    Write-Output 'R250_MUTATED_CONTEXT_OFFSET_REJECTED'
    Write-Output 'R250_NATIVE_CONTEXT_ABI_PASS'
} finally {
    Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction Stop
    if (Test-Path -LiteralPath $scratch) { throw 'R250_SCRATCH_NOT_CLEANED' }
    Write-Output 'R250_OWNED_SCRATCH_CLEANED'
}
