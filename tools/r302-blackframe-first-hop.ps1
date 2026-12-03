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
    $cases = @(
        ($base -creplace 'slot=0x1c8','slot=broken')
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
    if($rejected -ne 4){throw 'R302_NEGATIVE_CASE_COUNT_MISMATCH'}
    $raw=[Text.Encoding]::UTF8.GetBytes($base)
    $hash=[BitConverter]::ToString(([Security.Cryptography.SHA256]::Create()).ComputeHash($raw)).Replace('-','')
    $null=Assert-R302Pinned $raw $hash $hash
    $tampered=[byte[]]$raw.Clone()
    $tampered[0]=88
    try {$null=Assert-R302Pinned $tampered $hash $hash;throw 'R302_TAMPERED_INPUT_ACCEPTED'}
    catch {if($_.Exception.Message -ceq 'R302_TAMPERED_INPUT_ACCEPTED'){throw}}
    try {$null=Assert-R302Pinned $raw ('0'*64) $hash;throw 'R302_BAD_BEFORE_HASH_ACCEPTED'}
    catch {if($_.Exception.Message -ceq 'R302_BAD_BEFORE_HASH_ACCEPTED'){throw}}
    Write-Output 'R302_SYNTHETIC_POSITIVE_PASS'
    Write-Output 'R302_SYNTHETIC_NEGATIVES_PASS cases=6'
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
Write-Output ('R302_DESCRIPTOR_CAPPED='+$summary.Descriptor+' REQUEST='+$summary.HeapRequest+' HOST_LIMIT='+$summary.HeapLimit)
Write-Output ('R302_BCPACK_UNAVAILABLE='+$summary.Bcpack)
Write-Output ('R302_TEXTURE_REUPLOAD='+$summary.Upload)
Write-Output ('R302_HOST_POLICY_REFUSAL='+$summary.HostPolicy)
Write-Output ('R302_CPU_INSTRUCTION_EMULATION='+$summary.CpuFallback)
Write-Output ('R302_FIRST_WARNING_UTC='+$summary.FirstWarningUtc)
Write-Output 'R302_GUEST_RIP=UNKNOWN'
Write-Output 'R302_GAMEPLAY_FPS=NOT_TESTED'
Write-Output 'R302_FIRST_HOP_CLASSIFICATION_PASS'
