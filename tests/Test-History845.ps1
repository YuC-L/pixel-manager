#requires -Version 5.1
# Self-contained test. Only synthetic transcripts under the fresh test directory.
param([string]$Base=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$engine=Join-Path $Base 'engine'
foreach($part in 'Store','Desktop','Board','Workers','Telemetry','Handoff','Relay83'){. (Join-Path $engine "$part.ps1")}
$box=Join-Path ([IO.Path]::GetTempPath()) ('pm-ho-'+(New-Id81))
$oldCodex=$env:CODEX_HOME
$oldClaude=$env:CLAUDE_CONFIG_DIR
$env:CODEX_HOME=Join-Path $box 'codex'
$env:CLAUDE_CONFIG_DIR=Join-Path $box 'claude'
$work=Join-Path $box 'Test Workspace'
$home81=Join-Path $box 'state'
$utf=[Text.UTF8Encoding]::new($false)
$script:passed=0
function Verify845($ok,$name){if(!$ok){throw "$vendor failed $name"};$script:passed++}
function Reject845([scriptblock]$Do,$pattern){
 $msg=''
 try{$null=& $Do}catch{$msg=$_.Exception.Message}
 Verify845 ($msg -match $pattern) "$pattern / $msg"
}
function Get-ClaudeArchiveRoot843 {return $env:CLAUDE_CONFIG_DIR}
function Read-Signal843 {return @{sid=$script:sid}}
function Get-Meter82 {return @{sid=$script:sid;total843=29}}
function Get-NativeId83 {return $script:sid}
function Start-Process {param($FilePath,$ArgumentList,$WorkingDirectory,$ErrorAction);$script:opened=$true}
function Write-Input81($Process,[string]$Value){
 $wire=ConvertFrom-Json $Value
 if($wire.method -eq 'thread/delete'){
  if($wire.params.threadId -ne $victim -or $vendor -ne 'codex' -or !$file.StartsWith($box)){throw 'unexpected delete'}
  $script:deleted++
  [IO.File]::Delete($file)
 }
}
function Start-Process81($exe,$argv,$dir){
 if($argv[0] -eq '--desktop'){$script:opened=$true}
 $reply=@((ConvertTo-Text81 @{id=1;result=@{codexHome=$env:CODEX_HOME}}))
 $thread=@{id=$victim;cwd=$work;path=$file;source='cli';status=@{type='notLoaded'}}
 if($script:wrong){$thread.cwd=$box}
 $reply+=ConvertTo-Text81 @{id=2;result=@{thread=$thread}}
 foreach($num in 3,4,20,21){
  $data=@()
  if($script:child -and $num -eq 4){$data+=@{parentThreadId=$victim}}
  $reply+=ConvertTo-Text81 @{id=$num;result=@{data=$data}}
 }
 $reply+=ConvertTo-Text81 @{id=5;result=@{}}
 $error845=if($script:late){'database locked'}else{"thread not loaded: $victim"}
 $reply+=ConvertTo-Text81 @{id=6;error=@{code=-32600;message=$error845}}
 $index=@()
 if($stillListed){$index+=@{id=$victim}}
 $reply+=ConvertTo-Text81 @{id=100;result=@{data=@();nextCursor='next'}}
 $reply+=ConvertTo-Text81 @{id=101;result=@{data=@()}}
 $reply+=ConvertTo-Text81 @{id=102;result=@{data=$index}}
 $stub=[pscustomobject]@{StandardInput=[IO.StringWriter]::new();StandardOutput=[IO.StringReader]::new(($reply -join "`n"));StandardError=[IO.StringReader]::new('');HasExited=$true;ExitCode=0}
 $stub|Add-Member ScriptMethod Dispose {}
 $stub|Add-Member ScriptMethod WaitForExit {param($ms) $true}
 return $stub
}
function Log845([string]$Id,[string]$Text,[string]$Folder=$work){
 if($vendor -eq 'codex'){
  $dir=Join-Path $env:CODEX_HOME ('sessions/'+[datetime]::Now.ToString('yyyy/MM/dd',[cultureinfo]::InvariantCulture))
  $f=Join-Path $dir "rollout-test-$Id.jsonl"
  $meta=@{type='session_meta';payload=@{id=$Id;cwd=$Folder;source='cli'}}
  $msg=@{type='event_msg';payload=@{type='user_message';message=$Text}}
 }else{
  $dir=Join-Path $env:CLAUDE_CONFIG_DIR ('projects/'+($work -creplace '[^a-zA-Z0-9]','-'))
  $f=Join-Path $dir "$Id.jsonl"
  $meta=@{type='system';cwd=$Folder;sessionId=$Id}
  $msg=@{type='user';sessionId=$Id;cwd=$Folder;message=@{role='user';content=@(@{type='text';text=$Text})}}
 }
 New-Directory81 $dir
 $content=(ConvertTo-Text81 $meta)+"`n"
 if($Text){$content+=(ConvertTo-Text81 $msg)+"`n"}
 Save-Text81 $f $content
 $f
}
function Run845($Action,$Item,$Token='',$Closed=$false){
 Invoke-Board81 @{op='history845';action=$Action;id=$Item.id;key=$Item.key;token=$Token;closed=$Closed}
}
try{
 New-Directory81 $work;New-Directory81 $home81
 $normal84=$true;$nativeMode=$true;$WebTerminal=$true
 $tty=@{ended=$true;code=0}
 foreach($vendor in 'codex','claude'){
  $owner=New-Id81;$db=Join-Path $box "$vendor.json";$cli='fake';$opened=$false;$deleted=0;$wrong=$false;$child=$false;$late=$false
  $b=[pscustomobject]@{tasks=@();managerTokens=0;managerDesktop843=$true}
  Initialize-Session843
  $sid=[guid]::NewGuid().ToString()
  Close-Manager843
  Verify845 (!$b.managers843.Count -and !$opened) 'no file does not register'
  $file=Log845 $sid '/model'
  Sync-Manager843 -Force;Close-Manager843
  Verify845 (!$b.managers843.Count -and !$opened) 'slash only'
  $file=Log845 $sid 'prompt' $box
  Sync-Manager843 -Force
  Verify845 (!$b.managers843.Count) 'foreign folder'
  $file=Log845 $sid 'Read the manual token=demo-secret'
  Sync-Manager843 -Force;Sync-Manager843 -Force
  $victim=$sid
  $state=Run845 'list'
  $row=$state.items[0]
  Verify845 ($row.active -and $state.items.Count -eq 1 -and $row.state -eq 'valid' -and $row.title -match 'Read the manual' -and $row.title -notmatch 'demo-secret') 'verified activity + sanitized title'
  Verify845 (([IO.File]::ReadAllText($db)) -notmatch 'Read the manual|demo-secret') 'no body persisted'
  Reject845 {Run845 'hide' $row} '使用'
  Reject845 {Run845 'preview' $row} '使用'
  Close-Manager843
  Verify845 $opened 'verified exit opens'
  $sid=[guid]::NewGuid().ToString();Initialize-Session843
  $empty=[guid]::NewGuid().ToString();$missing=[guid]::NewGuid().ToString();$malformed=[guid]::NewGuid().ToString()
  $null=Log845 $empty '/status'
  $badPath=Log845 $malformed ''
  [IO.File]::AppendAllText($badPath,'{"type":',$utf)
  foreach($old in $empty,$missing,$malformed){$b.managers843+=@([pscustomobject]@{id=$old;at=Get-Time81})}
  $state=Run845 'list'
  Verify845 (@($state.items|Where-Object state -eq 'unknown').Count -eq 2) 'truncated + absent protected'
  $item=$state.items|Where-Object id -eq $empty
  Verify845 ($item.state -eq 'empty') 'positive blank'
  $req=@{op='history845';action='empty';keys=@($item.key)}
  $null=Log845 $empty 'later message'
  Reject845 {Invoke-Board81 $req} '空白|變動'
  $null=Log845 $empty '/status'
  $null=Invoke-Board81 $req
  Verify845 ($b.managers843.Count -eq 3 -and $b.managers843.id -contains $missing) 'only confirmed blank removed'
  $null=Run845 'undo'
  Verify845 ($b.managers843.Count -eq 4) 'undo'
  $null=Run845 'hide' $row
  Verify845 ($b.managers843.id -notcontains $victim -and [IO.File]::Exists($file)) 'hide keeps source'
  $null=Run845 'undo'
  $expectedSid=$sid;$sid='';$Resume=$true
  Reject845 {Run845 'preview' $row} '續談'
  $sid=$expectedSid;$Resume=$false
  $relay83=@{id='busy'};Reject845 {Run845 'preview' $row} '交接';$relay83=$null
  $b.tasks=@([pscustomobject]@{thread=$victim});Reject845 {Run845 'preview' $row} '經理';$b.tasks=@()
  $token=(Run845 'preview' $row).token
  Reject845 {Run845 'delete' $row $token 'true'} '確認'
  Reject845 {Run845 'delete' $row $token $true} '確認'
  $token=(Run845 'preview' $row).token
  $file=Log845 $victim 'another prompt with a changed length'
  Reject845 {Run845 'delete' $row $token $true} '變動'
  if($vendor -eq 'codex'){
   $wrong=$true;$opened=$false
   Reject845 {Open-Manager843 $victim} '待核對'
   Verify845 (!$opened) 'failed thread/read blocks launch'
   $wrong=$false;$child=$true
   $token=(Run845 'preview' $row).token
   Reject845 {Run845 'delete' $row $token $true} '下層'
   $child=$false;$late=$true
   $token=(Run845 'preview' $row).token
   Reject845 {Run845 'delete' $row $token $true} '無法讀取'
   $row=(Run845 'list').items[0]
   Verify845 ($row.pending -and $deleted -eq 1) 'pending acknowledgement stored'
   Reject845 {Run845 'delete' $row $token $true} '只核對'
   $late=$false;$stillListed=$true
   Reject845 {Run845 'verify' $row} '索引尚未同步'
   Verify845 ($deleted -eq 1 -and (Run845 'list').items[0].pending) 'stale archived index only verifies'
   $stillListed=$false;$null=Run845 'verify' $row
   Verify845 ($deleted -eq 1) 'no duplicate deletion'
  }else{
   $file=Log845 $victim 'different text'
   $token=(Run845 'preview' $row).token
   $lock=[IO.File]::Open($file,'Open','Read','None')
   try{Reject845 {Run845 'delete' $row $token $true} '核對|變動'}finally{$lock.Dispose()}
   $token=(Run845 'preview' $row).token
   $null=Run845 'delete' $row $token $true
   Verify845 ([IO.Directory]::GetFiles((Join-Path $home81 'recycle'),"$victim.jsonl",'AllDirectories').Length -eq 1) 'Claude recoverable'
  }
  Verify845 ($b.managers843.id -notcontains $victim -and ![IO.File]::Exists($file)) 'single ended manager removed'
 }
 Write-Host "PASS $passed manager transcript and cleanup assertions"
}finally{
 $env:CODEX_HOME=$oldCodex;$env:CLAUDE_CONFIG_DIR=$oldClaude
 if([IO.Directory]::Exists($box)){[IO.Directory]::Delete($box,$true)}
}
