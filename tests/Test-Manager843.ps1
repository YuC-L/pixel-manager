#requires -Version 5.1
# Offline. Temporary synthetic manager history only. No CLI or model calls.
param([string]$Base=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$engine=(Resolve-Path (Join-Path $Base 'engine')).Path
$utf=[Text.UTF8Encoding]::new($false)
foreach($part in 'Store','Dispatch','Workers','Editing','Desktop','Board','Pane','Telemetry','Handoff','Relay83'){. (Join-Path $engine "$part.ps1")}
$psExe=if($PSVersionTable.PSEdition -eq 'Desktop'){Join-Path $PSHOME 'powershell.exe'}elseif($IsWindows){Join-Path $PSHOME 'pwsh.exe'}else{Join-Path $PSHOME 'pwsh'}
$script:trials=0
function Expect843($ok,$description){
 if(!$ok){throw "FAIL $description"}
 $script:trials++
}
function Current843 {
 $script:meterCache82=$null
 $script:logCache82=$null
 Get-Meter82
}
function Screen843($value,[bool]$hold=$false) {
 Update-Input843 ([pscustomobject]@{screen843=$value;page843=$tty.page;hold843=$hold;preview843=$hold})
}
function Hook843($eventName){
 $p=Start-Process81 $psExe @('-NoProfile','-NonInteractive','-File',(Join-Path $engine 'ClaudeStatus.ps1'),'-Box',$nativeDir,'-Signal843') $work
 Write-Input81 $p (ConvertTo-Text81 @{session_id=$sid;hook_event_name=$eventName})
 $p.StandardInput.Close()
 return $p
}
$box=Join-Path ([IO.Path]::GetTempPath()) ('pm843-'+(New-Id81))
$before=$env:CODEX_HOME;$beforeClaude=$env:CLAUDE_CONFIG_DIR
$null=New-Item -ItemType Directory -Path $box -ErrorAction Stop
$hookProcess=$null
try{
 $work=Join-Path $box 'manager';$taskDir=Join-Path $box 'tasks';$nativeDir=Join-Path $box 'native'
 $env:CODEX_HOME=Join-Path $box 'codex';$env:CLAUDE_CONFIG_DIR=Join-Path $box 'claude'
 $sid=[guid]::NewGuid().ToString();$nativeMode=$true;$WebTerminal=$true;$vendor='codex'
 $tty=@{waiting=$false;ended=$false;page=(New-Id81);n=1L}
 $b=[pscustomobject]@{round=1;models=[pscustomobject]@{manager=$null};tasks=@();plans=@();teamNote=''}
 $pendingTurns=@();$pendingNotices=@{};$messages=@();$script:clock=0
 $sdir=Join-Path (Join-Path $env:CODEX_HOME 'sessions') ([datetime]::Now.ToString('yyyy/MM/dd',[CultureInfo]::InvariantCulture))
 $cdir=Join-Path (Join-Path $env:CLAUDE_CONFIG_DIR 'projects') test
 foreach($dir in $work,$taskDir,$nativeDir,$sdir,$cdir){New-Directory81 $dir}
 Write-Meter82 $nativeDir @{sid=$sid}
 $f=Join-Path $sdir "rollout-test-$sid.jsonl"
 $head=ConvertTo-Text81 @{type='session_meta';payload=@{id=$sid;cwd=$work}}
 $start=ConvertTo-Text81 @{type='event_msg';payload=@{type='task_started'}}
 $lines=@($head,$start)
 [IO.File]::WriteAllLines($f,[string[]]$lines,$utf)
 Screen843 ready
 Expect843 ((Current843).busy) 'Codex busy turn'
 Expect843 ((Current843).busyReason843 -eq '經理狀態待同步') 'empty prompt plus unfinished turn must remain locked'
 $a=ConvertTo-Text81 @{type='event_msg';payload=@{type='turn_started';turn_id='new'}}
 $z=ConvertTo-Text81 @{type='event_msg';payload=@{type='turn_completed';turn_id='old'}}
 [IO.File]::WriteAllLines($f,[string[]]@($head,$a,$z),$utf)
 Expect843 ((Current843).busy) 'late completion cannot unlock another turn'
 $z=ConvertTo-Text81 @{type='event_msg';payload=@{type='task_completed';turn_id='new'}}
 [IO.File]::WriteAllLines($f,[string[]]@($head,$a,$z),$utf)
 Expect843 (!(Current843).busy) 'matching task completed'

 # Exercise normal caching. A still-open writer may append the completion
 # without advancing LastWriteTimeUtc. The size change must invalidate it.
 [IO.File]::WriteAllLines($f,[string[]]@($head,$a),$utf)
 $savedTime=[IO.File]::GetLastWriteTimeUtc($f)
 Expect843 ((Current843).busy) 'cached start'
 [IO.File]::AppendAllText($f,$z+[Environment]::NewLine,$utf)
 [IO.File]::SetLastWriteTimeUtc($f,$savedTime)
 $script:logCache82.at=0
 Screen843 ready
 Expect843 (!(Get-Meter82).busy) 'same write tick plus appended completion'
 foreach($name846 in 'task_failed','task_aborted','turn_failed','turn_aborted','turn_complete','turn_completed'){
  $done846=ConvertTo-Text81 @{type='event_msg';payload=@{type=$name846;turn_id='new'}}
  [IO.File]::WriteAllLines($f,[string[]]@($head,$a,$done846),$utf)
  Expect843 (!(Current843).busy) "matched $name846"
 }
 # An in-progress turn can fall outside the bounded log tail during a
 # long tool call. Truncation, a missing file or a partial write is not a stop.
 [IO.File]::WriteAllLines($f,[string[]]@($head,$a),$utf)
 Expect843 ((Current843).busy) 'long turn established'
 [IO.File]::AppendAllText($f,('x'*280000),$utf)
 $script:logCache82.at=0;Screen843 ready
 Expect843 ((Get-Meter82).busy) 'partial long line retains busy'
 [IO.File]::AppendAllText($f,[Environment]::NewLine+'{}'+[Environment]::NewLine,$utf)
 $script:logCache82.at=0;Screen843 ready
 Expect843 ((Get-Meter82).busy) 'start outside tail retains busy'
 [IO.File]::Move($f,$f+'.tmp')
 $script:logCache82.at=0;Screen843 ready
 Expect843 ((Get-Meter82).busy) 'brief loss of transcript retains busy'
 [IO.File]::Move($f+'.tmp',$f)
 [IO.File]::AppendAllText($f,$z+[Environment]::NewLine,$utf)
 $script:logCache82.at=0;Screen843 ready
 Expect843 (!(Get-Meter82).busy) 'matched end after temporary read failure'
 # Valid completion following a nonnumeric telemetry field used to be lost.
 $bad=ConvertTo-Text81 @{type='event_msg';payload=@{type='token_count';info=@{total_token_usage=@{total_tokens='n/a'}}}}
 [IO.File]::WriteAllLines($f,[string[]]@($head,$a,$bad,$z),$utf)
 Expect843 (!(Current843).busy) 'usage parse failure must not hide the next completion'
 function EndScreen846 {
  Update-Input843 @{page843=$tty.page;screen843='ready';ended846=$true}
 }
 $answer846=ConvertTo-Text81 @{type='response_item';payload=@{type='message';role='assistant';phase='final_answer';content='Done'}}
 $comment846=$answer846.Replace('final_answer','commentary')
 [IO.File]::WriteAllLines($f,[string[]]@($head,$a,$comment846),$utf)
 EndScreen846
 Expect843 ((Current843).busy) 'commentary plus a footer is not a final answer'
 [IO.File]::WriteAllLines($f,[string[]]@($head,$a,$answer846),$utf)
 Screen843 ready
 Expect843 ((Current843).busy) 'final answer alone is not a completed terminal'
 Update-Input843 @{page843='other';screen843='ready';ended846=$true}
 Expect843 (!$input843.ended846) 'ignore a different terminal page'
 EndScreen846
 Expect843 ((Current843).busy) 'first observation remains locked'
 Start-Sleep -Milliseconds 920
 Expect843 ((Current843).busy) 'time alone does not resolve a turn'
 EndScreen846
 $m=Current843
 Expect843 (!$m.busy -and $m.activityPreview -match '最後答覆') 'stable final answer and empty completed terminal'
 $null=New-Preview82
 Expect843 (!$preview82.busy) 'handoff uses reconciled meter'
 $busyFile=Join-Path $nativeDir 'active.req'
 Save-Text81 $busyFile 'test'
 Expect843 ((Current843).busy) 'active board call takes precedence'
 [IO.File]::Delete($busyFile)
 EndScreen846
 Expect843 ((Current843).busy) 'need new observations after board call'
 # Never reuse an older answer to close a new request or tool operation.
 foreach($later846 in 'user_message','exec_command_begin','mcp_tool_call_begin','exec_approval_request'){
  $evt846=ConvertTo-Text81 @{type='event_msg';payload=@{type=$later846;turn_id='new'}}
  [IO.File]::WriteAllLines($f,[string[]]@($head,$a,$answer846,$evt846),$utf)
  EndScreen846
  $failure846=Current843
  Expect843 ($failure846.busy -and !$logCache82.final846) "invalidate stale answer for $later846"
 }
 foreach($state846 in 'draft','working','permission','blocked'){
  Screen843 $state846
  Expect843 ((Current843).busy) "terminal $state846 takes precedence"
 }
 $call846=ConvertTo-Text81 @{type='response_item';payload=@{type='function_call';name='demo'}}
 [IO.File]::WriteAllLines($f,[string[]]@($head,$a,$answer846,$call846),$utf)
 EndScreen846
 Expect843 ((Current843).busyReason843 -match '工具') 'later call invalidates final phase'
 [IO.File]::WriteAllLines($f,[string[]]@($head,$a,$answer846,$start),$utf)
 EndScreen846
 Expect843 ((Current843).busy) 'next turn invalidates completed evidence'
 Screen843 ready

 $lines+=ConvertTo-Text81 @{type='event_msg';payload=@{type='token_count';info=@{total_token_usage=@{total_tokens=12345}}}}
 $lines+=ConvertTo-Text81 @{type='event_msg';payload=@{type='task_complete';last_agent_message=('x'*89000)}}
 [IO.File]::WriteAllLines($f,[string[]]$lines,$utf)
 $m=Current843
 Expect843 (!$m.busy -and $m.total843 -eq 12345) 'long completion does not leave a false busy indicator'
 # Both 256-KiB reads may split a UTF-8 sequence.
 $filler=ConvertTo-Text81 @{type='ignore';value=('測'*101000)}
 $long=@($head,$filler)+$lines[1..3]
 [IO.File]::WriteAllLines($f,[string[]]$long,$utf)
 $m=Current843
 Expect843 (!$m.busy -and $m.total843 -eq 12345) 'split UTF-8 during bounded history read'
 $lines+=@($start,(ConvertTo-Text81 @{type='event_msg';payload=@{type='turn_aborted'}}))
 [IO.File]::WriteAllLines($f,[string[]]$lines,$utf)
 Expect843 (!(Current843).busy) 'aborted turn'
 Screen843 draft;Expect843 ((Current843).busyReason843 -match '輸入') 'pending draft'
 Screen843 permission;Expect843 ((Current843).busyReason843 -match '權限') 'permission prompt'
 Screen843 ready $true
 $preview=New-Preview82
 Expect843 ($preview.revision843 -ceq (Current843).revision843 -and !$preview.busy) 'idle preview'
 $lines+=ConvertTo-Text81 @{type='response_item';payload=@{type='message';role='assistant';content='fresh'}}
 [IO.File]::WriteAllLines($f,[string[]]$lines,$utf)
 Expect843 ($preview.revision843 -cne (Current843).revision843) 'changed excerpt invalidates confirmation'
 $denied=$false
 try{$null=Complete-Transfer82 @{ticket=$preview.ticket;op='handoffStart';confirm=$true;idle=$true}}catch{$denied=$_.Exception.Message -match '摘錄'}
 Expect843 ($denied -and !$relay83) 'cannot submit changed preview'
 $vendor='claude'
 $cliArgs=@(Get-Launch82 $nativeDir)
 $settings=Get-Json81 (Join-Path $nativeDir settings82.json)
 Expect843 ($cliArgs -contains '--settings' -and $settings.hooks.Stop[0].hooks[0].asyncRewake -and !$settings.hooks.PermissionRequest[0].hooks[0].asyncRewake) 'scoped hooks'
 $cfile=Join-Path $cdir "$sid.jsonl"
 $user=ConvertTo-Text81 @{sessionId=$sid;cwd=$work;type='user';message=@{role='user';content='test'}}
 $tool=ConvertTo-Text81 @{sessionId=$sid;cwd=$work;type='assistant';message=@{role='assistant';stop_reason='tool_use';content=@(@{type='tool_use'})}}
 $response=ConvertTo-Text81 @{sessionId=$sid;cwd=$work;type='assistant';message=@{role='assistant';stop_reason='end_turn';content='ready'}}
 Save-Text81 $cfile $user
 Expect843 ((Current843).busy) 'Claude awaiting response'
 Save-Text81 $cfile $tool
 Expect843 ((Current843).busyReason843 -match '工具') 'Claude tool'
 Save-Text81 $cfile $response
 Expect843 (!(Current843).busy) 'Claude idle'
 $signal846=@{sid=$sid;at=(Get-Time81)-5000;stage='turn';token=(New-Id81)}
 Write-Meter82 $nativeDir $signal846 signal843.json
 Save-Text81 $cfile (ConvertTo-Text81 @{sessionId=$sid;cwd=$work;type='assistant';timestamp=[datetime]::UtcNow.ToString('o');message=@{role='assistant';stop_reason='end_turn';content='test'}})
 EndScreen846
 Expect843 ((Current843).busy) 'Claude final plus only one observation'
 Start-Sleep -Milliseconds 920
 EndScreen846
 Expect843 (!(Current843).busy) 'Claude end_turn plus completed prompt supersedes stale turn hook'
 $signal846.at=Get-Time81
 Write-Meter82 $nativeDir $signal846 signal843.json
 Expect843 ((Current843).busy) 'Claude newer prompt remains busy'
 Save-Text81 $cfile $response
 Screen843 ready
 $hookProcess=Hook843 'PermissionRequest'
 Expect843 ($hookProcess.WaitForExit(12000) -and $hookProcess.ExitCode -eq 0) 'permission observer'
 $hookProcess.Dispose();$hookProcess=$null
 Expect843 ((Current843).busyReason843 -match '權限') 'permission hooks have no decision'
 $hookProcess=Hook843 'Stop'
 $timer=[Diagnostics.Stopwatch]::StartNew()
 do{
  $sig=Read-Signal843
  if($sig.stage -eq 'stop'){break}
  Start-Sleep -Milliseconds 80
 }while($timer.Elapsed.TotalSeconds -lt 10)
 Expect843 ($sig.stage -eq 'stop') 'stop observer online'
 $b.tasks=@([pscustomobject]@{state='working';archived=$false;id='T01'})
 Screen843 ready
 $null=Current843
 $wakePath=Join-Path $nativeDir 'wake843.json'
 Expect843 ((Get-Json81 $wakePath).watch -and !(Get-Json81 $wakePath).wake) 'watch active worker without model wake'
 New-Turn81 '以下原卡已有回報 T01。' $true
 Screen843 draft;$null=Current843
 $watch843.seen=(Get-Time81)-3000
 Start-Sleep -Milliseconds 2050
 $m=Current843
 Expect843 ($m.inbox843 -match 'T01' -and !(Get-Json81 $wakePath).wake) 'guard draft and summarize pending source'
 Screen843 ready $true;$null=Current843
 Expect843 (!(Get-Json81 $wakePath).wake) 'modal does not wake'
 Screen843 ready;$relay83=@{active=$true};$null=Current843
 Expect843 (!(Get-Json81 $wakePath).wake) 'relay does not wake'
 $relay83=$null;$m=Current843
 Expect843 ($m.delivery843 -eq 'sent' -and $m.busy) 'one notice per group'
 Expect843 ($hookProcess.WaitForExit(6000) -and $hookProcess.ExitCode -eq 2 -and $hookProcess.StandardError.ReadToEnd() -match 'dispatch_list') 'bounded official async reminder'
 $hookProcess.Dispose();$hookProcess=$null
 $next=@{sid=$sid;token=New-Id81;stage='stop';at=(Get-Time81)-3500}
 Write-Meter82 $nativeDir $next signal843.json
 Screen843 ready;$m=Current843
 Expect843 ($m.delivery843 -eq 'manual' -and !(Get-Json81 $wakePath).wake -and $watch843.count -eq 1) 'no repeated wake if manager ignores alert'
 $pendingTurns=@()
 New-Turn81 '右欄回覆 T02' $true
 $watch843.count=6
 $m=Current843
 Expect843 ($m.delivery843 -eq 'manual' -and !(Get-Json81 $wakePath).wake) 'per-turn cap'
 $vendor='antigravity'
 Expect843 (!(Read-Signal843)) 'no integration on unrelated provider'
 Write-Host "PASS $trials manager checks"
}finally{
 if($hookProcess){if(!$hookProcess.HasExited){$hookProcess.Kill()};$hookProcess.Dispose()}
 $env:CODEX_HOME=$before;$env:CLAUDE_CONFIG_DIR=$beforeClaude
 Remove-Item -LiteralPath $box -Recurse -Force
}
