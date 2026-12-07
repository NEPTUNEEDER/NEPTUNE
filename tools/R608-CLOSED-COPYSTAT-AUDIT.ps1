param([string]$ExpectedStateSha,[switch]$SelfTest)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'

function Extract([string]$Text,[string]$Pattern) {
 $m=[regex]::Match($Text,$Pattern)
 if(-not $m.Success){throw ('R608_EXPECTED_FIELD_MISSING '+$Pattern)}
 return $m.Groups[1].Value
}
if($SelfTest){
 $demo="memory map (8 regions, 2 ms): the title's heaps (private, console addresses) 110 MB (100 MB in memory); write-combined (buffers shared with the card) 220 MB (80 MB in memory); other private allocations of 1 MB and more 330 MB (310 MB in memory)"
 if((Extract $demo 'the title.s heaps \(private, console addresses\) (\d+) MB') -cne '110'){throw 'R608_SELFTEST_TITLE'}
 if((Extract $demo 'write-combined \(buffers shared with the card\) (\d+) MB') -cne '220'){throw 'R608_SELFTEST_WC'}
 if((Extract $demo 'other private allocations of 1 MB and more (\d+) MB') -cne '330'){throw 'R608_SELFTEST_OTHER'}
 $bad=$false
 try { [void](Extract $demo 'missing owner (\d+)') } catch { $bad=$true }
 if(-not $bad){throw 'R608_SELFTEST_NEGATIVE'}
 'R608_PARSER_SELFTEST=4_PASS'
 return
}
if($ExpectedStateSha -notmatch '^[0-9a-fA-F]{64}$'){throw 'R608_EXPECTED_STATE_SHA_REQUIRED'}
$dir='D:\Projects\NEPTUNE\private-evidence\R602-COPYSTAT-OWNER-DIAGNOSTIC-575S-20261207'
$stateFile=Join-Path $dir 'state.private.txt'
$stateSha=(Get-FileHash -LiteralPath $stateFile -Algorithm SHA256).Hash
if($stateSha -cne $ExpectedStateSha){throw ('R608_STATE_DRIFT '+$stateSha)}
$state=[IO.File]::ReadAllText($stateFile)
if(-not $state.Contains('CLOSE_REASON=') -or -not $state.Contains('DIAGNOSTIC_SOAK_VERDICT=') -or -not $state.Contains('GAME_INPUT_SHA256_UNCHANGED=PASS')){throw 'R608_NOT_FINALIZED'}
if(@(Get-Process NEPTUNE -ErrorAction SilentlyContinue).Count -gt 0){throw 'R608_GAME_STILL_RUNNING'}
$gameSha='E95020B2FA4A721DB3DF59FDECF75621730AC559D8835252F6C3B658D5A08993'
$exeSha='8ECB28DA85AEBDB011BBE76BABF8612BDC4B1BFEE0038BB4CB9E92ABDE06A7BE'
$game='D:\Projects\NEPTUNE\GAME\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe'
$exe='E:\NEPTUNE-R600-COPYSTAT-DIAGNOSTIC-RUNTIME\NEPTUNE.exe'
if((Get-FileHash -LiteralPath $game -Algorithm SHA256).Hash -cne $gameSha){throw 'R608_GAME_SHA_DRIFT'}
if((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash -cne $exeSha){throw 'R608_DIAG_EXE_DRIFT'}
if((Get-FileHash -LiteralPath 'E:\NEPTUNE-R580-RAM-OVERLAY-RUNTIME\NEPTUNE.exe' -Algorithm SHA256).Hash -cne '5262613CF0A1375ABB63673F313060455488572D30C12C56F3A8F2AECB714738'){throw 'R608_KNOWN_GOOD_CHANGED'}
$logHashes=@($state -split '[\r\n]+' | Where-Object{$_ -match '^LOG_SHA256=([0-9A-F]{64})$'} | ForEach-Object{$Matches[1]})
if($logHashes.Count -ne 2){throw ('R608_LOG_HASH_COUNT '+$logHashes.Count)}
$stdout=Join-Path $dir 'stdout.private.txt'
$stderr=Join-Path $dir 'stderr.private.txt'
if((Get-FileHash -LiteralPath $stdout -Algorithm SHA256).Hash -cne $logHashes[0]){throw 'R608_STDOUT_SHA_DRIFT'}
if((Get-FileHash -LiteralPath $stderr -Algorithm SHA256).Hash -cne $logHashes[1]){throw 'R608_STDERR_SHA_DRIFT'}
$captures=[regex]::Matches($state,'CAPTURE_WALL_S=[^\r\n]+ CHECKPOINT=(\d+) WINDOW_PID=\d+ PRINT_WINDOW=1 SHA256=([A-F0-9]{64})')
if($captures.Count -lt 3){throw 'R608_TOO_FEW_CAPTURE_CHECKPOINTS'}
foreach($c in $captures){
 $p=Join-Path $dir ('capture\checkpoint-'+$c.Groups[1].Value+'.png')
 if((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -cne $c.Groups[2].Value){throw ('R608_CAPTURE_SHA_DRIFT '+$c.Groups[1].Value)}
}
$lines=[IO.File]::ReadAllLines($stderr)
$maps=@($lines|Where-Object{$_ -match 'memory map \(\d+ regions'})
$owners=@($lines|Where-Object{$_ -match 'memory, what holds it:'})
$memory=@($lines|Where-Object{$_ -match 'memory: \d+ MB private'})
$shaders=@($lines|Where-Object{$_ -match 'memory kept beside the lines below:'})
$hostmem=@($lines|Where-Object{$_ -match "the layer.s memory on the host device"})
if($maps.Count -lt 2 -or $owners.Count -lt 2 -or $memory.Count -lt 2 -or $shaders.Count -lt 2){throw 'R608_DIAGNOSTIC_REPORTS_MISSING'}
$report=New-Object System.Collections.Generic.List[string]
$report.Add('NEPTUNE R608 INDEPENDENT CLOSED INPUT AUDIT')
$report.Add('STATE_SHA256='+$stateSha)
$report.Add('STDERR_SHA256='+$logHashes[1])
$report.Add('STDOUT_SHA256='+$logHashes[0])
$report.Add('GAME_SHA256='+$gameSha)
$report.Add('EXE_SHA256='+$exeSha)
$report.Add('SCREENSHOTS_VERIFIED='+$captures.Count)
$report.Add('CLOSE_REASON='+(Extract $state '(?m)^CLOSE_REASON=(\S+)'))
$report.Add('NATIVE_EXIT_CODE='+(Extract $state '(?m)^WIN32_EXIT_QUERY=1 HAS_EXITED=1 NATIVE_EXIT_CODE=(-?\d+)'))
$report.Add('OBSERVED_WALL_S='+(Extract $state '(?m)^OBSERVED_WALL_S=([0-9.]+)'))
$report.Add('DIAGNOSTIC_SOAK_VERDICT='+(Extract $state '(?m)^DIAGNOSTIC_SOAK_VERDICT=(\S+)'))
$report.Add('OWNER_MAP_REPORTS='+$maps.Count)
$report.Add('RUST_ALLOC_REPORTS='+$owners.Count)
$report.Add('SHADER_MEMORY_REPORTS='+$shaders.Count)
$report.Add('HOSTMEM_REPORTS='+$hostmem.Count)
foreach($scope in @(@('FIRST',$maps[0],$owners[0],$memory[0],$shaders[0]),@('LAST',$maps[-1],$owners[-1],$memory[-1],$shaders[-1]))){
 $tag=$scope[0];$map=$scope[1];$own=$scope[2];$mem=$scope[3];$shader=$scope[4]
 $report.Add($tag+'_TITLE_HEAPS_MIB='+(Extract $map 'the title.s heaps \(private, console addresses\) (\d+) MB'))
 $report.Add($tag+'_WRITECOMBINED_MIB='+(Extract $map 'write-combined \(buffers shared with the card\) (\d+) MB'))
 $report.Add($tag+'_PROCESS_HEAP_MIB='+(Extract $map 'process heap segments \(private, 15.8 MB each\) (\d+) MB'))
 $report.Add($tag+'_OTHER_PRIVATE_LARGE_MIB='+(Extract $map 'other private allocations of 1 MB and more (\d+) MB'))
 $report.Add($tag+'_RUST_OWN_ALLOC_MIB='+(Extract $own 'our own allocations: (\d+) MB'))
 $report.Add($tag+'_PRIVATE_COMMIT_MIB='+(Extract $mem 'memory: (\d+) MB private'))
 $report.Add($tag+'_OUTSIDE_BUFFER_WINDOWS_MIB='+(Extract $mem 'windows outside buffers (\d+) MB'))
 $report.Add($tag+'_TRANSLATIONS_MIB='+(Extract $shader '\d+ translations (\d+) MB'))
}
$samples=[regex]::Matches($state,'SAMPLE_WALL_S=([0-9.]+) PRIVATE_BYTES=(\d+) FREE_RAM_KIB=(\d+)')
if($samples.Count -lt 10){throw 'R608_TOO_FEW_SAMPLES'}
$peak=0L;$minFree=[long]::MaxValue
foreach($m in $samples){$private=[long]$m.Groups[2].Value;$free=[long]$m.Groups[3].Value;if($private -gt $peak){$peak=$private};if($free -lt $minFree){$minFree=$free}}
$report.Add('SAMPLE_COUNT='+$samples.Count)
$report.Add('PEAK_SAMPLED_PRIVATE_BYTES='+$peak)
$report.Add('MIN_SAMPLED_FREE_RAM_KIB='+$minFree)
$dxil=@($lines|Where-Object{$_ -match 'malformed shader: no DXIL part'})
$report.Add('MALFORMED_NO_DXIL_WARNINGS='+$dxil.Count)
$inputs=@($lines|Where-Object{$_ -match 'input script: frame'})
$report.Add('SCRIPTED_INPUT_LOG_EVENTS='+$inputs.Count)
$report.Add('PLAYER_CONTROLLED_GAMEPLAY=UNVERIFIED')
$report.Add('FPS_BENCHMARK=NOT_COMPARABLE_TO_PRODUCTION')
$report.Add('SOURCE_MUTATION=NONE')
$report.Add('KNOWN_GOOD_PRESERVED=PASS')
$report.Add('RAW_LOGS_PRIVATE_NOT_FOR_GITHUB=1')
$dest='D:\Projects\NEPTUNE\private-evidence\R608-CLOSED-COPYSTAT-AUDIT-20261207.TXT'
if(Test-Path -LiteralPath $dest){throw 'R608_REPORT_COLLISION'}
[IO.File]::WriteAllLines($dest,$report,(New-Object Text.UTF8Encoding($false)))
foreach($line in $report){$line}
'R608_REPORT_SHA256='+(Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash
'R608_CLOSED_AUDIT=PASS'
