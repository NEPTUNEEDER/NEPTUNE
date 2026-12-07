param([switch]$SelfTest)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Need([bool]$Condition,[string]$Label){if(-not $Condition){throw ('R616_FAIL '+$Label)}}
function Value([string]$Text,[string]$Pattern){
 $ms=[regex]::Matches($Text,$Pattern)
 if($ms.Count -ne 1){throw ('R616_CARDINALITY '+$Pattern+' '+$ms.Count)}
 return $ms[0].Groups[1].Value
}
if($SelfTest){
 $x='FPS=5.9 LOW_COUNT=7 LOW_AGE_S=32.239'
 Need ([double](Value $x 'FPS=([0-9.]+)') -lt 10) 'positive'
 Need ([double](Value $x 'LOW_AGE_S=([0-9.]+)') -ge 30) 'duration'
 Need (-not ([double](Value ($x.Replace('FPS=5.9','FPS=10.0')) 'FPS=([0-9.]+)') -lt 10)) 'fps_threshold_negative'
 Need (-not ([double](Value ($x.Replace('LOW_AGE_S=32.239','LOW_AGE_S=29.99')) 'LOW_AGE_S=([0-9.]+)') -ge 30)) 'duration_negative'
 Need (-not ([int](Value ($x.Replace('LOW_COUNT=7','LOW_COUNT=3')) 'LOW_COUNT=(\d+)') -ge 4)) 'reports_negative'
 $reject=$false
 try{[void](Value ("A=1"+[Environment]::NewLine+"A=2") 'A=(\d+)')}catch{$reject=$true}
 Need $reject 'duplicates_negative'
 'R616_SELFTEST=PASS'
 return
}
$dir='E:\NEPTUNE-R615-FPS-WATCHDOG-NATIVE-575S-20261208'
$state=Join-Path $dir 'state.private.txt'
$err=Join-Path $dir 'stderr.private.txt'
$out=Join-Path $dir 'stdout.private.txt'
$expectedState='04578D9C31F1C65381338B84FBE9B577DFB330E528B1CEE9EC6D0E0BE3D70126'
$errHash='B8EA1C9641120D74484ECD7FE40A398A4A9BD22A49072C1F4AC9E6D42CBCC19C'
$outHash='1BBD90B783C52EEB3323E6DDD112FC916459403710626865423EB3EAE9105A22'
$game='D:\Projects\NEPTUNE\GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe'
$gameHash='E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993'
$exe='E:\NEPTUNE-R607-PIPELINE-OWNER-RUNTIME\NEPTUNE.exe'
$exeHash='C1BB00CA01F2F7B5F89083FD380DA4152DC1D2729A60E7302E4E0546EE3845DD'
Need ((Get-FileHash -LiteralPath $state -Algorithm SHA256).Hash -ceq $expectedState) 'state_sha'
Need ((Get-FileHash -LiteralPath $err -Algorithm SHA256).Hash -ceq $errHash) 'stderr_sha'
Need ((Get-FileHash -LiteralPath $out -Algorithm SHA256).Hash -ceq $outHash) 'stdout_sha'
Need ((Get-FileHash -LiteralPath $game -Algorithm SHA256).Hash -ceq $gameHash) 'original_game'
Need ((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash -ceq $exeHash) 'diag_exe'
Need ((Get-FileHash -LiteralPath 'D:\Projects\NEPTUNE\private-evidence\R613-FPS-WATCHDOG.ps1' -Algorithm SHA256).Hash -ceq 'A18541236BED6A57C19633DBEC88A51A5B2B65EA386D315921E89C0A3E12329E') 'policy_script'
Need ((Get-FileHash -LiteralPath 'D:\Projects\NEPTUNE\private-evidence\R615-FPS-ABORT-NATIVE-LF.ps1' -Algorithm SHA256).Hash -ceq '2272B07421DABD8A1C87B716F37C551C3431A22DAE32BE2C882628E2FC98EF28') 'runner_script'
Need (@(Get-Process NEPTUNE -ErrorAction SilentlyContinue).Count -eq 0) 'game_still_running'
$t=[IO.File]::ReadAllText($state).Replace(([string][char]13)+([string][char]10),[string][char]10)
Need ($t.Contains('LOG_SHA256='+$outHash) -and $t.Contains('LOG_SHA256='+$errHash)) 'log_receipts'
Need ($t.Contains('CLOSE_REASON=SUSTAINED_LOW_FPS SC_CLOSE_ACCEPTED=1')) 'cooperative_close'
Need ($t.Contains('DIAGNOSTIC_SOAK_VERDICT=LOW_FPS_ABORT')) 'soak_not_pass'
Need ($t.Contains('GAME_INPUT_SHA256_UNCHANGED=PASS')) 'game_after'
$start=[DateTimeOffset]::Parse((Value $t '(?m)^START_UTC=(\S+)$'))
$trip=[DateTimeOffset]::Parse((Value $t '(?m)^FPS_WATCHDOG_TRIP_UTC=(\S+) FPS='))
$fps=[double](Value $t '(?m)^FPS_WATCHDOG_TRIP_UTC=\S+ FPS=([0-9.]+)')
$age=[double](Value $t '(?m)^FPS_WATCHDOG_TRIP_UTC=\S+ FPS=[0-9.]+ LOW_AGE_S=([0-9.]+)')
$count=[int](Value $t '(?m)^FPS_WATCHDOG_TRIP_UTC=\S+ FPS=[0-9.]+ LOW_AGE_S=[0-9.]+ LOW_REPORTS=(\d+)')
$wall=[double](Value $t '(?m)^OBSERVED_WALL_S=([0-9.]+)$')
$nativeExit=[int](Value $t '(?m)^WIN32_EXIT_QUERY=1 HAS_EXITED=1 NATIVE_EXIT_CODE=(-?\d+)')
Need ($fps -lt 10 -and $fps -ge 0) 'fps'
Need ($age -ge 30 -and $age -lt 575 -and $count -ge 4) 'low_duration_and_count'
Need (($trip-$start).TotalSeconds -ge 180) 'grace'
Need ($wall -gt 180 -and $wall -lt 575 -and $nativeExit -eq 0) 'early_exit'
$samples=[regex]::Matches($t,'(?m)^FPS_SAMPLE_UTC=(\S+) FPS=([0-9.]+) DRAWS=(\d+) LOW_COUNT=(\d+) LOW_AGE_S=([0-9.]+) ASSESSMENT=(\w+)$')
Need ($samples.Count -ge 30) 'samples'
$low=@($samples|Where-Object{$_.Groups[4].Value -ne '0'})
Need ($low.Count -eq $count) 'low_reports_count'
$first=[DateTimeOffset]::Parse($low[0].Groups[1].Value)
$last=[DateTimeOffset]::Parse($low[-1].Groups[1].Value)
$actualAge=[math]::Round(($last-$first).TotalSeconds,3)
Need ([math]::Abs($actualAge-$age) -le 0.002) 'low_elapsed_from_reports'
foreach($m in $low){Need (([double]$m.Groups[2].Value -lt 10) -and ([DateTimeOffset]::Parse($m.Groups[1].Value) -ge $start.AddSeconds(180))) 'invalid_low_report'}
$pngs=[regex]::Matches($t,'(?m)^CAPTURE_WALL_S=\S+ CHECKPOINT=(\d+) WINDOW_PID=(\d+) PRINT_WINDOW=1 SHA256=([A-F0-9]{64})$')
Need ($pngs.Count -ge 4) 'capture_count'
foreach($m in $pngs){
 $file=Join-Path $dir ('capture\checkpoint-'+$m.Groups[1].Value+'.png')
 Need ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ceq $m.Groups[3].Value) ('png_sha_'+$m.Groups[1].Value)
}
$native=[IO.File]::ReadAllText($err)
$timeFragment=$trip.UtcDateTime.ToString('yyyy-MM-ddTHH:mm:ss.ffffff',[Globalization.CultureInfo]::InvariantCulture)
Need ($native.Contains($timeFragment) -and $native.Contains('5.9 fps,')) 'native_telemetry_crosscheck'
$lines=@(
 'NEPTUNE R616 CLOSED R615 NATIVE FPS AUDIT'
 'STATE_SHA256='+$expectedState
 'STDERR_SHA256='+$errHash
 'STDOUT_SHA256='+$outHash
 'GAME_SHA256='+$gameHash
 'DIAG_EXE_SHA256='+$exeHash
 'FPS_SAMPLES='+$samples.Count
 'LOW_FPS_REPORTS='+$count
 'LOW_FPS_SECONDS='+$actualAge
 'TRIGGER_FPS='+$fps
 'TRIGGER_UTC='+$trip.ToString('o')
 'OBSERVED_WALL_SECONDS='+$wall
 'SCREENSHOTS_VERIFIED='+$pngs.Count
 'NATIVE_EXIT_CODE='+$nativeExit
 'SC_CLOSE_ACCEPTED=1'
 'LOW_FPS_ABORT=VERIFIED'
 'SOAK_575S=NOT_PASSED'
 'PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED'
 'PRODUCTION_RELEASE=BLOCKED'
)
$dest='D:\Projects\NEPTUNE\private-evidence\R616-CLOSED-FPS-ABORT-20261208.TXT'
if(Test-Path -LiteralPath $dest){throw 'R616_REPORT_ALREADY_EXISTS'}
[IO.File]::WriteAllLines($dest,$lines,(New-Object Text.UTF8Encoding($false)))
$lines
'R616_REPORT_SHA256='+(Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash
'R616_AUDIT_PASS'
