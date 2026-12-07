param([switch]$SelfTest)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Assert-R624([bool]$condition,[string]$why){if(-not $condition){throw ("R624_FAIL "+$why)}}
$hostExpr='(?<utc>\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d+Z).*larp_gpu::host: (?<fps>\d+(?:\.\d+)?) fps,\s*(?<frame>\d+(?:\.\d+)?) ms/frame \((?<prep>\d+(?:\.\d+)?) ms preparing:.*?, (?<draws>\d+) draws/frame'
$gpuExpr='(?<utc>\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d+Z).*larp_gpu::cardzones:.*?graphics queue (?<gpu>\d+(?:\.\d+)?) ms.*?between lists: a submission not yet sent (?<unsent>\d+(?:\.\d+)?)'
if($SelfTest){
 $goodHost='2026-12-07T18:40:44.457193Z  INFO larp_gpu::host: 5.9 fps, 170.6 ms/frame (27.4 ms preparing: copies 0.9 ms 0.3 MB; 0.0 ms on the GPU), 3207 draws/frame'
 $goodGpu='2026-12-07T18:40:44.458311Z INFO larp_gpu::cardzones: per frame graphics queue 34.13 ms between lists: a submission not yet sent 133.549'
 Assert-R624 ($goodHost -match $hostExpr) 'host_real_format'
 Assert-R624 ($goodGpu -match $gpuExpr) 'gpu_real_format'
 Assert-R624 (-not ('invalid 4.8 fps' -match $hostExpr)) 'reject_short_host'
 Assert-R624 (-not ('no GPU data' -match $gpuExpr)) 'reject_empty_gpu'
 'R624_SELFTEST=PASS'
 return
}
$dir='E:\NEPTUNE-R615-FPS-WATCHDOG-NATIVE-575S-20261208'
$state=Join-Path $dir 'state.private.txt'
$log=Join-Path $dir 'stderr.private.txt'
$expectedState='04578D9C31F1C65381338B84FBE9B577DFB330E528B1CEE9EC6D0E0BE3D70126'
$expectedLog='B8EA1C9641120D74484ECD7FE40A398A4A9BD22A49072C1F4AC9E6D42CBCC19C'
Assert-R624 ((Get-FileHash -LiteralPath $state -Algorithm SHA256).Hash -ceq $expectedState) 'state'
Assert-R624 ((Get-FileHash -LiteralPath $log -Algorithm SHA256).Hash -ceq $expectedLog) 'stderr'
$invariant=[Globalization.CultureInfo]::InvariantCulture
$hosts=New-Object System.Collections.Generic.List[object]
$gpus=New-Object System.Collections.Generic.List[object]
foreach($raw in [IO.File]::ReadAllLines($log)){
 $l=$raw -replace '\x1b\[[0-9;]*m',''
 if($l -match $hostExpr){
  $m=$Matches
  $hosts.Add([pscustomobject]@{
   time=[DateTimeOffset]::Parse($m.utc,$invariant)
   fps=[double]::Parse($m.fps,$invariant)
   frame=[double]::Parse($m.frame,$invariant)
   prep=[double]::Parse($m.prep,$invariant)
   draws=[int]::Parse($m.draws,$invariant)
  })
 }elseif($l -match $gpuExpr){
  $m=$Matches
  $gpus.Add([pscustomobject]@{
   time=[DateTimeOffset]::Parse($m.utc,$invariant)
   gpu=[double]::Parse($m.gpu,$invariant)
   unsent=[double]::Parse($m.unsent,$invariant)
  })
 }
}
Assert-R624 ($hosts.Count -eq 41) 'native_host_cardinality'
Assert-R624 ($gpus.Count -eq 41) 'native_gpu_cardinality'
$joined=New-Object System.Collections.Generic.List[object]
for($i=0;$i -lt $hosts.Count;$i++){
 $h=$hosts[$i];$g=$gpus[$i]
 Assert-R624 ([Math]::Abs(($g.time-$h.time).TotalMilliseconds) -lt 3000) ('timestamp_'+$i)
 Assert-R624 ($h.fps -gt 0 -and $h.frame -gt 0 -and $g.gpu -ge 0 -and $g.unsent -ge 0) ('nonnegative_'+$i)
 $joined.Add([pscustomobject]@{time=$h.time;fps=$h.fps;frame=$h.frame;prep=$h.prep;draws=$h.draws;gpu=$g.gpu;unsent=$g.unsent})
}
$heavy=@($joined|Where-Object{$_.draws -ge 1000})
Assert-R624 ($heavy.Count -ge 10) 'heavy_frames_count'
function Median([object[]]$values){
 $items=@($values|Sort-Object)
 $n=$items.Count
 if($n -eq 0){throw 'NO_VALUES'}
 if($n%2 -eq 1){return [double]$items[[int][Math]::Floor($n/2)]}
 return ([double]$items[$n/2-1]+[double]$items[$n/2])/2.0
}
$lines=@(
 'SCHEMA=NEPTUNE.R624.UNSENT_GAP_CORRELATION.V1'
 'STATE_SHA256='+$expectedState
 'STDERR_SHA256='+$expectedLog
 'HOST_REPORTS='+$hosts.Count
 'GPU_REPORTS='+$gpus.Count
 'JOINED_WINDOWS='+$joined.Count
 'HEAVY_WINDOWS_DRAWS_AT_LEAST_1000='+$heavy.Count
 'HEAVY_MEDIAN_FPS='+ (Median @($heavy|ForEach-Object{$_.fps}))
 'HEAVY_MEDIAN_FRAME_MS='+ (Median @($heavy|ForEach-Object{$_.frame}))
 'HEAVY_MEDIAN_PREPARING_MS='+ (Median @($heavy|ForEach-Object{$_.prep}))
 'HEAVY_MEDIAN_GRAPHICS_QUEUE_MS='+ (Median @($heavy|ForEach-Object{$_.gpu}))
 'HEAVY_MEDIAN_UNSENT_GAP_MS='+ (Median @($heavy|ForEach-Object{$_.unsent}))
 'WARNING=UNSENT_GAP_IS_GPU_IDLE_BEFORE_SUBMISSION_NOT_DIRECT_CPU_PROFILING'
 'WARNING=HEAVY_WINDOWS_NOT_FIXED_SCENE'
 'WARNING=NO_CLAIM_OF_SUBSYSTEM_CAUSALITY'
)
foreach($j in $joined|Select-Object -Last 13){
 $lines+=('SAMPLE='+$j.time.ToString('o')+' FPS='+$j.fps+' MS='+$j.frame+' PREPARING_MS='+$j.prep+' GPU_MS='+$j.gpu+' UNSENT_MS='+$j.unsent+' DRAWS='+$j.draws)
}
$report='D:\Projects\NEPTUNE\private-evidence\R624-UNSENT-GAP-CORRELATION-20261208.TXT'
if(Test-Path -LiteralPath $report){throw 'R624_REPORT_COLLISION'}
[IO.File]::WriteAllLines($report,$lines,(New-Object Text.UTF8Encoding($false)))
$lines
'R624_REPORT_SHA256='+(Get-FileHash -LiteralPath $report -Algorithm SHA256).Hash
'R624_AUDIT_PASS'
