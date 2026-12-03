# R306 owner-private window capture. Read-only Win32 PrintWindow; no input/focus or game mutation.
[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)][ValidateRange(1,2147483646)][int]$ProcessId,
  [Parameter(Mandatory=$true)][ValidatePattern('^[a-fA-F0-9]{64}$')][string]$ExpectedRunnerSha256,
  [Parameter(Mandatory=$true)][string]$ExpectedStartUtc,
  [Parameter(Mandatory=$true)][string]$OutputPath
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if(-not [IO.Path]::IsPathRooted($OutputPath) -or [IO.Path]::GetExtension($OutputPath) -cne '.png'){
  throw 'R306_OUTPUT_PATH_INVALID'
}
$parent=[IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($OutputPath))
if(-not(Test-Path -LiteralPath $parent -PathType Container)){throw 'R306_OUTPUT_PARENT_NOT_FOUND'}
if((Get-Item -LiteralPath $parent).Attributes -band [IO.FileAttributes]::ReparsePoint){
 throw 'R306_OUTPUT_PARENT_REPARSE'
}
if(Test-Path -LiteralPath $OutputPath){throw 'R306_OUTPUT_EXISTS'}
$p=Get-Process -Id $ProcessId -ErrorAction Stop
if($p.ProcessName -cne 'victory'){throw 'R306_PROCESS_NAME_MISMATCH'}
$start=$p.StartTime.ToUniversalTime()
$expected=[DateTimeOffset]::Parse($ExpectedStartUtc,[CultureInfo]::InvariantCulture).UtcDateTime
if([math]::Abs(($start-$expected).TotalMilliseconds) -gt 100){throw 'R306_PROCESS_START_MISMATCH'}
$imagePath=$p.Path
if([string]::IsNullOrEmpty($imagePath)){throw 'R306_PROCESS_PATH_UNKNOWN'}
if((Get-FileHash -LiteralPath $imagePath -Algorithm SHA256).Hash -cne $ExpectedRunnerSha256.ToUpperInvariant()){
 throw 'R306_PROCESS_SHA_MISMATCH'
}
Add-Type -ReferencedAssemblies 'System.Drawing' -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class R306CaptureWin32 {
 [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
 [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out Rect r);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll", SetLastError=true)] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint flags);
}
'@
$h=[IntPtr]$p.MainWindowHandle
if($h -eq [IntPtr]::Zero -or -not[R306CaptureWin32]::IsWindow($h) -or
   -not[R306CaptureWin32]::IsWindowVisible($h) -or [R306CaptureWin32]::IsIconic($h)){
 throw 'R306_WINDOW_NOT_VISIBLE'
}
[uint32]$owner=0
[void][R306CaptureWin32]::GetWindowThreadProcessId($h,[ref]$owner)
if($owner -ne $ProcessId){throw 'R306_WINDOW_PID_MISMATCH'}
$rect=New-Object R306CaptureWin32+Rect
if(-not [R306CaptureWin32]::GetClientRect($h,[ref]$rect)){throw 'R306_CLIENT_RECT_FAILED'}
$width=$rect.Right-$rect.Left
$height=$rect.Bottom-$rect.Top
if($width -lt 320 -or $width -gt 3840 -or $height -lt 180 -or $height -gt 2160){throw 'R306_WINDOW_BOUNDS_INVALID'}
$bmp=New-Object System.Drawing.Bitmap($width,$height,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
try {
 $g=[System.Drawing.Graphics]::FromImage($bmp)
 try {
  $dc=$g.GetHdc()
  try { $captured=[R306CaptureWin32]::PrintWindow($h,$dc,[uint32]3) }
  finally { [void]$g.ReleaseHdc($dc) }
 } finally { $g.Dispose() }
 if(-not $captured){throw 'R306_PRINTWINDOW_FAILED'}
 $black=0; $bright=0; $sample=0; $colors=New-Object 'System.Collections.Generic.HashSet[int]'
 for($iy=0;$iy -lt 36;$iy++){
  for($ix=0;$ix -lt 64;$ix++){
   $xx=[Math]::Min($width-1,[int](($ix+0.5)*$width/64))
   $yy=[Math]::Min($height-1,[int](($iy+0.5)*$height/36))
   if($xx -lt 480 -and $yy -lt 180){continue}
   $c=$bmp.GetPixel($xx,$yy)
   $sample++
   [void]$colors.Add($c.ToArgb())
   $sum=[int]$c.R+[int]$c.G+[int]$c.B
   if($sum -eq 0){$black++}
   if($sum -gt 96){$bright++}
  }
 }
 $fs=[IO.File]::Open($OutputPath,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
 try{$bmp.Save($fs,[System.Drawing.Imaging.ImageFormat]::Png)}finally{$fs.Dispose()}
 Write-Output ('R306_WIN32_CAPTURE_UTC='+((Get-Date).ToUniversalTime().ToString('o')))
 Write-Output ('R306_CLIENT_SIZE='+$width+'x'+$height)
 Write-Output ('R306_EXPECTED_PID='+$ProcessId)
 Write-Output ('R306_PRINTWINDOW_SUCCESS=1')
 Write-Output ('R306_OUTSIDE_HUD_SAMPLES='+$sample+' BLACK='+$black+' BRIGHT='+$bright+' DISTINCT='+$colors.Count)
 Write-Output ('R306_CAPTURE_FILE_BYTES='+(Get-Item -LiteralPath $OutputPath).Length)
 Write-Output ('R306_CAPTURE_SHA256='+(Get-FileHash -LiteralPath $OutputPath -Algorithm SHA256).Hash)
 Write-Output 'R306_CAPTURE_METHOD=PRINTWINDOW_NOT_FOREGROUND_BITBLT'
 Write-Output 'R306_CAPTURE_PRIVATE_ONLY=1'
}finally{$bmp.Dispose()}
