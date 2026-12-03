# R303 - owner native D3D12 descriptor heap capacity, independent from any title.
# Compile C fixture in an owned transient directory; no executable or title assets published.
[CmdletBinding()]
param([switch]$SelfTestOnly)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$src = Join-Path $PSScriptRoot 'R303-D3D12-CAPACITY.c'
$expected = '457FBEE53E2EB4EC1EFD764975FA31BD600878A59126AB9618D513E1DB3FEF15'
if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { throw 'R303_SOURCE_MISSING' }
if ((Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash -cne $expected) {
    throw 'R303_SOURCE_HASH_DRIFT'
}
$vcvars = $null
foreach ($version in @('18','2026','2022')) {
    foreach ($edition in @('Community','Professional','Enterprise','BuildTools')) {
        $path = Join-Path 'C:\Program Files\Microsoft Visual Studio' ($version+'\'+$edition+'\VC\Auxiliary\Build\vcvars64.bat')
        if (Test-Path -LiteralPath $path -PathType Leaf) { $vcvars = $path; break }
    }
    if ($vcvars) { break }
}
if (!$vcvars) { throw 'R303_NATIVE_MSVC_X64_MISSING' }

$scratch = Join-Path ([IO.Path]::GetTempPath()) ('neptune-r303-native-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $scratch -ErrorAction Stop | Out-Null
try {
    $exe = Join-Path $scratch 'r303.exe'
    $obj = Join-Path $scratch 'r303.obj'
    $build = Join-Path $scratch 'build.cmd'
    [IO.File]::WriteAllLines($build, @(
        '@echo off',
        ('call "' + $vcvars + '" >nul'),
        'if errorlevel 1 exit /b 81',
        ('cl.exe /nologo /W4 /WX /wd4201 /TC /c /Fo"' + $obj + '" "' + $src + '"'),
        'if errorlevel 1 exit /b 82',
        ('link.exe /nologo /SUBSYSTEM:CONSOLE /OUT:"' + $exe + '" "' + $obj + '" d3d12.lib dxgi.lib dxguid.lib'),
        'if errorlevel 1 exit /b 83'
    ), [Text.Encoding]::ASCII)

    Push-Location $scratch
    try {
        & $env:ComSpec /d /c $build
        if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $exe -PathType Leaf)) {
            throw ('R303_COMPILE_FAILED exit=' + $LASTEXITCODE)
        }
        Write-Output ('R303_NATIVE_EXE_SHA256=' + (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash)

        function Invoke-R303([string]$Mode, [string]$Prefix) {
            $stdout=Join-Path $scratch ($Prefix+'.stdout')
            $stderr=Join-Path $scratch ($Prefix+'.stderr')
            $process=Start-Process -FilePath $exe -ArgumentList @($Mode) -WorkingDirectory $scratch -PassThru -Wait -RedirectStandardOutput $stdout -RedirectStandardError $stderr
            return [pscustomobject]@{
                ExitCode=$process.ExitCode
                Stdout=@(Get-Content -LiteralPath $stdout)
                Stderr=@(Get-Content -LiteralPath $stderr)
            }
        }
        $self = Invoke-R303 '--self-test' 'selftest'
        if ($self.ExitCode -ne 0 -or $self.Stdout -cnotcontains 'R303_SCALAR_COUNTS_AND_ABI_PASS') {
            throw ('R303_SCALAR_SELFTEST_FAIL exit='+$self.ExitCode+' stderr='+($self.Stderr -join ';'))
        }
        Write-Output 'R303_SCALAR_COUNTS_AND_ABI_PASS'
        $bad = Invoke-R303 '--bad-mode' 'negative'
        if ($bad.ExitCode -ne 2 -or $bad.Stderr -cnotcontains 'R303_UNSUPPORTED_MODE') {
            throw 'R303_CLI_NEGATIVE_ACCEPTED'
        }
        Write-Output 'R303_ARGUMENT_NEGATIVE_PASS'
        if (-not $SelfTestOnly) {
            $probe=Invoke-R303 '--probe-rtx4060' 'probe'
            if ($probe.ExitCode -ne 0) {
                $probe.Stdout|ForEach-Object {Write-Output $_}
                throw ('R303_PHYSICAL_PROBE_FAIL exit='+$probe.ExitCode+' stderr='+($probe.Stderr -join ';'))
            }
            $adapter = @($probe.Stdout|Where-Object {$_ -cmatch '^R303_ADAPTER vendor=10DE device=2882 tier=[1-3]$'})
            $heaps = @($probe.Stdout|Where-Object {$_ -cmatch '^R303_HEAP count=[0-9]+ hr=0x[0-9A-F]{8} ok=[01]$'})
            $counts=@($heaps|ForEach-Object {if($_ -cmatch 'count=(\d+)') {[int]$matches[1]}})
            if ($adapter.Count -ne 1 -or $heaps.Count -ne 6 -or
               (@(Compare-Object $counts @(999999,1000000,1000001,1245184,1507328,2097152)).Count -ne 0) -or
               $probe.Stdout -cnotcontains 'R303_PROBE_COMPLETE_NO_GPU_SUBMISSION') {
                throw 'R303_PHYSICAL_OUTPUT_CONTRACT_FAIL'
            }
            $probe.Stdout|ForEach-Object { Write-Output $_ }
            Write-Output 'R303_PHYSICAL_CAPACITY_OBSERVED'
        }
        if ((Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash -cne $expected) {
            throw 'R303_SOURCE_CHANGED'
        }
    } finally { Pop-Location }
} finally {
    $item = Get-Item -LiteralPath $scratch -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'R303_TEMP_REPARSE_REFUSED' }
    if (@(Get-ChildItem -LiteralPath $scratch -Recurse -Attributes ReparsePoint -Force).Count -ne 0) {
        throw 'R303_TEMP_LINK_REFUSED'
    }
    Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction Stop
    Write-Output 'R303_OWNED_SCRATCH_CLEANED'
}
