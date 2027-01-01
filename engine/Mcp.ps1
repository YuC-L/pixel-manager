#requires -Version 5.1
param([Parameter(Mandatory)][string]$Box,[ValidateSet('manager','edit')][string]$Role='manager',[switch]$ClaudeTerminal,[switch]$Antigravity)
$ErrorActionPreference='Stop'
$utf=[Text.UTF8Encoding]::new($false)
$outStream=[IO.StreamWriter]::new([Console]::OpenStandardOutput(),$utf)
$outStream.AutoFlush=$true
$inStream=[IO.StreamReader]::new([Console]::OpenStandardInput(),$utf)
$tools=@((ConvertFrom-Json ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'tools.json'))))|Where-Object {($_.name -in 'dispatch_edit_file','dispatch_claim_files') -eq ($Role -eq 'edit')})
$instructions=if($Role -eq 'manager'){[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Manager.md'))}else{'Only claim and edit the user-approved files in the current ticket. No other write access.'}
$isNative=($Role -eq 'manager' -and [IO.Path]::GetFileName($Box) -match '^native(-[a-f0-9]{32})?$')
if($Antigravity){
 if($ClaudeTerminal -or ($Role -eq 'edit' -and [IO.Path]::GetFileName($Box) -cnotmatch '^[a-f0-9]{32}\z')){throw 'Antigravity 看板角色不符。'}
 . (Join-Path $PSScriptRoot 'Antigravity.ps1')
 if($Role -eq 'manager'){
  Set-AgyPlanSchema842 $tools
  $instructions=Get-AgyGuide841 -Interactive:$isNative
 }
}
if($ClaudeTerminal -and !$isNative){throw '此對話不可啟用經理收件匣。'}
. (Join-Path $PSScriptRoot 'Telemetry.ps1')
$nativeBoard=$isNative -and !$ClaudeTerminal -and !$Antigravity
if($ClaudeTerminal){
 $instructions=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'ClaudeManager.md'))
}
if($ClaudeTerminal -or ($Antigravity -and $isNative)){
 $tools+=@([pscustomobject]@{name='dispatch_wait';description='等待本次看板新通知，最多 20 秒，不會讀取消耗通知。收到後使用 dispatch_list，逾時後請回報現況，勿持續輪詢。';inputSchema=@{type='object';properties=@{};additionalProperties=$false}})
}
if($nativeBoard){$tools+=@(ConvertFrom-Json ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'status.json'))))}
while($null -ne ($row=$inStream.ReadLine())){
 $msg=$null
 try{
  $msg=ConvertFrom-Json $row
  if($null -eq $msg.id){continue}
  $resp=@{jsonrpc='2.0';id=$msg.id}
  switch($msg.method){
   'initialize'{
    $pv=$msg.params.protocolVersion
    if($pv -notmatch '^\d{4}-\d\d-\d\d$'){$pv='2025-06-18'}
    $resp.result=@{protocolVersion=$pv;serverInfo=@{name='pixel';version='8.4.7'};capabilities=@{tools=@{}};instructions=$instructions}
    if($nativeBoard){$resp.result.capabilities.resources=@{}}
   }
   'resources/list'{$resp.result=@{resources=@()}}
   'resources/templates/list'{$resp.result=@{resourceTemplates=@()}}
   'resources/read'{
    if(!$nativeBoard -or $msg.params.uri -ne 'ui://ember-local/dashboard'){throw '此模式無狀態列。'}
    $ctx=$msg.params._meta.'com.openai/codex-statusline-state'
    if($ctx.thread.id -and $ctx.thread.workspace.cwd){
     $d=Join-Path $Box 'thread.json'
     [IO.File]::WriteAllText($d,(ConvertTo-Json @{id=$ctx.thread.id;cwd=$ctx.thread.workspace.cwd} -Compress),$utf)
    }
    try{
     $meter=Get-CodexMeter82 $ctx
     Write-Meter82 $Box $meter
     $metrics=@()
     foreach($label in 'context','short','week'){
      $value=$meter[$label]
      if($null -ne $value){$metrics+=(@{context='上下文';short='5h';week='7d'}[$label]+" $value%")}
     }
    }catch{$metrics=@()}
    $shown=if([IO.File]::Exists((Join-Path $Box 'dashboard82')) -or !$metrics.Count){' '}else{$metrics -join '  ·  '}
    $body=@{type='text';props=@{color='#85DFCC'};children=@($shown)}
    $resp.result=@{contents=@(@{uri=$msg.params.uri;mimeType='application/json';text=ConvertTo-Json $body -Depth 10 -Compress})}
   }
   'tools/list'{$resp.result=@{tools=$tools}}
   'tools/call'{
    if($nativeBoard -and $msg.params.name -eq 'ember_status'){$resp.result=@{content=@(@{type='text';text='Dashboard'})};break}
    if($msg.params.name -notin $tools.name){throw '這個角色無此工具。'}
    if(![IO.Directory]::Exists($Box)){throw '經理已離線。'}
    $req=[guid]::NewGuid().ToString('N')
    $path=Join-Path $Box $req
    $data=ConvertTo-Json -InputObject $msg.params -Compress -Depth 26
    if($data.Length -gt 300000){throw '資料太長。'}
    [IO.File]::WriteAllText("$path.tmp",$data,$utf)
    [IO.File]::Move("$path.tmp","$path.req")
    $wait=[Diagnostics.Stopwatch]::StartNew()
    while(![IO.File]::Exists("$path.out")){
     if($wait.Elapsed.TotalSeconds -gt 46 -or ![IO.Directory]::Exists($Box)){throw '經理通道逾時，請先核對清單，避免重複。'}
     Start-Sleep -Milliseconds 70
    }
    $ans=ConvertFrom-Json ([IO.File]::ReadAllText("$path.out"));[IO.File]::Delete("$path.out")
    $resp.result=@{content=@(@{type='text';text=[string]$ans.text});isError=[bool]$ans.failed}
   }
   'ping'{$resp.result=@{}}
   default{$resp.error=@{code=-32601;message='Method not found'}}
  }
 }catch{
  $resp=@{jsonrpc='2.0';id=$msg.id;result=@{isError=$true;content=@(@{type='text';text=$_.Exception.Message})}}
 }
 $outStream.WriteLine((ConvertTo-Json -InputObject $resp -Depth 32 -Compress))
}
