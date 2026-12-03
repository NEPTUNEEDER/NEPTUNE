# R313 exact owner-native same-frame D3D12 target vs final readback proof.
# Pure read-only on user inputs. SelfTest creates/removes one owned scratch tree.
[CmdletBinding()]
param(
 [switch]$SelfTest,
 [string]$ShotDir,
 [string]$FramePath,
 [ValidatePattern('^[A-Fa-f0-9]{64}$')][string]$ExpectedSnapsSha256,
 [ValidatePattern('^[A-Fa-f0-9]{64}$')][string]$ExpectedFrameSha256,
 [ValidateRange(1,10000000)][int]$ExpectedFrameNumber=1,
 [ValidateRange(1,64)][int]$ExpectedSnapshotCount=1
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing

function Assert-R313Hash([string]$Path,[string]$Expected,[string]$Code){
 $hash=(Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
 if($hash -cne $Expected.ToUpperInvariant()){throw $Code}
 return $hash
}

function Read-R313([string]$Folder,[string]$Final,[string]$SnapsHash,[string]$FrameHash,[int]$Frame,[int]$Count){
 $item=Get-Item -LiteralPath $Folder -ErrorAction Stop
 if(-not $item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'R313_SHOT_DIR_INVALID'}
 $done=Join-Path $item.FullName 'done'
 $info=Join-Path $item.FullName 'info.txt'
 $snaps=Join-Path $item.FullName 'snaps.txt'
 if(-not (Test-Path -LiteralPath $done -PathType Leaf) -or
    -not (Test-Path -LiteralPath $info -PathType Leaf)){throw 'R313_SHOT_NOT_COMPLETE'}
 if((Get-Item -LiteralPath $done).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'R313_DONE_LINK'}
 $infoLines=@(Get-Content -LiteralPath $info -ErrorAction Stop)
 if($infoLines -cnotcontains ('frame'+[char]9+$Frame) -or
    $infoLines -cnotcontains ('ended'+[char]9+'complete')){throw 'R313_SHOT_INFO_MISMATCH'}
 $metaFile=Get-Item -LiteralPath $snaps -ErrorAction Stop
 if($metaFile.Length -le 0 -or $metaFile.Length -gt 1048576 -or
    ($metaFile.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'R313_METADATA_FILE_INVALID'}
 $beforeMeta=Assert-R313Hash $snaps $SnapsHash 'R313_METADATA_HASH_MISMATCH'
 $metaBytes=[IO.File]::ReadAllBytes($snaps)
 $sha=[Security.Cryptography.SHA256]::Create()
 try {$internal=[BitConverter]::ToString($sha.ComputeHash($metaBytes)).Replace('-','')}
 finally {$sha.Dispose()}
 if($internal -cne $beforeMeta){throw 'R313_METADATA_BYTES_CHANGED'}
 $utf8=New-Object Text.UTF8Encoding($false,$true)
 $rows=@([regex]::Split($utf8.GetString($metaBytes),'\r?\n')|Where-Object{$_ -ne ''})
 if($rows.Count -ne $Count+1){throw 'R313_METADATA_ROW_COUNT'}
 $header=@('texture','n','slice','file','part','frame','width','height','format','before','after','not_black_percent','mean_rgb','texels_with_bits_percent','packed_high') -join [char]9
 if($rows[0] -cne $header){throw 'R313_METADATA_HEADER_INVALID'}
 $found=@(Get-ChildItem -LiteralPath $item.FullName -File -Filter 'snap-*.png' -Force -ErrorAction Stop)
 if($found.Count -ne $Count){throw 'R313_SNAPSHOT_COUNT_MISMATCH'}
 $seen=New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
 [long]$allPixels=0
 [long]$stageColored=0
 [long]$stageBlack=0
 [long]$format28=0
 [long]$format28Full=0
 $set=@()
 for($i=1;$i -lt $rows.Count;$i++){
  $f=$rows[$i] -split [char]9
  if($f.Count -ne 15 -or
     $f[3] -cnotmatch '^snap-[0-9a-fA-F]+-n[0-9]+-s[0-9]+-[0-9]+x[0-9]+-f[0-9]+\.png$' -or
     $f[5] -cne [string]$Frame -or
     -not $seen.Add($f[3])){throw 'R313_METADATA_STAGE_INVALID'}
  $p=Join-Path $item.FullName $f[3]
  if(-not (Test-Path -LiteralPath $p -PathType Leaf)){throw 'R313_STAGE_FILE_MISSING'}
  $file=Get-Item -LiteralPath $p
  if(($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $file.Length -le 0 -or $file.Length -gt 16777216){throw 'R313_STAGE_FILE_INVALID'}
  $hash=(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  $bmp=[System.Drawing.Bitmap]::FromFile($file.FullName)
  try {
   if($bmp.Width -lt 1 -or $bmp.Height -lt 1 -or [long]$bmp.Width*$bmp.Height -gt 8294400){throw 'R313_STAGE_DIMENSION_BOUND'}
   [long]$color=0
   for($y=0;$y -lt $bmp.Height;$y++){for($x=0;$x -lt $bmp.Width;$x++){
    $pix=$bmp.GetPixel($x,$y)
    if($pix.R -ne 0 -or $pix.G -ne 0 -or $pix.B -ne 0){$color++}
   }}
   $pixelCount=[long]$bmp.Width*$bmp.Height
   $allPixels+=$pixelCount
   if($allPixels -gt 64000000){throw 'R313_STAGE_TOTAL_PIXELS_BOUND'}
   if($color -gt 0){$stageColored++}else{$stageBlack++}
   if($f[8] -ceq '28' -and $f[9] -ceq '0x4' -and $f[10] -ceq '0x800'){
    $format28++
    if($color -eq $pixelCount){$format28Full++}
   }
  }finally{$bmp.Dispose()}
  if((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -cne $hash){throw 'R313_STAGE_CHANGED'}
  $set+=($f[3]+'|'+$hash)
 }
 $frameFile=Get-Item -LiteralPath $Final -ErrorAction Stop
 if(($frameFile.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
    $frameFile.Name -cne ('frame-'+$Frame+'.png') -or $frameFile.Length -gt 16777216){throw 'R313_FRAME_INVALID'}
 $frameBefore=Assert-R313Hash $Final $FrameHash 'R313_FINAL_SHA_MISMATCH'
 $output=[Drawing.Bitmap]::FromFile($frameFile.FullName)
 try{
  [long]$finalColored=0
  if([long]$output.Width*$output.Height -gt 8294400){throw 'R313_FINAL_PIXELS_BOUND'}
  for($y=0;$y -lt $output.Height;$y++){for($x=0;$x -lt $output.Width;$x++){
   $pixel=$output.GetPixel($x,$y)
   if($pixel.R -ne 0 -or $pixel.G -ne 0 -or $pixel.B -ne 0){$finalColored++}
  }}
 }finally{$output.Dispose()}
 if((Get-FileHash -LiteralPath $Final -Algorithm SHA256).Hash -cne $frameBefore){throw 'R313_FINAL_CHANGED'}
 if((Get-FileHash -LiteralPath $snaps -Algorithm SHA256).Hash -cne $beforeMeta){throw 'R313_METADATA_CHANGED'}
 if($finalColored -gt 0){throw 'R313_FINAL_NONBLACK'}
 $digest=[Security.Cryptography.SHA256]::Create()
 try{
  $bytes=$utf8.GetBytes((@($set|Sort-Object -CaseSensitive) -join [Environment]::NewLine))
  $setSha=[BitConverter]::ToString($digest.ComputeHash($bytes)).Replace('-','')
 }finally{$digest.Dispose()}
 return [pscustomobject]@{Shot=$Count;StageColor=$stageColored;StageBlack=$stageBlack;Rt28=$format28;Rt28Full=$format28Full;FinalColor=$finalColored;SetSha=$setSha;MetaSha=$beforeMeta;FrameSha=$frameBefore}
}
function Reject-R313([scriptblock]$Action,[string]$Expected){
 try {& $Action | Out-Null;throw 'R313_TEST_UNEXPECTED_ACCEPTANCE'}
 catch {
  if($_.Exception.Message -ceq 'R313_TEST_UNEXPECTED_ACCEPTANCE'){throw}
  if($_.Exception.Message -cne $Expected){throw ('R313_WRONG_NEGATIVE '+$_.Exception.Message+' expected='+$Expected)}
 }
}
if($SelfTest){
 $root=Join-Path ([IO.Path]::GetTempPath()) ('neptune-r313-'+[Guid]::NewGuid().ToString('N'))
 $dir=Join-Path $root 'shot'
 [IO.Directory]::CreateDirectory($dir)|Out-Null
 try{
  $done=Join-Path $dir 'done'
  $info=Join-Path $dir 'info.txt'
  $meta=Join-Path $dir 'snaps.txt'
  $first='snap-123-n0-s0-2x2-f28.png'
  $second='snap-124-n0-s0-2x2-f10.png'
  $p1=Join-Path $dir $first
  $p2=Join-Path $dir $second
  $final=Join-Path $root 'frame-5.png'
  $format=[System.Drawing.Imaging.ImageFormat]::Png
  $bmp=New-Object System.Drawing.Bitmap(2,2)
  try{
   for($y=0;$y -lt 2;$y++){for($x=0;$x -lt 2;$x++){$bmp.SetPixel($x,$y,[Drawing.Color]::FromArgb(255,255,10,25))}}
   $bmp.Save($p1,$format)
   for($y=0;$y -lt 2;$y++){for($x=0;$x -lt 2;$x++){$bmp.SetPixel($x,$y,[Drawing.Color]::FromArgb(255,0,0,0))}}
   $bmp.Save($p2,$format)
   $bmp.Save($final,$format)
  }finally{$bmp.Dispose()}
  [IO.File]::WriteAllText($done,'')
  [IO.File]::WriteAllLines($info,@(('frame'+[char]9+'5'),('ended'+[char]9+'complete')))
  $header=@('texture','n','slice','file','part','frame','width','height','format','before','after','not_black_percent','mean_rgb','texels_with_bits_percent','packed_high') -join [char]9
  $line1=@('0x123','0','0',$first,'0','5','2','2','28','0x4','0x800','100','255,10,25','100','0') -join [char]9
  $line2=@('0x124','0','0',$second,'0','5','2','2','10','0x8','0xc0','0','0,0,0','0','0') -join [char]9
  [IO.File]::WriteAllLines($meta,@($header,$line1,$line2))
  $mhash=(Get-FileHash $meta -Algorithm SHA256).Hash
  $fhash=(Get-FileHash $final -Algorithm SHA256).Hash
  $r=Read-R313 $dir $final $mhash $fhash 5 2
  if($r.StageColor -ne 1 -or $r.StageBlack -ne 1 -or $r.Rt28Full -ne 1 -or $r.FinalColor -ne 0){throw 'R313_POSITIVE_FAILED'}
  Write-Output 'R313_SYNTHETIC_POSITIVES_PASS cases=1'
  Reject-R313 {Read-R313 $dir $final ('0'*64) $fhash 5 2} 'R313_METADATA_HASH_MISMATCH'
  Remove-Item -LiteralPath $done
  Reject-R313 {Read-R313 $dir $final $mhash $fhash 5 2} 'R313_SHOT_NOT_COMPLETE'
  [IO.File]::WriteAllText($done,'')
  [IO.File]::WriteAllLines($info,@(('frame'+[char]9+'7'),('ended'+[char]9+'complete')))
  Reject-R313 {Read-R313 $dir $final $mhash $fhash 5 2} 'R313_SHOT_INFO_MISMATCH'
  [IO.File]::WriteAllLines($info,@(('frame'+[char]9+'5'),('ended'+[char]9+'complete')))
  Remove-Item -LiteralPath $p1
  Reject-R313 {Read-R313 $dir $final $mhash $fhash 5 2} 'R313_SNAPSHOT_COUNT_MISMATCH'
  [IO.File]::Copy($p2,$p1)
  $bmp=New-Object System.Drawing.Bitmap(2,2)
  try{
   for($y=0;$y -lt 2;$y++){for($x=0;$x -lt 2;$x++){$bmp.SetPixel($x,$y,[Drawing.Color]::FromArgb(255,200,20,30))}}
   Remove-Item -LiteralPath $final
   $bmp.Save($final,$format)
  }finally{$bmp.Dispose()}
  $fnew=(Get-FileHash $final -Algorithm SHA256).Hash
  Reject-R313 {Read-R313 $dir $final $mhash $fnew 5 2} 'R313_FINAL_NONBLACK'
  Reject-R313 {Read-R313 $dir $final $mhash $fhash 5 2} 'R313_FINAL_SHA_MISMATCH'
  Write-Output 'R313_SYNTHETIC_NEGATIVES_PASS cases=6'
 }finally{
  if((Get-Item -LiteralPath $root).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'R313_OWNED_SCRATCH_LINK'}
  Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction Stop
  Write-Output 'R313_OWNED_SCRATCH_CLEANED'
 }
 exit 0
}
if([string]::IsNullOrWhiteSpace($ShotDir) -or [string]::IsNullOrWhiteSpace($FramePath) -or
   [string]::IsNullOrWhiteSpace($ExpectedSnapsSha256) -or [string]::IsNullOrWhiteSpace($ExpectedFrameSha256)){throw 'R313_REQUIRED_INPUTS_MISSING'}
$r=Read-R313 $ShotDir $FramePath $ExpectedSnapsSha256 $ExpectedFrameSha256 $ExpectedFrameNumber $ExpectedSnapshotCount
Write-Output ('R313_META_SHA256='+$r.MetaSha)
Write-Output ('R313_FINAL_SHA256='+$r.FrameSha)
Write-Output ('R313_SNAPSHOT_SET_SHA256='+$r.SetSha)
Write-Output ('R313_STAGE_IMAGES='+$r.Shot)
Write-Output ('R313_STAGE_NONBLACK='+$r.StageColor)
Write-Output ('R313_STAGE_BLACK='+$r.StageBlack)
Write-Output ('R313_FORMAT28_RT_TRANSITIONS='+$r.Rt28)
Write-Output ('R313_FORMAT28_FULL_NONBLACK='+$r.Rt28Full)
Write-Output ('R313_FINAL_NONBLACK='+$r.FinalColor)
Write-Output 'R313_VERDICT=NONBLACK_RT_BLACK_FINAL_SAME_FRAME'
Write-Output 'R313_NATIVE_READBACK_DIFFERENTIAL_PASS'
