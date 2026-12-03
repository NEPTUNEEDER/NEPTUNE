# R302 owner-private title warning differential. Read-only, no game data emitted.
# A pinned warning log is not an attestation of rendered frames or causality.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$LogPath,
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedLogSha256
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if (-not [IO.Path]::IsPathRooted($LogPath)) { throw 'R302_LOG_NOT_ABSOLUTE' }
$path = [IO.Path]::GetFullPath($LogPath)
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw 'R302_LOG_NOT_FOUND' }
$file = Get-Item -LiteralPath $path -Force -ErrorAction Stop
if (($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
    throw 'R302_LOG_REPARSE_REFUSED'
}
if ($file.Length -eq 0 -or $file.Length -gt 1048576) {
    throw 'R302_LOG_SIZE_INVALID'
}
$expected = $ExpectedLogSha256.ToUpperInvariant()
$before = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToUpperInvariant()
if ($before -cne $expected) { throw 'R302_LOG_SHA_MISMATCH' }
$bytes = [IO.File]::ReadAllBytes($path)
if ($bytes.Length -eq 0 -or $bytes.Length -gt 1048576) { throw 'R302_LOG_SIZE_INVALID' }
$sha = [Security.Cryptography.SHA256]::Create()
try {
    $actual = [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '')
} finally {
    $sha.Dispose()
}
if ($actual -cne $expected) { throw 'R302_LOG_SHA_MISMATCH' }
try {
    $text = (New-Object System.Text.UTF8Encoding($false, $true)).GetString($bytes)
} catch [System.Text.DecoderFallbackException] {
    throw 'R302_LOG_UTF8_INVALID'
}
if ($text.Contains([char]0)) { throw 'R302_LOG_NUL' }
$lines = [regex]::Split($text, '\r?\n')
if ($lines.Count -gt 10000) { throw 'R302_LOG_TOO_MANY_LINES' }
$slots = @{ '1c8' = 0; '218' = 0 }
$bcpack = 0
$firstPipeline = $null
$firstBcpack = $null
foreach ($rawLine in $lines) {
    # Strip terminal colors before parsing. Never print raw logs or pointers.
    $line = [regex]::Replace($rawLine, '\x1b\[[0-9;]*[A-Za-z]', '')
    $pipeline = $line.Contains('victory_gpu::device') -and
        $line.Contains('a pipeline creation method that is not implemented')
    $missingTables = $line.Contains('victory_hle::modules::dstorage') -and
        $line.Contains('BCPack requests fail') -and
        $line.Contains('BCPack tables not bundled')
    if (-not $pipeline -and -not $missingTables) { continue }
    $time = [regex]::Match($line, '^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?Z)')
    if (-not $time.Success) { throw 'R302_TIMESTAMP_INVALID' }
    try {
        $at = [DateTimeOffset]::Parse(
            $time.Groups[1].Value,
            [Globalization.CultureInfo]::InvariantCulture,
            [Globalization.DateTimeStyles]::AssumeUniversal
        )
    } catch {
        throw 'R302_TIMESTAMP_INVALID'
    }
    if ($pipeline) {
        $slotMatch = [regex]::Match($line, '\bslot=0x([0-9a-fA-F]+)\b')
        if (-not $slotMatch.Success) { throw 'R302_UNKNOWN_PIPELINE_SLOT' }
        $slot = $slotMatch.Groups[1].Value.ToLowerInvariant().TrimStart('0')
        if ($slot -cne '1c8' -and $slot -cne '218') { throw 'R302_UNKNOWN_PIPELINE_SLOT' }
        $slots[$slot] = [int]$slots[$slot] + 1
        if ($null -eq $firstPipeline -or $at -lt $firstPipeline) { $firstPipeline = $at }
    }
    if ($missingTables) {
        $bcpack++
        if ($null -eq $firstBcpack -or $at -lt $firstBcpack) { $firstBcpack = $at }
    }
}
if (($slots['1c8'] + $slots['218'] + $bcpack) -eq 0) {
    throw 'R302_NO_TARGET_WARNINGS'
}
$after = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToUpperInvariant()
if ($after -cne $expected) { throw 'R302_LOG_CHANGED_DURING_READ' }
# Success markers are emitted only after the source bytes are checked twice.
Write-Output ('R302_LOG_SHA256=' + $expected)
Write-Output ('R302_PIPELINE_SLOT_0218_WARNINGS=' + $slots['218'])
Write-Output ('R302_PIPELINE_SLOT_01C8_WARNINGS=' + $slots['1c8'])
Write-Output ('R302_BCPACK_WARNINGS=' + $bcpack)
if ($null -ne $firstPipeline -and $null -ne $firstBcpack) {
    $delta = [long][math]::Round(($firstBcpack - $firstPipeline).TotalMilliseconds)
    Write-Output ('R302_FIRST_PIPELINE_TO_BCPACK_MS=' + $delta)
} else {
    Write-Output 'R302_FIRST_PIPELINE_TO_BCPACK_MS=UNKNOWN'
}
Write-Output 'R302_BLACK_FRAME_CAUSE=UNKNOWN'
Write-Output 'R302_PRESENT_ROWS=NOT_TESTED'
Write-Output 'R302_WARNINGS_AUDIT_PASS'
