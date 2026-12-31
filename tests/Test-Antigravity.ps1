#requires -Version 5.1
# Offline regression tests. Real board, MCP config and parser; simulated agy streams only.
param([string]$Base=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$engine=(Resolve-Path -LiteralPath (Join-Path $Base 'engine')).Path
$vendor='antigravity'
foreach($part in 'Store','Antigravity','Workers','Desktop','Dispatch','Board','Relay83','Editing','Handoff','Telemetry','Pane'){
 . (Join-Path $engine ($part+'.ps1'))
}
$toolDefs=Get-Json81 (Join-Path $engine 'tools.json')
$utf=[Text.UTF8Encoding]::new($false)
$testCount=0
$lease=$null
$nativeMode=$false
$WebTerminal=$true
$instructions=Get-AgyGuide841

# No external binary is launched. Capture the Windows arguments and UTF-8 input separately.
function Start-Process($FilePath,$ArgumentList,$WorkingDirectory,$ErrorAction){
 $script:opened=@{exe=$FilePath;args=$ArgumentList;cwd=$WorkingDirectory}
}
function Start-Process81($File,$Arguments,$Cwd){
 $script:argv=$Arguments
 $inner=[IO.MemoryStream]::new()
 $script:stream=$inner
 $writer=[IO.StreamWriter]::new($inner,$utf)
 $output=[IO.MemoryStream]::new($utf.GetBytes($emit))
 $stderr=[IO.MemoryStream]::new($utf.GetBytes([string]$emitErr))
 $p=[pscustomobject]@{StandardInput=$writer;StandardOutput=[IO.StreamReader]::new($output,$utf);StandardError=[IO.StreamReader]::new($stderr,$utf);ExitCode=0;HasExited=$true}
 $p|Add-Member ScriptMethod Dispose {$this.StandardOutput.Dispose();$this.StandardError.Dispose()}
 return $p
}
function Expect($Success,$Why){if(!$Success){throw $Why};$script:testCount++}
function Check-Completed {
 for($i=0;$i -lt 10 -and $jobs.Count;$i++){Update-Calls81}
 Expect ($jobs.Count -eq 0) 'Job remains'
}
function Set-Emitted($Id,$Status,$Response,$Location=$project){
 $script:emit=(ConvertTo-Text81 @{event='init';conversation_id=$Id;init=@{cwd=$Location}})+[Environment]::NewLine+(ConvertTo-Text81 @{event='step_update';step_update=@{conversation_id=$Id;state='DONE';step_type='tool';tool_info=@{output='private'}}})+[Environment]::NewLine+(ConvertTo-Text81 @{event='result';result=@{conversation_id=$Id;status=$Status;response=$Response;usage=@{total_tokens=40}}})
}
$sandbox=Join-Path ([IO.Path]::GetTempPath()) ('pm-agy-'+(New-Id81))
$null=New-Item -ItemType Directory -Path $sandbox
try{
 $root=Join-Path $sandbox 'workspace'
 $home81=Join-Path $sandbox 'data'
 $work=Join-Path $root 'manager'
 $project=Join-Path $root 'DemoShop'
 $cli=Join-Path $sandbox 'agy.exe'
 $psExe=Join-Path $sandbox 'powershell.exe'
 New-Directory81 $work
 New-Directory81 $project
 Save-Text81 (Join-Path $project 'AGENTS.md') 'demo project rule'
 Save-Text81 (Join-Path $project 'GEMINI.md') 'demo extra rule'
 Initialize-Board81
 Initialize-Desktop834
 Expect ($taskDir -eq (Join-Path $root 'manager-task/Antigravity')) 'isolated manager files'
 Expect ($b.desktopMode834 -eq 'manual') 'interactive-only resume'

 $nativeDir=Join-Path $run 'native'
 New-Directory81 $nativeDir
 $nativeArgs=@(Get-Launch82 $nativeDir)
 $options=ConvertFrom-Json $nativeArgs[([array]::IndexOf($nativeArgs,'--settings')+1)]
 Expect ($options.permissions.ask -contains 'mcp(*)' -and !$options.permissions.allow.Count) 'native MCP review'
 Expect ($options.permissions.deny.Count -eq 4 -and $options.toolPermission -eq 'request-review') 'native restrictions'
 $config=Get-Json81 (Join-Path $nativeDir 'agy/.agents/mcp_config.json')
 $name=Get-AgyServerName841 $nativeDir
 Expect ($name -cmatch '^pixel[0-9a-f]{12}$' -and $config.mcpServers.$name.args -contains '-Antigravity') 'MCP route'
 Close-AgyBox841 $nativeDir
 Expect (![IO.Directory]::Exists((Join-Path $nativeDir 'agy'))) 'native adapter cleanup'

 $sid=[guid]::NewGuid().ToString()
 $wid=[guid]::NewGuid().ToString()
 $other=[guid]::NewGuid().ToString()

 $turn=[pscustomobject]@{text='測試 JSON {"提問"}';notice=$false}
 Set-Emitted $sid SUCCESS '經理回覆' $work
 Start-Call81 $null $turn
 $temporaryMcp=Join-Path $jobs.manager.box 'agy'
 $envelope=ConvertFrom-Json ($utf.GetString($stream.ToArray()))
 Expect ($envelope.event -eq 'user' -and $envelope.message.content.EndsWith($turn.text)) 'Incorrect prompt'
 Expect ('--no-server' -in $argv -and '--add-dir' -in $argv -and '--input-format' -in $argv -and '--output-format' -in $argv -and '-p' -notin $argv -and !($argv -match 'skip-permissions|yolo|auto')) 'Incorrect headless argv'
 $settings=ConvertFrom-Json $argv[([array]::IndexOf($argv,'--settings')+1)]
 Expect ($settings.permissions.allow.Count -eq 21 -and !($settings.permissions.allow -match 'edit_file|claim_files')) 'Unexpected tools'
 Check-Completed
 Expect (![IO.Directory]::Exists($temporaryMcp) -and $messages[-1].text -ceq '經理回覆' -and $managerId -eq $sid -and $b.managerTokens -eq 40) 'manager result'

 $request=[pscustomobject]@{tickets=@([pscustomobject]@{project='DemoShop';title='Test';details='Ask first.';edit=$false})}
 $batch=Start-Batch81 $request
 $job=Get-Card81 $batch.jobs[0].id
 Expect ($job.rules.Count -eq 2 -and $job.cwd -eq $project) 'project rules and cwd'

 Set-Emitted $wid SUCCESS ("## 待確認"+[Environment]::NewLine+'### 問題'+[Environment]::NewLine+'A 或 B？')
 Start-Call81 $job $null
 $settings=ConvertFrom-Json $argv[([array]::IndexOf($argv,'--settings')+1)]
 Expect ($settings.permissions.allow.Count -eq 0 -and $settings.permissions.deny.Count -eq 5 -and $settings.agentMode -eq 'plan') 'unsafe worker'
 Expect ('--add-dir' -notin $argv -and '--conversation' -notin $argv -and '--no-server' -in $argv) 'wrong worker args'
 Check-Completed
 Expect ($job.thread -eq $wid -and $job.state -eq 'ask' -and $job.question -eq 'A 或 B？') 'invalid ask'
 try{Send-Again81 $job 'guess'}catch{$waited=($_.Exception.Message -match '代答')}
 Expect ($waited -and $job.state -eq 'ask') 'must wait for user reply'
 $null=Invoke-Board81 ([pscustomobject]@{op='reply';id=$job.id;key=Get-Key81 $job;value='選 B'})
 $null=Invoke-ManagerTool81 'dispatch_read_reply' ([pscustomobject]@{id=$job.id;reply_id=$job.reply.id}) $false
 Send-Again81 $job 'check B'
 Set-Emitted $wid SUCCESS ('## 待驗收'+[Environment]::NewLine+'### 證據'+[Environment]::NewLine+'ok')
 Start-Call81 $job $null
 Expect ($argv[([array]::IndexOf($argv,'--conversation')+1)] -ceq $wid) 'resume id missing'
 Check-Completed
 Expect ($job.state -eq 'review' -and $job.evidence -eq 'ok' -and $job.tokens -eq 80) 'invalid resumed review'
 $null=Open-Chat81 $job
 Expect ($opened.exe -eq $cli -and $opened.cwd -eq $project -and $opened.args.Contains('\"deny\"') -and $opened.args.Contains($wid) -and !$opened.args.Contains('--desktop')) 'manual CLI resume escaping'
 Expect (!(Test-BoardDelete834 $job 'full')) 'no unsupported history deletion'
 Set-Emitted $wid SUCCESS '## 待驗收'
 $emitErr='Tool denied by permissions. PRIVATE-WARNING'
 Start-Call81 $job $null
 Check-Completed
 Expect ($job.state -eq 'blocked' -and $job.lastError -notmatch 'PRIVATE-WARNING') 'unsafe stderr'
 $emitErr=''
 Set-Emitted $other SUCCESS '## 待驗收'
 Start-Call81 $job $null
 Check-Completed
 Expect ($job.state -eq 'blocked' -and $job.thread -eq $wid) 'wrong id resumed'
 Set-Emitted $wid ERROR '## 待驗收'
 Start-Call81 $job $null
 Check-Completed
 Expect ($job.state -eq 'blocked') 'not rejecting failed status'
 $job.edit=$true
 try{Start-Call81 $job $null}catch{$editRejected=($_.Exception.Message -match '唯讀')}
 Expect ($editRejected -and !$jobs.Count) 'edit bypass'
 $request.tickets[0].edit=$true
 try{Start-Batch81 $request}catch{$rejected=($_.Exception.Message -match '修改票')}
 Expect ($rejected -and $b.tasks.Count -eq 1) 'reject edit during dispatch'
 $r=Get-AgyHeadless841 manager $nativeDir 'new' $false
 Expect (((ConvertFrom-Json $r[1]).permissions.allow -join ',') -ceq "mcp($name/dispatch_relay)") 'unsafe relay tools'
 $models=@(ConvertFrom-AgyModels841 ('gemini-one-xhigh       Test'+[Environment]::NewLine+'gemini-one-low      Test'+[Environment]::NewLine+'gemini-pro-orchestrator       Orch'))
 Expect ($models.Count -eq 3 -and $models[0].efforts.Count -eq 2 -and !$models[2].efforts.Count) 'model parser'
 "PASS $testCount Antigravity manager/worker assertions"
}finally{
 if($lease){$lease.Dispose()}
 if([IO.Directory]::Exists($sandbox)){[IO.Directory]::Delete($sandbox,$true)}
}
