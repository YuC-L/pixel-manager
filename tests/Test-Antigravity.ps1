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

# Use the current PowerShell executable for MCP. Simulate only the model CLI.
$realStart842=${function:Start-Process81}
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

 # The production coordinator and permission paths operate on temporary real files.
 function Rejected842([scriptblock]$Action,[string]$Expected){
  $why=''
  try{$null=& $Action}catch{$why=$_.Exception.Message}
  Expect ($why -match $Expected) "Expected $Expected, got '$why'"
 }
 function Preview842($Paths){
  $request842=[pscustomobject]@{tickets=@([pscustomobject]@{project='DemoShop';title='Update';details='Update selected local files only.';edit=$true;files=$Paths})}
  $resp=Invoke-ManagerTool81 dispatch_tickets $request842 $false
  Expect ($resp.status -eq 'preview') 'missing approval'
  $b.plans|Where-Object id -eq $resp.plan_id
 }
 function Approve842($Plan){
  $null=Invoke-Board81 @{op='decide';id=$Plan.id;key=$Plan.key;action='approve'}
  $out=Invoke-ManagerTool81 dispatch_launch_plan @{plan_id=$Plan.id} $false
  Get-Card81 $out.jobs[0].id
 }
 function Begin842($Ticket,$Evidence){
  $id842=if($Ticket.thread){$Ticket.thread}else{[guid]::NewGuid().ToString()}
  Set-Emitted $id842 SUCCESS "## 待驗收`n### 摘要`n完成`n### 證據`n$Evidence"
  Start-Call81 $Ticket $null
 }
 function Mail842($Ticket,$Method,$Arguments,[switch]$Failure){
  $context=$jobs[$Ticket.id]
  $prefix=Join-Path $context.box (New-Id81)
  Save-Text81 "$prefix.req" (ConvertTo-Text81 @{name=$Method;arguments=$Arguments})
  Process-Inbox81 $context
  $reply=Get-Json81 "$prefix.out"
  Expect ($reply.failed -eq [bool]$Failure) "$Method $($reply.text)"
 }
 function Accept842($Ticket,$Reason=''){
  $null=Invoke-ManagerTool81 dispatch_update @{id=$Ticket.id;rev=$Ticket.rev;state='done';progress='ok';evidence='read actual file';review_reason=$Reason} $false
 }
 $job.edit=$true
 Rejected842 {Start-Call81 $job $null} '核准'
 $job.edit=$false
 $request.tickets[0].edit='false'
 Rejected842 {Start-Batch81 $request} '布林'
 $request.tickets[0].edit=$true
 Rejected842 {Start-Batch81 $request} 'files'
 $request.tickets[0]|Add-Member NoteProperty repo 'src'
 $dir=Join-Path $project 'src'
 New-Directory81 $dir
 Rejected842 {Start-Batch81 $request} '根目錄'
 $file=Join-Path $dir '例子.py'
 Save-Text81 $file "cost = 10`r`n"
 $rule=Join-Path $dir 'GEMINI.md'
 Save-Text81 $rule 'check local rules'
 foreach($skip in '../out.txt','src/.env','GEMINI.md','x.dll','a.key','src/a.token','src','missing/a.txt','src/./x','src/FILE~1.py'){
  Rejected842 {Preview842 @($skip)} '路徑|規範|目錄|檔名'
 }
 Rejected842 {Preview842 @('a.txt','A.txt')} '重複'
 Rejected842 {Preview842 @(1..33|ForEach-Object {"$_.txt"})} '32'
 $paths=@('src\例子.py','note.txt')
 $cancelled=Preview842 $paths
 Expect ($cancelled.tickets[0].files[0] -ceq 'src/例子.py' -and $b.tasks.Count -eq 1) 'preview exact files'
 Rejected842 {Invoke-ManagerTool81 dispatch_launch_plan @{plan_id=$cancelled.id} $false} '核准'
 Rejected842 {Invoke-Board81 @{op='decide';id=$cancelled.id;key='bad';action='approve'}} '預覽'
 $null=Invoke-Board81 @{op='decide';id=$cancelled.id;key=$cancelled.key;action='cancel'}
 Rejected842 {Invoke-ManagerTool81 dispatch_launch_plan @{plan_id=$cancelled.id} $false} '核准'
 Expect ($b.tasks.Count -eq 1 -and [IO.File]::ReadAllText($file) -match '10') 'unapproved edits'
 $stale=Preview842 $paths
 Save-Text81 $rule 'new rule'
 Rejected842 {Approve842 $stale} '規範'
 $plan=Preview842 $paths
 $ticket=Approve842 $plan
 Rejected842 {Invoke-ManagerTool81 dispatch_launch_plan @{plan_id=$plan.id} $false} '核准'
 $alt=Approve842 (Preview842 @('src/例子.py'))
 Begin842 $ticket 'src/例子.py, note.txt'
 $adapter=$jobs[$ticket.id].box
 $server=Get-AgyServerName841 $adapter
 $cfg=Get-Json81 (Join-Path $adapter 'agy/.agents/mcp_config.json')
 $perm=(ConvertFrom-Json $argv[([array]::IndexOf($argv,'--settings')+1)]).permissions
 Expect ($cfg.mcpServers.$server.args -contains 'edit' -and ![IO.File]::Exists((Join-Path $adapter 'agy/AGENTS.md'))) 'wrong edit role'
 Expect ($perm.allow.Count -eq 2 -and $perm.allow -ccontains "mcp($server/dispatch_claim_files)" -and $perm.allow -ccontains "mcp($server/dispatch_edit_file)") 'excess MCP permissions'
 Expect ('write_file(*)' -in $perm.deny -and 'command(*)' -in $perm.deny -and 'execute_url(*)' -in $perm.deny -and 'read_url(*)' -in $perm.deny -and @($argv|Where-Object {$_ -eq '--no-server'}).Count -eq 1) 'direct edit or shell'
 $prompt842=(ConvertFrom-Json ($utf.GetString($stream.ToArray()))).message.content
 Expect ($prompt842 -match 'src/例子.py' -and $prompt842 -match 'note.txt' -and $prompt842 -notmatch '不可呼叫 MCP') 'edit instruction'
 $claim='dispatch_claim_files';$write='dispatch_edit_file'
 $edit=@{path='src/例子.py';old_text='10';new_text='11'}
 Rejected842 {Invoke-Edit81 $ticket $write $edit} '登記'
 Rejected842 {Invoke-Edit81 $ticket $claim @{files=@('other.py')}} '核准'
 Mail842 $ticket $claim @{files=$paths}
 Rejected842 {Invoke-Edit81 $ticket $write @{path='src/例子.py';old_text='bad';new_text='ok'}} '原文'
 Rejected842 {Invoke-Edit81 $ticket $write @{path='src/例子.py';old_text='10';new_text='10'}} '相同'
 Mail842 $ticket $write $edit
 Mail842 $ticket $write @{path='src/例子.py';old_text='11';new_text='12'}
 Mail842 $ticket $write @{path='note.txt';old_text='';new_text='中文'}
 Mail842 $ticket $claim @{files=@()}
 Expect ($ticket.claims.Count -eq 2) 'changed file released early'
 $alt.state='working'
 Rejected842 {Invoke-Edit81 $alt $claim @{files=@('src/例子.py')}} '衝突|變更'
 $alt.state='cancelled'
 Check-Completed
 Expect ($ticket.state -eq 'review' -and $ticket.changes.Count -eq 3 -and $ticket.evidence -match 'SHA-256' -and ![IO.Directory]::Exists((Join-Path $adapter 'agy'))) "delivery error $($ticket.lastError)"
 Expect ([IO.File]::ReadAllText($file) -ceq "cost = 12`r`n" -and [IO.File]::ReadAllText((Join-Path $project 'note.txt')) -ceq '中文') 'wrong bytes'
 Save-Board81
 $script:b=Get-Json81 $db
 $ticket=Get-Card81 $ticket.id
 $report=Get-Report81 $ticket
 Expect ($report.changes[0].after.Length -eq 64 -and $report.changes[1].before -ceq $report.changes[0].after) 'multiple edit receipts'
 Rejected842 {Accept842 $ticket} '免審'
 Rejected842 {Accept842 $ticket '   '} '免審'
 Save-Text81 $file 'external edit'
 Rejected842 {Start-Review81 @($ticket) 'Verify' 0} '變更'
 Rejected842 {Accept842 $ticket 'low risk'} '變更'
 Save-Text81 $file "cost = 12`r`n"
 $check=Start-Review81 @($ticket) 'Verify' 0
 $qa842=Get-Card81 $check.id
 Expect (!$qa842.edit -and $qa842.qa -eq 'review' -and $qa842.details -match 'SHA-256') 'review isolation'
 Set-Emitted ([guid]::NewGuid().ToString()) SUCCESS "## 審查通過`n### 證據`nverified"
 Start-Call81 $qa842 $null
 Expect ('--add-dir' -notin $argv -and '--mode' -in $argv) 'review MCP leak'
 Rejected842 {Invoke-Edit81 $qa842 $claim @{files=$paths}} '權限'
 Check-Completed
 Expect ($ticket.audit -eq 'pass') 'audit not recorded'
 Save-Text81 (Join-Path $project 'note.txt') 'changed outside'
 Rejected842 {Accept842 $ticket} '變更'
 Save-Text81 (Join-Path $project 'note.txt') '中文'
 Accept842 $ticket
 Expect ($ticket.state -ceq 'done') 'post-review acceptance'
 $second=Approve842 (Preview842 @('src/例子.py'))
 Begin842 $second 'src/例子.py'
 Check-Completed
 Expect ($second.state -eq 'blocked' -and $second.lastError -match '實際修改') 'false success without writes'
 Send-Again81 $second 'retry within scope'
 Begin842 $second 'src/例子.py'
 Mail842 $second $claim @{files=@('src/例子.py')}
 Mail842 $second $write @{path='src/例子.py';old_text='12';new_text='13'}
 Mail842 $second $write @{path='bad.py';old_text='';new_text='bad'} -Failure
 Check-Completed
 Expect ($second.state -eq 'blocked' -and $second.changes.Count -eq 1 -and ![IO.File]::Exists((Join-Path $project 'bad.py'))) 'partial failure accepted'
 Send-Again81 $second 'verify remaining edit'
 Begin842 $second 'src/例子.py'
 Check-Completed
 Expect ($second.state -eq 'blocked') 'stale receipts accepted'
 Send-Again81 $second 'correct original'
 Begin842 $second 'src/例子.py'
 Mail842 $second $claim @{files=@('src/例子.py')}
 Mail842 $second $write @{path='src/例子.py';old_text='13';new_text='14'}
 Check-Completed
 Accept842 $second 'one literal'
 Expect ($second.state -eq 'done' -and (Get-Report81 $second).review_reason -ceq 'one literal') 'review reason'


 # Exercise the actual stdio MCP process, including authorization and both edits.
 function Rpc842($Process,$Context,$Method,$Params){
  Write-Input81 $Process (ConvertTo-Text81 @{jsonrpc='2.0';id=1;method=$Method;params=$Params})
  $read=$Process.StandardOutput.ReadLineAsync()
  $watch=[Diagnostics.Stopwatch]::StartNew()
  while(!$read.Wait(40)){
   Process-Inbox81 $Context
   if($watch.Elapsed.TotalSeconds -gt 20){throw 'MCP timeout'}
  }
  $reply=ConvertFrom-Json $read.Result
  if($reply.error -or !$reply.result){throw 'invalid MCP reply'}
  $reply.result
 }
 function Run-Rpc842($Box842,$Context,$Role842){
  $config842=Get-Json81 (Join-Path $Box842 'agy/.agents/mcp_config.json')
  $launch842=$config842.mcpServers.(Get-AgyServerName841 $Box842)
  $child842=& $realStart842 $launch842.command $launch842.args $project
  try{
   $diagnosis=$child842.StandardError.ReadToEndAsync()
   $init842=Rpc842 $child842 $Context initialize @{protocolVersion='2025-06-18'}
   Expect ($init842.serverInfo.version -ceq '8.4.7') 'wrong MCP version'
   $defs=(Rpc842 $child842 $Context 'tools/list' @{}).tools
   if($Role842 -eq 'manager'){
    Expect ('dispatch_edit_file' -notin $defs.name -and $init842.instructions -match 'files') 'manager isolation'
    foreach($spec in 'dispatch_plan','dispatch_tickets'){
     $schema=($defs|Where-Object name -eq $spec).inputSchema.properties.tickets.items.properties
     Expect ($schema.files.maxItems -eq 32) 'missing manager schema'
    }
    return
   }
   Expect ($defs.Count -eq 2 -and $claim -in $defs.name -and $write -in $defs.name) 'worker isolation'
   $denied=Rpc842 $child842 $Context 'tools/call' @{name='dispatch_list';arguments=@{}}
   Expect $denied.isError 'worker has manager tools'
   $ok=Rpc842 $child842 $Context 'tools/call' @{name=$claim;arguments=@{files=@('rpc.py')}}
   Expect (!$ok.isError) 'worker claim'
   $ok=Rpc842 $child842 $Context 'tools/call' @{name=$write;arguments=@{path='rpc.py';old_text='';new_text='x = 42'}}
   Expect (!$ok.isError -and ($ok.content[0].text -match 'sha256')) 'worker write'
  }finally{
   $child842.StandardInput.Close()
   if(!$child842.WaitForExit(5000)){$child842.Kill()}
   $child842.Dispose()
  }
 }
 $psExe=(Get-Process -Id $PID).Path
 $managerBox=Join-Path $run (New-Id81)
 New-Directory81 $managerBox
 $null=Get-AgyMcp841 manager $managerBox
 try{Run-Rpc842 $managerBox @{role='manager';box=$managerBox} manager}finally{Close-AgyBox841 $managerBox}
 $rpcCard=Approve842 (Preview842 @('rpc.py'))
 Begin842 $rpcCard 'rpc.py'
 $session842=$jobs[$rpcCard.id]
 Run-Rpc842 $session842.box $session842 edit
 Check-Completed
 Expect ($rpcCard.state -eq 'review' -and [IO.File]::ReadAllText((Join-Path $project 'rpc.py')) -ceq 'x = 42') 'real MCP handoff'
 $review842=Start-Review81 @($rpcCard) 'check assignment' 1
 Set-Emitted ([guid]::NewGuid().ToString()) SUCCESS "## 退回修正`n### 證據`nwrong value"
 Start-Call81 (Get-Card81 $review842.id) $null
 Check-Completed
 Expect ($rpcCard.state -eq 'queued' -and $rpcCard.attempts -eq 1) 'retry original'
 Begin842 $rpcCard 'rpc.py'
 Mail842 $rpcCard $claim @{files=@('rpc.py')}
 Mail842 $rpcCard $write @{path='rpc.py';old_text='42';new_text='43'}
 Check-Completed
 Expect ($rpcCard.audit -eq 'running' -and $b.tasks[-1].qa -eq 'review' -and !$b.tasks[-1].edit) 'automatic re-review'
 Set-Emitted ([guid]::NewGuid().ToString()) SUCCESS "## 審查通過`n### 證據`nverified"
 Start-Call81 $b.tasks[-1] $null
 Check-Completed
 Accept842 $rpcCard
 Expect ($rpcCard.state -eq 'done') 'corrected original accepted'

 # Explicitly exercise the other two platforms without altering the proposal schema.
 foreach($vendor in 'codex','claude'){
  $local842=[pscustomobject]@{tickets=@([pscustomobject]@{project='DemoShop';title='Local edit';details='Edit test file';edit=$true})}
  $resp=Start-Batch81 $local842
  Expect ($resp.status -eq 'preview') "Missing $vendor approval"
  $localCard=Approve842 ($b.plans|Where-Object id -eq $resp.plan_id)
  $localCard.state='working'
  $null=Invoke-Edit81 $localCard $claim @{files=@("$vendor.txt")}
  $null=Invoke-Edit81 $localCard $write @{path="$vendor.txt";old_text='';new_text='text'}
  $null=Invoke-Edit81 $localCard $write @{path="$vendor.txt";old_text='text';new_text='updated'}
  Expect ([IO.File]::ReadAllText((Join-Path $project "$vendor.txt")) -ceq 'updated') "Regression $vendor"
 }
 $script:vendor='antigravity'

 $r=Get-AgyHeadless841 manager $nativeDir 'new' $false
 Expect (((ConvertFrom-Json $r[1]).permissions.allow -join ',') -ceq "mcp($name/dispatch_relay)") 'unsafe relay tools'
 $models=@(ConvertFrom-AgyModels841 ('gemini-one-xhigh       Test'+[Environment]::NewLine+'gemini-one-low      Test'+[Environment]::NewLine+'gemini-pro-orchestrator       Orch'))
 Expect ($models.Count -eq 3 -and $models[0].efforts.Count -eq 2 -and !$models[2].efforts.Count) 'model parser'
 "PASS $testCount Antigravity manager/worker assertions"
}finally{
 if($lease){$lease.Dispose()}
 if([IO.Directory]::Exists($sandbox)){[IO.Directory]::Delete($sandbox,$true)}
}
