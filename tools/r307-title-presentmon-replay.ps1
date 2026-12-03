# R307 original read-only replay for owner-captured Intel PresentMon CSV.
# Classifies per-process DXGI Present intervals; never claims gameplay FPS.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][string]$CsvPath,
 [Parameter(Mandatory=$true)][ValidatePattern('^[a-fA-F0-9]{64}$')][string]$ExpectedSha256,
 [Parameter(Mandatory=$true)][ValidateRange(1,2147483646)][int]$ExpectedPid
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if(-not [IO.Path]::IsPathRooted($CsvPath) -or
 [IO.Path]::GetExtension($CsvPath).ToLowerInvariant() -cne '.csv'){throw 'R307_PATH_INVALID'}
$file=Get-Item -LiteralPath $CsvPath -ErrorAction Stop
if($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 -or
 $file.Length -lt 64 -or $file.Length -gt 16777216){throw 'R307_TYPE_OR_SIZE_INVALID'}
$bytes=[IO.File]::ReadAllBytes($file.FullName)
$sha=[Security.Cryptography.SHA256]::Create()
try{$inline=[BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','')}
finally{$sha.Dispose()}
if($inline -cne $ExpectedSha256.ToUpperInvariant()){throw 'R307_SHA_MISMATCH'}
$utf8=New-Object Text.UTF8Encoding($false,$true)
$text=$utf8.GetString($bytes).TrimStart([char]0xFEFF)
$csv=@($text|ConvertFrom-Csv)
if($csv.Count -lt 12){throw 'R307_INSUFFICIENT_ROWS'}
$fields=@($csv[0].PSObject.Properties.Name)
if($fields -notcontains 'ProcessID' -or $fields -notcontains 'MsBetweenPresents'){
 throw 'R307_SCHEMA_MISMATCH'
}
$culture=[Globalization.CultureInfo]::InvariantCulture
$floatStyle=[Globalization.NumberStyles]::Float
$intervals=New-Object 'System.Collections.Generic.List[double]'
$busy=0; $display=0
foreach($record in $csv){
 if([string]$record.ProcessID -cne [string]$ExpectedPid){throw 'R307_FOREIGN_PID'}
 $raw=[string]$record.MsBetweenPresents
 if([string]::IsNullOrWhiteSpace($raw)){continue}
 $v=0.0
 if(-not [double]::TryParse($raw,$floatStyle,$culture,[ref]$v) -or
  [double]::IsNaN($v) -or [double]::IsInfinity($v) -or $v -lt 0){
  throw 'R307_INVALID_PRESENT_INTERVAL'
 }
 if($v -gt 0){$intervals.Add($v)}
 foreach($name in @('MsGPUBusy','MsBetweenDisplayChange')){
  if($fields -notcontains $name){continue}
  $value=0.0
  if([double]::TryParse([string]$record.$name,$floatStyle,$culture,[ref]$value) -and
    -not [double]::IsNaN($value) -and -not [double]::IsInfinity($value) -and $value -gt 0){
    if($name -eq 'MsGPUBusy'){$busy++}else{$display++}
  }
 }
}
if($intervals.Count -lt 12){throw 'R307_INSUFFICIENT_POSITIVE_PRESENT_INTERVALS'}
$ordered=@($intervals.ToArray() | Sort-Object)
function NearestRank([double]$fraction) {
 $i=[Math]::Max(0,[int][Math]::Ceiling($ordered.Count*$fraction)-1)
 return [double]$ordered[$i]
}
$median=NearestRank 0.5
if($median -le 0){throw 'R307_INVALID_MEDIAN'}
$after=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
if($after -cne $inline){throw 'R307_FILE_CHANGED_DURING_ANALYSIS'}
Write-Output ('R307_SHA256='+$after)
Write-Output ('R307_PID='+$ExpectedPid)
Write-Output ('R307_ROWS='+$csv.Count)
Write-Output ('R307_VALID_PRESENT_INTERVALS='+$intervals.Count)
Write-Output ('R307_VALID_DISPLAY_INTERVALS='+$display)
Write-Output ('R307_VALID_GPU_BUSY='+$busy)
Write-Output ('R307_P50_MS='+(NearestRank .50).ToString('0.0000',$culture))
Write-Output ('R307_P95_MS='+(NearestRank .95).ToString('0.0000',$culture))
Write-Output ('R307_P99_MS='+(NearestRank .99).ToString('0.0000',$culture))
Write-Output ('R307_MEDIAN_PRESENT_HZ='+(1000.0/$median).ToString('0.000',$culture))
Write-Output 'R307_GAMEPLAY_FPS=NOT_TESTED'
Write-Output 'R307_EXACT_BYTES_AND_PID_PASS'
