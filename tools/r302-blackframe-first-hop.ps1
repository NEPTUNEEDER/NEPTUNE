# R302 - title-independent first-hop GPU warning classification.
# Owner-private logs never enter GitHub. No guest code, D3D calls or file writes.
[CmdletBinding()]
param(
    [switch]$SelfTest,
    [string]$LogPath,
    [ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedLogSha256
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'

function Assert-R302Pinned([byte[]]$Bytes,[string]$Before,[string]$Expected) {
    if($null -eq $Bytes -or $Bytes.Length -le 0 -or $Bytes.Length -gt 1048576){
        throw 'R302_BYTES_LENGTH_REJECTED'
    }
    $sha=[Security.Cryptography.SHA256]::Create()
    try { $actual=[BitConverter]::ToString($sha.ComputeHash($Bytes)).Replace('-','') }
    finally { $sha.Dispose() }
    if($actual -cne $Before.ToUpperInvariant() -or
       $actual -cne $Expected.ToUpperInvariant()){
        throw 'R302_PARSED_BYTES_HASH_MISMATCH'
    }
    return $actual
}

# Parse only fixed warning classes. Do not print paths, addresses, descriptions
# or executable-derived shader bytes from untrusted logs.
function Assert-R302Triage([string]$Transcript) {
    if([string]::IsNullOrWhiteSpace($Transcript)){throw 'R302_EMPTY_LOG_REJECTED'}
    $clean=[regex]::Replace($Transcript,'\x1b\[[0-9;]*m','')
    $counts=@{Pso=0;Descriptor=0;Bcpack=0;Upload=0;HostPolicy=0;CpuFallback=0}
    $slots=@{}
    $warnings=0
    $first=''
    [uint64]$request=0
    [uint64]$hostlimit=0
    foreach($line in @($clean -split '\r?\n')) {
        if($line -notmatch '\b(?:WARN|ERROR)\b'){continue}
        $header=[regex]::Match($line,
            '^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3,9}Z) +WARN +')
        if(-not $header.Success){throw 'R302_BAD_WARNING_HEADER'}
        $stamp=$header.Groups[1].Value
        if($first.Length -eq 0 -or [string]::CompareOrdinal($stamp,$first) -lt 0){$first=$stamp}
        $warnings++
        if($warnings -gt 65535){throw 'R302_TOO_MANY_WARNINGS'}
        if($line.Contains('a pipeline creation method that is not implemented')) {
            $m=[regex]::Match($line,'\bslot=0x([0-9a-fA-F]{1,4})\b')
            $c=[regex]::Match($line,'\bcalls=(\d{1,9})\b')
            if(!$m.Success -or !$c.Success -or [uint32]::Parse($c.Groups[1].Value) -eq 0){
                throw 'R302_PSO_SLOT_OR_COUNT_MALFORMED'
            }
            # The pinned historical device.rs exports only these two
            # unknown_pipeline method slots. Unknown slots need a new source
            # provenance check; never classify them as known.
            $slotKey='0x'+$m.Groups[1].Value.ToLowerInvariant()
            if($slotKey -cnotin @('0x1c8','0x218')){
                throw 'R302_UNEXPECTED_PSO_SLOT'
            }
            [uint32]$reportedCalls=[uint32]::Parse($c.Groups[1].Value)
            if(-not $slots.ContainsKey($slotKey) -or $reportedCalls -gt [uint32]$slots[$slotKey]){
                $slots[$slotKey]=$reportedCalls
            }
            if($slots.Count -gt 16){throw 'R302_TOO_MANY_PSO_SLOTS'}
            $counts.Pso++
        } elseif($line.Contains('host view heap capped at ')) {
            $lim=[regex]::Match($line,'\bhost view heap capped at (\d{1,12});')
            $asked=[regex]::Match($line,'\bcount=(\d{1,12})\b')
            if(!$lim.Success -or !$asked.Success){throw 'R302_DESCRIPTOR_COUNT_MISSING'}
            $l=[uint64]::Parse($lim.Groups[1].Value)
            $a=[uint64]::Parse($asked.Groups[1].Value)
            if($l -lt 1 -or $a -le $l){throw 'R302_DESCRIPTOR_ORDER_INVALID'}
            if($counts.Descriptor -gt 0 -and ($hostlimit -ne $l -or $request -ne $a)){
                throw 'R302_DESCRIPTOR_REPORT_CONFLICT'
            }
            $hostlimit=$l
            $request=$a
            $counts.Descriptor++
        } elseif($line.Contains('BCPack requests fail:')) {
            # The message body is untrusted. Only the exact native
            # DStorage module can establish this BCPack failure class.
            $body = $line.Substring($header.Length)
            $prefix = 'victory_hle::modules::dstorage: dstorage: BCPack requests fail:'
            if (-not $body.StartsWith($prefix, [StringComparison]::Ordinal)) {
                throw 'R303_BCPACK_LOGGER_MODULE_MISMATCH'
            }
            $counts.Bcpack++
        } elseif($line.Contains('a texture picked by index changed after its upload')) {
            $m=[regex]::Match($line,'\bbytes=(\d{1,12})\b')
            if(!$m.Success -or [uint64]::Parse($m.Groups[1].Value) -eq 0){
                throw 'R302_TEXTURE_SIZE_MALFORMED'
            }
            $counts.Upload++
        } elseif($line.Contains('a host DLL outside the host policy: refused')) {
            $counts.HostPolicy++
        } elseif($line.Contains('a console CPU instruction this CPU lacks: emulated')) {
            $counts.CpuFallback++
        } else {
            throw 'R302_UNKNOWN_WARNING_CLASS'
        }
    }
    if($warnings -eq 0){throw 'R302_NO_WARNING_EVENTS'}
    return [pscustomobject]@{
        Warnings=$warnings
        Pso=$counts.Pso
        Descriptor=$counts.Descriptor
        Bcpack=$counts.Bcpack
        Upload=$counts.Upload
        HostPolicy=$counts.HostPolicy
        CpuFallback=$counts.CpuFallback
        Slots=(@($slots.Keys | Sort-Object) -join ',')
        PsoCallHighwater=(@($slots.Keys | Sort-Object | ForEach-Object { $_+':'+$slots[$_] }) -join ',')
        HeapRequest=$request
        HeapLimit=$hostlimit
        FirstWarningUtc=$first
    }
}

if ($SelfTest) {
    $base = @(
        '2026-12-03T00:00:01.000Z WARN victory_hle::modules::kernel: a host DLL outside the host policy: refused dll="synthetic.dll"'
        '2026-12-03T00:00:02.000Z WARN victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline slot=0x1c8 calls=1'
        '2026-12-03T00:00:03.000Z WARN victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline slot=0x218 calls=1'
        '2026-12-03T00:00:04.000Z WARN victory_gpu::descriptor::host: host view heap capped at 1000000; views past it read a null slot count=1245184'
        '2026-12-03T00:00:05.000Z WARN victory_hle::modules::dstorage: dstorage: BCPack requests fail: BCPack tables not bundled: VICTORY_BCPACK_TABLES_PATH is unset'
        '2026-12-03T00:00:06.000Z WARN victory_gpu::draw: a texture picked by index changed after its upload with nothing to tell of it: uploaded again bytes=10 changed=1'
        '2026-12-03T00:00:07.000Z WARN victory_loader::console_insn: a console CPU instruction this CPU lacks: emulated instruction=Monitorx'
    ) -join [Environment]::NewLine
    $summary=Assert-R302Triage $base
    if ($summary.Warnings -ne 7 -or $summary.Pso -ne 2 -or
        $summary.Descriptor -ne 1 -or $summary.Bcpack -ne 1 -or
        $summary.Upload -ne 1 -or $summary.HostPolicy -ne 1 -or
        $summary.CpuFallback -ne 1 -or
        $summary.Slots -cne '0x1c8,0x218' -or
        $summary.HeapRequest -ne 1245184 -or
        $summary.HeapLimit -ne 1000000 -or
        $summary.FirstWarningUtc -cne '2026-12-03T00:00:01.000Z') {
        throw 'R302_POSITIVE_CLASSIFICATION_MISMATCH'
    }
    # R303: counters are per-vtable-slot lower bounds, NOT PSO success totals.
    if($summary.PsoCallHighwater -cne '0x1c8:1,0x218:1'){
        throw 'R303_MISSING_BASELINE_PSO_CALL_HIGHWATER'
    }
    $extra = @(
        '2026-12-03T00:00:08.000Z WARN victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline slot=0x1c8 calls=64'
        '2026-12-03T00:00:09.000Z WARN victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline slot=0x218 calls=2048'
        '2026-12-03T00:00:10.000Z WARN victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline slot=0x1c8 calls=8'
        '2026-12-03T00:00:11.000Z WARN victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline slot=0x218 calls=16'
    ) -join [Environment]::NewLine
    $replayed=Assert-R302Triage ($base+[Environment]::NewLine+$extra)
    if($replayed.PsoCallHighwater -cne '0x1c8:64,0x218:2048'){
        throw 'R303_PSO_HIGHWATER_OVERCOUNT_OR_REORDER'
    }
    if($replayed.Pso -ne 6 -or $replayed.Warnings -ne 11){
        throw 'R303_PSO_SAMPLE_COUNT_CHANGED'
    }
    Write-Output 'R303_SYNTHETIC_PSO_CALL_HIGHWATER_PASS'
    $cases = @(
        ($base -creplace 'slot=0x1c8','slot=broken')
        ($base -creplace 'slot=0x1c8','slot=0x3f8')
        ($base -creplace 'count=1245184','count=1')
        ($base -creplace '2026-12-03T00:00:01.000Z WARN','MISSING_TIME WARN')
        ($base + [Environment]::NewLine + '2026-12-03T00:00:08.000Z WARN mystery::module: new warning')
    )
    $rejected=0
    foreach($candidate in $cases) {
        try { $null=Assert-R302Triage $candidate }
        catch {$rejected++;continue}
        throw ('R302_BAD_TRACE_ACCEPTED index='+$rejected)
    }
    if($rejected -ne 5){throw 'R302_NEGATIVE_CASE_COUNT_MISMATCH'}
    $raw=[Text.Encoding]::UTF8.GetBytes($base)
    $hash=[BitConverter]::ToString(([Security.Cryptography.SHA256]::Create()).ComputeHash($raw)).Replace('-','')
    $null=Assert-R302Pinned $raw $hash $hash
    $tampered=[byte[]]$raw.Clone()
    $tampered[0]=88
    try {$null=Assert-R302Pinned $tampered $hash $hash;throw 'R302_TAMPERED_INPUT_ACCEPTED'}
    catch {if($_.Exception.Message -ceq 'R302_TAMPERED_INPUT_ACCEPTED'){throw}}
    try {$null=Assert-R302Pinned $raw ('0'*64) $hash;throw 'R302_BAD_BEFORE_HASH_ACCEPTED'}
    catch {if($_.Exception.Message -ceq 'R302_BAD_BEFORE_HASH_ACCEPTED'){throw}}
    # R303 test-first: an unrelated source must not impersonate DStorage.
    # Exact UTC WARN syntax alone does not authenticate the module.
    $forged = $base + [Environment]::NewLine +
        '2026-12-03T00:00:08.000Z WARN unrelated::module: BCPack requests fail: synthetic forgery'
    $accepted = $false
    try { $null = Assert-R302Triage $forged; $accepted = $true } catch {}
    if ($accepted) { throw 'R303_FORGED_BCPACK_MODULE_ACCEPTED' }
    Write-Output 'R303_FORGED_BCPACK_MODULE_NEGATIVE_PASS'
    Write-Output 'R302_SYNTHETIC_POSITIVE_PASS'
    Write-Output 'R302_SYNTHETIC_NEGATIVES_PASS cases=7'
    exit 0
}

if([string]::IsNullOrWhiteSpace($LogPath) -or
   [string]::IsNullOrWhiteSpace($ExpectedLogSha256)){
    throw 'R302_EXACT_LOG_IDENTITY_REQUIRED'
}
$log=Get-Item -LiteralPath $LogPath -ErrorAction Stop
if($log.PSIsContainer -or
   ($log.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 -or
   $log.Length -le 0 -or $log.Length -gt 1048576){
    throw 'R302_LOG_TYPE_OR_LENGTH_REJECTED'
}
$before=(Get-FileHash -LiteralPath $log.FullName -Algorithm SHA256).Hash
if($before -cne $ExpectedLogSha256.ToUpperInvariant()){throw 'R302_LOG_HASH_MISMATCH'}
$bytes=[IO.File]::ReadAllBytes($log.FullName)
$null=Assert-R302Pinned $bytes $before $ExpectedLogSha256
$strict=New-Object Text.UTF8Encoding($false,$true)
$summary=Assert-R302Triage ($strict.GetString($bytes))
$after=(Get-FileHash -LiteralPath $log.FullName -Algorithm SHA256).Hash
if($after -cne $before -or (Get-Item -LiteralPath $log.FullName).Length -ne $bytes.Length){
    throw 'R302_LOG_CHANGED_DURING_READ'
}
Write-Output ('R302_LOG_SHA256='+$after)
Write-Output ('R302_WARNINGS='+$summary.Warnings)
Write-Output ('R302_PSO_UNIMPLEMENTED='+$summary.Pso+' SLOTS='+$summary.Slots)
# Max logged calls per slot are lower bounds on attempts, not successful PSOs.
Write-Output ('R303_PSO_CALL_HIGHWATER='+$summary.PsoCallHighwater)
Write-Output ('R302_DESCRIPTOR_CAPPED='+$summary.Descriptor+' REQUEST='+$summary.HeapRequest+' HOST_LIMIT='+$summary.HeapLimit)
Write-Output ('R302_BCPACK_UNAVAILABLE='+$summary.Bcpack)
Write-Output ('R302_TEXTURE_REUPLOAD='+$summary.Upload)
Write-Output ('R302_HOST_POLICY_REFUSAL='+$summary.HostPolicy)
Write-Output ('R302_CPU_INSTRUCTION_EMULATION='+$summary.CpuFallback)
Write-Output ('R302_FIRST_WARNING_UTC='+$summary.FirstWarningUtc)
Write-Output 'R302_GUEST_RIP=UNKNOWN'
Write-Output 'R302_GAMEPLAY_FPS=NOT_TESTED'
Write-Output 'R302_FIRST_HOP_CLASSIFICATION_PASS'
