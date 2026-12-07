param([switch]$SelfTest)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Parse-CaptureHash([string]$Text,[int]$Checkpoint) {
  $rx='(?m)^CAPTURE_WALL_S=[0-9.]+ CHECKPOINT='+$Checkpoint+' WINDOW_PID=[0-9]+ PRINT_WINDOW=1 SHA256=([A-F0-9]{64})\r?$'
  $all=[regex]::Matches($Text,$rx)
  if($all.Count -ne 1) { throw ('CAPTURE_RECORD_COUNT checkpoint='+$Checkpoint+' count='+$all.Count) }
  return $all[0].Groups[1].Value
}
function Strict-Hash([string]$Path,[string]$Expected) {
  if(-not (Test-Path -LiteralPath $Path -PathType Leaf)){throw ('MISSING_FILE '+$Path)}
  $actual=(Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
  $equal=[string]::Equals([string]$actual,[string]$Expected,[StringComparison]::OrdinalIgnoreCase)
  if($equal -ne $true){throw ('SHA256_MISMATCH '+$Path+' expected='+$Expected+' actual='+$actual+' actual_len='+$actual.Length+' expect_len='+$Expected.Length+' compare='+$equal)}
  return $actual
}
if($SelfTest) {
  $s='CAPTURE_WALL_S=12.3 CHECKPOINT=240 WINDOW_PID=77 PRINT_WINDOW=1 SHA256='+('A'*64)
  if((Parse-CaptureHash $s 240) -cne ('A'*64)){throw 'SELFTEST_POSITIVE'}
  try{$null=Parse-CaptureHash ($s+[Environment]::NewLine+$s) 240;throw 'SELFTEST_DUPLICATE_ACCEPTED'}catch{if($_.Exception.Message -eq 'SELFTEST_DUPLICATE_ACCEPTED'){throw}}
  try{$null=Parse-CaptureHash $s 241;throw 'SELFTEST_WRONG_CHECKPOINT_ACCEPTED'}catch{if($_.Exception.Message -eq 'SELFTEST_WRONG_CHECKPOINT_ACCEPTED'){throw}}
  'R522_SELFTEST=3/3_PASS'
  return
}
$src='D:\Projects\NEPTUNE\private-evidence\R521-CARDTIMES-RES1920-R518-DRED12-575S-20261207'
$state=Join-Path $src 'state.private.txt'
$stderr=Join-Path $src 'stderr.private.txt'
$stateSha='b331d3a0d5f6d4dc62ef14ab13534b4d06597011a072c1cd2b2c8f31046872e3'
$stderrSha='c6b2d1e545e55b63160be1332fdaee4c8441c432d0a6ae0096c344a30755e0ba'
$null=Strict-Hash $state $stateSha
$null=Strict-Hash $stderr $stderrSha
$t=[IO.File]::ReadAllText($state)
if(-not $t.Contains('SOAK_VERDICT=RESOURCE_GUARD')){throw 'WRONG_SOAK_VERDICT'}
if(-not $t.Contains('NATIVE_EXIT_CODE=0')){throw 'WRONG_NATIVE_EXIT'}
$checkpoints=@(145,240,450)
$shots=@()
foreach($cp in $checkpoints){
  $source=Join-Path $src ('capture\checkpoint-'+$cp+'.png')
  $expected=Parse-CaptureHash $t $cp
  $null=Strict-Hash $source $expected
  $shots+=@([pscustomobject]@{checkpoint=$cp;path=$source;sha=$expected})
}
$log=[IO.File]::ReadAllText($stderr)
$present=[regex]::Matches($log,'times between presents over (\d+) frames: shortest ([\d.]+) ms, median ([\d.]+), 95th percentile ([\d.]+), 99th ([\d.]+), longest ([\d.]+)')
$frame=[regex]::Matches($log,'([\d.]+) fps, ([\d.]+) ms/frame .*?, (\d+) draws/frame')
$queue=[regex]::Matches($log,'graphics queue ([\d.]+) ms in \d+ kinds')
$heavy=@($frame | Where-Object {[int]$_.Groups[3].Value -ge 1000})
$maxGap=0.0
foreach($m in $present){$n=[double]::Parse($m.Groups[6].Value,[cultureinfo]::InvariantCulture);if($n -gt $maxGap){$maxGap=$n}}
$outRoot='D:\Projects\NEPTUNE\private-evidence\R522-IMAGE-AUDIT-20261207'
if(Test-Path -LiteralPath $outRoot){throw 'OUTPUT_COLLISION'}
Add-Type -AssemblyName System.Drawing
[IO.Directory]::CreateDirectory($outRoot) | Out-Null
$manifest=New-Object 'System.Collections.Generic.List[string]'
$manifest.Add('R522_CAPTURE_ANALYSIS_V1')
$manifest.Add('ORIGINAL_STATE_SHA256='+$stateSha)
$manifest.Add('ORIGINAL_STDERR_SHA256='+$stderrSha)
$manifest.Add('R521_RESOURCE_GUARD=TRUE')
$manifest.Add('CONTROLLED_GAMEPLAY=UNVERIFIED')
$manifest.Add('PRESENT_WINDOWS='+$present.Count)
$manifest.Add('FPS_WINDOWS='+$frame.Count)
$manifest.Add('GPU_QUEUE_WINDOWS='+$queue.Count)
$manifest.Add('HIGH_DRAW_FPS_WINDOWS='+$heavy.Count)
$manifest.Add('MAX_REPORTED_PRESENT_GAP_MS='+$maxGap.ToString('0.0',[cultureinfo]::InvariantCulture))
foreach($shot in $shots){
  $original=[Drawing.Image]::FromFile($shot.path)
  try{
    if($original.Width -lt 640 -or $original.Height -lt 360){throw ('SMALL_INPUT '+$shot.checkpoint)}
    $thumb=New-Object Drawing.Bitmap(640,360)
    try{
      $g=[Drawing.Graphics]::FromImage($thumb)
      try{
        $g.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBilinear
        $g.DrawImage($original,0,0,640,360)
      }finally{$g.Dispose()}
      $dest=Join-Path $outRoot ('checkpoint-'+$shot.checkpoint+'.jpg')
      $thumb.Save($dest,[Drawing.Imaging.ImageFormat]::Jpeg)
      $dstHash=(Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash
      $manifest.Add(('CHECKPOINT={0} PNG_SHA256={1} JPEG_SHA256={2} JPEG_BYTES={3} PNG_DIM={4}x{5}' -f $shot.checkpoint,$shot.sha,$dstHash,(Get-Item -LiteralPath $dest).Length,$original.Width,$original.Height))
    }finally{$thumb.Dispose()}
  }finally{$original.Dispose()}
}
$manifest.Add('CONCLUSION=VISUAL_EVIDENCE_ONLY_NOT_GAMEPAD_PROOF')
[IO.File]::WriteAllLines((Join-Path $outRoot 'MANIFEST.TXT'),$manifest,(New-Object Text.UTF8Encoding($false)))
$manifest | ForEach-Object {$_}
