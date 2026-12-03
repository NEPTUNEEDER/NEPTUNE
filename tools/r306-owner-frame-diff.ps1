# R306 original bounded 24-bit PNG differential; derived from owner-local R300 FrameDiff.
# This script reads screen captures only. No guest launch, process control or GPU API.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][string]$First,
 [Parameter(Mandatory=$true)][string]$Second,
 [Parameter(Mandatory=$true)][ValidatePattern('^[a-fA-F0-9]{64}$')][string]$ExpectedFirstSha256,
 [Parameter(Mandatory=$true)][ValidatePattern('^[a-fA-F0-9]{64}$')][string]$ExpectedSecondSha256
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if([string]::Equals($First,$Second,[StringComparison]::OrdinalIgnoreCase)){throw 'R306_DUPLICATE_IMAGE_PATHS'}
foreach($spec in @(@($First,$ExpectedFirstSha256),@($Second,$ExpectedSecondSha256))){
 $path=[string]$spec[0]
 $sha=[string]$spec[1]
 if(-not[IO.Path]::IsPathRooted($path) -or [IO.Path]::GetExtension($path).ToLowerInvariant() -cne '.png'){
  throw 'R306_IMAGE_PATH_INVALID'
 }
 $file=Get-Item -LiteralPath $path -ErrorAction Stop
 if($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 -or
    $file.Length -le 0 -or $file.Length -gt 20971520){throw 'R306_IMAGE_TYPE_OR_LENGTH_INVALID'}
 $actual=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
 if($actual -cne $sha.ToUpperInvariant()){throw 'R306_IMAGE_SHA_MISMATCH'}
}
Add-Type -ReferencedAssemblies 'System.Drawing' -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
public static class R306FrameDifferential {
 public static string Inspect(string pathA,string pathB) {
  using(var a=new Bitmap(pathA))
  using(var b=new Bitmap(pathB)){
   if(a.Width!=b.Width||a.Height!=b.Height)throw new Exception("R306_RESOLUTION_MISMATCH");
   if(a.PixelFormat!=PixelFormat.Format24bppRgb||b.PixelFormat!=PixelFormat.Format24bppRgb)
    throw new Exception("R306_PIXEL_FORMAT_UNSUPPORTED");
   if(a.Width<481||a.Height<181||a.Width>3840||a.Height>2160)
    throw new Exception("R306_IMAGE_BOUNDS_INVALID");
   var area=new Rectangle(0,0,a.Width,a.Height);
   var am=a.LockBits(area,ImageLockMode.ReadOnly,a.PixelFormat);
   var bm=b.LockBits(area,ImageLockMode.ReadOnly,b.PixelFormat);
   try{
    if(am.Stride<=0||am.Stride!=bm.Stride)throw new Exception("R306_STRIDE_MISMATCH");
    var ab=new byte[checked(am.Stride*a.Height)];
    var bb=new byte[ab.Length];
    Marshal.Copy(am.Scan0,ab,0,ab.Length);
    Marshal.Copy(bm.Scan0,bb,0,bb.Length);
    long pixels=0,changed=0,blackA=0,blackB=0,brightA=0,brightB=0;
    for(int y=0;y<a.Height;y++)for(int x=0;x<a.Width;x++){
     if(x<480&&y<180)continue;
     int idx=checked(y*am.Stride+x*3);
     int sumA=ab[idx]+ab[idx+1]+ab[idx+2];
     int sumB=bb[idx]+bb[idx+1]+bb[idx+2];
     pixels++;
     if(sumA==0)blackA++;
     if(sumB==0)blackB++;
     if(sumA>96)brightA++;
     if(sumB>96)brightB++;
     if(ab[idx]!=bb[idx]||ab[idx+1]!=bb[idx+1]||ab[idx+2]!=bb[idx+2])changed++;
    }
    return "R306_SIZE="+a.Width+"x"+a.Height+"\n"+
      "R306_EXAMINED_NON_HUD_PIXELS="+pixels+"\n"+
      "R306_NON_HUD_CHANGED_PIXELS="+changed+"\n"+
      "R306_FIRST_BLACK_PIXELS="+blackA+"\n"+
      "R306_SECOND_BLACK_PIXELS="+blackB+"\n"+
      "R306_FIRST_BRIGHT_PIXELS="+brightA+"\n"+
      "R306_SECOND_BRIGHT_PIXELS="+brightB;
   }finally{a.UnlockBits(am);b.UnlockBits(bm);}
  }
 }
}
'@
$result=[R306FrameDifferential]::Inspect($First,$Second)
foreach($line in @($result -split [char]10)){Write-Output $line}
if((Get-FileHash -LiteralPath $First -Algorithm SHA256).Hash -cne $ExpectedFirstSha256.ToUpperInvariant() -or
   (Get-FileHash -LiteralPath $Second -Algorithm SHA256).Hash -cne $ExpectedSecondSha256.ToUpperInvariant()){
 throw 'R306_IMAGE_MUTATED_DURING_ANALYSIS'
}
Write-Output 'R306_DIFFERENTIAL_METHOD=PRINTWINDOW_NONFOREGROUND'
Write-Output 'R306_DIFFERENTIAL_NOT_GAMEPLAY_PROOF=1'
Write-Output 'R306_IMAGE_HASHES_VERIFIED=1'
