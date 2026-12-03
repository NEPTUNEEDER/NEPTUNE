# R302 bounded, byte-pinned Victory fault log classification.
# Untrusted owner-private stderr is data only; no DLL, title or command executes.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$LogPath,
    [Parameter(Mandatory=$true)]
    [ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedLogSha256
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
function Hash-R302([byte[]]$bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '') }
    finally { $sha.Dispose() }
}
if (-not (Test-Path -LiteralPath $LogPath -PathType Leaf)) { throw 'R302_LOG_NOT_FOUND' }
$fi = Get-Item -LiteralPath $LogPath -ErrorAction Stop
if ($fi.Length -le 0 -or $fi.Length -gt 1048576) { throw 'R302_LOG_SIZE_REJECTED' }
$expected = $ExpectedLogSha256.ToUpperInvariant()
$before = (Get-FileHash -LiteralPath $LogPath -Algorithm SHA256).Hash
if ($before -cne $expected) { throw 'R302_LOG_DIGEST_MISMATCH' }
$bytes = [IO.File]::ReadAllBytes($fi.FullName)
if ($bytes.Length -ne $fi.Length -or (Hash-R302 $bytes) -cne $expected) {
    throw 'R302_PARSED_BYTES_IDENTITY_MISMATCH'
}
$utf8 = New-Object System.Text.UTF8Encoding($false, $true)
try { $source = $utf8.GetString($bytes) }
catch { throw 'R302_INVALID_UTF8' }
if ($source.IndexOf([char]0) -ge 0) { throw 'R302_EMBEDDED_NUL_REJECTED' }
# Permit only normal SGR color codes from tracing. Strip; do not interpret.
$text = [regex]::Replace($source, '\x1b\[[0-9;]*m', '')
if ($text.IndexOf([char]27) -ge 0) { throw 'R302_UNSUPPORTED_ESCAPE_SEQUENCE' }
$counts = [int[]]@(0,0,0,0,0)
foreach ($line in ($text -split "`r?`n")) {
    if ($line -cmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]+)?Z[ \t]+WARN[ ]+victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline[ ]+slot=0x(218|1c8)[ ]') { $counts[0]++ }
    if ($line -cmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]+)?Z[ \t]+WARN[ ]+victory_gpu::descriptor::host: host view heap capped at [0-9]+; views past it read a null slot[ ]+count=[0-9]+') { $counts[1]++ }
    if ($line -cmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]+)?Z[ \t]+WARN[ ]+victory_gpu::draw: a texture picked by index changed after its upload with nothing to tell of it: uploaded again') { $counts[2]++ }
    if ($line -cmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]+)?Z[ \t]+WARN[ ]+victory_hle::modules::kernel: a host DLL outside the host policy: refused') { $counts[3]++ }
    if ($line -cmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]+)?Z[ \t]+WARN[ ]+victory_hle::modules::dstorage: dstorage: BCPack requests fail: BCPack tables not bundled: VICTORY_BCPACK_TABLES_PATH is unset') { $counts[4]++ }
}
$after = (Get-FileHash -LiteralPath $LogPath -Algorithm SHA256).Hash
if ($after -cne $expected) { throw 'R302_LOG_CHANGED_DURING_CLASSIFICATION' }
Write-Output 'R302_CLASSIFIER_PASS'
Write-Output ('R302_PSO_FALLBACK_WARNINGS=' + $counts[0])
Write-Output ('R302_DESCRIPTOR_CAP_WARNINGS=' + $counts[1])
Write-Output ('R302_TEXTURE_REFRESH_WARNINGS=' + $counts[2])
Write-Output ('R302_HOST_POLICY_WARNINGS=' + $counts[3])
Write-Output ('R302_BCPACK_TABLES_UNAVAILABLE=' + $counts[4])
# This is one known failing DStorage path; not proof of black-frame causality.
Write-Output ('R302_DATA_PATH_STATUS=' + $(if($counts[4] -gt 0){'BLOCKED'}else{'UNKNOWN'}))
# Logs are warnings, not an instrumented guest draw / DXGI Present stream.
Write-Output 'R302_GUEST_PRESENT_STATUS=UNKNOWN'
