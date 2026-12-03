# R302 original test-first owner log classification. No title data.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$tool = Join-Path (Join-Path $PSScriptRoot '..\tools') 'r302-victory-faults.ps1'
if (-not (Test-Path -LiteralPath $tool -PathType Leaf)) {
    throw 'R302_RED_IMPLEMENTATION_MISSING'
}
$dir = Join-Path ([IO.Path]::GetTempPath()) ('NEPTUNE-R302-' + [Guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $dir -ErrorAction Stop)
$inputPath = Join-Path $dir 'SECRET_SENTINEL_R302.stderr'
$utf8 = New-Object Text.UTF8Encoding($false, $true)
function Write-Fixture([string]$Content) {
    [IO.File]::WriteAllText($inputPath, $Content, $utf8)
    return (Get-FileHash -LiteralPath $inputPath -Algorithm SHA256).Hash
}
function Invoke-Faults([string]$Hash) {
    $ErrorActionPreference = 'Continue'
    $out = @(& powershell.exe -NoLogo -NoProfile -NonInteractive -File $tool -LogPath $inputPath -ExpectedLogSha256 $Hash 2>&1 | ForEach-Object { $_.ToString() })
    $rc = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    return [pscustomobject]@{Exit=$rc;Output=($out -join "`n")}
}
function MustReject([string]$Label, [string]$Hash) {
    $result = Invoke-Faults $Hash
    if ($result.Exit -eq 0 -or $result.Output -match 'R302_CLASSIFIER_PASS') {
        throw ('R302_FALSE_PASS_' + $Label)
    }
}
try {
    $synthetic = @(
        '2026-12-02T23:01:25Z  WARN victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline slot=0x218 calls=1'
        '2026-12-02T23:01:26Z  WARN victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline slot=0x1c8 calls=1'
        '2026-12-02T23:01:27Z  WARN victory_gpu::descriptor::host: host view heap capped at 1000000; views past it read a null slot count=1245184'
        '2026-12-02T23:01:28Z  WARN victory_hle::modules::kernel: a host DLL outside the host policy: refused dll="[REDACTED]"'
        '2026-12-02T23:01:36Z  WARN victory_gpu::draw: a texture picked by index changed after its upload with nothing to tell of it: uploaded again'
        '2026-12-02T23:01:42Z  WARN victory_hle::modules::dstorage: dstorage: BCPack requests fail: BCPack tables not bundled: VICTORY_BCPACK_TABLES_PATH is unset (more at debug)'
    ) -join "`n"
    $sha = Write-Fixture $synthetic
    $ok = Invoke-Faults $sha
    if ($ok.Exit -ne 0) { throw ('R302_POSITIVE_FAILED exit=' + $ok.Exit + ' ' + $ok.Output) }
    foreach($expected in @(
        'R302_CLASSIFIER_PASS',
        'R302_PSO_FALLBACK_WARNINGS=2',
        'R302_DESCRIPTOR_CAP_WARNINGS=1',
        'R302_TEXTURE_REFRESH_WARNINGS=1',
        'R302_HOST_POLICY_WARNINGS=1',
        'R302_BCPACK_TABLES_UNAVAILABLE=1',
        'R302_DATA_PATH_STATUS=BLOCKED',
        'R302_GUEST_PRESENT_STATUS=UNKNOWN'
    )) {
        if (($ok.Output -split "`n") -cnotcontains $expected) {throw ('R302_MISSING_MARKER ' + $expected)}
    }
    if ($ok.Output -match 'SECRET_SENTINEL_R302|23:01:|0x218|0x1c8') {throw 'R302_PRIVATE_DETAILS_LEAKED'}
    Write-Output 'R302_SYNTHETIC_CLASSIFICATION_PASS'

    MustReject 'WRONG_HASH' ('0' * 64)
    [IO.File]::AppendAllText($inputPath, 'forged', $utf8)
    MustReject 'MUTATED_BYTES' $sha
    [IO.File]::WriteAllBytes($inputPath, [byte[]]@(0xff,0xfe,0xfd))
    MustReject 'INVALID_UTF8' ((Get-FileHash $inputPath -Algorithm SHA256).Hash)
    [IO.File]::WriteAllBytes($inputPath, [byte[]]@(65,0,66))
    MustReject 'NUL' ((Get-FileHash $inputPath -Algorithm SHA256).Hash)
    [IO.File]::WriteAllBytes($inputPath, (New-Object byte[] 1048577))
    MustReject 'OVERSIZE' ((Get-FileHash $inputPath -Algorithm SHA256).Hash)

    $clean = Write-Fixture ('R302_BCPACK_TABLES_UNAVAILABLE=1' + "`n" + 'untrusted line without module marker')
    $other = Invoke-Faults $clean
    if($other.Exit -ne 0 -or ($other.Output -split "`n") -cnotcontains 'R302_DATA_PATH_STATUS=UNKNOWN' -or
       ($other.Output -split "`n") -cnotcontains 'R302_BCPACK_TABLES_UNAVAILABLE=0'){
        throw 'R302_FALSE_BLOCKER_FROM_UNTRUSTED_LINE'
    }
    # A plausible-looking warning nested in non-logger text must not be
    # elevated to a real logged DStorage failure.
    $spoof = Write-Fixture ('FORGED WARN victory_hle::modules::dstorage: dstorage: BCPack requests fail: BCPack tables not bundled: VICTORY_BCPACK_TABLES_PATH is unset')
    $spoofResult = Invoke-Faults $spoof
    if($spoofResult.Exit -ne 0 -or ($spoofResult.Output -split "`n") -cnotcontains 'R302_BCPACK_TABLES_UNAVAILABLE=0' -or
       ($spoofResult.Output -split "`n") -cnotcontains 'R302_DATA_PATH_STATUS=UNKNOWN') {
        throw 'R302_FORGED_LOGGER_PREFIX_ACCEPTED'
    }
    Write-Output 'R302_LOGGER_PREFIX_NEGATIVE_PASS'
    Write-Output 'R302_NEGATIVE_CONTROLS_PASS cases=6'
    Write-Output 'R302_OWNER_LOG_CLASSIFIER_TEST_PASS'
}
finally {
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction Stop
}
