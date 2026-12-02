# R300: bounded, read-only Windows process soak. No process execution or termination.
# Counts and memory are OS process observations, NEVER gameplay or renderer FPS.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][ValidateRange(1,2147483646)][int]$ProcessId,
    [Parameter(Mandatory=$true)][ValidatePattern('^[A-Za-z0-9._-]{1,120}$')][string]$ExpectedImageName,
    [Parameter(Mandatory=$true)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedImageSha256,
    [Parameter(Mandatory=$true)][string]$OutputPath,
    [ValidateRange(1,300)][int]$DurationSeconds=120,
    [ValidateRange(250,5000)][int]$SampleMilliseconds=1000,
    [string]$ExpectedStartUtc=''
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'

if(-not [IO.Path]::IsPathRooted($OutputPath)){throw 'R300_OUTPUT_NOT_ABSOLUTE'}
if([IO.Path]::GetExtension($OutputPath) -cne '.csv'){throw 'R300_OUTPUT_NOT_CSV'}
$parent=[IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($OutputPath))
if(!(Test-Path -LiteralPath $parent -PathType Container)){throw 'R300_OUTPUT_PARENT_MISSING'}
if((Get-Item -LiteralPath $parent).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'R300_OUTPUT_PARENT_REPARSE'}
if(Test-Path -LiteralPath $OutputPath){throw 'R300_OUTPUT_EXISTS'}

$p=Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
if($null -eq $p){throw 'R300_PROCESS_NOT_FOUND'}
if($p.ProcessName -cne $ExpectedImageName){throw 'R300_IMAGE_NAME_MISMATCH'}
$loadedStart=$p.StartTime.ToUniversalTime()
if($ExpectedStartUtc.Length -gt 0){
    $parsed=[DateTimeOffset]::Parse($ExpectedStartUtc,[cultureinfo]::InvariantCulture).UtcDateTime
    if([math]::Abs(($loadedStart-$parsed).TotalMilliseconds) -gt 100){throw 'R300_PROCESS_START_MISMATCH'}
}
$exePath=[string]$p.Path
if([string]::IsNullOrWhiteSpace($exePath)){throw 'R300_PROCESS_IMAGE_PATH_UNREADABLE'}
if((Get-FileHash -LiteralPath $exePath -Algorithm SHA256).Hash -cne $ExpectedImageSha256.ToUpperInvariant()){
    throw 'R300_IMAGE_HASH_MISMATCH'
}
$initialTicks=[int64]$loadedStart.Ticks
$maxMs=[long]$DurationSeconds*1000L
$stopwatch=[Diagnostics.Stopwatch]::StartNew()
$sampleCount=0
$maxPrivate=[long]0
$maxWorking=[long]0
$processExited=$false
$writer=$null
try {
    $stream=[IO.File]::Open($OutputPath,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::Read)
    $writer=[IO.StreamWriter]::new($stream,[Text.UTF8Encoding]::new($false))
    $writer.AutoFlush=$true
    $writer.WriteLine('utc,elapsed_ms,private_bytes,working_set_bytes,cpu_ms,threads,handles')
    while($true) {
        $live=Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
        if($null -eq $live){$processExited=$true;break}
        try {
            if($live.StartTime.ToUniversalTime().Ticks -ne $initialTicks){throw 'R300_PID_REUSE'}
            $private=[long]$live.PrivateMemorySize64
            $working=[long]$live.WorkingSet64
            $cpuMs=[long][math]::Round($live.CPU*1000)
            $threads=[int]$live.Threads.Count
            $handles=[int]$live.HandleCount
        } catch [System.InvalidOperationException] { $processExited=$true;break }
        if($private -lt 0 -or $working -lt 0 -or $cpuMs -lt 0){throw 'R300_INVALID_PROCESS_COUNTER'}
        $elapsed=[long]$stopwatch.ElapsedMilliseconds
        $utc=(Get-Date).ToUniversalTime().ToString('o')
        $writer.WriteLine("$utc,$elapsed,$private,$working,$cpuMs,$threads,$handles")
        $sampleCount++
        if($private -gt $maxPrivate){$maxPrivate=$private}
        if($working -gt $maxWorking){$maxWorking=$working}
        if($elapsed -ge $maxMs){break}
        Start-Sleep -Milliseconds ([int][math]::Min($SampleMilliseconds,$maxMs-$elapsed))
    }
} finally {
    if($null -ne $writer){$writer.Dispose()}
}
if((Get-FileHash -LiteralPath $exePath -Algorithm SHA256).Hash -cne $ExpectedImageSha256.ToUpperInvariant()){
    throw 'R300_IMAGE_CHANGED_DURING_OBSERVATION'
}
Write-Output ('R300_PROCESS_ID='+$ProcessId)
Write-Output ('R300_IMAGE_SHA256='+$ExpectedImageSha256.ToUpperInvariant())
Write-Output ('R300_STARTED_UTC='+$loadedStart.ToString('o'))
Write-Output ('R300_SAMPLES='+$sampleCount)
Write-Output ('R300_PRIVATE_HIGH_WATER_BYTES='+$maxPrivate)
Write-Output ('R300_WORKING_SET_HIGH_WATER_BYTES='+$maxWorking)
Write-Output ('R300_CSV_SHA256='+(Get-FileHash -LiteralPath $OutputPath -Algorithm SHA256).Hash)
Write-Output 'R300_GAMEPLAY_FPS=NOT_TESTED'
if($processExited){
    Write-Output 'R300_PROCESS_EXITED_BEFORE_SOAK_END'
} else {
    Write-Output 'R300_LIVE_PROCESS_OBSERVATION_PASS'
}
