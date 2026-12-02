[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$RepoRoot
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Need($Condition, [string]$Label) {
    if (-not $Condition) { throw $Label }
}
$root = (Resolve-Path -LiteralPath $RepoRoot).Path
$source = Join-Path $root 'tests\r222-native-loader.c'
$def = Join-Path $root 'tests\r247-exports.def'
Need (Test-Path -LiteralPath $def -PathType Leaf) 'R247_EXPORT_DEFINITION_MISSING'
Need (Test-Path -LiteralPath $source -PathType Leaf) 'R222_ORACLE_C_SOURCE_MISSING'
$vswhere = 'C:\Program Files (x86)\Microsoft Visual Studio\Installer\vswhere.exe'
Need (Test-Path -LiteralPath $vswhere -PathType Leaf) 'R222_VSWHERE_MISSING'
$vs = @(& $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath)
Need ($LASTEXITCODE -eq 0 -and $vs.Count -eq 1 -and $vs[0]) 'R222_MSVC_INSTALLATION_UNKNOWN'
$vcvars = Join-Path $vs[0] 'VC\Auxiliary\Build\vcvars64.bat'
Need (Test-Path -LiteralPath $vcvars -PathType Leaf) 'R222_VCVARS64_MISSING'

# Build outside the repository, uniquely owned by this invocation.
$scratchParent = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { $env:TEMP }
Need (Test-Path -LiteralPath $scratchParent -PathType Container) 'R222_NO_SCRATCH_PARENT'
$scratch = Join-Path $scratchParent ('NEPTUNE-R222-' + [Guid]::NewGuid().ToString('N'))
Need (-not (Test-Path -LiteralPath $scratch)) 'R222_SCRATCH_COLLISION'
[void][IO.Directory]::CreateDirectory($scratch)
$complete = $false
try {
    Push-Location $scratch
    try {
        $dllName = 'r222-synthetic.dll'
        $hostName = 'r222-native-host.exe'
        $baseArgs = '/nologo /W4 /WX /Od /MD /TC /Z7 /GS'
        $dllCmd = 'call "' + $vcvars + '" >nul && cl.exe ' + $baseArgs +
            ' /DR222_BUILD_DLL /LD /Fo:r222-dll.obj /Fe:' + $dllName +
            ' "' + $source + '" /link /INCREMENTAL:NO /DEF:"' + $def + '"'
        & $env:ComSpec /d /c $dllCmd
        Need ($LASTEXITCODE -eq 0) 'R222_MSVC_DLL_BUILD_FAILED'
        $hostCmd = 'call "' + $vcvars + '" >nul && cl.exe ' + $baseArgs +
            ' /Fo:r222-host.obj /Fe:' + $hostName +
            ' "' + $source + '" /link /INCREMENTAL:NO'
        & $env:ComSpec /d /c $hostCmd
        Need ($LASTEXITCODE -eq 0) 'R222_MSVC_HOST_BUILD_FAILED'
        $dll = Join-Path $scratch $dllName
        $hostExe = Join-Path $scratch $hostName
        Need ((Test-Path -LiteralPath $dll -PathType Leaf) -and
            (Test-Path -LiteralPath $hostExe -PathType Leaf)) 'R222_NATIVE_BINARIES_MISSING'
        $dllHash = (Get-FileHash -LiteralPath $dll -Algorithm SHA256).Hash
        $hostHash = (Get-FileHash -LiteralPath $hostExe -Algorithm SHA256).Hash
        Write-Output ('R222_DLL_SHA256=' + $dllHash)
        Write-Output ('R222_HOST_SHA256=' + $hostHash)
        $actual = @(& $hostExe $dll)
        Need ($LASTEXITCODE -eq 0) 'R222_NATIVE_LOADER_FAILED'
        foreach ($marker in @('R222_LOADER_IMPORT_BINDING_PASS', 'R222_TLS_ATTACH_ORDER_PASS', 'R222_STATIC_TLS_THREAD_ISOLATION_PASS', 'R222_MISSING_EXPORT_NEGATIVE_PASS', 'R247_WIN64_ORDINAL_ABI_PASS', 'R247_WIN64_FORWARDER_PASS')) {
            Need ($actual -ccontains $marker) ('R222_NATIVE_MARKER_MISSING ' + $marker)
        }
        $actual | ForEach-Object { Write-Output $_ }

        $absent = Join-Path $scratch 'does-not-exist.dll'
        Need (-not (Test-Path -LiteralPath $absent)) 'R222_MISSING_NEGATIVE_COLLISION'
        $negative = @(& $hostExe $absent --expect-missing)
        Need ($LASTEXITCODE -eq 0 -and $negative -ccontains 'R222_MISSING_DLL_NEGATIVE_PASS') 'R222_MISSING_DLL_NEGATIVE_FAILED'
        $negative | ForEach-Object { Write-Output $_ }

        # One controlled source mutation in our own scratch: invert process TLS
        # callback order. The real Windows host must reject it at event 1.
        $originalC = [IO.File]::ReadAllText($source)
        $mutationAnchor = 'r222_record(11);'
        Need ($originalC.Split(@($mutationAnchor), [StringSplitOptions]::None).Length -eq 2) 'R222_MUTATION_ANCHOR_DRIFT'
        $mutantSource = Join-Path $scratch 'r222-mutant.c'
        [IO.File]::WriteAllText($mutantSource, $originalC.Replace($mutationAnchor, 'r222_record(13);'), [Text.UTF8Encoding]::new($false))
        $mutantDll = Join-Path $scratch 'r222-mutant.dll'
        $mutantCmd = 'call "' + $vcvars + '" >nul && cl.exe ' + $baseArgs +
            ' /DR222_BUILD_DLL /LD /Fo:r222-mutant.obj /Fe:r222-mutant.dll' +
            ' "' + $mutantSource + '" /link /INCREMENTAL:NO /DEF:"' + $def + '"'
        & $env:ComSpec /d /c $mutantCmd
        Need ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $mutantDll -PathType Leaf)) 'R222_NATIVE_MUTANT_BUILD_FAILED'
        $mutantOut = Join-Path $scratch 'r222-mutant.stdout'
        $mutantErr = Join-Path $scratch 'r222-mutant.stderr'
        $savedEap = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            & $hostExe $mutantDll 1> $mutantOut 2> $mutantErr
            $mutantExit = $LASTEXITCODE
        } finally { $ErrorActionPreference = $savedEap }
        Need ($mutantExit -eq 2 -and ((Get-Content -LiteralPath $mutantErr -Raw) -match 'R222_FAIL=TLS/DllMain process attach order')) 'R222_NATIVE_MUTANT_NOT_CAUGHT'
        Write-Output 'R222_NATIVE_EVENT_ORDER_MUTANT_REJECTED'

        # R247 named forwarder-alias mutation: scratch DEF only.
        $defSource = [IO.File]::ReadAllText($def)
        $anchor = 'r247_forwarded_pid=KERNEL32.GetCurrentProcessId'
        Need ($defSource.Split(@($anchor), [StringSplitOptions]::None).Length -eq 2) 'R247_FORWARDER_ANCHOR_DRIFT'
        $mutDef = Join-Path $scratch 'r247-bad-forwarder.def'
        [IO.File]::WriteAllText($mutDef, $defSource.Replace($anchor, 'r247_wrong_forwarded_pid=KERNEL32.GetCurrentProcessId'), [Text.UTF8Encoding]::new($false))
        $badDll = Join-Path $scratch 'r247-bad-forwarder.dll'
        $badCmd = 'call "' + $vcvars + '" >nul && cl.exe ' + $baseArgs +
            ' /DR222_BUILD_DLL /LD /Fo:r247-bad.obj /Fe:r247-bad-forwarder.dll' +
            ' "' + $source + '" /link /INCREMENTAL:NO /DEF:"' + $mutDef + '"'
        & $env:ComSpec /d /c $badCmd
        Need ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $badDll -PathType Leaf)) 'R247_FORWARDER_MUTANT_BUILD_FAILED'
        $badOut = Join-Path $scratch 'r247-bad-forwarder.stdout'
        $badErr = Join-Path $scratch 'r247-bad-forwarder.stderr'
        $savedEap = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            & $hostExe $badDll 1> $badOut 2> $badErr
            $badExit = $LASTEXITCODE
        } finally { $ErrorActionPreference = $savedEap }
        Need ($badExit -eq 2 -and
            ((Get-Content -LiteralPath $badErr -Raw) -match 'R222_FAIL=R247_FORWARDED_EXPORT')) 'R247_FORWARDER_MUTANT_NOT_REJECTED'
        Need ((Get-Content -LiteralPath $badOut -Raw) -notmatch 'R247_WIN64_FORWARDER_PASS') 'R247_FORWARDER_FALSE_PASS'
        Write-Output 'R247_FORWARDER_MUTANT_REJECTED'

        $env:R222_NATIVE_DLL_PATH = $dll
        $env:CARGO_TARGET_DIR = Join-Path $scratch 'cargo-target'
        try {
            $cargoResults = @(& cargo.exe test --manifest-path (Join-Path $root 'Cargo.toml') --locked --offline --test r222_loader -- --ignored --test-threads=1)
            Need ($LASTEXITCODE -eq 0) 'R222_RUST_MAPPED_DLL_DIFFERENTIAL_FAILED'
            Need (($cargoResults -join "`n") -match 'test result: ok\. 2 passed;') 'R222_RUST_EXPECTED_TEST_COUNT_MISMATCH'
            $cargoResults | ForEach-Object { Write-Output $_ }
        } finally {
            Remove-Item Env:R222_NATIVE_DLL_PATH -ErrorAction SilentlyContinue
            Remove-Item Env:CARGO_TARGET_DIR -ErrorAction SilentlyContinue
        }
        Need ((Get-FileHash -LiteralPath $dll -Algorithm SHA256).Hash -ceq $dllHash) 'R222_NATIVE_DLL_MUTATED'
        Write-Output 'R222_REAL_WINDOWS_LOADER_DIFFERENTIAL_PASS'
        $complete = $true
    } finally { Pop-Location }
} finally {
    if ($complete -and (Test-Path -LiteralPath $scratch)) {
        for ($attempt = 0; $attempt -lt 5; ++$attempt) {
            try {
                Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction Stop
                break
            } catch {
                if ($attempt -eq 4) { throw }
                Start-Sleep -Milliseconds 100
            }
        }
        Need (-not (Test-Path -LiteralPath $scratch)) 'R222_SCRATCH_CLEANUP_FAILED'
        Write-Output 'R222_OWNED_SCRATCH_CLEANED'
    }
}
