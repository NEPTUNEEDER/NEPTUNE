# R307 synthetic offline controls for owner PresentMon and 24-bit screenshot differential.
# No title executable, game assets, shader data or physical GPU are loaded.
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$repo=Split-Path -Parent $PSScriptRoot
$present=Join-Path $repo 'tools/r307-title-presentmon-replay.ps1'
$frame=Join-Path $repo 'tools/r306-owner-frame-diff.ps1'
if(-not(Test-Path -LiteralPath $present -PathType Leaf) -or
   -not(Test-Path -LiteralPath $frame -PathType Leaf)){throw 'R307_RED_TOOLS_MISSING'}
$temp=Join-Path ([IO.Path]::GetTempPath()) ('NEPTUNE-R307-'+[Guid]::NewGuid().ToString('N'))
$null=New-Item -ItemType Directory -Path $temp -ErrorAction Stop
$utf8=New-Object Text.UTF8Encoding($false)
$nl=[Environment]::NewLine
$number=0;$positives=0;$negatives=0
try {
 function Invoke-Case([string]$Program,[string[]]$Arguments,[bool]$ShouldPass,[string[]]$Expected) {
  $script:number++
  $out=Join-Path $temp ('out-'+$script:number+'.txt')
  $err=Join-Path $temp ('err-'+$script:number+'.txt')
  $params=@('-NoLogo','-NoProfile','-NonInteractive','-File',('"' + $Program + '"'))
  foreach($value in $Arguments){
   if($value.StartsWith('-')){$params+=$value}else{$params+=('"' + $value + '"')}
  }
  $p=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $params -Wait -PassThru -WorkingDirectory $temp -RedirectStandardOutput $out -RedirectStandardError $err
  $result=@(Get-Content -LiteralPath $out)
  if($ShouldPass){
   if($p.ExitCode -ne 0){
    throw ('R307_POSITIVE_REJECTED case='+$script:number+' exit='+$p.ExitCode+' err='+(Get-Content $err -TotalCount 2|Out-String))
   }
   foreach($marker in $Expected){
    if($result -cnotcontains $marker){throw ('R307_POSITIVE_MARKER_MISSING case='+$script:number+' marker='+$marker)}
   }
   $script:positives++
  }else{
   if($p.ExitCode -eq 0 -or $result -ccontains 'R307_EXACT_BYTES_AND_PID_PASS' -or
      $result -ccontains 'R306_IMAGE_HASHES_VERIFIED=1'){
    throw ('R307_NEGATIVE_ACCEPTED case='+$script:number)
   }
   $script:negatives++
  }
 }
 $good=Join-Path $temp 'valid.csv'
 $content='Application,ProcessID,MsBetweenPresents,MsBetweenDisplayChange,MsGPUBusy'+$nl
 for($i=0;$i -lt 20;$i++){$content+='test.exe,4242,33.3333,33.3333,2.5'+$nl}
 [IO.File]::WriteAllText($good,$content,$utf8)
 $goodSha=(Get-FileHash -LiteralPath $good -Algorithm SHA256).Hash
 $goodArgs=@('-CsvPath',$good,'-ExpectedSha256',$goodSha,'-ExpectedPid','4242')
 Invoke-Case $present $goodArgs $true @('R307_PID=4242','R307_ROWS=20','R307_VALID_PRESENT_INTERVALS=20','R307_P50_MS=33.3333','R307_P99_MS=33.3333','R307_MEDIAN_PRESENT_HZ=30.000','R307_GAMEPLAY_FPS=NOT_TESTED','R307_EXACT_BYTES_AND_PID_PASS')
 Invoke-Case $present @('-CsvPath',$good,'-ExpectedSha256',('0'*64),'-ExpectedPid','4242') $false @()
 Invoke-Case $present @('-CsvPath',$good,'-ExpectedSha256',$goodSha,'-ExpectedPid','4243') $false @()
 $short=Join-Path $temp 'short.csv'
 [IO.File]::WriteAllText($short,((@($content -split '\r?\n'|Select-Object -First 3)) -join $nl),$utf8)
 Invoke-Case $present @('-CsvPath',$short,'-ExpectedSha256',(Get-FileHash $short -Algorithm SHA256).Hash,'-ExpectedPid','4242') $false @()
 $badHeader=Join-Path $temp 'bad-header.csv'
 [IO.File]::WriteAllText($badHeader,$content.Replace('ProcessID','ProcessKey'),$utf8)
 Invoke-Case $present @('-CsvPath',$badHeader,'-ExpectedSha256',(Get-FileHash $badHeader -Algorithm SHA256).Hash,'-ExpectedPid','4242') $false @()
 $nan=Join-Path $temp 'nonfinite.csv'
 [IO.File]::WriteAllText($nan,$content.Replace('33.3333,33.3333','NaN,33.3333'),$utf8)
 Invoke-Case $present @('-CsvPath',$nan,'-ExpectedSha256',(Get-FileHash $nan -Algorithm SHA256).Hash,'-ExpectedPid','4242') $false @()
 [void][Reflection.Assembly]::LoadWithPartialName('System.Drawing')
 $a=Join-Path $temp 'a.png';$b=Join-Path $temp 'b.png';$c=Join-Path $temp 'different-size.png'
 $bmp=New-Object System.Drawing.Bitmap(640,360,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
 try{$g=[System.Drawing.Graphics]::FromImage($bmp);try{$g.Clear([System.Drawing.Color]::Black)}finally{$g.Dispose()};$bmp.Save($a,[System.Drawing.Imaging.ImageFormat]::Png)}finally{$bmp.Dispose()}
 $bmp=New-Object System.Drawing.Bitmap(640,360,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
 try{$g=[System.Drawing.Graphics]::FromImage($bmp);try{$g.Clear([System.Drawing.Color]::Black)}finally{$g.Dispose()};$bmp.SetPixel(2,2,[System.Drawing.Color]::White);$bmp.SetPixel(500,250,[System.Drawing.Color]::White);$bmp.Save($b,[System.Drawing.Imaging.ImageFormat]::Png)}finally{$bmp.Dispose()}
 $bmp=New-Object System.Drawing.Bitmap(600,360,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
 try{$g=[System.Drawing.Graphics]::FromImage($bmp);try{$g.Clear([System.Drawing.Color]::Black)}finally{$g.Dispose()};$bmp.Save($c,[System.Drawing.Imaging.ImageFormat]::Png)}finally{$bmp.Dispose()}
 $shaA=(Get-FileHash -LiteralPath $a -Algorithm SHA256).Hash
 $shaB=(Get-FileHash -LiteralPath $b -Algorithm SHA256).Hash
 Invoke-Case $frame @('-First',$a,'-Second',$b,'-ExpectedFirstSha256',$shaA,'-ExpectedSecondSha256',$shaB) $true @('R306_SIZE=640x360','R306_EXAMINED_NON_HUD_PIXELS=144000','R306_NON_HUD_CHANGED_PIXELS=1','R306_FIRST_BLACK_PIXELS=144000','R306_SECOND_BLACK_PIXELS=143999','R306_IMAGE_HASHES_VERIFIED=1')
 Invoke-Case $frame @('-First',$a,'-Second',$b,'-ExpectedFirstSha256',('0'*64),'-ExpectedSecondSha256',$shaB) $false @()
 Invoke-Case $frame @('-First',$a,'-Second',$a,'-ExpectedFirstSha256',$shaA,'-ExpectedSecondSha256',$shaA) $false @()
 Invoke-Case $frame @('-First',$a,'-Second',$c,'-ExpectedFirstSha256',$shaA,'-ExpectedSecondSha256',(Get-FileHash $c -Algorithm SHA256).Hash) $false @()
 if($positives -ne 2 -or $negatives -ne 8){throw 'R307_CASE_COUNT_INVALID'}
 Write-Output 'R307_SYNTHETIC_POSITIVES_PASS cases=2'
 Write-Output 'R307_SYNTHETIC_NEGATIVES_PASS cases=8'
} finally {
 if((Get-Item -LiteralPath $temp).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'R307_SCRATCH_REPARSE'}
 if(@(Get-ChildItem -LiteralPath $temp -Recurse -Attributes ReparsePoint -Force).Count -ne 0){throw 'R307_SCRATCH_UNEXPECTED_SYMLINK'}
 Remove-Item -LiteralPath $temp -Force -Recurse -ErrorAction Stop
 Write-Output 'R307_OWNED_SCRATCH_CLEANED'
}
