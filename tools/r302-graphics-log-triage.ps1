# R302 original owner-safe Victory graphics WARN classifier.
# No command execution, no publication of private symbols or addresses.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][string]$InputFile,
 [Parameter(Mandatory=$true)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedSha256
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if(-not [IO.Path]::IsPathRooted($InputFile)){throw 'R302_INPUT_NOT_ABSOLUTE'}
if([IO.Path]::GetExtension($InputFile) -cne '.log'){throw 'R302_NOT_LOG'}
if(-not (Test-Path -LiteralPath $InputFile -PathType Leaf)){throw 'R302_LOG_MISSING'}
$file=Get-Item -LiteralPath $InputFile -ErrorAction Stop
if(($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){throw 'R302_REPARSE_LOG'}
if($file.Length -eq 0 -or $file.Length -gt 2097152){throw 'R302_LOG_SIZE_REJECTED'}
$bytes=[IO.File]::ReadAllBytes($file.FullName)
if($bytes.Length -eq 0 -or $bytes.Length -gt 2097152){throw 'R302_INPUT_SIZE_RACE'}
$hasher=[Security.Cryptography.SHA256]::Create()
try{$parsedHash=[BitConverter]::ToString($hasher.ComputeHash($bytes)).Replace('-','')}
finally{$hasher.Dispose()}
if($parsedHash -cne $ExpectedSha256.ToUpperInvariant()){throw 'R302_PARSED_BYTE_IDENTITY_REJECTED'}
$text=([Text.UTF8Encoding]::new($false,$true)).GetString($bytes)
$count=[ordered]@{
 Warnings=0
 Pipeline=0
 Slot218=0
 Slot1c8=0
 Descriptor=0
 Bcpack=0
 Opcode=0
 HostPolicy=0
}
$firstGpu='NONE'
foreach($raw in ($text -split '\r\n|\n|\r')){
 # ANSI SGR is output formatting, not part of a warning contract.
 $line=$raw -replace '\x1B\[[0-9;]*m',''
 if($line -cnotmatch '\bWARN\b'){continue}
 $count.Warnings++
 if($line.Contains('a pipeline creation method that is not implemented')){
   $count.Pipeline++
   if($line -cmatch 'slot=0x218\b'){$count.Slot218++}
   elseif($line -cmatch 'slot=0x1c8\b'){$count.Slot1c8++}
   if($firstGpu -ceq 'NONE'){$firstGpu='PIPELINE_UNSUPPORTED'}
 } elseif($line.Contains('host view heap capped at') -and $line.Contains('views past it read a null slot')){
   $count.Descriptor++
   if($firstGpu -ceq 'NONE'){$firstGpu='DESCRIPTOR_CLAMP'}
 } elseif($line.Contains('BCPack tables not bundled')){
   $count.Bcpack++
   if($firstGpu -ceq 'NONE'){$firstGpu='BCPACK_MISSING'}
 } elseif($line.Contains('a console CPU instruction this CPU lacks')){
   $count.Opcode++
 } elseif($line.Contains('a host DLL outside the host policy: refused')){
   $count.HostPolicy++
 }
}
# Best-effort source stability check; the parsed-byte SHA above is authoritative.
if((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -cne $parsedHash){
 throw 'R302_LOG_CHANGED_DURING_READ'
}
Write-Output 'R302_LOG_ADMISSION_PASS'
Write-Output ('R302_PARSED_SHA256='+$parsedHash)
Write-Output ('R302_WARNINGS='+$count.Warnings)
Write-Output ('R302_GPU_PIPELINE_UNSUPPORTED='+$count.Pipeline)
Write-Output ('R302_PIPELINE_SLOT_0X218='+$count.Slot218)
Write-Output ('R302_PIPELINE_SLOT_0X1C8='+$count.Slot1c8)
Write-Output ('R302_DESCRIPTOR_CAPPED='+$count.Descriptor)
Write-Output ('R302_BCPACK_MISSING='+$count.Bcpack)
Write-Output ('R302_CONSOLE_OPCODE_EMULATED='+$count.Opcode)
Write-Output ('R302_HOST_POLICY_DLL_REFUSED='+$count.HostPolicy)
Write-Output ('R302_FIRST_GPU_GAP='+$firstGpu)
Write-Output 'R302_TITLE_PRESENT_VERDICT=NOT_TESTED'
