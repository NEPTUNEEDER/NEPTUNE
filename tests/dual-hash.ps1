# R217 - dual content digest over one bounded, read-only stream.
# Git object IDs are separate from raw file digests.
[CmdletBinding()]
param(
    [string]$Path = '',
    [string]$ExpectedSha1 = '',
    [string]$ExpectedSha256 = '',
    [ValidateRange(0, 67108864)][long]$MaxBytes = 67108864,
    [switch]$SelfTest
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-DualDigest([IO.Stream]$Stream, [long]$Limit) {
    $one = [Security.Cryptography.IncrementalHash]::CreateHash([Security.Cryptography.HashAlgorithmName]::SHA1)
    $two = [Security.Cryptography.IncrementalHash]::CreateHash([Security.Cryptography.HashAlgorithmName]::SHA256)
    try {
        $buffer = [byte[]]::new(65536)
        [long]$total = 0
        while (($count = $Stream.Read($buffer, 0, $buffer.Length)) -gt 0) {
            if ($count -gt ($Limit - $total)) { throw 'R217_BYTES_OVER_LIMIT' }
            $one.AppendData($buffer, 0, $count)
            $two.AppendData($buffer, 0, $count)
            $total += $count
        }
        $first = [BitConverter]::ToString($one.GetHashAndReset()).Replace('-', '').ToLowerInvariant()
        $second = [BitConverter]::ToString($two.GetHashAndReset()).Replace('-', '').ToLowerInvariant()
        return [pscustomobject]@{ Bytes = $total; Sha1 = $first; Sha256 = $second }
    }
    finally {
        $one.Dispose()
        $two.Dispose()
    }
}

function Assert-DigestPair($Digest, [string]$Sha1, [string]$Sha256) {
    if ($Sha1 -cnotmatch '^[0-9a-fA-F]{40}$' -or $Sha256 -cnotmatch '^[0-9a-fA-F]{64}$') {
        throw 'R217_EXPECTED_DIGEST_FORMAT'
    }
    if ($Digest.Sha1 -cne $Sha1.ToLowerInvariant()) { throw 'R217_SHA1_MISMATCH' }
    if ($Digest.Sha256 -cne $Sha256.ToLowerInvariant()) { throw 'R217_SHA256_MISMATCH' }
}

function Expect-Rejection([scriptblock]$Probe, [string]$Reason) {
    $actual = $null
    try { & $Probe } catch { $actual = $_.Exception.Message }
    if ($actual -cne $Reason) {
        throw "R217_MUTANT_NOT_REJECTED expected=$Reason actual=$actual"
    }
}

if ($SelfTest) {
    if ($Path -or $ExpectedSha1 -or $ExpectedSha256) { throw 'R217_SELFTEST_ARGUMENTS' }
    $expected1 = 'a9993e364706816aba3e25717850c26c9cd0d89d'
    $expected256 = 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'
    $stream = [IO.MemoryStream]::new([Text.Encoding]::ASCII.GetBytes('abc'), $false)
    try { $digest = Get-DualDigest $stream 3 } finally { $stream.Dispose() }
    if ($digest.Bytes -ne 3) { throw 'R217_VECTOR_LENGTH_WRONG' }
    Assert-DigestPair $digest $expected1 $expected256

    $empty = [IO.MemoryStream]::new([byte[]]::new(0), $false)
    try { $zero = Get-DualDigest $empty 0 } finally { $empty.Dispose() }
    if ($zero.Bytes -ne 0) { throw 'R217_EMPTY_VECTOR_LENGTH_WRONG' }
    Assert-DigestPair $zero 'da39a3ee5e6b4b0d3255bfef95601890afd80709' 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'

    Expect-Rejection { Assert-DigestPair $digest ('0' + $expected1.Substring(1)) $expected256 } 'R217_SHA1_MISMATCH'
    Expect-Rejection { Assert-DigestPair $digest $expected1 ('0' + $expected256.Substring(1)) } 'R217_SHA256_MISMATCH'
    Expect-Rejection { Assert-DigestPair $digest $expected1 'bad' } 'R217_EXPECTED_DIGEST_FORMAT'

    $mutation = [IO.MemoryStream]::new([Text.Encoding]::ASCII.GetBytes('abd'), $false)
    try { $changed = Get-DualDigest $mutation 3 } finally { $mutation.Dispose() }
    if ($changed.Sha1 -ceq $digest.Sha1 -or $changed.Sha256 -ceq $digest.Sha256) { throw 'R217_MUTATION_UNDETECTED' }
    Expect-Rejection { Assert-DigestPair $changed $expected1 $expected256 } 'R217_SHA1_MISMATCH'

    $overLimit = [IO.MemoryStream]::new([Text.Encoding]::ASCII.GetBytes('abc'), $false)
    try { Expect-Rejection { $null = Get-DualDigest $overLimit 2 } 'R217_BYTES_OVER_LIMIT' }
    finally { $overLimit.Dispose() }
    Write-Output 'R217_DUAL_HASH_SELFTEST_PASS vectors=2 mutants=5 same_stream=PASS'
    exit 0
}

if ([string]::IsNullOrWhiteSpace($Path)) { throw 'R217_PATH_REQUIRED' }
if ([bool]$ExpectedSha1 -ne [bool]$ExpectedSha256) { throw 'R217_PAIRED_EXPECTATIONS_REQUIRED' }
if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw 'R217_FILE_MISSING' }

$stream = [IO.File]::Open(
    [IO.Path]::GetFullPath($Path),
    [IO.FileMode]::Open,
    [IO.FileAccess]::Read,
    [IO.FileShare]::Read
)
try {
    if ($stream.Length -gt $MaxBytes) { throw 'R217_BYTES_OVER_LIMIT' }
    $digest = Get-DualDigest $stream $MaxBytes
}
finally { $stream.Dispose() }

if ($ExpectedSha1) { Assert-DigestPair $digest $ExpectedSha1 $ExpectedSha256 }
Write-Output ('R217_FILE_DUAL_HASH bytes=' + $digest.Bytes +
    ' sha1=' + $digest.Sha1 + ' sha256=' + $digest.Sha256)
if ($ExpectedSha1) { Write-Output 'R217_FILE_DUAL_HASH_MATCH_PASS' }
