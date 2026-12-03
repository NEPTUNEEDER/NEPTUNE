# R305 original offline first-use descriptor-mirror evidence classifier.
# Scope: legacy Victory host.rs at a4d6749a. No game execution or data edits.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$LogPath,
    [Parameter(Mandatory=$true)][ValidatePattern('^[a-fA-F0-9]{64}$')][string]$ExpectedLogSha256
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'

$log=Get-Item -LiteralPath $LogPath -ErrorAction Stop
if($log.PSIsContainer -or
   ($log.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 -or
   $log.Length -le 0 -or $log.Length -gt 1048576){
    throw 'R305_LOG_TYPE_OR_LENGTH_REJECTED'
}
$before=(Get-FileHash -LiteralPath $log.FullName -Algorithm SHA256).Hash
if($before -cne $ExpectedLogSha256.ToUpperInvariant()){throw 'R305_INPUT_HASH_MISMATCH'}
$bytes=[IO.File]::ReadAllBytes($log.FullName)
$sha=[Security.Cryptography.SHA256]::Create()
try {$inline=[BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','')}
finally {$sha.Dispose()}
if($inline -cne $before){throw 'R305_BYTES_CHANGED_BEFORE_PARSE'}
$strict=New-Object Text.UTF8Encoding($false,$true)
$clean=[regex]::Replace($strict.GetString($bytes),'\x1b\[[0-9;]*m','')
$capSeen=$false
[uint64]$cap=0
[uint64]$request=0
[uint64]$titleSlots=0
[uint64]$highest=0
[uint64]$firstForDraw=0
$firstForDrawSeen=$false
$events=0
$forDraw=0
$lines=0

foreach($line in @($clean -split '\r?\n')) {
    $lines++
    if($lines -gt 32768){throw 'R305_EXCESSIVE_LOG_LINES'}
    if(-not ($line.Contains('host view heap capped at ') -or
             $line.Contains('title slot past the host heap'))){continue}
    # Ignore unrelated warnings; fail closed if a line tries to claim one of
    # these events under a different module or without a valid UTC header.
    $match=[regex]::Match($line,
        '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3,9}Z +WARN +victory_gpu::descriptor::host: (?<body>.*)$')
    if(-not $match.Success){throw 'R305_EVENT_LOGGER_OR_TIMESTAMP_MISMATCH'}
    $body=$match.Groups['body'].Value
    if($body.StartsWith('host view heap capped at ',[StringComparison]::Ordinal)) {
        $m=[regex]::Match($body,
            '^host view heap capped at (?<cap>\d{1,12}); views past it read a null slot count=(?<request>\d{1,12})$')
        if(-not $m.Success -or $capSeen -or $events -ne 0){throw 'R305_CAP_DUPLICATE_OR_MALFORMED'}
        $cap=[uint64]::Parse($m.Groups['cap'].Value)
        $request=[uint64]::Parse($m.Groups['request'].Value)
        if($cap -le 262145 -or $cap -gt 2097152 -or $request -le $cap -or $request -gt [uint32]::MaxValue){
            throw 'R305_CAP_OR_REQUEST_INVALID'
        }
        # host.rs: null = heap size - 1; extra = DYNAMIC = 1 << 18;
        # count = null - extra. This is *title* capacity, NOT physical heap size.
        $titleSlots=$cap-1-262144
        $capSeen=$true
    } elseif($body.StartsWith('title slot past the host heap ',[StringComparison]::Ordinal)) {
        if(-not $capSeen){throw 'R305_MIRROR_BEFORE_CAP_UNSUPPORTED'}
        $m=[regex]::Match($body,
            '^title slot past the host heap index=(?<index>\d{1,12}) count=(?<count>\d{1,12}) for_draw=(?<for_draw>true|false)$')
        if(-not $m.Success){throw 'R305_MIRROR_FIELDS_INVALID'}
        $index=[uint64]::Parse($m.Groups['index'].Value)
        $count=[uint64]::Parse($m.Groups['count'].Value)
        $draw=$m.Groups['for_draw'].Value
        if($index -gt [uint32]::MaxValue -or
           $count -ne $titleSlots -or $index -lt $count -or
           ($events -gt 0 -and $index -le $highest)){
            throw 'R305_MIRROR_CAPACITY_OR_HIGHWATER_INVALID'
        }
        $events++
        $highest=$index
        if($draw -ceq 'true'){
            $forDraw++
            if(-not $firstForDrawSeen){$firstForDraw=$index;$firstForDrawSeen=$true}
        }
    } else {
        throw 'R305_UNEXPECTED_DESCRIPTOR_EVENT'
    }
}
$after=(Get-FileHash -LiteralPath $log.FullName -Algorithm SHA256).Hash
if($after -cne $before -or (Get-Item -LiteralPath $log.FullName).Length -ne $bytes.Length){
    throw 'R305_LOG_MUTATED_DURING_PARSE'
}
Write-Output ('R305_LOG_SHA256='+$after)
if($capSeen){
    Write-Output ('R305_HEAP_CAP='+$cap+' REQUEST='+$request+' TITLE_SLOTS='+$titleSlots)
} else {
    Write-Output 'R305_HEAP_CAP=UNKNOWN'
}
Write-Output ('R305_OOB_MIRROR_HIGHWATER='+$highest)
Write-Output ('R305_OOB_MIRROR_WARNINGS='+$events+' FOR_DRAW='+$forDraw)
if($firstForDrawSeen){
    Write-Output ('R305_FIRST_FOR_DRAW_INDEX='+$firstForDraw)
}
if($events -gt 0){
    Write-Output 'R305_VERDICT=LOGGED_MIRROR_OUT_OF_BOUNDS_NOT_GPU_SUBMISSION'
} else {
    Write-Output 'R305_VERDICT=UNKNOWN_NO_MIRROR_WARNING'
}
Write-Output 'R305_EXACT_BYTES_AND_POLICY_PASS'
