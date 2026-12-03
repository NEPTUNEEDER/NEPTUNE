# R302 native Windows PowerShell 5.1: synthetic graphics-warning classifier contract.
param([string]$AnalyzerPath=(Join-Path $PSScriptRoot '..\tools\r302-graphics-log-triage.ps1'))
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if(!(Test-Path -LiteralPath $AnalyzerPath -PathType Leaf)){throw 'R302_RED_ANALYZER_ABSENT'}
$temp=Join-Path ([IO.Path]::GetTempPath()) ('NEPTUNE-R302-'+[guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $temp -ErrorAction Stop)
function WriteUtf8([string]$path,[string]$text) {
 [IO.File]::WriteAllText($path,$text,([Text.UTF8Encoding]::new($false)))
}
function Digest([string]$p) {(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash}
function MustReject([string]$p,[string]$sha,[string]$tag) {
 $caught=$false
 try{$null=@(& $AnalyzerPath -InputFile $p -ExpectedSha256 $sha)}
 catch{$caught=$true}
 if(!$caught){throw ('R302_NEGATIVE_ACCEPTED_'+$tag)}
}
try {
 $e=[char]27
 $path=Join-Path $temp 'fixture.log'
 $lines=@(
  "2026-12-02T23:01:24Z ${e}[33m WARN${e}[0m victory_hle::modules::kernel: a host DLL outside the host policy: refused dll=synthetic"
  "2026-12-02T23:01:25Z WARN victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline slot=0x218 calls=1 description=synthetic"
  "2026-12-02T23:01:25Z WARN victory_gpu::device: a pipeline creation method that is not implemented: the title goes without this pipeline slot=0x1c8 calls=1"
  "2026-12-02T23:01:26Z WARN victory_gpu::descriptor::host: host view heap capped at 1000000; views past it read a null slot count=1245184"
  "2026-12-02T23:01:27Z WARN victory_loader::console_insn: a console CPU instruction this CPU lacks: emulated (logged once)"
  "2026-12-02T23:01:28Z WARN victory_hle::modules::dstorage: dstorage: BCPack requests fail: BCPack tables not bundled: VICTORY_BCPACK_TABLES_PATH is unset"
 )
 WriteUtf8 $path ($lines -join "`n")
 $sha=Digest $path
 $actual=@(& $AnalyzerPath -InputFile $path -ExpectedSha256 $sha)
 $required=@(
  'R302_LOG_ADMISSION_PASS',
  'R302_WARNINGS=6','R302_GPU_PIPELINE_UNSUPPORTED=2',
  'R302_PIPELINE_SLOT_0X218=1','R302_PIPELINE_SLOT_0X1C8=1',
  'R302_DESCRIPTOR_CAPPED=1','R302_BCPACK_MISSING=1',
  'R302_CONSOLE_OPCODE_EMULATED=1','R302_HOST_POLICY_DLL_REFUSED=1',
  'R302_FIRST_GPU_GAP=PIPELINE_UNSUPPORTED',
  'R302_TITLE_PRESENT_VERDICT=NOT_TESTED'
 )
 foreach($s in $required){if($actual -cnotcontains $s){throw ('R302_EXPECTED_MARKER_MISSING_'+$s)}}
 if(@($actual | Where-Object {$_ -match 'description=|0x7ff|dll=synthetic'}).Count -gt 0){throw 'R302_PRIVATE_DETAIL_LEAK'}
 Write-Output 'R302_SYNTHETIC_POSITIVE_PASS'
 MustReject $path ('0'*64) 'BAD_SHA'
 MustReject (Join-Path $temp 'absent.log') $sha 'MISSING_PATH'
 $wrongExt=Join-Path $temp 'invalid.txt'
 WriteUtf8 $wrongExt 'WARN fake'
 MustReject $wrongExt (Digest $wrongExt) 'WRONG_EXTENSION'
 $malformed=Join-Path $temp 'binary.log'
 [IO.File]::WriteAllBytes($malformed,[byte[]](0xff,0xfe,0xfd))
 MustReject $malformed (Digest $malformed) 'MALFORMED_UTF8'
 $large=Join-Path $temp 'oversized.log'
 [IO.File]::WriteAllBytes($large,(New-Object byte[] (2097153)))
 MustReject $large (Digest $large) 'OVERSIZED_LOG'
 [IO.File]::AppendAllText($path,"`nWARN mutated",([Text.UTF8Encoding]::new($false)))
 MustReject $path $sha 'MUTATED_AFTER_PIN'
 Write-Output 'R302_NEGATIVE_CASES_PASS count=6'
 Write-Output 'R302_LOG_TEST_PASS'
} finally {
 Remove-Item -LiteralPath $temp -Force -Recurse -ErrorAction Stop
}
