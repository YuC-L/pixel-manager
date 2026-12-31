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
