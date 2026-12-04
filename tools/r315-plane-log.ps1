# R315 source-bound owner-private present-plane telemetry classifier.
# Read-only for supplied logs. No raw guest address or opaque identity leaves this process.
[CmdletBinding()]
param(
 [switch]$SelfTest,
 [string]$LogPath,
 [ValidatePattern('^[A-Fa-f0-9]{64}$')][string]$ExpectedSha256,
 [ValidateRange(1,128)][int]$ExpectedCount=1
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'

function Get-R315Shape([uint32]$Planes,[Nullable[uint32]]$Count,[bool]$HasResources) {
 if($Planes -eq 0){return 'NoPlanes'}
 if($Planes -gt 8){return 'ExcessivePlaneCount'}
 if($null -eq $Count){return 'MissingFirstPlane'}
 if(([uint32]$Count) -eq 0){return 'EmptyFirstPlane'}
 if(([uint32]$Count) -gt 64){return 'ExcessiveFirstCount'}
 if(-not $HasResources){return 'NullFirstResources'}
 if($Planes -gt 1){return 'MultiplePlanes'}
 if(([uint32]$Count) -gt 1){return 'MultipleResources'}
 return 'SingleResource'
}
function Read-R315([string]$Path,[string]$Sha,[int]$Count) {
 $item=Get-Item -LiteralPath $Path -ErrorAction Stop
 if($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.Length -lt 1 -or $item.Length -gt 1048576){throw 'R315_FILE_BOUND'}
 $before=(Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash
 if($before -cne $Sha.ToUpperInvariant()){throw 'R315_HASH_MISMATCH'}
 $bytes=[IO.File]::ReadAllBytes($item.FullName)
 $hasher=[Security.Cryptography.SHA256]::Create()
 try {$internal=[BitConverter]::ToString($hasher.ComputeHash($bytes)).Replace('-','')}
 finally {$hasher.Dispose()}
 if($internal -cne $before){throw 'R315_IN_MEMORY_HASH_MISMATCH'}
 $utf8=New-Object Text.UTF8Encoding($false,$true)
 $raw=$utf8.GetString($bytes)
 if($raw.Contains([char]0)){throw 'R315_NUL'}
 $ansi=[regex]([string][char]27+'\[[0-9;]*m')
 $lines=[regex]::Split($raw,'\r?\n')
 $groups=@{}
 $identities=New-Object 'System.Collections.Generic.HashSet[string]'
 $events=0;$last=0L;$missing=0
 foreach($line in $lines){
  if(-not $line.Contains('R315 owner-private presentation plane shape')){continue}
  $clean=$ansi.Replace($line,'').TrimEnd()
  $m=[regex]::Match($clean,'R315 owner-private presentation plane shape\s+frame=(?<frame>\d+)\s+planes=(?<planes>\d+)\s+first_count=(?<first>Some\(\d+\)|None)\s+shape=(?<shape>[A-Za-z]+)\s+selected_opaque=(?<selected>Some\(\d+\)|None)\s+async_present=(?<async>true|false)\s*$')
  if(-not $m.Success){throw 'R315_TRACE_FORMAT'}
  [long]$frame=0
  [uint32]$planes=0
  if(-not [long]::TryParse($m.Groups['frame'].Value,[ref]$frame) -or
     -not [uint32]::TryParse($m.Groups['planes'].Value,[ref]$planes) -or
     $frame -le 0){throw 'R315_VALUE_RANGE'}
  if($frame -le $last){throw 'R315_FRAME_NONMONOTONIC'}
  $last=$frame
  $first=$m.Groups['first'].Value
  $firstCount=[Nullable[uint32]]$null
  $present=$false
  if($first -ne 'None'){
   [uint32]$parsedCount=0
   $value=$first.Substring(5,$first.Length-6)
   if(-not [uint32]::TryParse($value,[ref]$parsedCount)){throw 'R315_VALUE_RANGE'}
   $firstCount=[Nullable[uint32]]$parsedCount
   $present=$parsedCount -gt 0
  }
  $shape=Get-R315Shape $planes $firstCount $present
  # A null first-resource array can make NullFirstResources, indistinguishable
  # from a MissingFirstPlane in the externally logged count-only stream.
  # Only reject provable contradictions.
  $observed=$m.Groups['shape'].Value
  if($observed -cne $shape -and
     -not ($observed -ceq 'NullFirstResources' -and $present) -and
     -not ($observed -ceq 'MissingFirstPlane' -and ($null -eq $firstCount))){throw 'R315_SHAPE_CONTRADICTION'}
  $key=$m.Groups['planes'].Value+'|'+$first+'|'+$observed+'|'+$m.Groups['async'].Value
  if(-not $groups.ContainsKey($key)){$groups[$key]=0}
  $groups[$key]++
  if($m.Groups['selected'].Value -ceq 'None'){$missing++}
  else{[void]$identities.Add($m.Groups['selected'].Value)}
  $events++
  if($events -gt 128){throw 'R315_EVENT_CAP'}
 }
 if($events -eq 0){throw 'R315_NO_EVENTS'}
 if($events -ne $Count){throw 'R315_EVENT_COUNT_MISMATCH'}
 if((Get-Item -LiteralPath $item.FullName).Length -ne $bytes.Length -or
    (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash -cne $before){throw 'R315_SOURCE_CHANGED'}
 return [pscustomobject]@{Sha=$before;Events=$events;Groups=$groups;Distinct=$identities.Count;Missing=$missing}
}
function Assert-R315Reject([scriptblock]$Action,[string]$Code) {
 try{& $Action|Out-Null;throw 'R315_NEGATIVE_UNEXPECTED_ACCEPT'}
 catch{
  $actual=$_.Exception.Message
  if($actual -cne $Code){throw ('R315_WRONG_NEGATIVE actual='+$actual+' expected='+$Code)}
 }
}
if($SelfTest){
 $dir=Join-Path ([IO.Path]::GetTempPath()) ('neptune-r315-'+[Guid]::NewGuid().ToString('N'))
 [IO.Directory]::CreateDirectory($dir)|Out-Null
 try{
  $path=Join-Path $dir 'synthetic.log'
  $prefix='2026-12-04T00:00:00Z INFO victory_gpu::queue: R315 owner-private presentation plane shape '
  $one=$prefix+'frame=1 planes=2 first_count=Some(1) shape=MultiplePlanes selected_opaque=Some(101) async_present=false'
  $two=$prefix+'frame=2 planes=2 first_count=Some(1) shape=MultiplePlanes selected_opaque=Some(102) async_present=false'
  $enc=New-Object Text.UTF8Encoding($false,$true)
  $valid=$one+[Environment]::NewLine+$two
  [IO.File]::WriteAllBytes($path,$enc.GetBytes($valid))
  $sha=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
  $ok=Read-R315 $path $sha 2
  if($ok.Events -ne 2 -or $ok.Groups['2|Some(1)|MultiplePlanes|false'] -ne 2 -or $ok.Distinct -ne 2){throw 'R315_SYNTHETIC_POSITIVE_FAILED'}
  Write-Output 'R315_SYNTHETIC_POSITIVE_PASS cases=1'
  Assert-R315Reject {Read-R315 $path ('0'*64) 2} 'R315_HASH_MISMATCH'
  $mutations=@(
    @{body='no matching event in this synthetic log'; reject='R315_NO_EVENTS'}
    @{body=($valid -replace 'shape=MultiplePlanes','shape=SingleResource'); reject='R315_SHAPE_CONTRADICTION'}
    @{body=($one+[Environment]::NewLine+$one); reject='R315_FRAME_NONMONOTONIC'}
    @{body=($two+[Environment]::NewLine+$one); reject='R315_FRAME_NONMONOTONIC'}
    @{body=($valid -replace 'selected_opaque=Some\(101\)','selected_unexpected=Some(101)'); reject='R315_TRACE_FORMAT'}
    @{body=($valid -replace 'async_present=false','async_present=maybe'); reject='R315_TRACE_FORMAT'}
    @{body=($valid -replace 'planes=2','planes=4294967296'); reject='R315_VALUE_RANGE'}
  )
  foreach($case in $mutations){
   [IO.File]::WriteAllBytes($path,$enc.GetBytes([string]$case.body))
   $tampered=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
   $expected=[string]$case.reject
   Assert-R315Reject {Read-R315 $path $tampered 2} $expected
  }
  Write-Output 'R315_SYNTHETIC_NEGATIVES_PASS cases=8'
 }finally{
  if((Get-Item -LiteralPath $dir).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'R315_SCRATCH_LINK'}
  Remove-Item -LiteralPath $dir -Force -Recurse -ErrorAction Stop
  Write-Output 'R315_OWNED_SCRATCH_CLEANED'
 }
 exit 0
}
if([string]::IsNullOrWhiteSpace($LogPath) -or [string]::IsNullOrWhiteSpace($ExpectedSha256)){throw 'R315_REQUIRED_INPUTS'}
$found=Read-R315 $LogPath $ExpectedSha256 $ExpectedCount
Write-Output ('R315_LOG_SHA256='+$found.Sha)
Write-Output ('R315_LOGGED_EVENTS='+$found.Events)
foreach($key in ($found.Groups.Keys|Sort-Object)){Write-Output ('R315_GROUP='+$key+' COUNT='+$found.Groups[$key])}
Write-Output ('R315_OPAQUE_IDS_DISTINCT='+$found.Distinct)
Write-Output ('R315_NO_SELECTED_RESOURCE='+$found.Missing)
Write-Output 'R315_EXACT_READONLY_CLASSIFICATION_PASS'
