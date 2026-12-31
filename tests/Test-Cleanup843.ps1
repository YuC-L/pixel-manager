#requires -Version 5.1
# Actual board calls, isolated files, simulated RPC only. Never invoke an installed CLI.
param([string]$Base=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$engine=(Resolve-Path (Join-Path $Base 'engine')).Path
$utf=[Text.UTF8Encoding]::new($false)
foreach($part in 'Store','Desktop','Board'){. (Join-Path $engine "$part.ps1")}
$script:tests843=0
function Check843($ok,$why){if(!$ok){throw "FAIL $why"};$script:tests843++}
function Fails843([scriptblock]$block,$why){
 $msg=''
 try{$null=&$block}catch{$msg=$_.Exception.Message}
 Check843 ($msg -match $why) "Expected $why, received $msg."
}
$beforeCX=$env:CODEX_HOME;$beforeCC=$env:CLAUDE_CONFIG_DIR
$temp=Join-Path ([IO.Path]::GetTempPath()) ('pm-cleanup-'+(New-Id81))
$null=New-Item -ItemType Directory -Path $temp -ErrorAction Stop
function Get-ClaudeArchiveRoot843 {$claudeRoot}
function Get-Project81($name,$scope){@{folder=$projectFolder}}
function Start-Process81 {
 $p=[pscustomobject]@{HasExited=$true;StandardOutput=$null;StandardError=[IO.StringReader]::new('')}
 $p|Add-Member ScriptMethod Dispose {}
 return $p
}
function Write-Input81($process,$value){
 $r=$value|ConvertFrom-Json
 $id=$Card.thread
 $file=Join-Path $sessionDir ("rollout-test-$id.jsonl")
 $reply=@{id=$r.id}
 switch($r.method){
  'initialize'{$reply.result=@{codexHome=$env:CODEX_HOME}}
  'initialized'{return}
  'thread/read'{
   if($mode843 -eq 'readError' -or ($r.id -eq 6 -and $mode843 -eq 'verifyError')){
    $reply.error=@{code=-32600;message='failed to query database'}
   }elseif($mode843 -eq 'absent' -or ![IO.File]::Exists($file)){
    $reply.error=@{code=-32600;message="thread not loaded: $id"}
   }else{
    $reply.result=@{thread=@{id=$id;cwd=$projectFolder;path=$file;source='exec';status=@{type='notLoaded'}}}
   }
  }
  'thread/list'{
   $rows=@()
   if($mode843 -eq 'child' -and $r.params.parentThreadId -and $r.params.archived){$rows+=@{id='child'}}
   if($mode843 -eq 'fork' -and !$r.params.parentThreadId){$rows+=@{forkedFromId=$id}}
   if($mode843 -eq 'stale' -and !$r.params.parentThreadId){$rows+=@{id=$id}}
   $reply.result=@{data=$rows}
  }
  'thread/delete'{
   if($r.params.threadId -cne $id -or !$file.StartsWith($temp)){throw 'Invalid mock request'}
   $script:attempts843++
   if($mode843 -eq 'reject'){$reply.error=@{code=-32600;message='forked history still references it'}}
   else{
    [IO.File]::Delete($file)
    $reply.result=@{}
   }
  }
  default {throw "Unsupported test method $($r.method)"}
 }
 $process.StandardOutput=[IO.StringReader]::new((ConvertTo-Text81 $reply))
}
function Ticket843($name,$state='done'){
 $id=[guid]::NewGuid().ToString()
 $x=[pscustomobject]@{ref=New-Id81;thread=$id;id=$name;code="TEST-$name";title='Example';project='Demo';rev=1;cwd=$projectFolder;scopeDir=$projectFolder;details='Read';turn=1;question='';state=$state;owner=$owner;result='Report'}
 $b.tasks+=@($x)
 $folder=Get-TaskPath81 $x
 $request="# $($x.code)　$($x.title)"+[char]10+[char]10+'Read'+[char]10+[char]10+$projectFolder+[char]10+$projectFolder+[char]10
 [IO.File]::WriteAllText((Join-Path $folder 'request.md'),$request,$utf)
 [IO.File]::WriteAllText((Join-Path $folder 'report-001.md'),'Report',$utf)
 if($vendor -eq 'codex'){
  [IO.File]::WriteAllText((Join-Path $sessionDir "rollout-test-$id.jsonl"),'Fake',$utf)
 }else{
  [IO.File]::WriteAllText((Join-Path $claudeProject "$id.jsonl"),(ConvertTo-Text81 @{type='user';sessionId=$id;cwd=$projectFolder}),$utf)
 }
 Save-Board81
 return $x
}
function Preview843($x,[bool]$check=$false){
 Invoke-Board81 ([pscustomobject]@{op='purgePreview';inspect=$check;multi=$true;id=$x.id;rev=$x.rev;key=Get-Key81 $x})
}
function Commit843($x,$p,$pin=$null){
 if(!$pin){$pin=$p.phrase}
 Invoke-Board81 ([pscustomobject]@{op='purge';pin=$pin;closed=$true;confirm=$x.thread;token=$p.token;id=$x.id;rev=$x.rev;key=Get-Key81 $x})
}
try{
 $env:CODEX_HOME=Join-Path $temp 'codex'
 $sessionDir=Join-Path $env:CODEX_HOME 'sessions'
 $claudeRoot=Join-Path $temp 'claude';$env:CLAUDE_CONFIG_DIR=$claudeRoot
 $work=Join-Path $temp 'manager';$taskDir=Join-Path $temp 'tasks';$projectFolder=Join-Path $temp 'Demo'
 $claudeProject=Join-Path (Join-Path $claudeRoot 'projects') ($projectFolder -creplace '[^a-zA-Z0-9]','-')
 $home81=Join-Path $temp 'home';$db=Join-Path $home81 'board.json'
 foreach($path in $work,$projectFolder,$home81,$taskDir,$sessionDir,$claudeProject){New-Directory81 $path}
 $pendingNotices=@{};$jobs=@{};$owner=New-Id81;$script:attempts843=0;$mode843=''
 Check843 ((Get-DeleteError843 'thread/delete' @{code=-32601;message='Method not found'}) -match 'CLI 支援') 'unsupported method takes precedence over absence'
 $vendor='codex';$b=[pscustomobject]@{vendor=$vendor;tasks=@()}
 $a=Ticket843 'T01';$c=Ticket843 'T03'
 $folder=Get-TaskPath81 $c
 $export=Join-Path $folder 'reader.md';[IO.File]::WriteAllText($export,'Keep')
 Check843 (Preview843 $a $true).verified 'inspect only'
 $pa=Preview843 $a;$pc=Preview843 $c
 Check843 ($pc.files.Count -eq 2 -and $pc.keepCount -eq 1) 'preview shape'
 $mode843='reject'
 Fails843 {Commit843 $a $pa} 'thread/delete.*-32600.*forked history'
 Check843 (!$a.cleared834 -and [IO.File]::Exists((Join-Path (Get-TaskPath81 $a) 'request.md'))) 'failure retains ticket, files'
 $mode843=''
 $result=Commit843 $c $pc
 Check843 ($result.checked.card -and $result.checked.files -eq 2 -and $b.tasks.Count -eq 1 -and [IO.File]::Exists($export)) 'independent successful second ticket'
 Fails843 {Commit843 $a $pa} '預覽已失效'
 $p=Preview843 $a
 Fails843 {Commit843 $a $p wrong} '確認文字'
 $mode843='fork';Fails843 {Preview843 $a $true} '分支'
 $mode843='child';Fails843 {Preview843 $a $true} '下層'
 $mode843='readError';Fails843 {Preview843 $a $true} 'failed to query database'
 $mode843='absent';Fails843 {Preview843 $a $true} '仍有原 ID'
 $mode843='verifyError';$p=Preview843 $a
 Fails843 {Commit843 $a $p} 'failed to query database'
 Check843 ($a.deletePending834 -and $a.cleared834) 'durable acknowledgement'
 $mode843='';$count=$attempts843
 $result=Commit843 $a (Preview843 $a)
 Check843 ($result.checked.card -and $attempts843 -eq $count) 'resume no duplicate delete'
 $m=Ticket843 'T04' 'ask'
 $mf=Join-Path $sessionDir ("rollout-test-"+$m.thread+'.jsonl')
 [IO.File]::Delete($mf)
 $mode843='stale';Fails843 {Preview843 $m $true} '原對話索引'
 $mode843='';$p=Preview843 $m $true
 Check843 ($p.phrase -like 'LOCAL CANCEL T04 *') 'orphan consent'
 [IO.File]::WriteAllText($mf,'reappeared')
 Fails843 {Commit843 $m $p} '狀態已變更'
 [IO.File]::Delete($mf)
 $result=Commit843 $m (Preview843 $m $true)
 Check843 ($result.checked.localOnly -and $attempts843 -eq $count -and $m.state -eq 'cancelled') 'orphan local only no RPC delete'
 # A receipt survived a previous interruption but someone restored the original.
 $restored=Ticket843 'T08'
 Save-DeleteReceipt834 $restored 'full' $false
 Fails843 {Commit843 $restored (Preview843 $restored)} '重新出現'
 Check843 ($attempts843 -eq $count -and [IO.File]::Exists((Join-Path (Get-TaskPath81 $restored) 'request.md'))) 'restored Codex protected'
 $mode843='readError'
 Fails843 {Commit843 $restored (Preview843 $restored)} 'failed to query database'
 $mode843=''
 [IO.File]::Move((Join-Path $sessionDir ('rollout-test-'+$restored.thread+'.jsonl')),(Join-Path $temp 'fixture-removed.txt'))
 $result=Commit843 $restored (Preview843 $restored)
 Check843 ($attempts843 -eq $count -and $result.checked.card) 'verified residual cleanup, no duplicate request'
 $vendor='claude';$b=[pscustomobject]@{vendor=$vendor;tasks=@()}
 $t1=Ticket843 'T01';$file=Join-Path $claudeProject ($t1.thread+'.jsonl')
 Check843 (Preview843 $t1 $true).verified 'Claude inspect'
 $handle=[IO.File]::Open($file,'Open','Read','None')
 try{Fails843 {Preview843 $t1 $true} '占用'}finally{$handle.Dispose()}
 $forkfile=Join-Path $claudeProject 'sibling.jsonl'
 [IO.File]::WriteAllText($forkfile,(ConvertTo-Text81 @{parentSessionId=$t1.thread}))
 Fails843 {Preview843 $t1 $true} '引用'
 [IO.File]::Delete($forkfile)
 $result=Commit843 $t1 (Preview843 $t1)
 Check843 ($result.checked.conversation -eq 'recycled' -and ![IO.File]::Exists($file) -and [IO.File]::Exists((Join-Path $result.location ($t1.thread+'.jsonl')))) 'Claude recycle'
 $t2=Ticket843 'T02';$file=Join-Path $claudeProject ($t2.thread+'.jsonl')
 [IO.File]::Delete($file)
 $result=Commit843 $t2 (Preview843 $t2 $true)
 Check843 ($result.checked.localOnly -and $result.checked.files -eq 2) 'Claude local only'
 $restored=Ticket843 'T09'
 Save-DeleteReceipt834 $restored 'full' $false
 Fails843 {Commit843 $restored (Preview843 $restored)} '重新出現'
 Check843 ([IO.File]::Exists((Join-Path $claudeProject ($restored.thread+'.jsonl')))) 'restored Claude protected'
 "PASS cleanup $tests843 assertions"
}finally{
 $env:CODEX_HOME=$beforeCX;$env:CLAUDE_CONFIG_DIR=$beforeCC
 if([IO.Directory]::Exists($temp)){[IO.Directory]::Delete($temp,$true)}
}
