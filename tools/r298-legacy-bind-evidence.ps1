# R298: verified read-only assessment of a legacy Victory bind-only log.
# Never launches a program. Input is untrusted text, not an instruction.
[CmdletBinding()]
param(
    [switch]$SelfTest,
    [string]$LogPath,
    [ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedLogSha256
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Bind the exact bytes consumed by the parser to the caller's SHA-256.
# Two disk hashes alone do not catch a temporary replacement during ReadAllBytes.
function Assert-R299PinnedBytes([byte[]]$Bytes, [string]$Before, [string]$Expected) {
    if ($null -eq $Bytes -or $Bytes.Length -le 0 -or $Bytes.Length -gt 1048576) {
        throw 'R299_SNAPSHOT_LENGTH_REJECTED'
    }
    $hasher = [Security.Cryptography.SHA256]::Create()
    try {
        $digest = [BitConverter]::ToString($hasher.ComputeHash($Bytes)).Replace('-', '')
    } finally {
        $hasher.Dispose()
    }
    if ($digest -cne $Before.ToUpperInvariant() -or
        $digest -cne $Expected.ToUpperInvariant()) {
        throw 'R299_PARSED_BYTES_HASH_MISMATCH'
    }
    return $digest
}

function Assert-R298Binding([string]$Transcript) {
    $lines = @($Transcript -split "`r?`n")
    $seen = 0
    $marker = 0
    $counts = [uint64[]]@(0, 0, 0, 0)
    foreach ($line in $lines) {
        if ($line -ceq 'not executing (pass --execute to start the title)') {
            $marker++
            continue
        }
        if ($line -cmatch '^bound[ \t]+') {
            # Deliberately do not retain, print or upload image names.
            $m = [regex]::Match($line,
                '^bound[ \t]+[^:\r\n]+: ([0-9]+) hle, ([0-9]+) host, ([0-9]+) title, ([0-9]+) missing$')
            if (-not $m.Success) { throw 'R298_MALFORMED_BINDING' }
            $seen++
            if ($seen -gt 32) { throw 'R298_TOO_MANY_IMAGES' }
            for ($i = 0; $i -lt 4; $i++) {
                $n = [uint64]0
                if (-not [uint64]::TryParse($m.Groups[$i + 1].Value, [ref]$n)) {
                    throw 'R298_BIND_COUNT_OVERFLOW'
                }
                if ($n -gt 1000000 -or $counts[$i] -gt ([uint64]1000000 - $n)) {
                    throw 'R298_UNREASONABLE_COUNT'
                }
                $counts[$i] += $n
            }
            if ($m.Groups[4].Value -cne '0') { throw 'R298_UNRESOLVED_IMPORT' }
        }
        if ($line -cmatch '(?i)^title exited|^R[0-9]+_GAMEPLAY|^.*guest executed') {
            throw 'R298_EXECUTION_CLAIM_IN_BIND_ONLY_LOG'
        }
    }
    if ($marker -ne 1) { throw 'R298_NO_EXACT_BIND_ONLY_MARKER' }
    if ($seen -eq 0) { throw 'R298_NO_BINDINGS' }
    return [pscustomobject]@{
        Images = $seen
        Hle = $counts[0]
        Host = $counts[1]
        Title = $counts[2]
        Missing = $counts[3]
    }
}

if ($SelfTest) {
    $base = @(
        'bound          original.dll: 1 hle, 3 host, 0 title, 0 missing'
        'bound          synthetic.exe: 2 hle, 4 host, 5 title, 0 missing'
        'not executing (pass --execute to start the title)'
    ) -join "`n"
    $r = Assert-R298Binding $base
    if ($r.Images -ne 2 -or $r.Hle -ne 3 -or $r.Host -ne 7 -or
        $r.Title -ne 5 -or $r.Missing -ne 0) {
        throw 'R298_POSITIVE_ORACLE_WRONG'
    }
    $bad = @(
        ($base -replace '0 missing', '1 missing')
        ($base -replace 'not executing \(pass --execute to start the title\)', 'title exited with 0')
        ($base + "`n" + 'not executing (pass --execute to start the title)')
        ($base -replace '2 hle, 4 host', '2 hle, garbage host')
        ($base -replace '1 hle', '999999999999999999999999999 hle')
        ('not executing (pass --execute to start the title)')
    )
    # R299 negative: the parser input must match the hash-pinned byte snapshot.
    # Disk hashes before and after a read cannot prove what bytes were read.
    $raw = [Text.Encoding]::UTF8.GetBytes($base)
    $hasher = [Security.Cryptography.SHA256]::Create()
    try {
        $pinned = [BitConverter]::ToString($hasher.ComputeHash($raw)).Replace('-', '')
    } finally {
        $hasher.Dispose()
    }
    if ((Assert-R299PinnedBytes $raw $pinned $pinned) -cne $pinned) {
        throw 'R299_POSITIVE_BYTE_SNAPSHOT_FAILED'
    }
    $forged = [byte[]]$raw.Clone()
    $forged[0] = 88
    $rejected = $false
    try { $null = Assert-R299PinnedBytes $forged $pinned $pinned }
    catch { $rejected = $true }
    if (-not $rejected) { throw 'R299_TRANSIENT_BYTES_ACCEPTED' }
    $rejected = $false
    try { $null = Assert-R299PinnedBytes $raw ('0' * 64) $pinned }
    catch { $rejected = $true }
    if (-not $rejected) { throw 'R299_PREHASH_DRIFT_ACCEPTED' }
    Write-Output 'R299_PINNED_READ_NEGATIVES_PASS cases=2'
    $n = 0
    foreach ($candidate in $bad) {
        $rejected = $false
        try { $null = Assert-R298Binding $candidate }
        catch { $rejected = $true }
        if (-not $rejected) { throw ('R298_NEGATIVE_ACCEPTED index=' + $n) }
        $n++
    }
    if ($n -ne 6) { throw 'R298_NEGATIVE_COUNT_CHANGED' }
    Write-Output 'R298_SYNTHETIC_BIND_NEGATIVES_PASS cases=6'
    Write-Output 'R298_SYNTHETIC_BIND_POSITIVE_PASS'
    exit 0
}
if ([string]::IsNullOrWhiteSpace($LogPath) -or
    [string]::IsNullOrWhiteSpace($ExpectedLogSha256)) {
    throw 'R298_EXACT_LOG_IDENTITY_REQUIRED'
}
$leaf = Get-Item -LiteralPath $LogPath -ErrorAction Stop
if ($leaf.PSIsContainer -or
    ($leaf.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 -or
    $leaf.Length -le 0 -or $leaf.Length -gt 1048576) {
    throw 'R298_LOG_TYPE_OR_LENGTH_REJECTED'
}
$before = (Get-FileHash -LiteralPath $leaf.FullName -Algorithm SHA256).Hash
if ($before -cne $ExpectedLogSha256.ToUpperInvariant()) {
    throw 'R298_LOG_HASH_MISMATCH'
}
$bytes = [IO.File]::ReadAllBytes($leaf.FullName)
$readSha = Assert-R299PinnedBytes $bytes $before $ExpectedLogSha256
$strict = New-Object System.Text.UTF8Encoding($false, $true)
$report = Assert-R298Binding ($strict.GetString($bytes))
$after = (Get-FileHash -LiteralPath $leaf.FullName -Algorithm SHA256).Hash
if ($after -cne $before -or (Get-Item -LiteralPath $leaf.FullName).Length -ne $bytes.Length) {
    throw 'R298_LOG_CHANGED_DURING_READ'
}
Write-Output ('R298_LOG_SHA256=' + $after)
Write-Output ('R298_IMAGES=' + $report.Images)
Write-Output ('R298_HLE_BINDINGS=' + $report.Hle)
Write-Output ('R298_HOST_BINDINGS=' + $report.Host)
Write-Output ('R298_TITLE_BINDINGS=' + $report.Title)
Write-Output ('R298_MISSING_BINDINGS=' + $report.Missing)
Write-Output 'R298_GUEST_EXECUTED=0'
Write-Output 'R298_GAMEPLAY_STATUS=NOT_TESTED'
Write-Output 'R298_LEGACY_BIND_ONLY_PASS'
