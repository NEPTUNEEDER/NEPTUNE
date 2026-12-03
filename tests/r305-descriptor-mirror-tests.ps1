# R305 original synthetic boundary tests for descriptor-mirror warning evidence
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$impl=Join-Path (Split-Path -Parent $PSScriptRoot) 'tools/r305-descriptor-mirror-evidence.ps1'
if(-not (Test-Path -LiteralPath $impl -PathType Leaf)){throw 'R305_RED_IMPLEMENTATION_MISSING'}
$work=Join-Path ([IO.Path]::GetTempPath()) ('neptune-r305-test-'+[Guid]::NewGuid().ToString('N'))
$null=New-Item -ItemType Directory -Path $work -ErrorAction Stop
$cases=0
try {
    function Invoke-R305([byte[]]$Bytes,[bool]$ExpectPass,[string[]]$Markers,[switch]$WrongHash) {
        $script:cases++
        $path=Join-Path $work ('input'+$script:cases+'.log')
        $out=Join-Path $work ('output'+$script:cases+'.txt')
        $err=Join-Path $work ('error'+$script:cases+'.txt')
        [IO.File]::WriteAllBytes($path,$Bytes)
        $hash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
        if($WrongHash){$hash='0'*64}
        $params=@('-NoProfile','-NonInteractive','-File',('"'+$impl+'"'),'-LogPath',('"'+$path+'"'),'-ExpectedLogSha256',$hash)
        $p=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $params -WorkingDirectory $work -PassThru -Wait -RedirectStandardOutput $out -RedirectStandardError $err
        $lines=@(Get-Content -LiteralPath $out)
        if($ExpectPass) {
            if($p.ExitCode -ne 0 -or $lines -cnotcontains 'R305_EXACT_BYTES_AND_POLICY_PASS') {
                throw ('R305_POSITIVE_REJECTED case='+$script:cases+' exit='+$p.ExitCode+' stderr='+((Get-Content $err -TotalCount 4) -join ' '))
            }
            foreach($marker in $Markers) {
                if($lines -cnotcontains $marker){throw ('R305_MISSING_EXPECTED_OUTPUT case='+$script:cases+' marker='+$marker)}
            }
        } else {
            if($p.ExitCode -eq 0 -or $lines -ccontains 'R305_EXACT_BYTES_AND_POLICY_PASS'){
                throw ('R305_NEGATIVE_ACCEPTED case='+$script:cases)
            }
        }
    }
    $utf8=New-Object Text.UTF8Encoding($false,$true)
    $cap='2026-12-03T00:00:01.000Z WARN victory_gpu::descriptor::host: host view heap capped at 1000000; views past it read a null slot count=1245184'
    $mirror1='2026-12-03T00:00:02.000Z WARN victory_gpu::descriptor::host: title slot past the host heap index=737855 count=737855 for_draw=false'
    $mirror2='2026-12-03T00:00:03.000Z WARN victory_gpu::descriptor::host: title slot past the host heap index=738001 count=737855 for_draw=true'
    $positive=@($cap,$mirror1,$mirror2) -join [Environment]::NewLine
    Invoke-R305 ($utf8.GetBytes($positive)) $true @(
        'R305_HEAP_CAP=1000000 REQUEST=1245184 TITLE_SLOTS=737855'
        'R305_OOB_MIRROR_HIGHWATER=738001'
        'R305_OOB_MIRROR_WARNINGS=2 FOR_DRAW=1'
        'R305_FIRST_FOR_DRAW_INDEX=738001'
        'R305_VERDICT=LOGGED_MIRROR_OUT_OF_BOUNDS_NOT_GPU_SUBMISSION'
    )
    Invoke-R305 ($utf8.GetBytes($cap)) $true @(
        'R305_HEAP_CAP=1000000 REQUEST=1245184 TITLE_SLOTS=737855'
        'R305_OOB_MIRROR_WARNINGS=0 FOR_DRAW=0'
        'R305_VERDICT=UNKNOWN_NO_MIRROR_WARNING'
    )
    Write-Output 'R305_SYNTHETIC_POSITIVES_PASS cases=2'
    $negative=@(
        ($positive -replace 'index=737855 count=737855','index=737854 count=737855')
        ($positive -replace 'for_draw=true','for_draw=guess')
        ($positive -replace 'victory_gpu::descriptor::host: title slot','other::spoof: title slot')
        ($positive -replace '2026-12-03T00:00:03.000Z WARN','NO_TIMESTAMP WARN')
        ($positive -replace 'index=738001 count=737855','index=738001 count=700000')
        ($positive -replace '1000000; views','0; views')
        ($positive -replace 'count=1245184','count=10')
    )
    foreach($case in $negative){Invoke-R305 ($utf8.GetBytes($case)) $false @()}
    Invoke-R305 ($utf8.GetBytes($positive)) $false @() -WrongHash
    $badBytes=[byte[]](@(0xFF,0xFE,0xF0)+@($utf8.GetBytes($positive)))
    Invoke-R305 $badBytes $false @()
    Write-Output 'R305_SYNTHETIC_NEGATIVES_PASS cases=9'
} finally {
    if((Get-Item -LiteralPath $work).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'R305_OWNED_DIR_IS_LINK'}
    if(@(Get-ChildItem -LiteralPath $work -Recurse -Force -Attributes ReparsePoint).Count -ne 0){throw 'R305_UNEXPECTED_SYMLINK'}
    Remove-Item -LiteralPath $work -Force -Recurse -ErrorAction Stop
    Write-Output 'R305_OWNED_TEST_SCRATCH_CLEANED'
}
