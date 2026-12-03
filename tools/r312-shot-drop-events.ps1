# R312 - original bounded, exact-hash legacy Victory frame-shot event classifier
# Never executes a title. Never prints resource addresses, shader bytes or hashes.
[CmdletBinding()]
param(
 [switch]$SelfTest,
 [string]$InputPath,
 [ValidatePattern('^[0-9A-Fa-f]{64}$')][string]$ExpectedSha256
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'

function Read-R312([string]$Path,[string]$Expected) {
 $item=Get-Item -LiteralPath $Path -ErrorAction Stop
 if($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
    $item.Length -le 0 -or $item.Length -gt 8388608){throw 'R312_FILE_BOUND_REJECTED'}
 $before=(Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash
 if($before -cne $Expected.ToUpperInvariant()){throw 'R312_INPUT_SHA_MISMATCH'}
 $bytes=[IO.File]::ReadAllBytes($item.FullName)
 $sha=[Security.Cryptography.SHA256]::Create()
 try {$inline=[BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','')}
 finally {$sha.Dispose()}
 if($inline -cne $before){throw 'R312_IN_MEMORY_INPUT_MISMATCH'}
 $utf8=New-Object Text.UTF8Encoding($false,$true)
 $source=$utf8.GetString($bytes)
 if($source.Contains([char]0)){throw 'R312_NUL_REJECTED'}
 $lines=[regex]::Split($source,'\r?\n')
 $count=$lines.Length
 if($count -gt 0 -and $lines[$count-1] -ceq ''){$count--}
 if($count -le 0 -or $count -gt 100000){throw 'R312_EVENT_COUNT_BOUND_REJECTED'}
 [int64]$queued=0
 [int64]$claimed=0
 [int64]$builderOff=0
 [int64]$refused=0
 [int64]$presents=0
 [int64]$firstDrop=-1
 for($n=0;$n -lt $count;$n++){
  $fields=$lines[$n] -split [char]9,5
  if($fields.Count -ne 5 -or $fields[0] -cnotmatch '^\d+$' -or
     [int64]::Parse($fields[0]) -ne $n -or
     $fields[1] -cnotmatch '^0x[0-9a-fA-F]+$' -or
     $fields[2] -cnotmatch '^\d+$' -or
     $fields[3] -cnotmatch '^-?\d+$' -or
     [string]::IsNullOrWhiteSpace($fields[4])){throw ('R312_ROW_FORMAT_REJECTED_INDEX_'+$n)}
  $message=$fields[4]
  if($message.StartsWith('PRESENT frame ',[StringComparison]::Ordinal)){$presents++}
  if($message.StartsWith('DROPPED ',[StringComparison]::Ordinal)){
   if($firstDrop -lt 0){$firstDrop=$n}
   if($message.StartsWith('DROPPED queued by first use; pipeline=',[StringComparison]::Ordinal) -and
      $message.Contains('; shaders=[')){$queued++}
   elseif($message.StartsWith('DROPPED claimed by a pipeline builder; pipeline=',[StringComparison]::Ordinal) -and
      $message.Contains('; shaders=[')){$claimed++}
   elseif($message -ceq 'DROPPED a stage of the ray-tracing structure builder, which is off'){$builderOff++}
   elseif($message.StartsWith('DROPPED refused [',[StringComparison]::Ordinal)){$refused++}
   else{throw ('R312_UNRECOGNIZED_DROP_REASON_INDEX_'+$n)}
  }
 }
 $after=(Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash
 if($after -cne $before -or (Get-Item -LiteralPath $item.FullName).Length -ne $bytes.Length){throw 'R312_DISK_INPUT_CHANGED'}
 return [pscustomobject]@{Sha=$after;Rows=$count;Queued=$queued;Claimed=$claimed;BuilderOff=$builderOff;Refused=$refused;Total=($queued+$claimed+$builderOff+$refused);First=$firstDrop;Presents=$presents}
}
function Assert-R312Reject([scriptblock]$Action) {
 try {& $Action | Out-Null;throw 'R312_NEGATIVE_ACCEPTED'}
 catch{if($_.Exception.Message -ceq 'R312_NEGATIVE_ACCEPTED'){throw}}
}

if($SelfTest){
 $dir=Join-Path ([IO.Path]::GetTempPath()) ('neptune-r312-'+[Guid]::NewGuid().ToString('N'))
 $null=New-Item -ItemType Directory -Path $dir
 try{
  $path=Join-Path $dir 'events.txt'
  $msgs=@(
   'LIST BEGINS',
   'DROPPED queued by first use; pipeline=1234567890abcdef; shaders=[compute abcdef1234567890]',
   'DROPPED claimed by a pipeline builder; pipeline=1234567890abcdef; shaders=[vertex abcdef1234567890]',
   'DROPPED a stage of the ray-tracing structure builder, which is off',
   'DROPPED refused [compute 1234567890abcdef]',
   'PRESENT frame 5: synthetic event only'
  )
  $rows=@()
  for($i=0;$i -lt $msgs.Count;$i++){$rows+=(@([string]$i,'0x1234','3','-1',$msgs[$i]) -join [char]9)}
  $valid=$rows -join [Environment]::NewLine
  $utf8=New-Object Text.UTF8Encoding($false,$true)
  [IO.File]::WriteAllBytes($path,$utf8.GetBytes($valid))
  $hash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
  $r=Read-R312 $path $hash
  if($r.Rows -ne 6 -or $r.Total -ne 4 -or $r.Queued -ne 1 -or $r.Claimed -ne 1 -or
     $r.BuilderOff -ne 1 -or $r.Refused -ne 1 -or $r.First -ne 1 -or $r.Presents -ne 1){throw 'R312_SYNTHETIC_POSITIVE_FAILED'}
  Write-Output 'R312_SYNTHETIC_POSITIVES_PASS cases=1'
  Assert-R312Reject {Read-R312 $path ('0'*64)} 
  $variants=@(
   ($valid -replace '0x1234','INVALID'),
   ($valid.Replace(('2'+[char]9+'0x1234'),('1'+[char]9+'0x1234'))),
   ($valid -replace 'DROPPED refused','DROPPED an unknown reason')
  )
  foreach($variant in $variants){
   [IO.File]::WriteAllBytes($path,$utf8.GetBytes($variant))
   $hash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
   Assert-R312Reject {Read-R312 $path $hash}
  }
  [IO.File]::WriteAllBytes($path,([byte[]](0xFF,0xFE)+$utf8.GetBytes($valid)))
  $hash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
  Assert-R312Reject {Read-R312 $path $hash}
  Write-Output 'R312_SYNTHETIC_NEGATIVES_PASS cases=5'
 }finally{
  if((Get-Item -LiteralPath $dir).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'R312_OWNED_SCRATCH_LINK'}
  Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction Stop
  Write-Output 'R312_OWNED_SCRATCH_CLEANED'
 }
 exit 0
}
if([string]::IsNullOrWhiteSpace($InputPath) -or [string]::IsNullOrWhiteSpace($ExpectedSha256)){throw 'R312_REQUIRED_ARGUMENTS'}
$result=Read-R312 $InputPath $ExpectedSha256
Write-Output ('R312_INPUT_SHA256='+$result.Sha)
Write-Output ('R312_ROWS='+$result.Rows)
Write-Output ('R312_DROPPED_TOTAL='+$result.Total)
Write-Output ('R312_DROPPED_QUEUED_FIRST_USE='+$result.Queued)
Write-Output ('R312_DROPPED_BUILDER_CLAIMED='+$result.Claimed)
Write-Output ('R312_DROPPED_RT_BUILDER_OFF='+$result.BuilderOff)
Write-Output ('R312_DROPPED_REFUSED='+$result.Refused)
Write-Output ('R312_FIRST_DROP_EVENT='+$result.First)
Write-Output ('R312_PRESENT_EVENTS='+$result.Presents)
Write-Output 'R312_EXACT_BYTES_AND_SOURCE_REASON_PASS'
