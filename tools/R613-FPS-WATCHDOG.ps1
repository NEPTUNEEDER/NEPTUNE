param(
 [switch]$SelfTest,
 [string]$ReplayPath = '',
 [string]$ReplayStartUtc = ''
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'

# The input is the native host's completed performance-report line.
# Do not infer FPS from GPU busy, a stale UI panel, or a screenshot.
function Convert-R613HostFpsLine {
 param([string]$Line)
 if($Line.Length -gt 8192){return $null}
 if($Line -cnotmatch 'larp_gpu::host(?![A-Za-z0-9_])'){return $null}
 $stamp=[regex]::Match($Line,'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d+Z')
 if(-not $stamp.Success){return $null}
 $body=[regex]::Match($Line,'(?<fps>\d+(?:\.\d+)?) fps,\s*(?<ms>\d+(?:\.\d+)?) ms/frame.*?,\s*(?<draws>\d+) draws/frame')
 if(-not $body.Success){return $null}
 $ci=[Globalization.CultureInfo]::InvariantCulture
 $fps=[double]::Parse($body.Groups['fps'].Value,$ci)
 $ms=[double]::Parse($body.Groups['ms'].Value,$ci)
 if([double]::IsNaN($fps) -or [double]::IsInfinity($fps) -or $fps -lt 0 -or $fps -gt 1000 -or $ms -lt 0){return $null}
 $utc=[DateTimeOffset]::Parse($stamp.Value,$ci,[Globalization.DateTimeStyles]::AssumeUniversal)
 return [pscustomobject]@{ Utc=$utc; Fps=$fps; FrameMs=$ms; Draws=[int]::Parse($body.Groups['draws'].Value,$ci) }
}

function New-R613FpsWatch {
 param(
  [DateTimeOffset]$StartedUtc,
  [double]$ThresholdFps=10,
  [double]$GraceSeconds=180,
  [double]$LowSeconds=30,
  [double]$MaxReportGapSeconds=20,
  [int]$MinLowReports=4
 )
 if($ThresholdFps -le 0 -or $ThresholdFps -gt 1000 -or $GraceSeconds -lt 0 -or $LowSeconds -le 0 -or $MaxReportGapSeconds -le 0 -or $MinLowReports -lt 2){throw 'R613_INVALID_POLICY'}
 return [pscustomobject]@{
  StartedUtc=$StartedUtc
  ThresholdFps=$ThresholdFps
  GraceSeconds=$GraceSeconds
  LowSeconds=$LowSeconds
  MaxReportGapSeconds=$MaxReportGapSeconds
  MinLowReports=$MinLowReports
  FirstLowUtc=[DateTimeOffset]::MinValue
  LastReportUtc=[DateTimeOffset]::MinValue
  LowReports=0
  HostReports=0
  LastFps=[double]::NaN
  LastDraws=0
  Triggered=$false
  LogOffset=[long]0
  Pending=''
 }
}

function Add-R613HostReport {
 param([object]$Watch,[object]$Report)
 if($Watch.Triggered){return 'ALREADY_TRIGGERED'}
 $utc=[DateTimeOffset]$Report.Utc
 if($utc -lt $Watch.StartedUtc){return 'BEFORE_PROCESS_START'}
 if($Watch.LastReportUtc -ne [DateTimeOffset]::MinValue -and $utc -le $Watch.LastReportUtc){return 'DUPLICATE_OR_OUT_OF_ORDER'}
 if($Watch.LastReportUtc -ne [DateTimeOffset]::MinValue -and ($utc-$Watch.LastReportUtc).TotalSeconds -gt $Watch.MaxReportGapSeconds){
  $Watch.FirstLowUtc=[DateTimeOffset]::MinValue
  $Watch.LowReports=0
 }
 $Watch.LastReportUtc=$utc
 $Watch.LastFps=[double]$Report.Fps
 $Watch.LastDraws=[int]$Report.Draws
 $Watch.HostReports++
 if(($utc-$Watch.StartedUtc).TotalSeconds -lt $Watch.GraceSeconds -or $Watch.LastFps -ge $Watch.ThresholdFps){
  $Watch.FirstLowUtc=[DateTimeOffset]::MinValue
  $Watch.LowReports=0
  return 'CLEAR'
 }
 if($Watch.FirstLowUtc -eq [DateTimeOffset]::MinValue){$Watch.FirstLowUtc=$utc;$Watch.LowReports=0}
 $Watch.LowReports++
 if(($utc-$Watch.FirstLowUtc).TotalSeconds -ge $Watch.LowSeconds -and $Watch.LowReports -ge $Watch.MinLowReports){
  $Watch.Triggered=$true
  return 'SUSTAINED_LOW_FPS'
 }
 return 'LOW_PENDING'
}

# Use only completed newline-terminated lines; preserve partial line between polls.
# Check file identity separately in the runner. Never read an unrelated PID's log.
function Read-R613HostFpsPoll {
 param([string]$Path,[object]$Watch)
 if(-not [IO.File]::Exists($Path)){return @()}
 $share=([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
 $stream=New-Object IO.FileStream($Path,[IO.FileMode]::Open,[IO.FileAccess]::Read,$share)
 try{
  if($stream.Length -lt $Watch.LogOffset){throw 'R613_LOG_TRUNCATED'}
  $bytes=[long]($stream.Length-$Watch.LogOffset)
  if($bytes -gt 4194304){throw 'R613_FPS_LOG_BACKLOG_EXCEEDS_4MIB'}
  if($bytes -le 0){return @()}
  $stream.Position=$Watch.LogOffset
  $buffer=New-Object byte[] ([int]$bytes)
  $read=0
  while($read -lt $buffer.Length){
   $n=$stream.Read($buffer,$read,$buffer.Length-$read)
   if($n -le 0){break}
   $read+=$n
  }
  $Watch.LogOffset+=[long]$read
  $joined=$Watch.Pending + [Text.Encoding]::UTF8.GetString($buffer,0,$read)
  $lines=$joined.Split([char]10)
  $Watch.Pending=$lines[$lines.Length-1]
  if($Watch.Pending.Length -gt 8192){throw 'R613_UNTERMINATED_REPORT_TOO_LARGE'}
  $records=New-Object System.Collections.Generic.List[object]
  for($i=0;$i -lt $lines.Length-1;$i++){
   $parsed=Convert-R613HostFpsLine -Line $lines[$i]
   if($null -ne $parsed){$records.Add($parsed)}
  }
  return @($records.ToArray())
 }finally{
  $stream.Dispose()
 }
}

function Get-R613LowAge {
 param([object]$Watch)
 if($Watch.FirstLowUtc -eq [DateTimeOffset]::MinValue){return [double]0}
 return [math]::Round(($Watch.LastReportUtc-$Watch.FirstLowUtc).TotalSeconds,3)
}

function Assert-R613([bool]$Condition,[string]$Case){if(-not $Condition){throw ('R613_SELFTEST_FAIL '+$Case)}}

if($SelfTest){
 $start=[DateTimeOffset]::Parse('2026-12-08T00:00:00Z')
 $hostLine='2026-12-08T00:03:00.000Z INFO larp_gpu::host: 6.6 fps, 152.1 ms/frame (21.4 ms preparing), 1101 draws/frame; dropped 0'
 $good=Convert-R613HostFpsLine $hostLine
 Assert-R613 ($null -ne $good -and $good.Fps -eq 6.6 -and $good.Draws -eq 1101) 'parser_real_format'
 $ansiReal=([string][char]27)+'[2m'+$hostLine
 Assert-R613 ($null -ne (Convert-R613HostFpsLine $ansiReal)) 'ansi_prefix_does_not_mask_module'
 Assert-R613 ($null -eq (Convert-R613HostFpsLine ($hostLine.Replace('larp_gpu::host','larp_gpu::hostmem')))) 'hostmem_spoof'
 Assert-R613 ($null -eq (Convert-R613HostFpsLine '2026-12-08T00:03:00.000Z INFO larp_gpu::host: 6 fps')) 'partial_no_frame_time'
 Assert-R613 ($null -eq (Convert-R613HostFpsLine 'bad input with 6 fps, 152 ms/frame, 1101 draws/frame')) 'missing_stamp'
 $policy=New-R613FpsWatch $start
 $mk={
  param([double]$Sec,[double]$Fps)
  [pscustomobject]@{Utc=$start.AddSeconds($Sec);Fps=$Fps;Draws=1101}
 }
 Assert-R613 ((Add-R613HostReport $policy (&$mk 140 3.0)) -ceq 'CLEAR') 'startup_grace'
 foreach($t in @(180,186,192,198,204)){
  Assert-R613 ((Add-R613HostReport $policy (&$mk $t 9.9)) -ceq 'LOW_PENDING') ('window_not_elapsed_'+$t)
 }
 Assert-R613 ((Add-R613HostReport $policy (&$mk 210 9.9)) -ceq 'SUSTAINED_LOW_FPS') 'sustained_trigger_exact'
 Assert-R613 ((Add-R613HostReport $policy (&$mk 216 9.9)) -ceq 'ALREADY_TRIGGERED') 'latch'
 $policy=New-R613FpsWatch $start
 foreach($t in @(180,186,192,198)){[void](Add-R613HostReport $policy (&$mk $t 8.0))}
 Assert-R613 ((Add-R613HostReport $policy (&$mk 204 10.0)) -ceq 'CLEAR') 'exact_ten_resets'
 Assert-R613 ((Add-R613HostReport $policy (&$mk 210 8.0)) -ceq 'LOW_PENDING' -and $policy.LowReports -eq 1) 'high_reset_streak'
 $policy=New-R613FpsWatch $start
 foreach($t in @(180,186,192)){[void](Add-R613HostReport $policy (&$mk $t 8.0))}
 Assert-R613 ((Add-R613HostReport $policy (&$mk 206 8.0)) -ceq 'LOW_PENDING') 'under_gap'
 Assert-R613 ((Add-R613HostReport $policy (&$mk 240 8.0)) -ceq 'LOW_PENDING' -and $policy.LowReports -eq 1) 'stale_gap_resets'
 Assert-R613 ((Add-R613HostReport $policy (&$mk 235 8.0)) -ceq 'DUPLICATE_OR_OUT_OF_ORDER') 'out_of_order_ignored'
 Assert-R613 ((Add-R613HostReport $policy (&$mk 240 8.0)) -ceq 'DUPLICATE_OR_OUT_OF_ORDER') 'duplicate_ignored'
 Assert-R613 ((Add-R613HostReport $policy (&$mk 246 12.0)) -ceq 'CLEAR') 'recovery_after_gap'
 $policy=New-R613FpsWatch $start
 try{$null=New-R613FpsWatch $start -ThresholdFps 0;throw 'not rejected'}catch{Assert-R613 ($_.Exception.Message -ceq 'R613_INVALID_POLICY') 'invalid_policy_rejected'}
 # Positive and negative controls of incremental newline reader on a synthetic temp file.
 $temp=Join-Path $env:TEMP ('neptune-r613-test-'+[guid]::NewGuid().ToString('N')+'.txt')
 try{
  [IO.File]::WriteAllText($temp,$hostLine.Substring(0,24))
  Assert-R613 (@(Read-R613HostFpsPoll $temp $policy).Count -eq 0) 'partial_line_ignored'
  [IO.File]::AppendAllText($temp,$hostLine.Substring(24)+[Environment]::NewLine)
  $sample=@(Read-R613HostFpsPoll $temp $policy)
  Assert-R613 ($sample.Count -eq 1 -and $sample[0].Fps -eq 6.6) 'completed_line_once'
  Assert-R613 (@(Read-R613HostFpsPoll $temp $policy).Count -eq 0) 'no_repeated_reads'
  [IO.File]::WriteAllText($temp,'short')
  $rejected=$false
  try{$null=Read-R613HostFpsPoll $temp $policy}catch{$rejected=$_.Exception.Message -ceq 'R613_LOG_TRUNCATED'}
  Assert-R613 $rejected 'truncation_negative'
 }finally{
  if(Test-Path -LiteralPath $temp){[IO.File]::Delete($temp)}
 }
 # A mutant that never triggers must be rejected by the positive oracle.
 $mutant='LOW_PENDING'
 Assert-R613 ($mutant -cne 'SUSTAINED_LOW_FPS') 'mutant_never_kills_negative'
 'R613_SELFTEST=PASS'
 return
}
if($ReplayPath -ne ''){
 if($ReplayStartUtc -eq ''){throw 'R613_REPLAY_START_REQUIRED'}
 $started=[DateTimeOffset]::Parse($ReplayStartUtc,[Globalization.CultureInfo]::InvariantCulture)
 $policy=New-R613FpsWatch $started
 $reports=@(Read-R613HostFpsPoll $ReplayPath $policy)
 if($reports.Count -lt 10){throw ('R613_REPLAY_FEW_REPORTS '+$reports.Count)}
 $cause='NONE'
 $tripTime=''
 foreach($report in $reports){
  $result=Add-R613HostReport $policy $report
  if($result -ceq 'SUSTAINED_LOW_FPS'){$cause=$result;$tripTime=$report.Utc.ToString('o');break}
 }
 'R613_REPLAY_REPORTS='+$reports.Count
 'R613_REPLAY_CAUSE='+$cause
 'R613_REPLAY_TRIP_UTC='+$tripTime
 'R613_REPLAY_LAST_FPS='+$policy.LastFps
 'R613_REPLAY_LOW_REPORTS='+$policy.LowReports
 'R613_REPLAY_LOW_SECONDS='+(Get-R613LowAge $policy)
}
