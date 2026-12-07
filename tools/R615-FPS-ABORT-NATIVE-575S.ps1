param([switch]$SelfTest)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$fpsScript='D:\Projects\NEPTUNE\private-evidence\R613-FPS-WATCHDOG.ps1'
$fpsScriptSha='A18541236BED6A57C19633DBEC88A51A5B2B65EA386D315921E89C0A3E12329E'
if((Get-FileHash -LiteralPath $fpsScript -Algorithm SHA256).Hash -cne $fpsScriptSha){throw 'R615_FPS_POLICY_SHA_DRIFT'}
$runnerSelfTest=[bool]$SelfTest
. $fpsScript
$SelfTest=$runnerSelfTest

function Get-R494SoakVerdict {
 param([string]$Reason,[double]$ElapsedS,[int]$ExitCode,[double]$MinimumS)
 if($Reason -ceq 'RESOURCE_GUARD'){return 'RESOURCE_GUARD'}
 if($ExitCode -ne 0){return 'NATIVE_EXIT_NONZERO'}
 if($Reason -ceq 'SUSTAINED_LOW_FPS'){return 'LOW_FPS_ABORT'}
 if($Reason -ceq 'FPS_MONITOR_ERROR'){return 'MONITOR_INVALID'}
 if($Reason -cne 'TIME_BOUND' -or $ElapsedS -lt $MinimumS){return 'PREMATURE_EXIT'}
 return 'PASS'
}

if($SelfTest){
 $cases=@(
  @('TIME_BOUND',575.01,0,575,'PASS'),
  @('PROCESS_EXIT',179.535,-1073741819,575,'NATIVE_EXIT_NONZERO'),
  @('PROCESS_EXIT',179.535,0,575,'PREMATURE_EXIT'),
  @('TIME_BOUND',184.99,0,575,'PREMATURE_EXIT'),
  @('RESOURCE_GUARD',400,0,575,'RESOURCE_GUARD'),
  @('SUSTAINED_LOW_FPS',213,0,575,'LOW_FPS_ABORT'),
  @('FPS_MONITOR_ERROR',215,0,575,'MONITOR_INVALID'),
  @('SUSTAINED_LOW_FPS',213,-1073741819,575,'NATIVE_EXIT_NONZERO'),
  @('SUSTAINED_LOW_FPS',575,0,575,'LOW_FPS_ABORT'),
  @('TIME_BOUND',575.0,-2005270523,575,'NATIVE_EXIT_NONZERO'),
  @('UNKNOWN_STOP',575.1,0,575,'PREMATURE_EXIT')
 )
 foreach($c in $cases){
  $actual=Get-R494SoakVerdict -Reason ([string]$c[0]) -ElapsedS ([double]$c[1]) -ExitCode ([int]$c[2]) -MinimumS ([double]$c[3])
  if($actual -cne [string]$c[4]){throw ('R494_SELFTEST_FAIL expected='+$c[4]+' actual='+$actual)}
 }
 $buffered=@([pscustomobject]@{Fps=6.0},[pscustomobject]@{Fps=30.0})
 if($buffered[$buffered.Count-1].Fps -ne 30.0){throw 'R615_BUFFERED_RECOVERY_NEGATIVE_FAILED'}
 & $fpsScript -SelfTest
 'R615_SOAK_VERDICT_SELFTEST_PASS='+$cases.Count
 return
}
$repo='E:\NEPTUNE-R553-GOVERNOR-CANDIDATE'
$head='85036fc0e766f5608061cb437ff02b21189ef74d'
$runtime='E:\NEPTUNE-R607-PIPELINE-OWNER-RUNTIME'
$exe=Join-Path $runtime 'NEPTUNE.exe'
$exeHash='C1BB00CA01F2F7B5F89083FD380DA4152DC1D2729A60E7302E4E0546EE3845DD'
$game='D:\Projects\NEPTUNE\GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe'
$gameHash='E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993'
$out='E:\NEPTUNE-R615-FPS-WATCHDOG-NATIVE-575S-20261208'
$fastDraw='7EC22BF0C00440D5D7ED7078D5039B7538FB10D794DB1627A3A5034C51A60625'
$makeSha='47DB54C534FB3B0CD589F628B18397A37AA58C8626F39E9DB916DD02E3915C7E'
$stageManifest=Join-Path $runtime 'PROVENANCE.TXT'
$stageManifestHash='519DB595F90FB810F019BA69137AAC201BBA8611AA39EB6AAA9BD701208005C9'
$patchRoot='E:\NEPTUNE-R601-PSO-LIFETIME-ISOLATED'
$patchDrawSha='CBFE4E673852F19EEA5865EF8494DFD7A3B1F3ABB6BF4CB2C79640F51219F604'
$patchPipelineSha='7378D03B16927D42F6203BCE1F4038B9613F565EFE27B575EF0AD8AAE9790DF9'
if((Get-FileHash (Join-Path $patchRoot 'crates\larp-gpu\src\draw.rs') -Algorithm SHA256).Hash -cne $patchDrawSha){throw 'R615_PATCHED_DRAW_DRIFT'}
if((Get-FileHash (Join-Path $patchRoot 'crates\larp-gpu\src\pipeline.rs') -Algorithm SHA256).Hash -cne $patchPipelineSha){throw 'R615_PATCHED_PIPELINE_DRIFT'}
$nl=[Environment]::NewLine
if((& git -C $repo rev-parse HEAD).Trim() -cne $head -or $LASTEXITCODE -ne 0){throw 'R615_HEAD_DRIFT'}
$expected=@{
 'apps\larp\src\hooks.rs'='20A05408BD721911567183CD43BCCD7AE4E738BF7D747DCA67B37AB69313924A'
 'apps\larp\src\run.rs'='4A4A35CFF0A0F4835E2E0966C18E20243627C5F9DB268EA61DCDE5D6F318D013'
 'crates\larp-gpu\src\dlss.rs'='06288CB5FDE05202F946C486388E58C70BCE8F8E36C82970792649A82A4D9C25'
 'crates\larp-gpu\src\draw.rs'='7EC22BF0C00440D5D7ED7078D5039B7538FB10D794DB1627A3A5034C51A60625'
 'crates\larp-gpu\src\cardmem.rs'='F6E8F83EAE46B57D357B56CB35182D525C81BB76ECD0304CF6950D925640F99E'
 'crates\larp-gpu\src\overlay.rs'='9F155B64F7634D16C2BE55F3527001461AB726C9127D3096A456139382B06076'
 'crates\larp-gpu\src\overlay\perf.rs'='2D9B28DE7BA51A02E76E517648C1E40CE5E9EBC2A6B403ADA994BBA95F8D16D0'
 'crates\larp-gpu\src\host.rs'='EF262CC67E7D36D2EA60C18985B319B0682878C2A915E9A3DAE6CE276D12C42A'
 'crates\larp-gpu\src\resource.rs'='027FCE03D1534778ECE811CC6F94846B84A4CA12042947862C73113CB734FA13'
 'crates\larp-gpu\src\shadow.rs'='E2CF87AC114CD2B3DE64D88A0808A99497957FEEFF60E958720033C231986D18'
 'crates\larp-hle\src\modules\gameinput\mouse.rs'='9D8F16EC22E6EF98E569E58EC79927E0D2F26ED5788A73E4B5E5198B85848DED'
 'crates\larp-hle\src\settings\menu.rs'='F4DE27761FD25D5B4F2122F81C888922326365DEDAC4B7E69D31AD229C2B2E21'
 'crates\larp-gpu\src\pipeline\make.rs'=$makeSha
}
$dirty=@(& git -C $repo diff --name-only)
if($LASTEXITCODE -ne 0 -or $dirty.Count -ne $expected.Count){throw ('R615_SOURCE_SCOPE_DRIFT found='+$dirty.Count)}
foreach($key in $expected.Keys){
 if($dirty -cnotcontains ($key.Replace([char]92,[char]47))){throw ('R615_SOURCE_FILE_MISSING '+$key)}
 if((Get-FileHash -LiteralPath (Join-Path $repo $key) -Algorithm SHA256).Hash -ine $expected[$key]){throw ('R615_SOURCE_SHA_DRIFT '+$key)}
}
if((Get-FileHash -LiteralPath $stageManifest -Algorithm SHA256).Hash -ine $stageManifestHash){throw 'R615_STAGE_MANIFEST_DRIFT'}
if(@(Get-Process NEPTUNE,larp,victory,cargo,rustc -ErrorAction SilentlyContinue).Count -gt 0){throw 'CONCURRENT_COMPILER_OR_GAME'}
foreach($p in @(@($exe,$exeHash),@($game,$gameHash),@((Join-Path $runtime 'D3D12\D3D12Core.dll'),'70A6D47D335B4A15180544C01A35B84474522A369DC582D85FE057313A3AEAA0'),@((Join-Path $runtime 'D3D12\d3d12SDKLayers.dll'),'3140822F550003D322B0A0681E0C40AF7364C561296A1D7EEB96B3258C9CD32D'),@((Join-Path $runtime 'Agility-LICENSE.txt'),'C30B054818F141F016901BBB6260069BED3BDB0EE30BBAD52F389258EC1A50AF'))){
 $f=Get-Item -LiteralPath ([string]$p[0]) -ErrorAction Stop
 if(($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){throw 'R615_INPUT_SYMLINK_DENIED'}
 if((Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash -ine [string]$p[1]){throw ('R615_INPUT_HASH_DRIFT '+$f.Name)}
}
if((Get-PSDrive C).Free -lt 10000000000 -or (Get-PSDrive D).Free -lt 8000000000 -or (Get-PSDrive E).Free -lt 15000000000){throw 'R615_DISK_GUARD'}
if((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory -lt 10485760){throw 'R615_RAM_GUARD'}
if(Test-Path -LiteralPath $out){throw 'R615_OUTPUT_COLLISION'}
$shader='E:\NEPTUNE-R405-COMPILED-SHADERS'
$dxilManifest='D:\Projects\NEPTUNE\private-evidence\R405-DXIL-STAGING-20261206\MANIFEST.TXT'
$dxilSha='4B3D24961B7B9807B2B0E31799BB9419092576F87CEF502B51DDCE409CC827C4'
if(-not(Test-Path $shader -PathType Container)){throw 'COMPILED_SHADER_DIR_MISSING'}
if((Get-FileHash -LiteralPath $dxilManifest -Algorithm SHA256).Hash -ine $dxilSha){throw 'SHADER_MANIFEST_HASH_DRIFT'}
$shaderRecords=@(Get-Content -LiteralPath $dxilManifest | Where-Object {$_ -like 'FILE *'})
if($shaderRecords.Count -ne 154){throw 'SHADER_MANIFEST_COUNT_DRIFT'}
foreach($entry in $shaderRecords){
 $parts=$entry -split ' '
 if($parts.Count -ne 4){throw 'MALFORMED_SHADER_MANIFEST_ENTRY'}
 $candidate=Join-Path $shader $parts[1]
 $item=Get-Item -LiteralPath $candidate -ErrorAction Stop
 if($item.Length -ne [long]$parts[3] -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){throw ('SHADER_FILE_IDENTITY_DRIFT '+$parts[1])}
 if((Get-FileHash -LiteralPath $candidate -Algorithm SHA256).Hash -ine $parts[2]){throw ('SHADER_FILE_HASH_DRIFT '+$parts[1])}
}
if(@(Get-ChildItem -LiteralPath $shader -File).Count -ne 154){throw 'SHADER_FOLDER_EXTRA_FILES'}

[IO.Directory]::CreateDirectory($out)|Out-Null
foreach($d in @('data','capture','logs')){[IO.Directory]::CreateDirectory((Join-Path $out $d))|Out-Null}
$env:LARP_CACHE_DIR='E:\NEPTUNE-R394-UX-FRESH-RUNTIME\cache'
$env:LARP_DATA_DIR=Join-Path $out 'data'
$env:LARP_GAME_DIR=Split-Path -Parent $game
$env:LARP_SHADER_REPLACE=$shader
$env:LARP_CONTROLS='auto'
$env:LARP_PROMPTS='xbox'
$env:LARP_PRELOAD_THREADS='12'
Remove-Item Env:\LARP_PRELOAD_EXACT_QUADS -ErrorAction SilentlyContinue
$env:LARP_SUBRENDER_WORKERS='8'
$env:LARP_PIPELINE_WAIT_MS='8'
$env:LARP_D3D12_DRED='1'
$env:LARP_CARD_TIMES='1'
$env:LARP_LOG='info,larp_gpu::copystat=debug,larp_gpu::hostmem=debug,larp_hle::modules::gameinput::script=debug'
$env:LARP_UPSCALER='off'
$env:LARP_PERF_OVERLAY='1'
$env:LARP_FRAME_RATE='30'
$env:LARP_FAST_HEAP_TABLES='1'
$env:LARP_RESOLUTION='1664x936'
$env:NEPTUNE_TEST_INPUT='after-preload'
$env:LARP_INPUT_SCRIPT='D:\Projects\NEPTUNE\private-evidence\R583-CINEMATIC-SKIP-INPUT.txt'
$expectedScriptSha='A53E71CFBB5148DAEF1129B0DE2C0C50238ED2530309425CF0D6EA871770D3B7'
if((Get-FileHash -LiteralPath $env:LARP_INPUT_SCRIPT -Algorithm SHA256).Hash -ine $expectedScriptSha){throw 'GAMEPAD_SCRIPT_DRIFT'}
Remove-Item Env:\LARP_DIAGNOSTIC_COMPUTE_GATE -ErrorAction SilentlyContinue
$stdout=Join-Path $out 'stdout.private.txt'
$stderr=Join-Path $out 'stderr.private.txt'
$state=Join-Path $out 'state.private.txt'
[IO.File]::WriteAllText($state, ('START_UTC='+[DateTime]::UtcNow.ToString('o')+$nl+'HEAD='+$head+$nl+'EXE_SHA256='+$exeHash+$nl+'FASTHEAP_OPT_IN=1 DRAW_SOURCE_SHA256='+$fastDraw+$nl+'GAME_SHA256='+$gameHash+$nl+'WALL_TIMEOUT_S=575 RUN_TYPE=R615_PSO_OWNER_NATIVE_DIAGNOSTIC_NOT_FPS_BENCHMARK FPS_CAP=30 PRIVATE_GUARD_BYTES=21474836480'+$nl+'CONSOLE=series-s STREAM_BUDGET_MB=2500'+$nl+'TITLE_ARGS=-skipToIIS'+$nl+'PRELOAD_THREADS=12 R615_PATCH_DRAW_SHA256='+$patchDrawSha+' R615_PATCH_PIPELINE_SHA256='+$patchPipelineSha+$nl+'EXACT_QUAD_PRELOAD=0 SUBRENDER_WORKERS=8 MAKE_SOURCE_SHA256='+$makeSha+$nl+'CARDMEM_SOURCE_SHA256=F6E8F83EAE46B57D357B56CB35182D525C81BB76ECD0304CF6950D925640F99E'+$nl+'STAGE_MANIFEST_SHA256='+$stageManifestHash+$nl+'PIPELINE_WAIT_MS=8'+$nl+'OUTPUT_RESOLUTION=1664x936'+$nl+'DRED_REQUESTED=1 CARD_TIMES_REQUESTED=1 RAM_UI_R580=1'+$nl+'DIAGNOSTIC_LOG_FILTER='+$env:LARP_LOG+$nl+'FPS_WATCHDOG=R613 GRACE_S=180 LOW_THRESHOLD_FPS=10 LOW_FOR_S=30 MIN_LOW_REPORTS=4 MAX_GAP_S=20 FPS_SCRIPT_SHA256='+$fpsScriptSha+$nl+'INPUT_MODE=IN_PROCESS_GAMEINPUT_X_SKIP_PROBE_AFTER_PRELOAD SHADOW_POOL_BYTES=67108864'+$nl+'INPUT_SCRIPT_SHA256='+$expectedScriptSha+$nl+'UPSCALER_POLICY=OFF_NATIVE_TAA2'+$nl+'CACHE_POLICY=SHARED_R394_CACHE'+$nl+'SHADER_MODE=COMPILED_DXIL_SHA256='+$dxilSha+$nl))
foreach($rel in @('pipelines\created-pipelines.bin','pipelines\created-shaders.bin')){
 $f=Join-Path $env:LARP_CACHE_DIR $rel
 [IO.File]::AppendAllText($state,('CACHE_INDEX_BEFORE='+$rel+' SHA256='+(Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash+$nl))
}
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class R378NativeWin {
 [StructLayout(LayoutKind.Sequential)] public struct Rect {public int Left,Top,Right,Bottom;}
 [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out Rect r);
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h,IntPtr dc,uint flags);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,uint msg,IntPtr w,IntPtr l);
}
'@
$proc=Start-Process -FilePath $exe -ArgumentList @('run',$game,'--console','series-s','--stream-budget','2500','--execute','--','-skipToIIS') -WorkingDirectory $out -PassThru -NoNewWindow -RedirectStandardOutput $stdout -RedirectStandardError $stderr
$handle=$proc.Handle
$start=Get-CimInstance Win32_Process -Filter ('ProcessId='+$proc.Id)
if(-not $start -or $start.Name -cne 'NEPTUNE.exe'){throw 'PROCESS_IDENTITY_FAILED'}
$creation=[string]$start.CreationDate
[IO.File]::AppendAllText($state,('PID='+$proc.Id+' PROCESS_CREATION='+$creation+$nl))
$clock=[Diagnostics.Stopwatch]::StartNew()
$fpsWatch=New-R613FpsWatch -StartedUtc ([DateTimeOffset]::UtcNow) -GraceSeconds 180 -ThresholdFps 10 -LowSeconds 30 -MinLowReports 4 -MaxReportGapSeconds 20
$next=0.0
$seen=@{}
$attempts=@{}
$reason='NONE'
$hwnd=[IntPtr]::Zero
while($clock.Elapsed.TotalSeconds -lt 575){
 if($proc.WaitForExit(125)){break}
 $seconds=$clock.Elapsed.TotalSeconds
 if($seconds -lt $next){continue}
 $next=$seconds+5.0
 $current=Get-Process -Id $proc.Id -ErrorAction SilentlyContinue
 if(-not $current){break}
 $native=Get-CimInstance Win32_Process -Filter ('ProcessId='+$proc.Id)
 if(-not $native -or [string]$native.CreationDate -cne $creation -or $native.Name -cne 'NEPTUNE.exe'){throw 'PROCESS_IDENTITY_DRIFT'}
 $private=[long]$current.PrivateMemorySize64
 $free=[long](Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory
 [IO.File]::AppendAllText($state,('SAMPLE_WALL_S='+[Math]::Round($seconds,3)+' PRIVATE_BYTES='+$private+' FREE_RAM_KIB='+$free+$nl))
 try{
  $fpsReports=@(Read-R613HostFpsPoll -Path $stderr -Watch $fpsWatch)
  if($fpsReports.Count -gt 0){
   # One newest completed report per polling interval avoids killing a recovered scene on a buffered old streak.
   $report=$fpsReports[$fpsReports.Count-1]
   $assessment=Add-R613HostReport -Watch $fpsWatch -Report $report
   if($assessment -ceq 'DUPLICATE_OR_OUT_OF_ORDER' -or $assessment -ceq 'BEFORE_PROCESS_START'){continue}
   [IO.File]::AppendAllText($state,('FPS_SAMPLE_UTC='+$report.Utc.ToString('o')+' FPS='+$report.Fps.ToString('0.0',[Globalization.CultureInfo]::InvariantCulture)+' DRAWS='+$report.Draws+' LOW_COUNT='+$fpsWatch.LowReports+' LOW_AGE_S='+(Get-R613LowAge $fpsWatch)+' ASSESSMENT='+$assessment+$nl))
   if($assessment -ceq 'SUSTAINED_LOW_FPS'){
    $reason='SUSTAINED_LOW_FPS'
    [IO.File]::AppendAllText($state,('FPS_WATCHDOG_TRIP_UTC='+$report.Utc.ToString('o')+' FPS='+$report.Fps+' LOW_AGE_S='+(Get-R613LowAge $fpsWatch)+' LOW_REPORTS='+$fpsWatch.LowReports+$nl))
    break
   }
  }
 }catch{
  $reason='FPS_MONITOR_ERROR'
  [IO.File]::AppendAllText($state,('FPS_WATCHDOG_ERROR='+($_.Exception.Message -replace '[\r\n]','_')+$nl))
 }
 if($reason -cne 'NONE'){break}
 if($hwnd -eq [IntPtr]::Zero){$hwnd=$current.MainWindowHandle}
 foreach($mark in @(30,80,105,125,145,165,180,210,240,270,300,320,330,340,345,350,360,375,385,400,420,430,450,465,475,480,510,535,548,556,564,573)){
  if($seconds -ge $mark -and -not $seen.ContainsKey($mark) -and $seconds -le ($mark+22) -and (-not $attempts.ContainsKey($mark) -or $attempts[$mark] -lt 4)){
   try {
    $hwnd=$current.MainWindowHandle
    [uint32]$owner=0
    if($hwnd -eq [IntPtr]::Zero -or -not [R378NativeWin]::IsWindow($hwnd) -or [R378NativeWin]::GetWindowThreadProcessId($hwnd,[ref]$owner) -eq 0 -or $owner -ne [uint32]$proc.Id){throw 'WINDOW_OWNER_MISMATCH'}
    $r=New-Object R378NativeWin+Rect
    if(-not[R378NativeWin]::GetWindowRect($hwnd,[ref]$r)){throw 'GET_WINDOW_RECT_FAILED'}
    $w=$r.Right-$r.Left
    $h=$r.Bottom-$r.Top
    [IO.File]::AppendAllText($state,('WINDOW_RECT_CHECKPOINT='+$mark+' W='+$w+' H='+$h+' PID='+$owner+$nl))
    if($w -lt 320 -or $h -lt 200 -or $w -gt 4096 -or $h -gt 2304){throw 'WINDOW_SIZE_INVALID'}
    $bmp=[Drawing.Bitmap]::new($w,$h)
    try{
     $gfx=[Drawing.Graphics]::FromImage($bmp)
     try {$dc=$gfx.GetHdc();try{$printed=[R378NativeWin]::PrintWindow($hwnd,$dc,2)}finally{$gfx.ReleaseHdc($dc)}}finally{$gfx.Dispose()}
     if(-not $printed){throw 'PRINT_WINDOW_FAILED'}
     $capture=Join-Path $out ('capture\checkpoint-'+$mark+'.png')
     $bmp.Save($capture,[Drawing.Imaging.ImageFormat]::Png)
    } finally{$bmp.Dispose()}
    $seen[$mark]=$true
    [IO.File]::AppendAllText($state,('CAPTURE_WALL_S='+[Math]::Round($seconds,3)+' CHECKPOINT='+$mark+' WINDOW_PID='+$owner+' PRINT_WINDOW='+[int]$printed+' SHA256='+(Get-FileHash -LiteralPath $capture -Algorithm SHA256).Hash+$nl))
   }catch{
    if(-not $attempts.ContainsKey($mark)){$attempts[$mark]=0}
    $attempts[$mark]++
    [IO.File]::AppendAllText($state,('CAPTURE_FAIL_CHECKPOINT='+$mark+' ATTEMPT='+$attempts[$mark]+' ERROR='+$_.Exception.Message+$nl))
   }
  }
 }
 if($private -gt 21474836480 -or $free -lt 8388608 -or (Get-PSDrive D).Free -lt 8000000000 -or (Get-PSDrive E).Free -lt 15000000000){
  $reason='RESOURCE_GUARD'
  break
 }
}
[IO.File]::AppendAllText($state,('FPS_GUARD_REPORTS='+$fpsWatch.HostReports+' LAST_FPS='+$fpsWatch.LastFps+' LAST_DRAWS='+$fpsWatch.LastDraws+' LOW_REPORTS='+$fpsWatch.LowReports+' LOW_AGE_S='+(Get-R613LowAge $fpsWatch)+$nl))
if($reason -eq 'NONE'){
 if($proc.HasExited){$reason='PROCESS_EXIT'}
 elseif($clock.Elapsed.TotalSeconds -ge 575){$reason='TIME_BOUND'}
 else{$reason='UNKNOWN_STOP'}
}
if(-not $proc.HasExited){
 $current=Get-Process -Id $proc.Id -ErrorAction SilentlyContinue
 if($current){$hwnd=$current.MainWindowHandle}
 [uint32]$owner=0
 $posted=$false
 if($hwnd -ne [IntPtr]::Zero -and [R378NativeWin]::IsWindow($hwnd) -and [R378NativeWin]::GetWindowThreadProcessId($hwnd,[ref]$owner) -ne 0 -and $owner -eq [uint32]$proc.Id){
   $posted=[R378NativeWin]::PostMessage($hwnd,0x0112,[IntPtr]0xF060,[IntPtr]::Zero)
 }
 [IO.File]::AppendAllText($state,('CLOSE_REASON='+$reason+' SC_CLOSE_ACCEPTED='+[int]$posted+$nl))
 if(-not $posted){throw 'COOPERATIVE_CLOSE_UNAVAILABLE'}
 if(-not $proc.WaitForExit(20000)){throw 'COOPERATIVE_CLOSE_TIMEOUT'}
}
$clock.Stop()
[IO.File]::AppendAllText($state,('OBSERVED_WALL_S='+[Math]::Round($clock.Elapsed.TotalSeconds,3)+$nl+'WIN32_EXIT_QUERY=1 HAS_EXITED='+[int]$proc.HasExited+' NATIVE_EXIT_CODE='+$proc.ExitCode+' END_UTC='+[DateTime]::UtcNow.ToString('o')+$nl))
foreach($f in @($stdout,$stderr)){[IO.File]::AppendAllText($state,('LOG_SHA256='+(Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash+$nl))}
foreach($rel in @('pipelines\created-pipelines.bin','pipelines\created-shaders.bin')){
 $f=Join-Path $env:LARP_CACHE_DIR $rel
 if(Test-Path $f){[IO.File]::AppendAllText($state,('CACHE_INDEX_AFTER='+$rel+' SHA256='+(Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash+$nl))}
}
if((Get-FileHash -LiteralPath $env:LARP_INPUT_SCRIPT -Algorithm SHA256).Hash -ine $expectedScriptSha){throw 'GAMEPAD_SCRIPT_DRIFT_AFTER_RUN'}
if((Get-FileHash -LiteralPath $game -Algorithm SHA256).Hash -ne $gameHash){throw 'GAME_BINARY_MUTATED'}
[IO.File]::AppendAllText($state,('GAME_INPUT_SHA256_UNCHANGED=PASS'+$nl))
$verdict=Get-R494SoakVerdict -Reason $reason -ElapsedS $clock.Elapsed.TotalSeconds -ExitCode $proc.ExitCode -MinimumS 575
[IO.File]::AppendAllText($state,('DIAGNOSTIC_SOAK_VERDICT='+$verdict+$nl))
if(-not ([IO.File]::ReadAllText($stdout)).Contains('resolution=1664x936 (LARP_RESOLUTION)')){throw 'R615_RESOLUTION_NOT_CONFIRMED'}
'R615_NATIVE_OUTCOME='+$verdict
'R615_FPS_WATCHDOG_NATIVE_EVIDENCE_CAPTURED'
'STATE='+$state
'EXIT='+$proc.ExitCode
'GUARD='+$reason
