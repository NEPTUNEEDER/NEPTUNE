[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$tool = Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\git-blob-pair.ps1'
if (-not (Test-Path -LiteralPath $tool -PathType Leaf)) { throw 'R217_TOOL_MISSING' }
$base = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { $env:TEMP }
$scratch = Join-Path $base ('r217-synthetic-' + [guid]::NewGuid().ToString('N'))
if (Test-Path -LiteralPath $scratch) { throw 'R217_SCRATCH_COLLISION' }
[void][IO.Directory]::CreateDirectory($scratch)
$casesPassed = 0
$negativePassed = 0
function Require-Result([string[]]$Lines, [string]$Key) {
    $matches = @($Lines | Where-Object { $_ -like ($Key + '=*') })
    if ($matches.Count -ne 1) { throw ('R217_MISSING_OUTPUT_KEY ' + $Key) }
    return $matches[0].Substring($Key.Length + 1)
}
# Only paths inside the script-created scratch root can be removed.
# Windows may briefly return DIRECTORY_NOT_EMPTY after Git processes exit.
# Retry is bounded; persistent failures remain errors.
function Remove-OwnedScratch([string]$Path, [int]$InjectFailures = 0) {
    $owner = [IO.Path]::GetFullPath($scratch).TrimEnd([char]'\')
    $candidate = [IO.Path]::GetFullPath($Path).TrimEnd([char]'\')
    $owned = $candidate.Equals($owner, [StringComparison]::OrdinalIgnoreCase) -or
        $candidate.StartsWith($owner + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)
    if (-not $owned) { throw 'R219_SCRATCH_PATH_NOT_OWNED' }
    if ($InjectFailures -lt 0 -or $InjectFailures -gt 8) { throw 'R219_BAD_FAULT_INJECTION' }
    for ($attempt = 1; $attempt -le 8; $attempt++) {
        if (-not (Test-Path -LiteralPath $candidate)) { return ($attempt - 1) }
        try {
            if ($attempt -le $InjectFailures) { throw 'R219_SYNTHETIC_DELETE_TRANSIENT' }
            Remove-Item -LiteralPath $candidate -Recurse -Force -ErrorAction Stop
            if (-not (Test-Path -LiteralPath $candidate)) { return $attempt }
        } catch {
            if ($attempt -eq 8) { throw 'R219_SCRATCH_CLEANUP_EXHAUSTED' }
        }
        if ($attempt -eq 8) { throw 'R219_SCRATCH_CLEANUP_EXHAUSTED' }
        Start-Sleep -Milliseconds (50 * $attempt)
    }
    throw 'R219_UNREACHABLE'
}
try {
    # Three deterministic teardown negatives: transient retry, exhausted retry,
    # and refusal to delete an unowned path. All fixtures are under our GUID root.
    $probe = Join-Path $scratch 'cleanup-probe'
    [void][IO.Directory]::CreateDirectory($probe)
    [IO.File]::WriteAllBytes((Join-Path $probe 'synthetic.bin'), [byte[]]@(0, 1, 2))
    $attempts = Remove-OwnedScratch -Path $probe -InjectFailures 1
    if ($attempts -ne 2 -or (Test-Path -LiteralPath $probe)) { throw 'R219_RETRY_PATH_DID_NOT_RECOVER' }
    Write-Output 'R219_CLEANUP_TRANSIENT_RETRY_PASS attempts=2'

    [void][IO.Directory]::CreateDirectory($probe)
    [IO.File]::WriteAllBytes((Join-Path $probe 'synthetic.bin'), [byte[]]@(4, 5, 6))
    $caught = $false
    try { [void](Remove-OwnedScratch -Path $probe -InjectFailures 8) }
    catch { $caught = $_.Exception.Message -like '*R219_SCRATCH_CLEANUP_EXHAUSTED*' }
    if (-not $caught -or -not (Test-Path -LiteralPath $probe)) {
        throw 'R219_EXHAUSTION_FAILED_OPEN'
    }
    Write-Output 'R219_CLEANUP_EXHAUSTION_NEGATIVE_PASS attempts=8'
    [void](Remove-OwnedScratch -Path $probe)

    $caught = $false
    try { [void](Remove-OwnedScratch -Path (Split-Path $scratch -Parent)) }
    catch { $caught = $_.Exception.Message -like '*R219_SCRATCH_PATH_NOT_OWNED*' }
    if (-not $caught) { throw 'R219_UNOWNED_PATH_ACCEPTED' }
    Write-Output 'R219_CLEANUP_SCOPE_NEGATIVE_PASS'

    $sha1Repo = Join-Path $scratch 'git-sha1'
    $sha256Repo = Join-Path $scratch 'git-sha256'
    git.exe init -q --object-format=sha1 $sha1Repo
    if ($LASTEXITCODE -ne 0) { throw 'R217_SHA1_REPOSITORY_INIT_FAILED' }
    git.exe init -q --object-format=sha256 $sha256Repo
    if ($LASTEXITCODE -ne 0) { throw 'R217_SHA256_REPOSITORY_INIT_FAILED' }
    if ((git.exe -C $sha1Repo rev-parse --show-object-format) -cne 'sha1') { throw 'R217_SHA1_OBJECT_FORMAT_WRONG' }
    if ((git.exe -C $sha256Repo rev-parse --show-object-format) -cne 'sha256') { throw 'R217_SHA256_OBJECT_FORMAT_WRONG' }
    $fixture = Join-Path $scratch 'original-fixture.bin'
    $byteSet = New-Object byte[] 1024
    for ($i = 0; $i -lt $byteSet.Length; $i++) { $byteSet[$i] = [byte]($i % 256) }
    $cases = @(
        [byte[]]@(),
        [Text.Encoding]::ASCII.GetBytes('synthetic'),
        [Text.Encoding]::UTF8.GetBytes('synthetic thai ' + [char]0x0e01),
        [byte[]]@(0, 1, 0, 255),
        [byte[]]@(65, 13, 10, 66, 10, 67),
        $byteSet
    )
    foreach ($bytes in $cases) {
        [IO.File]::WriteAllBytes($fixture, $bytes)
        $out = @(& powershell.exe -NoProfile -NonInteractive -File $tool -LiteralPath $fixture)
        if ($LASTEXITCODE -ne 0) { throw ('R217_TOOL_POSITIVE_FAILED case=' + $casesPassed) }
        $sha1 = (git.exe -C $sha1Repo hash-object --no-filters $fixture).Trim()
        if ($LASTEXITCODE -ne 0) { throw 'R217_GIT_SHA1_ORACLE_FAILED' }
        $sha256 = (git.exe -C $sha256Repo hash-object --no-filters $fixture).Trim()
        if ($LASTEXITCODE -ne 0) { throw 'R217_GIT_SHA256_ORACLE_FAILED' }
        $file256 = (Get-FileHash -LiteralPath $fixture -Algorithm SHA256).Hash.ToLowerInvariant()
        if ((Require-Result $out 'R217_GIT_BLOB_SHA1') -cne $sha1) { throw ('R217_SHA1_DIFFERENCE_CASE=' + $casesPassed) }
        if ((Require-Result $out 'R217_GIT_BLOB_SHA256') -cne $sha256) { throw ('R217_SHA256_DIFFERENCE_CASE=' + $casesPassed) }
        if ((Require-Result $out 'R217_FILE_SHA256') -cne $file256) { throw ('R217_RAW_SHA256_DIFFERENCE_CASE=' + $casesPassed) }
        if ((Require-Result $out 'R217_SIZE_BYTES') -cne [string]$bytes.Length) { throw 'R217_LENGTH_DIFFERENCE' }
        $casesPassed++
    }
    $canonicalCases = 0
    foreach ($bytes in $cases) {
        [IO.File]::WriteAllBytes($fixture, $bytes)
        $sha1 = (git.exe -C $sha1Repo hash-object -w --no-filters $fixture).Trim()
        if ($LASTEXITCODE -ne 0) { throw 'R217_SHA1_OBJECT_WRITE_FAILED' }
        $sha256 = (git.exe -C $sha256Repo hash-object -w --no-filters $fixture).Trim()
        if ($LASTEXITCODE -ne 0) { throw 'R217_SHA256_OBJECT_WRITE_FAILED' }
        foreach ($source in @(@($sha1Repo, $sha1, 'sha1'), @($sha256Repo, $sha256, 'sha256'))) {
            $out = @(& powershell.exe -NoProfile -NonInteractive -File $tool -GitRepository $source[0] -GitObjectId $source[1])
            if ($LASTEXITCODE -ne 0) { throw 'R217_CANONICAL_GIT_BLOB_READ_FAILED' }
            if ((Require-Result $out 'R217_SOURCE_GIT_FORMAT') -cne $source[2]) { throw 'R217_CANONICAL_SOURCE_FORMAT_DRIFT' }
            if ((Require-Result $out 'R217_SOURCE_GIT_OID') -cne $source[1]) { throw 'R217_CANONICAL_SOURCE_ID_DRIFT' }
            if ((Require-Result $out 'R217_GIT_BLOB_SHA1') -cne $sha1) { throw 'R217_CANONICAL_SHA1_DIFFERENCE' }
            if ((Require-Result $out 'R217_GIT_BLOB_SHA256') -cne $sha256) { throw 'R217_CANONICAL_SHA256_DIFFERENCE' }
            $canonicalCases++
        }
    }
    Write-Output ('R217_CANONICAL_BLOB_ORACLE_PASS reads=' + $canonicalCases)
    $badExpectations = @(
        @('-ExpectedFileSha256', ('0' * 64), 'R217_FILE_SHA256_MISMATCH'),
        @('-ExpectedBlobSha1', ('0' * 40), 'R217_BLOB_SHA1_MISMATCH'),
        @('-ExpectedBlobSha256', ('0' * 64), 'R217_BLOB_SHA256_MISMATCH'),
        @('-ExpectedBlobSha1', 'nothex', 'R217_INVALID_EXPECTED_BLOB_SHA1')
    )
    foreach ($case in $badExpectations) {
        $previousPreference = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        try {
            $out = @(& powershell.exe -NoProfile -NonInteractive -File $tool -LiteralPath $fixture $case[0] $case[1] 2>&1)
            $exitCode = $LASTEXITCODE
        } finally {
            $ErrorActionPreference = $previousPreference
        }
        if ($exitCode -eq 0 -or ($out | Out-String) -notlike ('*' + $case[2] + '*')) {
            throw ('R217_NEGATIVE_ACCEPTED ' + $case[2])
        }
        $negativePassed++
    }
    $large = Join-Path $scratch 'oversize'
    $f = [IO.File]::Open($large, [IO.FileMode]::CreateNew)
    try { $f.SetLength(16777217) } finally { $f.Dispose() }
    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = @(& powershell.exe -NoProfile -NonInteractive -File $tool -LiteralPath $large 2>&1)
        $exitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $previousPreference
    }
    if ($exitCode -eq 0 -or ($out | Out-String) -notlike '*R217_INPUT_TOO_LARGE*') {
        throw 'R217_OVERSIZE_ACCEPTED'
    }
    $negativePassed++
    Write-Output ('R217_GIT_INDEPENDENT_ORACLE_PASS fixtures=' + $casesPassed + ' formats=sha1,sha256')
    Write-Output ('R217_NEGATIVE_CONTROLS_PASS cases=' + $negativePassed)
} finally {
    [void](Remove-OwnedScratch -Path $scratch)
    if (Test-Path -LiteralPath $scratch) { throw 'R217_SYNTHETIC_CLEANUP_FAILED' }
}
Write-Output 'R217_SYNTHETIC_SCRATCH_REMOVED'
Write-Output 'R217_GIT_BLOB_PAIR_TEST_PASS'
