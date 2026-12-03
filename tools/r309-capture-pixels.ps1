# R309 - original read-only verification of locally owned D3D12 capture PNG pixels
# Only self-test creates and removes temporary files. Never publishes image content.
[CmdletBinding()]
param(
  [switch]$SelfTest,
  [string]$CaptureDir,
  [ValidatePattern('^[A-Fa-f0-9]{64}$')][string]$ExpectedSha256,
  [ValidateRange(1,64)][int]$ExpectedCount=1
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing

function Test-R309([string]$Folder,[string]$Sha,[int]$Count) {
    $dir=Get-Item -LiteralPath $Folder -ErrorAction Stop
    if(-not $dir.PSIsContainer -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'R309_DIR_INVALID'}
    $images=@(Get-ChildItem -LiteralPath $dir.FullName -File -Filter '*.png' -Force -ErrorAction Stop)
    if($images.Count -ne $Count){throw ('R309_COUNT_MISMATCH expected='+$Count+' actual='+$images.Count)}
    [int64]$black=0
    [int64]$nonblack=0
    [int64]$pixels=0
    $w=0
    $h=0
    foreach($file in $images) {
        if($file.Name -cnotmatch '^frame-[1-9][0-9]*\.png$' -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $file.Length -le 0 -or $file.Length -gt 16777216){
            throw 'R309_FILE_NAME_OR_TYPE_INVALID'
        }
        $before=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
        if($before -cne $Sha.ToUpperInvariant()){throw 'R309_HASH_MISMATCH'}
        $bitmap=[System.Drawing.Bitmap]::FromFile($file.FullName)
        try{
            if($bitmap.Width -le 0 -or $bitmap.Height -le 0 -or [int64]$bitmap.Width*$bitmap.Height -gt 8294400){throw 'R309_IMAGE_DIMENSIONS_INVALID'}
            if($w -eq 0){$w=$bitmap.Width;$h=$bitmap.Height}
            if($w -ne $bitmap.Width -or $h -ne $bitmap.Height){throw 'R309_DIMENSION_DRIFT'}
            for($y=0;$y -lt $bitmap.Height;$y++){
                for($x=0;$x -lt $bitmap.Width;$x++){
                    $p=$bitmap.GetPixel($x,$y)
                    if($p.A -ne 255){throw 'R309_ALPHA_NOT_OPAQUE'}
                    $pixels++
                    if($p.R -eq 0 -and $p.G -eq 0 -and $p.B -eq 0){$black++}
                    else {$nonblack++}
                }
            }
        } finally {$bitmap.Dispose()}
        $after=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
        if($after -cne $before){throw 'R309_INPUT_CHANGED'}
    }
    $check=@(Get-ChildItem -LiteralPath $dir.FullName -File -Filter '*.png' -Force -ErrorAction Stop)
    if($check.Count -ne $Count){throw 'R309_COLLECTION_CHANGED'}
    return [pscustomobject]@{Count=$Count;Width=$w;Height=$h;Black=$black;NonBlack=$nonblack;Pixels=$pixels;Verdict=$(if($nonblack -eq 0){'BLACK'}else{'NONBLACK'})}
}
function Assert-R309Denied([scriptblock]$Action,[string]$Label) {
    try {& $Action | Out-Null;throw ('R309_NEGATIVE_ACCEPTED_'+$Label)}
    catch {
        if($_.Exception.Message -like 'R309_NEGATIVE_ACCEPTED_*'){throw}
    }
}
if($SelfTest) {
    $temp=Join-Path ([IO.Path]::GetTempPath()) ('neptune-r309-'+[Guid]::NewGuid().ToString('N'))
    $null=New-Item -ItemType Directory -Path $temp -ErrorAction Stop
    try {
        $p=Join-Path $temp 'frame-1.png'
        $bmp=New-Object System.Drawing.Bitmap(4,4)
        try{
            $black=[System.Drawing.Color]::FromArgb(255,0,0,0)
            for($y=0;$y -lt 4;$y++){for($x=0;$x -lt 4;$x++){$bmp.SetPixel($x,$y,$black)}}
            $bmp.Save($p,[System.Drawing.Imaging.ImageFormat]::Png)
        } finally {$bmp.Dispose()}
        $hash=(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
        $v=Test-R309 $temp $hash 1
        if($v.Verdict -cne 'BLACK' -or $v.Black -ne 16 -or $v.NonBlack -ne 0){throw 'R309_BLACK_CONTROL_FAILED'}
        Assert-R309Denied {Test-R309 $temp ('0'*64) 1} 'HASH'
        Assert-R309Denied {Test-R309 $temp $hash 2} 'COUNT'
        $bmp=[System.Drawing.Bitmap]::FromFile($p)
        try{$bmp.SetPixel(0,0,[System.Drawing.Color]::FromArgb(255,255,0,0));$other=Join-Path $temp 'frame-2.png';$bmp.Save($other,[System.Drawing.Imaging.ImageFormat]::Png)}
        finally{$bmp.Dispose()}
        Remove-Item -LiteralPath $p -Force
        Move-Item -LiteralPath $other -Destination $p
        $hash=(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
        $v=Test-R309 $temp $hash 1
        if($v.Verdict -cne 'NONBLACK' -or $v.NonBlack -ne 1 -or $v.Black -ne 15){throw 'R309_NONBLACK_CONTROL_FAILED'}
        Write-Output 'R309_SYNTHETIC_POSITIVES_PASS cases=2'
        Move-Item -LiteralPath $p -Destination (Join-Path $temp 'rogue.png')
        Assert-R309Denied {Test-R309 $temp $hash 1} 'FILENAME'
        Move-Item -LiteralPath (Join-Path $temp 'rogue.png') -Destination $p
        $bmp=[System.Drawing.Bitmap]::FromFile($p)
        try{$bmp.SetPixel(0,0,[System.Drawing.Color]::FromArgb(0,0,0,0));$other=Join-Path $temp 'frame-2.png';$bmp.Save($other,[System.Drawing.Imaging.ImageFormat]::Png)}
        finally{$bmp.Dispose()}
        Remove-Item -LiteralPath $p -Force
        Move-Item -LiteralPath $other -Destination $p
        $hash=(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
        Assert-R309Denied {Test-R309 $temp $hash 1} 'ALPHA'
        [IO.File]::WriteAllBytes($p,[byte[]](1,2,3,4,5))
        $hash=(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
        Assert-R309Denied {Test-R309 $temp $hash 1} 'CORRUPT'
        Write-Output 'R309_SYNTHETIC_NEGATIVES_PASS cases=5'
    } finally {
        if((Get-Item -LiteralPath $temp).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'R309_SCRATCH_LINK_REJECTED'}
        Remove-Item -LiteralPath $temp -Recurse -Force
        Write-Output 'R309_SCRATCH_CLEANED'
    }
    exit 0
}
if([string]::IsNullOrWhiteSpace($CaptureDir) -or [string]::IsNullOrWhiteSpace($ExpectedSha256)){throw 'R309_REQUIRED_ARGUMENT_MISSING'}
$result=Test-R309 $CaptureDir $ExpectedSha256 $ExpectedCount
Write-Output ('R309_EXPECTED_SHA256='+$ExpectedSha256.ToUpperInvariant())
Write-Output ('R309_CAPTURE_COUNT='+$result.Count)
Write-Output ('R309_SIZE='+$result.Width+'x'+$result.Height)
Write-Output ('R309_TOTAL_PIXELS='+$result.Pixels)
Write-Output ('R309_BLACK_PIXELS='+$result.Black)
Write-Output ('R309_NONBLACK_PIXELS='+$result.NonBlack)
Write-Output ('R309_VERDICT='+$result.Verdict)
Write-Output 'R309_EXACT_BYTES_AND_PIXELS_PASS'
