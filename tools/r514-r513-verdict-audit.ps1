param([switch]$SelfTest)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$c = [Globalization.CultureInfo]::InvariantCulture
function FailIf([bool]$condition,[string]$message) {
 if($condition){throw $message}
}
function Verdict([string]$reason,[double]$elapsed,[int]$exit,[double]$bound) {
 if($reason -ceq 'RESOURCE_GUARD'){return 'RESOURCE_GUARD'}
 if($exit -ne 0){return 'NATIVE_EXIT_NONZERO'}
 if($reason -cne 'TIME_BOUND' -or $elapsed -lt $bound){return 'PREMATURE_EXIT'}
 return 'PASS'
}
function ValidOutputSize([string]$value) {
 return @('3840x2160','2560x1440','1920x1080','1664x936','1280x720') -ccontains $value
}
if($SelfTest) {
 $cases=@(
  @('TIME_BOUND',575.1,0,575,'PASS'),
  @('TIME_BOUND',577.721,-2005270523,575,'NATIVE_EXIT_NONZERO'),
  @('RESOURCE_GUARD',500,0,575,'RESOURCE_GUARD'),
  @('PROCESS_EXIT',400,0,575,'PREMATURE_EXIT'),
  @('TIME_BOUND',574.9,0,575,'PREMATURE_EXIT'),
  @('PROCESS_EXIT',100,-1073741819,575,'NATIVE_EXIT_NONZERO'),
  @('UNKNOWN_STOP',580,0,575,'PREMATURE_EXIT')
 )
 foreach($a in $cases){
  $v=Verdict ([string]$a[0]) ([double]$a[1]) ([int]$a[2]) ([double]$a[3])
  if($v -cne [string]$a[4]) {throw ('R514_SELFTEST_VERDICT '+$v)}
 }
 FailIf (ValidOutputSize '1080p') 'R514_ALIAS_NEGATIVE_MISSED'
 FailIf (-not (ValidOutputSize '1664x936')) 'R514_SIZE_POSITIVE_MISSED'
 FailIf (-not (ValidOutputSize '1920x1080')) 'R514_1080_POSITIVE_MISSED'
 'R514_SELFTEST_PASS=10 (7 verdict, 3 resolution)'
 return
}
$dir='D:\Projects\NEPTUNE\private-evidence\R513-936P-R506-DRED12-575S-20261207'
$files=@{
 'state.private.txt'='6B1BAAE34416C161CD8ED445B27CDF0213FA4CC8573C5FDB68DC9FFCC167994D'
 'stderr.private.txt'='BD9FF1B5700E6F97FDB24902ADDE1FC202C7B4A6351F8F884E093AB9AC10DF06'
 'stdout.private.txt'='DF131A945E56B37F63678579866A675D84C979DA458D2832835D701647EA719D'
 'data\7952987A\crashes.log'='498EE2C9278AF60BCA2FFEC6D8F2AA8F38BCD8FF80F528E33E76C31485AD97DF'
}
foreach($key in $files.Keys) {
 $path=Join-Path $dir $key
 FailIf (-not (Test-Path -LiteralPath $path -PathType Leaf)) ('MISSING '+$key)
 FailIf ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ine $files[$key]) ('SHA_DRIFT '+$key)
}
$state=[IO.File]::ReadAllText((Join-Path $dir 'state.private.txt'))
$stdout=[IO.File]::ReadAllText((Join-Path $dir 'stdout.private.txt'))
$crash=[IO.File]::ReadAllText((Join-Path $dir 'data\7952987A\crashes.log'))
foreach($needle in @(
 'RESOLUTION_REQUESTED=1664x936',
 'GAME_INPUT_SHA256_UNCHANGED=PASS',
 'CLOSE_REASON=TIME_BOUND SC_CLOSE_ACCEPTED=1',
 'NATIVE_EXIT_CODE=-2005270523',
 'SOAK_VERDICT=NATIVE_EXIT_NONZERO'
)){
 FailIf (-not $state.Contains($needle)) ('STATE_INVARIANT '+$needle)
}
FailIf (-not $stdout.Contains('resolution     the title''s output size this run: 1664x936 from LARP_RESOLUTION')) 'ACTUAL_RESOLUTION_UNVERIFIED'
FailIf (-not $stdout.Contains('settings       the title''s first settings apply: ours put in: resolution 1664x936')) 'TITLE_RESOLUTION_UNVERIFIED'
FailIf (-not $crash.Contains('0x887A0005')) 'DEVICE_REMOVAL_MISSING'
$wall=[regex]::Match($state,'OBSERVED_WALL_S=([\d.]+)')
FailIf (-not $wall.Success) 'WALL_MISSING'
$elapsed=[double]::Parse($wall.Groups[1].Value,$c)
FailIf ($elapsed -lt 575) 'BELOW_TIME_BOUND'
$rxPresent=[regex]'times between presents over (?<frames>\d+) frames:.*?\bmedian (?<median>[\d.]+)(?: ms)?,\s+95th percentile (?<p95>[\d.]+)(?: ms)?,.*?\blongest (?<longest>[\d.]+)'
$rxFps=[regex]'(?<fps>[\d.]+) fps, (?<ms>[\d.]+) ms/frame \((?<prep>[\d.]+) ms preparing:.*?\), (?<draw>\d+) draws/frame; dropped per frame: (?<dropped>[\d.]+) without a host pipeline \((?<pending>\d+) being made'
$rxTime=[regex]'20\d\d-\d\d-\d\dT\d\d:\d\d:\d\d\.\d+Z'
$rows=[Collections.Generic.List[object]]::new()
$pending=$null
$unpairedFps=0
$firstError=$null
foreach($raw in [IO.File]::ReadLines((Join-Path $dir 'stderr.private.txt'))){
 $line=[regex]::Replace($raw,([char]27+'\[[0-9;]*m'),'')
 $time=$rxTime.Match($line)
 if(!$time.Success){continue}
 $when=[DateTime]::Parse($time.Value,$c,[Globalization.DateTimeStyles]::AdjustToUniversal)
 if($null -eq $firstError -and $line.Contains('0x887A0005') -and $line -match 'WARN|ERROR'){$firstError=$when}
 $p=$rxPresent.Match($line)
 if($p.Success) {
  $pending=[pscustomobject]@{
   time=$when
   p50=[double]::Parse($p.Groups['median'].Value,$c)
   p95=[double]::Parse($p.Groups['p95'].Value,$c)
   longest=[double]::Parse($p.Groups['longest'].Value,$c)
  }
  continue
 }
 $f=$rxFps.Match($line)
 if(!$f.Success){continue}
 if($null -eq $pending){$unpairedFps++;continue}
 FailIf ([Math]::Abs(($when-$pending.time).TotalMilliseconds) -gt 2500) 'WINDOW_TIMESTAMP_MISMATCH'
 $rows.Add([pscustomobject]@{
  time=$when
  fps=[double]::Parse($f.Groups['fps'].Value,$c)
  draw=[int]$f.Groups['draw'].Value
  pending=[int]$f.Groups['pending'].Value
  p95=$pending.p95
  longest=$pending.longest
  prepare=[double]::Parse($f.Groups['prep'].Value,$c)
 })
 $pending=$null
}
FailIf ($rows.Count -ne 107) ('WINDOW_CARDINALITY '+$rows.Count)
FailIf ($unpairedFps -ne 1) ('UNPAIRED_FPS_CARDINALITY '+$unpairedFps)
$high=@($rows | Where-Object {$_.draw -gt 500 -and $_.pending -eq 0})
FailIf ($high.Count -ne 93) ('HIGH_DRAW_CARDINALITY '+$high.Count)
function Q([object[]]$values,[double]$share) {
 if($values.Count -eq 0){throw 'NO_SAMPLES'}
 $list=@($values | Sort-Object)
 return $list[[int][Math]::Floor(($list.Count-1)*$share)]
}
$medianFps=Q @($high | ForEach-Object {$_.fps}) 0.5
$medianP95=Q @($high | ForEach-Object {$_.p95}) 0.5
$maxGap=Q @($high | ForEach-Object {$_.longest}) 1.0
$gt1s=@($high | Where-Object {$_.longest -gt 1000}).Count
FailIf ($medianFps -ne 24.9 -or $medianP95 -ne 59.5 -or $maxGap -ne 9771.9 -or $gt1s -ne 10) 'WINDOW_METRIC_DRIFT'
FailIf ($null -eq $firstError) 'DEVICE_REMOVAL_TIMESTAMP_MISSING'
$start=[regex]::Match($state,'START_UTC=([^\r\n]+)')
FailIf (-not $start.Success) 'START_TIME_MISSING'
$started=[DateTime]::Parse($start.Groups[1].Value,$c,[Globalization.DateTimeStyles]::AdjustToUniversal)
$failureS=($firstError-$started).TotalSeconds
FailIf ($failureS -lt 575 -or $failureS -gt $elapsed) 'DEVICE_REMOVAL_TIME_DRIFT'
$mem=@([regex]::Matches($state,'SAMPLE_WALL_S=([\d.]+) PRIVATE_BYTES=(\d+) FREE_RAM_KIB=(\d+)'))
FailIf ($mem.Count -ne 114) ('MEM_SAMPLE_COUNT '+$mem.Count)
$low=($mem | ForEach-Object {[long]$_.Groups[3].Value} | Measure-Object -Minimum).Minimum
$peak=($mem | ForEach-Object {[long]$_.Groups[2].Value} | Measure-Object -Maximum).Maximum
FailIf ($low -lt 8388608) 'RESOURCE_GUARD_SHOULD_HAVE_FIRED'
'SCHEMA=NEPTUNE.R514.R513_VERDICT_AUDIT.V1'
'RUN=R513'
'EXACT_LOG_SHA256='+$files['stderr.private.txt']
'WINDOWS='+$rows.Count
'UNPAIRED_FPS_WINDOWS='+$unpairedFps
'HIGH_DRAW_WINDOWS='+$high.Count
'HIGH_DRAW_FPS_P50='+$medianFps
'HIGH_DRAW_PRESENT_P95_WINDOW_P50_MS='+$medianP95
'HIGH_DRAW_LONGEST_MAX_MS='+$maxGap
'HIGH_DRAW_LONGEST_GT1000_WINDOWS='+$gt1s
'LOWEST_FREE_RAM_KIB='+$low
'PEAK_PRIVATE_BYTES='+$peak
'GPU_REMOVAL_AT_WALL_S='+[Math]::Round($failureS,3)
'OBSERVED_WALL_S='+$elapsed
'RUN_VERDICT=NATIVE_EXIT_NONZERO'
'LIMITATIONS=NO_PER_FRAME_GPU_CAUSE;NO_PLAYER_CONTROL_PROOF;WORKLOAD_NOT_MATCHED'
'R514_AUDIT_PASS'
