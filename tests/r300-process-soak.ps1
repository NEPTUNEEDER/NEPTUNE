# R300 owner Windows original process observer test, no title execution.
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$observer=Join-Path (Join-Path $PSScriptRoot '..\tools') 'r300-process-soak.ps1'
if(!(Test-Path -LiteralPath $observer -PathType Leaf)){throw 'R300_RED_IMPLEMENTATION_MISSING'}
$me=Get-Process -Id $PID -ErrorAction Stop
$path=[string]$me.Path
if([string]::IsNullOrWhiteSpace($path)){throw 'R300_SELFTEST_EXE_UNREADABLE'}
$sha=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
$tempRoot=Join-Path ([IO.Path]::GetTempPath()) ('NEPTUNE-R300-'+[guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $tempRoot -ErrorAction Stop)
$positive=Join-Path $tempRoot 'positive.csv'
function MustReject([hashtable]$options, [string]$label) {
    $caught=$false
    try { $null=@(& $observer @options) }
    catch { $caught=$true }
    if(!$caught){throw ('R300_NEGATIVE_ACCEPTED_'+$label)}
}
try {
    $params=@{ProcessId=[int]$PID; ExpectedImageName=$me.ProcessName;
        ExpectedImageSha256=$sha; OutputPath=$positive;
        DurationSeconds=1; SampleMilliseconds=250}
    $markers=@(& $observer @params)
    if($markers -cnotcontains 'R300_LIVE_PROCESS_OBSERVATION_PASS'){throw 'R300_POSITIVE_MARKER_MISSING'}
    $rows=@(Import-Csv -LiteralPath $positive)
    if($rows.Count -lt 2){throw ('R300_TOO_FEW_SAMPLES='+$rows.Count)}
    foreach($row in $rows){
       foreach($field in @('elapsed_ms','private_bytes','working_set_bytes','cpu_ms','threads','handles')){
         if([string]::IsNullOrEmpty([string]$row.$field)){throw ('R300_EMPTY_FIELD_'+$field)}
       }
    }
    Write-Output ('R300_NATIVE_PROCESS_POSITIVE_PASS samples='+$rows.Count)
    MustReject $params 'OUTPUT_COLLISION'
    $bad=@{}+$params
    $bad.OutputPath=Join-Path $tempRoot 'wronghash.csv'
    $bad.ExpectedImageSha256=('0'*64)
    MustReject $bad 'IMAGE_HASH'
    $bad=@{}+$params
    $bad.OutputPath=Join-Path $tempRoot 'wrongname.csv'
    $bad.ExpectedImageName='unexpected-image'
    MustReject $bad 'IMAGE_NAME'
    $bad=@{}+$params
    $bad.OutputPath=Join-Path $tempRoot 'badpid.csv'
    $bad.ProcessId=2147483646
    MustReject $bad 'MISSING_PROCESS'
    $bad=@{}+$params
    $bad.OutputPath=Join-Path $tempRoot 'invalidinterval.csv'
    $bad.SampleMilliseconds=1
    MustReject $bad 'SAMPLE_BOUND'
    $bad=@{}+$params
    $bad.OutputPath=Join-Path $tempRoot 'missing\dir\no.csv'
    MustReject $bad 'OUTPUT_DIR'
    Write-Output 'R300_PROCESS_NEGATIVES_PASS cases=6'
    Write-Output 'R300_OBSERVER_TEST_PASS'
} finally {
    Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction Stop
}
