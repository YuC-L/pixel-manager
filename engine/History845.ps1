# Validate identity and activity against the local transcript. No transcript text
# or paths are copied into the recent list. One bounded cache per manager.
function Find-Log845([string]$Sid,[long]$At,[string]$Folder){
 if(!(Test-Id81 $Sid) -or !$Folder){return}
 if($vendor -eq 'claude'){
  $base=if($env:CLAUDE_CONFIG_DIR){$env:CLAUDE_CONFIG_DIR}else{Join-Path $HOME '.claude'}
  $root845=Join-Path $base 'projects'
  $home845=Join-Path $root845 ($Folder -creplace '[^a-zA-Z0-9]','-')
  $candidate=Join-Path $home845 "$Sid.jsonl"
  Confirm-Plain834 $candidate
  if([IO.File]::Exists($candidate)){return $candidate}
  # Alternate separators and long project names differ between Claude versions.
  Confirm-Plain834 $root845
  $found=@(foreach($dir in [IO.Directory]::GetDirectories($root845)){
   if([IO.File]::GetAttributes($dir) -band ([IO.FileAttributes]::ReparsePoint -bor [IO.FileAttributes]::Offline)){continue}
   $f=Join-Path $dir "$Sid.jsonl"
   if([IO.File]::Exists($f)){Confirm-Plain834 $f;$f}
  })
  if($found.Count -eq 1){return $found[0]}
  return
 }
 $base=if($env:CODEX_HOME){$env:CODEX_HOME}else{Join-Path $HOME '.codex'}
 $root845=Join-Path $base 'sessions'
 $days=@([datetime]::Now,[datetime]::UtcNow,[datetime]::Now.AddDays(-1))
 foreach($ms in $At,([convert]::ToInt64($Sid.Replace('-','').Substring(0,12),16))){
  try{$time845=[DateTimeOffset]::FromUnixTimeMilliseconds($ms);$days+=@($time845.LocalDateTime,$time845.UtcDateTime)}catch{}
 }
 $dirs=@($days|ForEach-Object {$_.ToString('yyyy/MM/dd',[cultureinfo]::InvariantCulture)}|Select-Object -Unique)
 foreach($day in $dirs){
  $dir=Join-Path $root845 $day
  if(![IO.Directory]::Exists($dir)){continue}
  Confirm-Plain834 $dir
  $found=@([IO.Directory]::GetFiles($dir,"rollout-*-$Sid.jsonl")|Where-Object {[IO.Path]::GetFileName($_).EndsWith("-$Sid.jsonl")})
  if($found.Count -eq 1){Confirm-Plain834 $found[0];return $found[0]}
  if($found.Count){return}
 }
}
function Read-Activity845([string]$Path,[string]$Sid,[string]$Folder){
 $stream=[IO.File]::Open($Path,'Open','Read','ReadWrite, Delete')
 try{
  $bytes=[byte[]]::new([int][Math]::Min(1048576L,$stream.Length))
  $n=0
  while($n -lt $bytes.Length){
   $got=$stream.Read($bytes,$n,$bytes.Length-$n)
   if(!$got){break}
   $n+=$got
  }
  $full=($n -eq $stream.Length)
 }finally{$stream.Dispose()}
 if(!$n){return}
 if(!$full){$n=[array]::LastIndexOf($bytes,[byte]10,$n-1)+1}
 $text845=[Text.UTF8Encoding]::new($false,$true).GetString($bytes,0,$n).TrimStart([char]0xfeff)
 $verified=$false;$uncertain=!$full;$turn=$false;$prompt845='';$count=0
 foreach($line in ($text845 -split "`n")){
  if(!$line.Trim()){continue}
  if((++$count) -gt 256){$uncertain=$true;break}
  $e=ConvertFrom-Json -InputObject $line -ErrorAction Stop
  if(!$e.type){return}
  $raw=$null
  if($vendor -eq 'codex'){
   $p=$e.payload
   if($e.type -eq 'session_meta'){
    if($p.id -cne $Sid -or !(Test-PathMatch834 $p.cwd $Folder) -or $p.source -notin 'cli','exec' -or $p.forked_from_id){return}
    $verified=$true;continue
   }
   if(!$verified){return}
   if($e.type -eq 'event_msg' -and $p.type -eq 'user_message'){$raw=$p.message}
   elseif($e.type -eq 'response_item' -and $p.type -eq 'message' -and $p.role -eq 'user'){$raw=$p.content}
   elseif($e.type -eq 'event_msg' -and $p.type -in 'task_started','turn_started','task_complete','turn_complete','turn_completed','agent_message'){$turn=$true;continue}
   elseif($e.type -eq 'turn_context' -or ($e.type -eq 'event_msg' -and $p.type -eq 'token_count') -or ($e.type -eq 'response_item' -and $p.role -in 'developer','system')){continue}
   else{$uncertain=$true;continue}
  }else{
   if($e.isSidechain -or ($e.sessionId -and $e.sessionId -cne $Sid) -or ($e.cwd -and !(Test-PathMatch834 $e.cwd $Folder))){return}
   if($e.sessionId -ceq $Sid -and $e.cwd){$verified=$true}
   if($e.type -eq 'assistant'){$turn=$true;continue}
   if($e.type -eq 'user' -and !$e.isMeta -and $e.sessionId -ceq $Sid -and $e.cwd -and $e.message.role -eq 'user'){$raw=$e.message.content}
   elseif($e.type -in 'system','file-history-snapshot','progress','queue-operation' -or $e.isMeta){continue}
   else{$uncertain=$true;continue}
  }
  $msg=if($raw -is [string]){$raw}else{($raw|Where-Object {$_.type -in 'text','input_text'}|ForEach-Object {$_.text}) -join ' '}
  if(!$msg -or !$msg.Trim()){$uncertain=$true;continue}
  if($msg -match '^\s*(?:/(?:model|status|effort|help|resume|exit|quit|clear|config|context|permissions|cost|usage)(?:\s|$)|# AGENTS\.md instructions|<(?:environment_context|permissions|system-|user_instructions|local-command-|command-name|command-message|command-args|task-notification|system-reminder))'){continue}
  $prompt845=Format-Label834 (Hide-Secret82 $msg 55)
  if($prompt845){break}
 }
 if(!$verified){return}
 if($prompt845){return @{state='valid';title=$prompt845}}
 if(!$uncertain -and !$turn){return @{state='empty';title='已確認空白的啟動紀錄'}}
}
function Get-Activity845([string]$Sid,[long]$At,[string]$Folder=$work,[switch]$Fresh){
 $unknown=@{state='unknown';title='尚未核對的經理對話';stamp=''}
 try{
  if(!$script:activityCache845){$script:activityCache845=@{}}
  $path=Find-Log845 $Sid $At $Folder
  if(!$path){return $unknown}
  $meta=[IO.FileInfo]::new($path)
  $stamp=Get-Hash81 "$vendor/$Sid/$Folder/$path/$($meta.Length)/$($meta.LastWriteTimeUtc.Ticks)"
  $old=$script:activityCache845[$Sid]
  if(!$Fresh -and $old.stamp -ceq $stamp){return $old}
  $result=Read-Activity845 $path $Sid $Folder
  if(!$result){return $unknown}
  $result.stamp=$stamp
  $result.path=$path
  if($script:activityCache845.Count -ge 24){$script:activityCache845.Clear()}
  $script:activityCache845[$Sid]=$result
  return $result
 }catch{return $unknown}
}
function Assert-Manager845([string]$Sid,[switch]$AllowCurrent){
 if($vendor -notin 'codex','claude' -or !(Test-Id81 $Sid) -or $relay83 -or @($b.tasks|Where-Object thread -eq $Sid).Count){throw '請先完成交接並核對經理身分。'}
 $rows=@($b.managers843|Where-Object id -eq $Sid)
 if($rows.Count -ne 1 -or $rows[0].id -cne $Sid){throw '紀錄已變更，請重新整理。'}
 if(!$AllowCurrent -and ($Sid -eq (Get-CurrentManager843) -or $Sid -eq $managerId -or $Sid -eq $script:seenSid843)){throw '本次經理仍在使用，請結束後再處理。'}
 return $rows[0]
}
function Get-History845 {
 if($vendor -notin 'codex','claude'){throw '此平台不支援。'}
 $active=Get-CurrentManager843
 $list=@(foreach($r in $b.managers843){
  if(!(Test-Id81 $r.id) -or @($b.tasks|Where-Object thread -eq $r.id).Count){continue}
  $data=Get-Activity845 $r.id $r.at
  $key=Get-Hash81 "$owner/$vendor/$($r.id)/$($r.at)/$($r.deletePending834)"
  $using845=$r.id -eq $active -or $r.id -eq $script:seenSid843 -or $r.id -eq $managerId
  @{id=$r.id;at=$r.at;key=$key;active=$using845;state=$data.state;title=$data.title;pending=[bool]$r.deletePending834;note=$r.note}
 })
 @{items=$list;current=([bool]($active -and ($list|Where-Object {$_.id -eq $active -and $_.state -eq 'valid'})))}
}
function Undo-Manager845 {
 $undo=$script:undoManager845
 if(!$undo -or $relay83 -or $undo.until -lt (Get-Time81) -or $undo.after -cne (Get-Hash81 (ConvertTo-Text81 $b.managers843))){throw '清單已更新或已逾時，無法復原。'}
 $b.managers843=@($undo.prior);$script:undoManager845=$null
 Save-Board81
 @{message='已復原移出的紀錄。'}
}
function Invoke-History845($R){
 if($vendor -notin 'codex','claude' -or $relay83){throw '請先核對平台及交接狀態。'}
 if($R.action -ceq 'list'){return Get-History845}
 if($R.action -ceq 'undo'){return Undo-Manager845}
 if($R.action -cnotin 'hide','empty','preview','delete','verify'){throw '無效的經理操作。'}
 if($nativeMode -and $Resume -and !(Test-Id81 (Get-CurrentManager843))){throw '尚未核對續談中的經理，請稍後再操作。'}
 $list=Get-History845
 if($R.action -ceq 'empty'){
  $candidates=@($list.items|Where-Object {!$_.active -and !$_.pending -and $_.state -eq 'empty'})
  if(!$candidates.Count -or $R.keys -isnot [array] -or ($R.keys -join ',') -cne ($candidates.key -join ',')){throw '清單已改變，請重新核對空白紀錄。'}
  foreach($item in $candidates){
   $null=Assert-Manager845 $item.id
   if((Get-Activity845 $item.id $item.at -Fresh).state -ne 'empty'){throw '對話有變動，已保留清單。'}
  }
  $ids=@($candidates.id)
 }else{
  $rec=Assert-Manager845 $R.id
  $item=$list.items|Where-Object id -ceq $rec.id
  if(!$item -or $R.key -isnot [string] -or $item.key -cne $R.key){throw '紀錄已變動，請重新核對。'}
  if($rec.deletePending834 -and $R.action -ne 'verify'){throw '刪除已送出，請只核對結果。'}
  $ids=@($rec.id)
 }
 if($R.action -in 'hide','empty'){
  $before=@($b.managers843)
  $b.managers843=@($before|Where-Object id -notin $ids)
  $script:undoManager845=@{prior=$before;after=Get-Hash81 (ConvertTo-Text81 $b.managers843);until=(Get-Time81)+60000}
  Save-Board81
  return @{message="已移出 $($ids.Count) 筆清單紀錄。原對話保留。";undo=$true}
 }
 $script:undoManager845=$null
 if($R.action -eq 'verify'){
  if(!$rec.deletePending834 -or $vendor -ne 'codex' -or $rec.thread -cne $rec.id -or $rec.cleared834 -cne "manager845/$($rec.ref)/$($rec.id)"){throw '找不到對應的刪除回覆。'}
  $null=Invoke-Server81 'checkGone' $rec 'manager845'
 }else{
  $data=Get-Activity845 $rec.id $rec.at -Fresh
  if($data.state -ne 'valid' -or !$data.stamp){throw '無法核對原對話，已保留紀錄。'}
  if($R.action -eq 'preview'){
   $script:managerPreview845=@{token=New-Id81;id=$rec.id;key=$item.key;stamp=$data.stamp;until=(Get-Time81)+90000}
   return @{token=$script:managerPreview845.token;title=$data.title;id=$rec.id}
  }
  $p=$script:managerPreview845;$script:managerPreview845=$null
  if(!$p -or $R.token -isnot [string] -or $p.token -cne $R.token -or $p.until -lt (Get-Time81) -or $p.key -cne $item.key -or $p.id -cne $rec.id -or $p.stamp -cne $data.stamp -or $R.closed -isnot [bool] -or !$R.closed){throw '確認已過期或對話有變動，請重新預覽。'}
  $card=[pscustomobject]@{id=$rec.id;thread=$rec.id;cwd=$work;ref=New-Id81;stamp=$data.stamp;path=$data.path}
  if($vendor -eq 'codex'){$null=Invoke-Server81 'delete' $card 'manager845'}
  else{$null=Remove-Chat81 $card -Manager845}
 }
 $b.managers843=@($b.managers843|Where-Object id -ne $rec.id)
 Save-Board81
 @{message=if($vendor -eq 'codex'){'已確認本機原對話與索引移除。桌面側欄須另行核對，若仍有標題，請完整退出 Codex 再開啟。'}else{'Claude 經理原對話已移至本機回收資料夾。'}}
}

function Assert-Activity845($Card){
 $r=Assert-Manager845 $Card.thread
 $fresh=Get-Activity845 $r.id $r.at -Fresh
 if($fresh.state -ne 'valid' -or $fresh.path -cne $Card.path -or $fresh.stamp -cne $Card.stamp){throw '對話內容有變動，請重新核對。'}
}
function Assert-Open845([string]$Sid,[long]$At,[string]$Folder,[switch]$Manager){
 if($vendor -notin 'codex','claude'){return}
 $data=Get-Activity845 $Sid $At $Folder -Fresh
 if($data.state -ne 'valid'){throw '本機紀錄待核對，未送出桌面要求。請確認對話已有訊息、帳號及工作目錄正確。'}
 if($vendor -eq 'codex' -and $Manager){
  # Check the persisted thread in a separate app-server, not just the CLI status line.
  $null=Invoke-Server81 'resume845' ([pscustomobject]@{thread=$Sid;cwd=$Folder;path=$data.path}) 'manager845'
 }
}
