# R217: map identical raw file bytes to both Git blob object formats.
# SHA-1 is an identifier only; SHA-256 remains the independent integrity check.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, ParameterSetName = 'raw-file')][string]$LiteralPath,
    [Parameter(Mandatory = $true, ParameterSetName = 'git-blob')][string]$GitRepository,
    [Parameter(Mandatory = $true, ParameterSetName = 'git-blob')][string]$GitObjectId,
    [string]$ExpectedFileSha256 = '',
    [string]$ExpectedBlobSha1 = '',
    [string]$ExpectedBlobSha256 = ''
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Assert-Hex([string]$Actual, [string]$Expected, [string]$Name, [int]$Digits) {
    if ($Expected.Length -eq 0) { return }
    if ($Expected -cnotmatch ('\A[0-9a-fA-F]{' + $Digits + '}\z')) {
        throw ('R217_INVALID_EXPECTED_' + $Name)
    }
    if ($Actual -cne $Expected.ToLowerInvariant()) {
        throw ('R217_' + $Name + '_MISMATCH')
    }
}

function Invoke-GitBytes([string]$ArgString, [string]$WorkDir) {
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = 'git.exe'
    $psi.Arguments = $ArgString
    $psi.WorkingDirectory = $WorkDir
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $p = New-Object Diagnostics.Process
    $p.StartInfo = $psi
    $output = New-Object IO.MemoryStream
    try {
        if (-not $p.Start()) { throw 'R217_GIT_PROCESS_NOT_STARTED' }
        $p.StandardOutput.BaseStream.CopyTo($output)
        $err = $p.StandardError.ReadToEnd()
        $p.WaitForExit()
        if ($p.ExitCode -ne 0) { throw ('R217_GIT_COMMAND_FAILED ' + $ArgString + ' ' + $err) }
        return ,($output.ToArray())
    } finally {
        $output.Dispose()
        $p.Dispose()
    }
}
if ($PSCmdlet.ParameterSetName -ceq 'git-blob') {
    $repo = [IO.Path]::GetFullPath($GitRepository)
    if (-not (Test-Path -LiteralPath (Join-Path $repo '.git'))) { throw 'R217_NOT_GIT_WORKSPACE' }
    if ($GitObjectId -cnotmatch '\A(?:[0-9a-fA-F]{40}|[0-9a-fA-F]{64})\z') {
        throw 'R217_INVALID_GIT_OBJECT_ID'
    }
    $oid = $GitObjectId.ToLowerInvariant()
    $format = [Text.Encoding]::ASCII.GetString((Invoke-GitBytes 'rev-parse --show-object-format' $repo)).Trim()
    if ($format -cnotin @('sha1', 'sha256')) { throw 'R217_UNSUPPORTED_GIT_OBJECT_FORMAT' }
    if ($oid.Length -ne $(if ($format -ceq 'sha1') { 40 } else { 64 })) { throw 'R217_GIT_OBJECT_ID_FORMAT_MISMATCH' }
    $kind = [Text.Encoding]::ASCII.GetString((Invoke-GitBytes ('cat-file -t ' + $oid) $repo)).Trim()
    if ($kind -cne 'blob') { throw 'R217_GIT_OBJECT_NOT_BLOB' }
    $sizeText = [Text.Encoding]::ASCII.GetString((Invoke-GitBytes ('cat-file -s ' + $oid) $repo)).Trim()
    $size = 0L
    if (-not [long]::TryParse($sizeText, [ref]$size) -or $size -lt 0) { throw 'R217_INVALID_GIT_BLOB_LENGTH' }
    if ($size -gt 16777216) { throw 'R217_INPUT_TOO_LARGE' }
    $bytes = Invoke-GitBytes ('cat-file blob ' + $oid) $repo
    if ($bytes.LongLength -ne $size) { throw 'R217_GIT_OBJECT_LENGTH_MISMATCH' }
} else {
    if (-not (Test-Path -LiteralPath $LiteralPath -PathType Leaf)) { throw 'R217_INPUT_NOT_FILE' }
    $full = [IO.Path]::GetFullPath($LiteralPath)
    $info = New-Object IO.FileInfo($full)
    if ($info.Length -gt 16777216) { throw 'R217_INPUT_TOO_LARGE' }
    # Raw working-file bytes can differ from Git's canonical blob via CRLF/filters.
    $bytes = [IO.File]::ReadAllBytes($full)
}
$prefix = [Text.Encoding]::ASCII.GetBytes(('blob ' + [string]$bytes.LongLength + [char]0))
$blob = New-Object byte[] ($prefix.Length + $bytes.Length)
[Buffer]::BlockCopy($prefix, 0, $blob, 0, $prefix.Length)
[Buffer]::BlockCopy($bytes, 0, $blob, $prefix.Length, $bytes.Length)
$sha1 = [Security.Cryptography.SHA1]::Create()
$sha256 = [Security.Cryptography.SHA256]::Create()
try {
    $oid1 = ([BitConverter]::ToString($sha1.ComputeHash($blob))).Replace('-', '').ToLowerInvariant()
    $oid256 = ([BitConverter]::ToString($sha256.ComputeHash($blob))).Replace('-', '').ToLowerInvariant()
    $file256 = ([BitConverter]::ToString($sha256.ComputeHash($bytes))).Replace('-', '').ToLowerInvariant()
} finally {
    $sha1.Dispose()
    $sha256.Dispose()
}
if ($PSCmdlet.ParameterSetName -ceq 'git-blob') {
    if ($format -ceq 'sha1' -and $oid1 -cne $oid) { throw 'R217_SOURCE_GIT_SHA1_MISMATCH' }
    if ($format -ceq 'sha256' -and $oid256 -cne $oid) { throw 'R217_SOURCE_GIT_SHA256_MISMATCH' }
    Write-Output ('R217_SOURCE_GIT_FORMAT=' + $format)
    Write-Output ('R217_SOURCE_GIT_OID=' + $oid)
} else {
    Write-Output 'R217_SOURCE_KIND=raw-file'
}
Assert-Hex $file256 $ExpectedFileSha256 'FILE_SHA256' 64
Assert-Hex $oid1 $ExpectedBlobSha1 'BLOB_SHA1' 40
Assert-Hex $oid256 $ExpectedBlobSha256 'BLOB_SHA256' 64
Write-Output ('R217_SIZE_BYTES=' + $bytes.LongLength)
Write-Output ('R217_FILE_SHA256=' + $file256)
Write-Output ('R217_GIT_BLOB_SHA1=' + $oid1)
Write-Output ('R217_GIT_BLOB_SHA256=' + $oid256)
Write-Output 'R217_DUAL_BLOB_ID_PASS'
