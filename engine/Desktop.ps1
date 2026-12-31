function Invoke-Server81($Operation,$Card,$Kind='chat',$Plan=$null){
 $deleted834=@{seen=$false}
 $pr=Start-Process81 $cli @('app-server','--listen','stdio://') $work
 $errTask=$pr.StandardError.ReadToEndAsync();$watch=[Diagnostics.Stopwatch]::StartNew()
 function Call-Server81($Number,$Method,$Params){
  Write-Input81 $pr (ConvertTo-Text81 @{id=$Number;method=$Method;params=$Params})
  while($watch.ElapsedMilliseconds -lt 14500){
   $read=$pr.StandardOutput.ReadLineAsync()
   if(!$read.Wait([int][Math]::Max(1,14500-$watch.ElapsedMilliseconds))){break}
   $row=$read.Result;if(!$row){break}
   $obj=ConvertFrom-Json $row
   if($obj.method -ceq 'thread/deleted' -and $Card -and $obj.params.threadId -ceq $Card.thread){$deleted834.seen=$true}
   if($obj.method -or $obj.id -ne $Number){continue}
   if($Number -eq 6 -and $Method -ceq 'thread/read' -and $obj.error -and $null -eq $obj.result){
    $why=[string]$obj.error.message
    if($Card.deletePending834 -and $Card.cleared834 -ceq "$Kind/$($Card.ref)/$($Card.thread)" -and $obj.error.code -eq -32600 -and $why -ceq "thread not loaded: $($Card.thread)"){return 'absent834'}
    if($why -match '(?i)(thread|rollout|session).{0,160}(not found|does not exist|not available|deleted)|no (rollout|thread|session) (found|available)|could not find (a )?(thread|rollout|session)' -or ($deleted834.seen -and $why -match '(?i)not found|no such file')){return 'absent834'}
    throw 'Codex 已回覆刪除，但無法再次核對原 ID。已保留卡片與文件，請稍後重試。'
   }
   if($obj.error -or $null -eq $obj.result){throw "Codex 未確認 $Method。"}
   return $obj.result
  }
  throw 'Codex 本機服務未回應。'
 }
 try{
  $params834=@{clientInfo=@{name='pixel_board';title='Pixel Manager';version='8.4.2'}}
  if($Operation -ne 'catalog'){$params834.capabilities=@{experimentalApi=$true}}
  $init=Call-Server81 1 'initialize' $params834
  Write-Input81 $pr '{"method":"initialized"}'
  if($Operation -eq 'catalog'){
   $cursor=$null
   for($i=2;$i -le 12;$i++){
    $fields=@{limit=50;includeHidden=$false};if($cursor){$fields.cursor=$cursor}
    $page=Call-Server81 $i 'model/list' $fields
    foreach($m in $page.data){
     if($m.hidden -or !$m.model){continue}
     [pscustomobject]@{model=$m.model;efforts=@($m.supportedReasoningEfforts|ForEach-Object {$_.reasoningEffort}|Where-Object {$_})}
    }
    $cursor=$page.nextCursor;if(!$cursor){break}
   }
   return
  }
  if($Operation -notin 'delete','checkGone'){throw '未知操作。'}
  $rollout834=''
  $ch=if($env:CODEX_HOME){$env:CODEX_HOME}else{Join-Path $HOME '.codex'}
  if(!$init.codexHome -or !(Test-PathMatch834 $init.codexHome $ch)){throw '無法核對 Codex 設定目錄。'}
  if($Operation -eq 'delete'){
   $obj=Call-Server81 2 'thread/read' @{threadId=$Card.thread;includeTurns=$false}
   $thread=$obj.thread
   if(!$thread.cwd -or !(Test-PathMatch834 $thread.cwd $Card.cwd) -or $thread.id -cne $Card.thread -or $thread.ephemeral -or $thread.parentThreadId -or $thread.status.type -notin 'notLoaded','idle' -or $thread.source -ne 'exec'){throw '無法核對派工對話的來源、工作目錄或閒置狀態，已保留卡片與文件。'}
   # Deleting a root also deletes all its children. Refuse to cross the single-ticket boundary.
   foreach($archiveFlag in $false,$true){
    $i=3+[int]$archiveFlag
    $page=Call-Server81 $i 'thread/list' @{parentThreadId=$Card.thread;limit=1;modelProviders=@();archived=$archiveFlag;sourceKinds=@('cli','vscode','exec','appServer','subAgent','subAgentReview','subAgentCompact','subAgentThreadSpawn','subAgentOther','unknown')}
    if($page.data -isnot [array] -or $page.data.Count -or $page.nextCursor){throw '有下層對話或無法排除下層對話，未刪除。'}
   }
   $rollout834=[string]$thread.path
   if($rollout834 -and [IO.Path]::IsPathRooted($rollout834)){
    $rollout834=[IO.Path]::GetFullPath($rollout834)
    $base834=[IO.Path]::GetFullPath($ch).TrimEnd('\','/')+[IO.Path]::DirectorySeparatorChar
    if(!$rollout834.StartsWith($base834,[StringComparison]::OrdinalIgnoreCase)){$rollout834=''}
   }else{$rollout834=''}
   if($Plan){Assert-PreviewFiles834 $Plan}
   $confirm=Call-Server81 5 'thread/delete' @{threadId=$Card.thread}
   if((ConvertTo-Text81 $confirm) -cne '{}'){throw 'Codex 未確認永久刪除，請核對桌面版。卡片與文件已保留。'}
   # Persist the acknowledgement first. A failed verification can be resumed without issuing delete twice.
   if($rollout834){Add-Member -InputObject $Card -NotePropertyName checkRollout834 -NotePropertyValue $rollout834 -Force}
   Save-DeleteReceipt834 $Card $Kind $true
  }
  $gone=Call-Server81 6 'thread/read' @{threadId=$Card.thread;includeTurns=$false}
  if($gone -cne 'absent834'){throw 'Codex 回覆已刪除，但仍能讀到原對話。已保留卡片與文件，請關閉原對話後重新核對。'}
  if($Card.checkRollout834 -and !([string]$Card.checkRollout834).StartsWith('\\') -and [IO.File]::Exists([string]$Card.checkRollout834)){throw '原對話的本機紀錄仍存在，暫時保留卡片及文件。請關閉該對話後再核對。'}
  $Card.deletePending834=$false
  Save-Board81
  return 'Codex 已確認永久刪除，並已核對原 ID 無法讀取。'
 }finally{
  if(!$pr.HasExited){$pr.StandardInput.Close();if(!$pr.WaitForExit(500)){$pr.Kill()}}
  $pr.Dispose()
 }
}
function ConvertFrom-AgyModels841([string]$Text){
 # "agy models" lists model slugs followed by display names. Infer an effort choice
 # only from explicitly listed variants in the same model family.
 $families=@{}
 $slugs=@()
 foreach($line in (($Text -replace '\x1b\[[0-9;]*m','') -split '\r?\n')){
  if($line -cnotmatch '^\s*([a-z0-9][a-z0-9._/-]{0,110})\s{2,}\S' -or $Matches[1] -in 'model','name','slug','id'){continue}
  $slug=$Matches[1]
  if($slugs -contains $slug){continue}
  $slugs+=$slug
  if($slug -match '^(.+)-(low|medium|high|xhigh|max)$'){
   $family=$Matches[1];$level=$Matches[2]
   $families[$family]=@($families[$family] | Where-Object {$_})+@($level)
  }
 }
 foreach($slug in $slugs){
  $family=$slug -replace '-(low|medium|high|xhigh|max)$',''
  $levels=@('low','medium','high','xhigh','max'|Where-Object {$_ -in $families[$family]})
  [pscustomobject]@{model=$slug;efforts=$levels}
 }
}
function Get-AgyCatalog841 {
 $probe=Start-Process81 $cli @('models') $work
 try{
  $probe.StandardInput.Close()
  $out=$probe.StandardOutput.ReadToEndAsync()
  $err=$probe.StandardError.ReadToEndAsync()
  if(!$probe.WaitForExit(4500) -or !$out.Wait(400) -or !$err.Wait(400)){throw 'agy models 未在時限內回應。'}
  if($probe.ExitCode -ne 0){throw '無法取得 Antigravity 模型清單，請先開啟 agy 登入。'}
  $models=@(ConvertFrom-AgyModels841 $out.Result)
  if(!$models.Count){throw '未能辨識 agy models 清單，請使用 CLI 的 /model。'}
  return $models
 }finally{
  try{if(!$probe.HasExited){$probe.Kill()}}catch{}
  $probe.Dispose()
 }
}
function Get-Catalog81{
 if($vendor -eq 'antigravity'){return Get-AgyCatalog841}
 if($vendor -eq 'claude'){
  foreach($name in 'sonnet','opus','haiku'){[pscustomobject]@{model=$name;efforts=@('low','medium','high','xhigh','max')}}
 }else{Invoke-Server81 'catalog' $null}
}
function Assert-Chat81($T){
 if($T.cleared834 -or $T.thread -isnot [string]){throw '無法核對原對話，請先檢查看板。'}
 if(!(Test-Id81 $T.thread) -or $T.thread -eq $managerId -or $T.state -in 'working','queued' -or $T.audit -eq 'running' -or @($b.tasks|Where-Object thread -eq $T.thread).Count -ne 1){throw '請先核對對話與執行狀態。'}
 $info=Get-Project81 $T.project $T.scope
 if(!(Test-Same81 $info.folder $T.cwd)){throw '專案不符。'}
}
function Open-Chat81($T){
 Assert-Chat81 $T
 if($vendor -eq 'antigravity'){
  # Start-Process joins argv verbatim on Windows PowerShell 5.1. Quote each argument,
  # especially the session-only settings JSON, using the same encoder as the workers.
  $argv=@(Get-AgyRestricted841 'read' $null $null $false)+@('--conversation',$T.thread)
  $quoted=(@($argv | ForEach-Object {Format-Arg81 $_}) -join ' ')
  Start-Process -FilePath $cli -ArgumentList $quoted -WorkingDirectory $T.cwd -ErrorAction Stop
  return @{message='已要求在新終端唯讀開啟 Antigravity 原對話，請勿與經理同時續談。'}
 }
 if($vendor -eq 'codex'){Start-Process -FilePath "codex://threads/$($T.thread)" -ErrorAction Stop}
 else{
  $check=Start-Process81 $cli @('--help') $T.cwd
  $check.StandardInput.Close();$output=$check.StandardOutput.ReadToEndAsync();$errOut=$check.StandardError.ReadToEndAsync()
  try{if(!$check.WaitForExit(7000)){$check.Kill();throw 'CLI 檢查逾時。'}
   if($check.ExitCode -ne 0 -or $output.Result -notmatch '(?m)(^|\s)--desktop(\s|$)' -or $output.Result -notmatch '(?m)(^|\s)--resume(\s|,|$)'){throw '此版未提供桌面續談。請從經典選單複製續談指令。'}
  }finally{$check.Dispose()}
  Start-Process -ErrorAction Stop -FilePath $cli -ArgumentList @('--desktop','--resume',$T.thread) -WorkingDirectory $T.cwd
 }
 @{message='已提出開啟原對話要求，請核對桌面版。'}
}
function Remove-Chat81($T){
 Assert-Chat81 $T
 if($vendor -ne 'claude'){throw '請透過看板確認原對話。'}
 $cd=Join-Path $HOME '.claude'
 if($env:CLAUDE_CONFIG_DIR -and !(Test-Same81 $env:CLAUDE_CONFIG_DIR $cd)){throw '請由 Claude 管理自訂儲存目錄。'}
 $slug=($T.cwd -creplace '[^a-zA-Z0-9]','-')
 $projects=Join-Path $cd 'projects';$dir=Join-Path $projects $slug
 $file=Join-Path $dir ($T.thread+'.jsonl');$side=Join-Path $dir $T.thread
 foreach($p in $cd,$projects,$dir,$file,$side){Assert-Plain81 $p}
 $read=[IO.File]::Open($file,'Open','Read','None')
 try{
  $buf=[byte[]]::new([int][math]::Min(524288,$read.Length));$n=$read.Read($buf,0,$buf.Length)
  $ok=$false
  foreach($line in ($utf.GetString($buf,0,$n) -split "`n")){
   if(!$line){continue}
   try{$it=ConvertFrom-Json $line}catch{continue}
   if(!$it.cwd -or !$it.sessionId -or $it.type -notin 'user','assistant'){continue}
   if($it.sessionId -ne $T.thread -or !(Test-Same81 $it.cwd $T.cwd)){throw '無法確認對話。'}
   $ok=$true
  }
  if(!$ok){throw '未找到可核對的對話紀錄。'}
 }finally{$read.Dispose()}
 $tr=Join-Path $home81 'recycle';New-Directory81 $tr
 $dest=Join-Path $tr (New-Id81);New-Directory81 $dest
 $saved=Join-Path $dest ($T.thread+'.jsonl')
 [IO.File]::Move($file,$saved)
 try{if([IO.Directory]::Exists($side)){[IO.Directory]::Move($side,(Join-Path $dest $T.thread))}}
 catch{[IO.File]::Move($saved,$file);throw}
 $dest
}
function Send-Native81([string]$Text){
 if($vendor -ne 'codex'){throw '只有 Codex 使用本機 queue。'}
 $f=Join-Path $nativeDir 'thread.json'
 if(![IO.File]::Exists($f)){throw '尚未連上原生對話。請在 Codex 要求核對 dispatch_list 及看板回覆。'}
 $info=Get-Json81 $f
 if(!(Test-Id81 $info.id) -or !(Test-Same81 $info.cwd $work)){throw '無法確認經理對話。'}
 $pr=Start-Process81 $cli @('queue','--thread',$info.id,'--message',$Text) $work
 $out=$pr.StandardOutput.ReadToEndAsync();$errTask=$pr.StandardError.ReadToEndAsync();$pr.StandardInput.Close()
 try{
  if(!$pr.WaitForExit(6500)){$pr.Kill();throw '通知逾時，請在原經理對話核對。'}
  if($pr.ExitCode -ne 0){throw '經理未確認通知，請手動請經理核對 dispatch_list。'}
 }finally{$pr.Dispose()}
}

# A ticket only enters this queue when its manager accepts the original worker report.
# The board lock owns all transitions. No external launches from restore, polling or reviews.
function Initialize-Desktop834 {
 if(!$b.PSObject.Properties['desktopMode834']){
  Add-Member -InputObject $b -NotePropertyName desktopMode834 -NotePropertyValue 'batch'
 }elseif($b.desktopMode834 -cnotin 'manual','each','batch'){$b.desktopMode834='manual'}
 if($vendor -eq 'antigravity'){$b.desktopMode834='manual'}
 $script:openNext834=0L
 $script:openNotice834=$null
 $script:openProbe834=$null
 $script:openDisabled834=$false
 $script:openHelp834=$null
 $script:openDirty834=$true
 foreach($card in $b.tasks){
  # A process could have exited after submitting the request but before recording its outcome.
  if($card.desktop834.state -eq 'sending'){$card.desktop834.state='unknown'}
  if($card.desktop834.state -eq 'pending' -and ($b.desktopMode834 -eq 'manual' -or $card.cleared834)){$card.desktop834.state='manual'}
 }
}
function Set-DesktopMark834($Card,[string]$Phase){
 $mark=[pscustomobject]@{thread=[string]$Card.thread;state=$Phase}
 Add-Member -InputObject $Card -NotePropertyName desktop834 -NotePropertyValue $mark -Force
}
function Get-DesktopLabel834($Card){
 if($Card.deletePending834){return '已收到刪除回覆，請再核對原 ID。'}
 if($Card.cleared834){return '原對話已處理，請繼續清理卡片。'}
 switch($Card.desktop834.state){
  'pending'{if($b.desktopMode834 -eq 'batch'){return '待整批結案後依序開啟'};return '等候開啟'}
  'manual'{return '手動開啟'}
  'sending'{return '正在送出開啟要求'}
  'sent'{return '已送出開啟要求，請在桌面版核對'}
  'opened'{return '已手動送出開啟要求'}
  'failed'{return '未能送出。請檢查桌面版，再用「桌面開啟」重試。'}
  'unknown'{return '上次送出時中斷，請手動確認。'}
  'skipped'{return '已略過自動開啟'}
  default{return ''}
 }
}
function Set-DesktopMode834($R){
 if($vendor -eq 'antigravity' -and $R.value -ne 'manual'){throw 'Antigravity 只提供手動終端續談。'}
 if($R.value -isnot [string] -or $R.value -cnotin 'manual','each','batch'){throw '無效的對話開啟方式。'}
 $b.desktopMode834=$R.value
 if($R.value -eq 'manual'){
  foreach($card in $b.tasks){if($card.desktop834.state -eq 'pending'){$card.desktop834.state='manual'}}
 }
 $script:openDirty834=$true
 $script:openDisabled834=$false
 $script:openHelp834=$null
 return @{mode=$b.desktopMode834;message='已儲存這個看板的對話開啟方式。'}
}
function Add-DesktopReady834($Card){
 if(!$Card -or $Card.state -ne 'done' -or $Card.qa -or $Card.legacy -or $Card.archived -or $Card.cleared834){return}
 if(!(Test-Id81 $Card.thread) -or $Card.batch -cnotmatch '^[a-f0-9]{32}\z'){return}
 if($Card.desktop834.thread -eq $Card.thread){return}
 if($b.desktopMode834 -eq 'manual'){Set-DesktopMark834 $Card 'manual'}else{Set-DesktopMark834 $Card 'pending'}
}
function Test-DesktopEligible834($Card){
 if(!$Card -or $Card.desktop834.state -ne 'pending' -or $b.desktopMode834 -eq 'manual' -or $Card.cleared834 -or $Card.archived -or $Card.qa -or $Card.legacy -or $Card.state -ne 'done' -or $Card.audit -eq 'running'){return $false}
 if($Card.thread -cne $Card.desktop834.thread -or $Card.batch -cnotmatch '^[a-f0-9]{32}\z' -or $jobs.ContainsKey($Card.id)){return $false}
 if($b.desktopMode834 -eq 'batch'){
  foreach($other in $b.tasks){
   if($other.batch -ne $Card.batch -or $other.legacy -or $other.qa){continue}
   if($other.state -notin 'done','cancelled' -or $other.audit -eq 'running'){return $false}
  }
 }
 return $true
}
function Show-DesktopNotice834([string]$Message){
 $script:openNotice834=@{id=New-Id81;text=$Message}
 $script:clock++
 if($Classic -or $Native){Write-Host $Message -ForegroundColor Cyan}
}
function Save-DesktopState834 {
 try{Save-Board81;return $true}
 catch{
  $script:openDisabled834=$true
  Show-DesktopNotice834 '無法保存對話狀態，已暫停自動開啟。請檢查看板。'
  return $false
 }
}
function Complete-Desktop834($Card,[bool]$Ok){
 if(!$Card){return}
 $script:openNext834=(Get-Time81)+1700
 if($Ok){
  $Card.desktop834.state='sent'
  Show-DesktopNotice834 "$($Card.id)　已送出原對話的桌面開啟要求。"
 }else{
  $Card.desktop834.state='failed'
  Show-DesktopNotice834 "$($Card.id)　桌面開啟失敗。請核對桌面版，從歷史工單手動重試。"
 }
 $null=Save-DesktopState834
}
function Start-DesktopCli834($Card,$Phase){
 # Claude's help check and the handoff must not block input or heartbeat handling.
 $argv=if($Phase -eq 'probe'){@('--help')}else{@('--desktop','--resume',[string]$Card.thread)}
 $pr=Start-Process81 $cli @($argv) $Card.cwd
 try{
  $out=$pr.StandardOutput.ReadToEndAsync()
  $err=$pr.StandardError.ReadToEndAsync()
  $pr.StandardInput.Close()
  $script:openProbe834=[pscustomobject]@{phase=$Phase;proc=$pr;out=$out;err=$err;id=$Card.id;ref=$Card.ref;thread=$Card.thread;start=Get-Time81}
 }catch{$pr.Dispose();throw}
}
function Stop-DesktopCli834{
 $job=$openProbe834
 if(!$job){return}
 $script:openProbe834=$null
 try{if(!$job.proc.HasExited){$job.proc.Kill()}}catch{}finally{$job.proc.Dispose()}
}
function Read-DesktopCli834{
 $job=$openProbe834
 $limit=if($job.phase -eq 'probe'){7500}else{22000}
 $expired=((Get-Time81)-$job.start -gt $limit)
 if(!$expired -and (!$job.proc.HasExited -or !$job.out.IsCompleted -or !$job.err.IsCompleted)){return}
 $ok=$false
 try{
  $ok=(!$expired -and $job.proc.ExitCode -eq 0)
  if($job.phase -eq 'probe'){
   $info=if($ok){$job.out.Result+"`n"+$job.err.Result}else{''}
   $script:openHelp834=($ok -and $info -match '(?m)(^|\s)--desktop(\s|$)' -and $info -match '(?m)(^|\s)--resume(\s|,|$)')
  }
 }catch{$ok=$false;if($job.phase -eq 'probe'){$script:openHelp834=$false}}
 finally{Stop-DesktopCli834}
 $script:openDirty834=$true
 if($job.phase -eq 'probe'){return}
 $card=$b.tasks|Where-Object {$_.ref -eq $job.ref -and $_.thread -eq $job.thread}|Select-Object -First 1
 if($card -and $card.desktop834.state -eq 'sending'){Complete-Desktop834 $card $ok}
}
function Update-Desktop834{
 if($vendor -eq 'antigravity'){return}
 if($openProbe834){Read-DesktopCli834;return}
 if($purgePreview834){
  if($purgePreview834.expires -gt (Get-Time81)){return}
  $script:purgePreview834=$null
 }
 if(!$openDirty834 -or $openDisabled834 -or $relay83 -or $quit -or $b.desktopMode834 -eq 'manual' -or $openNext834 -gt (Get-Time81)){return}
 $script:openDirty834=$false
 foreach($card in $b.tasks){
  if($card.desktop834.state -ne 'pending' -or !(Test-DesktopEligible834 $card)){continue}
  try{
   Assert-Chat81 $card
   if($vendor -eq 'claude' -and $null -eq $openHelp834){Start-DesktopCli834 $card 'probe';return}
   if($vendor -eq 'claude' -and !$openHelp834){throw 'Claude CLI 未提供桌面續談。'}
   # Commit a one-shot reservation before invoking the OS. Never replay an uncertain launch.
   $card.desktop834.state='sending'
   if(!(Save-DesktopState834)){return}
   if($vendor -eq 'codex'){
    $null=Open-Chat81 $card
    Complete-Desktop834 $card $true
   }elseif($vendor -eq 'claude'){Start-DesktopCli834 $card 'launch'}
   else{throw '未支援的桌面平台。'}
  }catch{Complete-Desktop834 $card $false}
  return
 }
}


function Confirm-Plain834([string]$File){
 if(!$File -or ![IO.Path]::IsPathRooted($File) -or $File.StartsWith('\\')){throw '僅限本機絕對路徑。'}
 $n=[IO.Path]::GetFullPath($File)
 while($n){
  if([IO.File]::Exists($n) -or [IO.Directory]::Exists($n)){
   $attr=[IO.File]::GetAttributes($n)
   if($attr -band ([IO.FileAttributes]::ReparsePoint -bor [IO.FileAttributes]::Offline)){throw '發現連結或離線檔案，已停止。'}
  }
  $parent=[IO.Directory]::GetParent($n)
  if(!$parent){break}
  $n=$parent.FullName
 }
}
function Get-Sum834([byte[]]$Bytes){
 $a=[Security.Cryptography.SHA256]::Create()
 try{[BitConverter]::ToString($a.ComputeHash($Bytes)).Replace('-','').ToLowerInvariant()}finally{$a.Dispose()}
}
function Get-FileSum834([string]$Path){
 Confirm-Plain834 $Path
 if([IO.FileInfo]::new($Path).Length -gt 96MB){throw '檔案過大，無法核對。'}
 Get-Sum834 ([IO.File]::ReadAllBytes($Path))
}
function Format-Label834([string]$Text){
 ($Text -replace '[\x00-\x1f\x7f-\x9f\u202a-\u202e\u2066-\u2069]',' ').Trim()
}
function Test-PathMatch834([string]$A,[string]$B){
 if(!$A -or !$B){return $false}
 if($A.StartsWith('\\?\')){$A=$A.Substring(4)}
 [IO.Path]::GetFullPath($A).TrimEnd('\','/') -eq [IO.Path]::GetFullPath($B).TrimEnd('\','/')
}
function Get-Inputs834($Card){
 if($Card.ref -cnotmatch '^[a-f0-9]{32}\z' -or $Card.code -cnotmatch '^[a-zA-Z0-9][a-zA-Z0-9_-]{0,69}\z'){throw '工單代碼不符。'}
 $folder=Join-Path $docs ($Card.code+'-'+$Card.ref.Substring(0,12))
 Confirm-Plain834 $folder
 if(@($board.tasks|Where-Object {$_.project -eq $Project -and $_.ref -like ($Card.ref.Substring(0,12)+'*')}).Count -ne 1){throw '工單資料夾識別碼重複。'}
 $request="# $($Card.code)　$($Card.title)`n`n$($Card.details)`n`n$($Card.cwd)`n$($Card.scopeDir)`n"+($Card.rules -join "`n")
 $take=@();$keep=@()
 if([IO.Directory]::Exists($folder)){
  foreach($file in [IO.Directory]::GetFileSystemEntries($folder)){
   $leaf=[IO.Path]::GetFileName($file)
   if(![IO.File]::Exists($file) -or ($leaf -cne 'request.md' -and $leaf -cnotmatch '^report-[0-9]{3,9}\.md\z')){$keep+=Format-Label834 $leaf;continue}
   Confirm-Plain834 $file
   if([IO.FileInfo]::new($file).Length -gt 2MB){throw '工單文件異常，請先核對。'}
   $sum=Get-FileSum834 $file
   if($leaf -ceq 'request.md'){
    if($sum -cne (Get-Sum834 $utf.GetBytes($request))){throw "工單 $($Card.id) 的原始需求檔與看板不符，已停止。"}
   }else{
    $n=[int]$leaf.Substring(7,$leaf.Length-10)
    if($n -lt 1 -or $n -gt [int]$Card.turn -or $leaf -cne ('report-{0:D3}.md' -f $n)){$keep+=Format-Label834 $leaf;continue}
    if($n -eq [int]$Card.turn -and $Card.result -and $sum -cne (Get-Sum834 $utf.GetBytes([string]$Card.result))){throw "工單 $($Card.id) 的最後一份回報已改變，已停止。"}
   }
   if([IO.File]::GetAttributes($file) -band [IO.FileAttributes]::ReadOnly){throw "工單 $($Card.id) 含唯讀文件。"}
   $take+=@([pscustomobject]@{path=$file;hash=$sum})
  }
 }
 if($take.Count -and ![IO.File]::Exists((Join-Path $folder 'request.md')) -and !$Card.cleared834){throw "無法核對 $($Card.id) 的原始需求，已停止。"}
 [pscustomobject]@{ticket=$Card;folder=$folder;files=$take;kept=$keep}
}
function Test-BoardDelete834($Card,[string]$Kind){
 if($vendor -eq 'antigravity'){return $false}
 if(!$Card -or $Card.legacy -or $Card.id -cnotmatch '^T[0-9]{2,10}\z' -or $Card.ref -cnotmatch '^[a-f0-9]{32}\z' -or $Card.thread -isnot [string] -or !(Test-Id81 $Card.thread)){return $false}
 if($Card.cleared834 -and $Card.cleared834 -cne "$Kind/$($Card.ref)/$($Card.thread)"){return $false}
 if($Card.desktop834.state -eq 'sending' -or $Card.state -notin 'done','cancelled','ask' -or $Card.audit -eq 'running' -or $Card.reply -or $jobs.ContainsKey($Card.id)){return $false}
 if($Card.state -eq 'ask' -and ($Kind -ne 'full' -or $Card.owner -ne $owner)){return $false}
 return $true
}
function Assert-Delete834($Card,[string]$Kind){
 if(!(Test-BoardDelete834 $Card $Kind) -or $relay83 -or $Card.thread -eq $managerId -or @($b.tasks|Where-Object thread -eq $Card.thread).Count -ne 1){throw '無法核對唯一原對話，或正在工作、交接或傳送答覆。請稍後重新選取。'}
 if(@($b.tasks|Where-Object {$_.state -notin 'done','cancelled' -and ($_.after -contains $Card.id -or $_.sources -contains $Card.id)}).Count){throw '其他進行中的工單仍依賴此卡，請先處理相關工單。'}
 $projectInfo=Get-Project81 $Card.project $Card.scope
 if(!$Card.project -or $Card.project -match '[\\/]' -or !(Test-PathMatch834 $projectInfo.folder $Card.cwd)){throw '對話與專案位置不符。'}
}
function Get-BoardFiles834($Card){
 $board=$b;$Project=$Card.project
 $docs=Get-SafePath81 $taskDir $Project
 $plan=Get-Inputs834 $Card
 $sums=@($plan.files|Sort-Object path|ForEach-Object {$_.path+'='+$_.hash})
 $sig=Get-Hash81 (ConvertTo-Text81 @($plan.folder,$sums,$Card.id,$Card.ref,$Card.rev,$Card.state,$Card.thread,$Card.title,$Card.cwd,$Card.cleared834))
 Add-Member -InputObject $plan -NotePropertyName signature -NotePropertyValue $sig
 return $plan
}
function Assert-PreviewFiles834($Plan){
 $fresh=Get-BoardFiles834 $Plan.ticket
 if($fresh.signature -cne $Plan.signature){throw '工單或文件已變更。請重新核對刪除清單。'}
}
function New-DeletePreview834($Card){
 Assert-Delete834 $Card 'full'
 $p=Get-BoardFiles834 $Card
 $script:purgePreview834=@{token=New-Id81;signature=$p.signature;ref=$Card.ref;expires=(Get-Time81)+300000}
 $notice=if($Card.cleared834){
  if($Card.deletePending834){'已收到刪除回覆。只重新核對原對話是否已刪除，再處理文件與卡片。'}else{'已經處理原對話。只接續清理列出的文件與卡片。'}
 }elseif($vendor -eq 'codex'){'將永久刪除 Codex 原對話、這張卡及列出的文件。請先關閉原對話。'}
 else{'將 Claude 本機工作紀錄移至 Pixel Manager 回收區，永久刪除這張卡及列出的文件。保留雲端對話。'}
 $phrase=$Card.thread.Substring($Card.thread.Length-6)
 if($Card.state -eq 'ask'){$phrase="CANCEL $($Card.id) $phrase";$notice='此卡仍待回答。確認後一併取消，不會代答。'+$notice}
 return [ordered]@{token=$purgePreview834.token;notice=$notice;folder=$p.folder;files=@($p.files|ForEach-Object {[IO.Path]::GetFileName($_.path)});keepCount=$p.kept.Count;phrase=$phrase;id=$Card.id;thread=$Card.thread;title=Format-Label834 $Card.title;project=Format-Label834 $Card.project}
}
function Save-DeleteReceipt834($Card,[string]$Kind,[bool]$Pending){
 Add-Member -InputObject $Card -NotePropertyName cleared834 -NotePropertyValue "$Kind/$($Card.ref)/$($Card.thread)" -Force
 Add-Member -InputObject $Card -NotePropertyName deletePending834 -NotePropertyValue $Pending -Force
 if($Card.state -eq 'ask'){$Card.state='cancelled';$Card.question=''}
 Set-DesktopMark834 $Card 'skipped'
 $Card.rev++
 $pendingNotices.Remove($Card.id)
 Save-Board81
}
function Remove-BoardTicket834($Card,$Request){
 $full=($Request.op -eq 'purge')
 $kind=if($full){'full'}else{'chat'}
 Assert-Delete834 $Card $kind
 $plan=$null
 $phrase=$Card.thread.Substring($Card.thread.Length-6)
 if($full){
  $preview=$purgePreview834
  if(!$preview -or $Request.token -isnot [string] -or $preview.token -cne $Request.token -or $preview.ref -cne $Card.ref -or $preview.expires -lt (Get-Time81)){throw '預覽已失效，請重新核對工單。'}
  $script:purgePreview834=$null
  $plan=Get-BoardFiles834 $Card
  if($preview.signature -cne $plan.signature){throw '工單或文件已變更，請重新預覽。'}
  if($Card.state -eq 'ask'){$phrase="CANCEL $($Card.id) $phrase"}
 }
 if($Request.closed -isnot [bool] -or !$Request.closed -or $Request.confirm -isnot [string] -or $Request.confirm -cne $Card.thread -or $Request.pin -isnot [string] -or $Request.pin -cne $phrase){throw '確認文字或對話 ID 不符，已取消。'}
 $where=''
 if(!$Card.cleared834){
  Assert-Chat81 $Card
  if($vendor -eq 'codex'){$where=Invoke-Server81 'delete' $Card $kind $plan}
  elseif($vendor -eq 'claude') {
   if($full){Assert-PreviewFiles834 $plan}
   $where=Remove-Chat81 $Card
   Save-DeleteReceipt834 $Card $kind $false
  }else{throw '未知平台。'}
 }elseif($Card.deletePending834){
  if($vendor -ne 'codex'){throw '請核對對話來源。'}
  $where=Invoke-Server81 'checkGone' $Card $kind $plan
 }
 if($Card.deletePending834){throw '未能核對原對話，卡片與文件已保留。'}
 $count=0
 if($full){
  try{
   Confirm-Plain834 $plan.folder
   foreach($f in $plan.files){
    if((Get-FileSum834 $f.path) -cne $f.hash){throw '文件內容已變更。'}
   }
   foreach($f in @($plan.files|Sort-Object { [int]([IO.Path]::GetFileName($_.path) -ceq 'request.md') })){
    if((Get-FileSum834 $f.path) -cne $f.hash){throw '文件內容已變更。'}
    [IO.File]::Delete($f.path)
    $count++
   }
   Confirm-Plain834 $plan.folder
   if([IO.Directory]::Exists($plan.folder) -and ![IO.Directory]::GetFileSystemEntries($plan.folder).Length){[IO.Directory]::Delete($plan.folder,$false)}
  }catch{throw "原對話已處理，已刪 $count 份文件。卡片保留，請核對剩餘文件再接續清理。"}
 }
 $original=$b.tasks
 $b.tasks=@($b.tasks|Where-Object id -ne $Card.id)
 $pendingNotices.Remove($Card.id)
 try{Save-Board81}catch{$b.tasks=$original;throw '原對話已處理，卡片尚未保存。請重新核對。'}
 $message=if($vendor -eq 'codex'){"$($Card.id) 已永久刪除 Codex 原對話並移卡。"}else{"$($Card.id) 已移卡，Claude 本機紀錄已移至回收區。"}
 if($full){$message+="已刪除 $count 份派工文件，保留匯出檔及專案。"}else{$message+='已保留工單文件及專案。'}
 return @{message=$message;location=$where}
}
