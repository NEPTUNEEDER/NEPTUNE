# R308 exact full-frame 24-bit RGB/BGR PNG pixel witness.
# Public-safe read-only parser; no game data is embedded or published.
[CmdletBinding()]
param(
    [string]$InputPath = '',
    [string]$ExpectedSha256 = '',
    [switch]$SelfTest
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -ReferencedAssemblies 'System.Drawing' -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class R308FullPixelWitness {
    public sealed class Result {
        public int Width, Height, FirstX = -1, FirstY = -1;
        public long Black, NonBlack, Bright;
    }
    public static Result Analyze(Bitmap bitmap) {
        if (bitmap == null) throw new ArgumentNullException("bitmap");
        if (bitmap.PixelFormat != PixelFormat.Format24bppRgb)
            throw new InvalidOperationException("R308_PIXEL_FORMAT_UNSUPPORTED");
        if (bitmap.Width < 1 || bitmap.Height < 1 ||
            bitmap.Width > 3840 || bitmap.Height > 2160 ||
            (long)bitmap.Width * bitmap.Height > 8294400)
            throw new InvalidOperationException("R308_PIXEL_DIMENSIONS_OUT_OF_BOUNDS");
        Rectangle area = new Rectangle(0, 0, bitmap.Width, bitmap.Height);
        BitmapData bits = bitmap.LockBits(area, ImageLockMode.ReadOnly, bitmap.PixelFormat);
        try {
            if (bits.Stride <= 0 || bits.Stride < bitmap.Width * 3)
                throw new InvalidOperationException("R308_INVALID_PIXEL_STRIDE");
            int bytes = checked(bits.Stride * bitmap.Height);
            byte[] raw = new byte[bytes];
            Marshal.Copy(bits.Scan0, raw, 0, bytes);
            Result result = new Result();
            result.Width = bitmap.Width;
            result.Height = bitmap.Height;
            for (int y = 0; y < bitmap.Height; y++) {
                for (int x = 0; x < bitmap.Width; x++) {
                    int at = checked(y * bits.Stride + x * 3);
                    int sum = raw[at] + raw[at + 1] + raw[at + 2];
                    if (sum == 0) result.Black++;
                    else {
                        result.NonBlack++;
                        if (result.FirstX < 0) { result.FirstX = x; result.FirstY = y; }
                    }
                    if (sum > 96) result.Bright++;
                }
            }
            if (result.Black + result.NonBlack != (long)bitmap.Width * bitmap.Height)
                throw new InvalidOperationException("R308_COUNT_INVARIANT");
            return result;
        } finally { bitmap.UnlockBits(bits); }
    }
}
'@

if ($SelfTest) {
    $positive = New-Object System.Drawing.Bitmap(4,2,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    try {
        $graphics = [System.Drawing.Graphics]::FromImage($positive)
        try { $graphics.Clear([System.Drawing.Color]::Black) } finally { $graphics.Dispose() }
        $positive.SetPixel(1, 1, [System.Drawing.Color]::Red)
        $positive.SetPixel(2, 1, [System.Drawing.Color]::White)
        $s = [R308FullPixelWitness]::Analyze($positive)
        if ($s.Width -ne 4 -or $s.Height -ne 2 -or
            $s.Black -ne 6 -or $s.NonBlack -ne 2 -or $s.Bright -ne 2 -or
            $s.FirstX -ne 1 -or $s.FirstY -ne 1) {
            throw 'R308_SYNTHETIC_ORACLE_MISMATCH'
        }
        $positive.SetPixel(1, 1, [System.Drawing.Color]::Black)
        $s = [R308FullPixelWitness]::Analyze($positive)
        if ($s.Black -ne 7 -or $s.NonBlack -ne 1 -or $s.FirstX -ne 2) {
            throw 'R308_MUTANT_COUNT_NOT_CAUGHT'
        }
    } finally { $positive.Dispose() }
    $rejected = 0
    $bad = New-Object System.Drawing.Bitmap(3,3,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    try {
        $fail = $false
        try { [void][R308FullPixelWitness]::Analyze($bad) }
        catch { $fail = $true }
        if (-not $fail) { throw 'R308_32BPP_ACCEPTED' }
        $rejected++
    } finally { $bad.Dispose() }
    $wide = New-Object System.Drawing.Bitmap(3841,1,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    try {
        $fail = $false
        try { [void][R308FullPixelWitness]::Analyze($wide) }
        catch { $fail = $true }
        if (-not $fail) { throw 'R308_OVERSIZED_IMAGE_ACCEPTED' }
        $rejected++
    } finally { $wide.Dispose() }
    Write-Output 'R308_SYNTHETIC_POSITIVES=2'
    Write-Output ('R308_SYNTHETIC_NEGATIVES=' + $rejected)
    Write-Output 'R308_FULL_PIXEL_SELFTEST=PASS'
    exit 0
}

if (-not [IO.Path]::IsPathRooted($InputPath) -or
    [IO.Path]::GetExtension($InputPath).ToLowerInvariant() -cne '.png' -or
    $ExpectedSha256 -cnotmatch '^[0-9A-Fa-f]{64}$') {
    throw 'R308_IMAGE_ARGUMENTS_INVALID'
}
$file = Get-Item -LiteralPath $InputPath -ErrorAction Stop
if ($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 -or
    $file.Length -lt 45 -or $file.Length -gt 20971520) {
    throw 'R308_IMAGE_FILE_INVALID'
}
$expected = $ExpectedSha256.ToUpperInvariant()
$actual = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
if ($actual -cne $expected) { throw 'R308_IMAGE_SHA_MISMATCH' }
$bitmap = New-Object System.Drawing.Bitmap($file.FullName)
try { $result = [R308FullPixelWitness]::Analyze($bitmap) }
finally { $bitmap.Dispose() }
if ((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -cne $actual) {
    throw 'R308_IMAGE_CHANGED_DURING_ANALYSIS'
}
Write-Output ('R308_IMAGE_SHA256=' + $actual)
Write-Output ('R308_RESOLUTION=' + $result.Width + 'x' + $result.Height)
Write-Output ('R308_TOTAL_PIXELS=' + ($result.Black + $result.NonBlack))
Write-Output ('R308_BLACK_PIXELS=' + $result.Black)
Write-Output ('R308_NONBLACK_PIXELS=' + $result.NonBlack)
Write-Output ('R308_BRIGHT_PIXELS=' + $result.Bright)
Write-Output ('R308_FIRST_NONBLACK_XY=' + $result.FirstX + ',' + $result.FirstY)
Write-Output 'R308_METHOD=DECODED_FULL_FRAME_NOT_SCREEN_CAPTURE'
Write-Output 'R308_GAMEPLAY_PROOF=NO'
