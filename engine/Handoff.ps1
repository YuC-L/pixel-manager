# A hand-off rotates only the manager. The office lease, board, workers, and pending replies stay alive.
$script:transfer82=$null
$script:preview82=$null
$script:meterCache82=$null
$script:logCache82=$null
# Freeze options at launch. The board may already contain the choice for the next manager.
$script:meterLaunch834=@{}
function Get-Launch82($Folder){
 $opts=@(Get-McpArgs81 manager $Folder)+@(Get-ModelArgs81 $b.models.manager)
 if($vendor -eq 'codex'){
  if($WebTerminal -and $useScrollback834){$opts=@('--no-alt-screen')+$opts}
  if($explicitEmbedded818){$opts=@('--no-daemon')+$opts}
  $opts+=@('-c','tui.status_line_provider={server="pixel",tool="ember_status"}')
  if($cfg.theme){$opts+=@('-c','tui.theme="ember-pixel-ink"')}
  if($WebTerminal){Save-Text81 (Join-Path $Folder dashboard82) '1'}
 }elseif($vendor -eq 'antigravity'){
  $opts+=@(Get-AgyRestricted841 'native' $Folder $null $false)
 }elseif($vendor -eq 'claude' -and $WebTerminal){
  # Scoped to this interactive manager, no writes to the user's Claude settings.
  $hook=Join-Path $engine 'ClaudeStatus.ps1'
  $file=Join-Path $Folder 'settings82.json'
  if(($psExe+$hook+$Folder) -notmatch '["`%!$\r\n]'){
   $cmd=('"{0}" -NoLogo -NoProfile -NonInteractive -File "{1}" -Box "{2}"' -f $psExe,$hook,$Folder).Replace('\','/')
   Save-Text81 $file (ConvertTo-Text81 @{statusLine=@{type='command';command=$cmd}})
   $opts+=@('--settings',$file)
  }
 }
 foreach($prior834 in @($meterLaunch834.Keys)){
  if($prior834 -ne $nativeDir){$meterLaunch834.Remove($prior834)}
 }
 $script:meterLaunch834[$Folder]=@{model=[string]$b.models.manager.model;effort=[string]$b.models.manager.effort}
 $opts
}
function Test-TranscriptFolder82([string]$Path){
 if(!$Path){return $false}
 if($Path.StartsWith('\\?\') -and $Path.Substring(4) -match '^[A-Za-z]:\\'){$Path=$Path.Substring(4)}
 Test-Same81 $Path $work
}
function Read-Log82([string]$Sid){
 if($vendor -eq 'antigravity' -or !(Test-Id81 $Sid)){return}
 $now=Get-Time81
 if($logCache82.sid -eq $Sid -and $now-$logCache82.at -lt 3200){return $logCache82}
 $out=@{sid=$Sid;at=$now;items=@();model='';effort='';context=$null;busy=$false}
 $prior=$logCache82;$script:logCache82=$out
 try{
  if($vendor -eq 'codex'){
   $base=if($env:CODEX_HOME){$env:CODEX_HOME}else{Join-Path $HOME '.codex'}
   $sessions=Join-Path $base 'sessions'
   $dates=@([datetime]::Now,[datetime]::UtcNow,[datetime]::Now.AddDays(-1))
   try{$stamp=[datetimeoffset]::FromUnixTimeMilliseconds([convert]::ToInt64($Sid.Replace('-','').Substring(0,12),16));$dates+=@($stamp.LocalDateTime,$stamp.UtcDateTime)}catch{}
   $path=$null
   foreach($day in $dates){
    $dir=Get-SafePath81 $sessions $day.ToString('yyyy/MM/dd',[cultureinfo]::InvariantCulture)
    if([IO.Directory]::Exists($dir)){
     $matchFiles=[IO.Directory]::GetFiles($dir,"rollout-*-$Sid.jsonl")
     if($matchFiles.Count -eq 1){$path=$matchFiles[0];break}
    }
   }
  }else{
   $base=if($env:CLAUDE_CONFIG_DIR){$env:CLAUDE_CONFIG_DIR}else{Join-Path $HOME '.claude'}
   $dir=Join-Path $base 'projects';Assert-Plain81 $dir
   $path=$null
   foreach($folder in [IO.Directory]::EnumerateDirectories($dir)){
    $file=Join-Path $folder "$Sid.jsonl"
    if([IO.File]::Exists($file)){Assert-Plain81 $folder;$path=$file;break}
   }
  }
  if(!$path){return $out}
  Assert-Plain81 $path
  $tick=[IO.File]::GetLastWriteTimeUtc($path).Ticks
  if($prior.sid -eq $Sid -and $prior.tick -eq $tick -and $prior.path -eq $path){
   $prior.at=$now;$script:logCache82=$prior;return $prior
  }
  $out.path=$path;$out.tick=$tick
  $stream=[IO.File]::Open($path,'Open','Read','ReadWrite, Delete')
  try{
   $buf=[byte[]]::new(262144)
   if($vendor -eq 'codex'){
    $count=$stream.Read($buf,0,$buf.Length)
    $head=ConvertFrom-Json (($utf.GetString($buf,0,$count) -split "\n",2)[0])
    if($head.type -ne 'session_meta' -or $head.payload.id -ne $Sid -or !(Test-TranscriptFolder82 $head.payload.cwd)){return $out}
   }
   $stream.Position=[Math]::Max([long]0,[long]($stream.Length-$buf.Length))
   $offset=$stream.Position;$count=$stream.Read($buf,0,$buf.Length)
  }finally{$stream.Dispose()}
  foreach($line in ($utf.GetString($buf,0,$count) -split "\n")){
   if($offset){$offset=0;continue}
   if(!$line.Trim() -or $line.Length -gt 64000){continue}
   if($line -notmatch '"(user|assistant|turn_context|token_count|task_started|task_complete|turn_aborted)"'){continue}
   try{$e=ConvertFrom-Json $line}catch{continue}
   if($vendor -eq 'codex'){
    $p=$e.payload
    if($e.type -eq 'turn_context'){$out.model=Get-Name82 $p.model;$out.effort=Get-Effort834 $p.effort $p.reasoning_effort $p.reasoningEffort $p.reasoning_level $p.collaboration_mode.settings.reasoning_effort}
    if($e.type -eq 'event_msg'){
     if($p.type -in 'task_complete','turn_aborted','task_started'){$out.busy=($p.type -eq 'task_started')}
     if($p.type -eq 'token_count' -and $p.info.model_context_window -gt 0 -and $null -ne $p.info.last_token_usage.total_tokens){
      $out.context=Get-Percent82 ([Math]::Min(100.0,100.0*$p.info.last_token_usage.total_tokens/$p.info.model_context_window))
     }
    }
    if($e.type -ne 'response_item' -or $p.type -ne 'message'){continue}
   }else{
    if($e.sessionId -ne $Sid -or !$e.cwd -or !(Test-TranscriptFolder82 $e.cwd) -or $e.isSidechain -or $e.isMeta -or $e.type -notin 'user','assistant'){continue}
    $p=$e.message
   }
   if($p.role -notin 'user','assistant'){continue}
   $text=if($p.content -is [string]){$p.content}else{($p.content|Where-Object type -in 'text','input_text','output_text'|ForEach-Object {$_.text}) -join ' '}
   if(!$text -or $text -match '^\s*(<environment_context|# AGENTS\.md|<system-|<user_instructions|<permissions)'){continue}
   $out.items+=@([pscustomobject]@{who=$p.role;text=(Hide-Secret82 $text 470)})
   if($out.items.Count -gt 6){$out.items=$out.items[-6..-1]}
  }
 }catch{}
 return $out
}
function Get-EffortMeter834($Live,$Log,$Launch,[string]$Session){
 $value=Get-Effort834 $Live.effort
 if($value){return @{value=$value;source='live'}}
 $model=Get-Name82 $Live.modelId $Live.model
 $active=$model -replace '[ _-]',''
 # A prior model's last turn must not masquerade as the new model's effort.
 if($Session -and $Log.sid -ceq $Session -and $Log.model -and (!$active -or $active -eq ($Log.model -replace '[ _-]',''))){
  $value=Get-Effort834 $Log.effort
  if($value){return @{value=$value;source='turn'}}
 }
 $value=Get-Effort834 $Launch.effort
 if($value -and $Launch.model){
  if(!$active){$active=([string]$Log.model) -replace '[ _-]',''}
  if(!$active -or $active -eq ($Launch.model -replace '[ _-]','')){return @{value=$value;source='launch'}}
 }
 return @{value='';source='missing'}
}
function Get-Meter82 {
 $now=Get-Time81
 if($meterCache82 -and ($now-$meterCache82.at -lt 1750)){return $meterCache82}
 $m=$null;$log=$null
 if($nativeMode -and $nativeDir){
  try{$m=Get-Json81 (Join-Path $nativeDir metrics82.json)}catch{}
  if(!(Test-Id81 $m.sid) -and $vendor -eq 'codex'){
   try{$m=@{sid=(Get-Json81 (Join-Path $nativeDir thread.json)).id}}catch{}
  }
  $log=Read-Log82 $m.sid
 }elseif(!$nativeMode -and $managerId){$log=Read-Log82 $managerId}
 $sid=if($nativeMode){[string]$m.sid}else{[string]$managerId}
 if(!(Test-Id81 $sid)){$sid=''}
 $ram=$null
 try{
  if($env:OS -eq 'Windows_NT'){
   if(!$script:pc82){Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction Stop;$script:pc82=New-Object Microsoft.VisualBasic.Devices.ComputerInfo}
   $ram=[math]::Round(100-100*$pc82.AvailablePhysicalMemory/$pc82.TotalPhysicalMemory)
  }
 }catch{}
 $context=Get-Percent82 $m.context $log.context
 $launch834=if($nativeMode -and $nativeDir){$meterLaunch834[$nativeDir]}else{$null}
 $eff834=Get-EffortMeter834 $m $log $launch834 $sid
 $script:meterCache82=@{at=$now;sid=$sid;ram=$ram;context=$context;estimate=($null -eq $m.context -and $null -ne $context);short=Get-Percent82 $m.short;week=Get-Percent82 $m.week;model=Get-Name82 $m.model $log.model;effort=$eff834.value;effortSource=$eff834.source;busy=($managerBusy -or $log.busy);received=[bool]$transfer82.read;receipt=[string]$transfer82.id}
 return $meterCache82
}
function Hide-Secret82($Text,[int]$Cap=500){
 $s=Limit-Text81 $Text ($Cap+240)
 if($s -match '-----BEGIN .+PRIVATE KEY'){return '［已略過金鑰］'}
 $s=$s -replace '(?im)((?:api.?key|secret|passw(?:or)?d|access.?token|token|authorization|密碼|金鑰)["\x27]?\s*[:=]\s*|bearer\s+)[^\r\n]+','$1［已遮蔽］'
 $s=$s -replace '(?i)(sk-[a-z0-9_-]{10,}|gh[pousr]_[a-z0-9_]{12,}|github_pat_[a-z0-9_]+|https?://\S+[#?]\S+|https?://\S+:\S+@\S+|[a-z0-9+/_=-]{50,})','［已遮蔽］'
 Limit-Text81 $s $Cap
}
function Get-Git82($Ticket){
 $where=if($Ticket){"$($Ticket.project)/$($Ticket.scope)"}else{'經理目錄'}
 try{
  $dir=if($Ticket){(Get-Project81 $Ticket.project $Ticket.scope).scope_dir}else{$work}
  if(!$dir -or !(Test-Path -LiteralPath (Join-Path $dir '.git'))){return "$where · 此目錄沒有 Git 紀錄"}
  $git=(Get-Command git -CommandType Application -ErrorAction Stop|Select-Object -First 1).Source
  $rows=@("$where")
  foreach($verb in 'status','log'){
   $av=@('--no-optional-locks','-c','core.fsmonitor=false','-c','core.quotePath=false','-c','log.showSignature=false','--no-pager')
   if($verb -eq 'status'){$av+=@('status','--short','--branch','--untracked-files=normal','--ignore-submodules=all')}else{$av+=@('log','-4','--oneline','--no-decorate','--no-show-signature')}
   $pr=Start-Process81 $git $av $dir
   try{
    $stdout=$pr.StandardOutput.ReadToEndAsync();$stderr=$pr.StandardError.ReadToEndAsync();$pr.StandardInput.Close()
    if(!$pr.WaitForExit(1150)){$pr.Kill();throw 'timeout'}
    if($pr.ExitCode){$rows+='無可用紀錄';continue}
    $lines=@($stdout.Result.TrimEnd() -split '\r?\n')
    $rows+=@($lines|Select-Object -First 16)
    if($lines.Count -gt 16){$rows+="… 另有 $($lines.Count-16) 筆"}
   }finally{$pr.Dispose()}
  }
  Hide-Secret82 ($rows -join "`n") 1100
 }catch{"$where · 無法取得 Git 狀態"}
}
function Get-Stamp82{
 $list=@(foreach($t in $b.tasks){@($t.id,$t.ref,$t.rev,$t.state,$t.thread,$t.archived,$t.audit,$t.reply.delivery) -join '|'})
 Get-Hash81 (ConvertTo-Text81 @($b.round,$list,$b.plans,$b.teamNote,$b.models.manager,$messages.Count,$messages[-1].at))
}
function Get-Directory82 {
 Assert-Plain81 $taskDir
 $dir=Join-Path $taskDir 'handoffs';Assert-Plain81 $dir
 return $dir
}
function New-Preview82 {
 $script:meterCache82=$null
 $m=Get-Meter82
 $recent=if($nativeMode){(Read-Log82 $m.sid).items}else{$messages}
 $open=@($b.tasks|Where-Object {!$_.archived -and ($_.state -notin 'done','cancelled' -or $_.audit -eq 'running')})
 $done=@($b.tasks|Where-Object {$_.state -eq 'done' -and !$_.archived}|Sort-Object updated -Descending|Select-Object -First 4)
 $ask=@($open|Where-Object {Test-Reply81 $_})
 $created=[datetime]::Now
 $name=$created.ToString('yyyyMMdd-HHmmss')+'-'+$vendor+'-'+(New-Id81)+'.md'
 $lines=@("# 經理交接 · $vendor · 第 $($b.round) 輪","$($created.ToString('yyyy/MM/dd HH:mm:ss'))  |  $work","來源對話  $($m.sid)","未結 $($open.Count)  ·  待回答 $($ask.Count)  ·  待核計畫 $(@(Get-Plans81).Count)",'','## 待你回答')
 foreach($t in $ask){$lines+="- $($t.id)  $(Hide-Secret82 $t.question 650)"}
 if(!$ask.Count){$lines+='沒有待答問題'}
 $lines+=@('','## 接手清單')
 foreach($t in $open){
  $lines+="- $($t.id) · $(Get-Label81 $t) · $(Hide-Secret82 $t.project 80)  $(Hide-Secret82 $t.title 120)  rev=$($t.rev)"
  $lines+="  執行對話 $(if(Test-Id81 $t.thread){$t.thread}else{'尚未建立'})  ·  $(if($t.edit){'限定修改'}else{'唯讀'})  ·  範圍 $(Hide-Secret82 $t.scope 160)"
  if($t.after){$lines+="  相依 $($t.after -join ', ')"}
  if($t.reply){$lines+="  答覆狀態 $($t.reply.delivery)，不可重送。"}
  if($t.summary){$lines+='  '+(Hide-Secret82 $t.summary 240)}else{$lines+='  '+(Hide-Secret82 $t.details 220)}
 }
 if(!$open.Count){$lines+='沒有未結工單'}
 foreach($plan in Get-Plans81){$lines+="待核計畫 $($plan.id)，保留原狀。"}
 $lines+=@('','## 最近完成與團隊備註')
 foreach($t in $done){$lines+="- $($t.id) $(Hide-Secret82 $t.title 110)  $(Hide-Secret82 $t.summary 190)"}
 if($b.teamNote){$lines+=Hide-Secret82 $b.teamNote 260}
 if(!$b.teamNote -and !$done.Count){$lines+='尚無紀錄'}
 $lines+=@('','## 經理對話摘錄')
 $excerpt=@($recent|Where-Object {$_.who -in 'user','assistant','你','迪西' -and $_.text}|Select-Object -Last 6)
 foreach($row in $excerpt){$lines+="$(if($row.who -in 'user','你'){'你'}else{'經理'})  $(Hide-Secret82 $row.text 360)"}
 if(!$excerpt.Count){$lines+='目前無法取得可核對的對話文字，請以工單和補充說明為準。'}
 $lines+=@('','## Git 工作區與最近提交')
 $targets=@(@($open+$done)|Group-Object -Property project,scope|ForEach-Object {$_.Group[0]})
 if(!$targets.Count){$lines+=Get-Git82 $null}
 foreach($t in ($targets|Select-Object -First 3)){$lines+=Get-Git82 $t}
 if($targets.Count -gt 3){$lines+="另有 $($targets.Count-3) 個範圍未擷取。"}
 $lines+=@('','## 接手原則','以即時看板與專案規範為準。保留原工單、依賴和執行對話。待答由使用者決定。不得重派、代答或擴大授權。')
 $text=$lines -join "`r`n"
 if($text.Length -gt 68000){throw '摘要過長，請先整理已完成的紀錄或分批匯出。'}
 $script:preview82=@{ticket=New-Id81;name=$name;at=Get-Time81;sid=$m.sid;text=$text;stamp=Get-Stamp82;open=$open.Count;ask=$ask.Count;busy=$m.busy;path=Get-Directory82;canMove=(!$nativeMode -or [bool]$WebTerminal)}
 return $preview82
}
function Get-Archive82($Request){
 $dir=Get-Directory82
 $pattern='^\d{8}-\d{6}-'+$vendor+'-[a-f0-9]{32}\.md\z'
 if($Request.op -eq 'handoffList'){
  $rows=@()
  if([IO.Directory]::Exists($dir)){
   $rows=@(foreach($f in (([IO.DirectoryInfo]$dir).GetFiles('*.md')|Where-Object {$_.Name -cmatch $pattern -and !($_.Attributes -band [IO.FileAttributes]::ReparsePoint)}|Sort-Object Name -Descending)){
    @{name=$f.Name;date=$f.LastWriteTime.ToString('yyyy/MM/dd HH:mm:ss');bytes=$f.Length}
   })
  }
  return @{rows=$rows;path=$dir}
 }
 if($Request.name -isnot [string] -or $Request.name -cnotmatch $pattern){throw '無效的交接編號。'}
 $file=Join-Path $dir $Request.name
 Assert-Plain81 $file
 if(![IO.File]::Exists($file) -or ([IO.FileInfo]$file).Length -gt 280000){throw '紀錄無法開啟。'}
 return @{text=[IO.File]::ReadAllText($file);name=$Request.name;path=$dir}
}
function Complete-Transfer82($Request){
 if($relay83){throw '已有交接核對中。'}
 $prev=$preview82
 if(!$prev -or $Request.ticket -isnot [string] -or $prev.ticket -cne $Request.ticket -or (Get-Time81)-$prev.at -gt 600000){throw '預覽已過期或已使用，請重新整理。'}
 if($Request.confirm -isnot [bool] -or !$Request.confirm){throw '請確認交接內容。'}
 $move=$Request.op -eq 'handoffStart'
 if($prev.stamp -ne (Get-Stamp82)){throw '工單或對話有變動，請重新整理後確認。'}
 $script:meterCache82=$null
 $nowMeter=Get-Meter82
 if($move){
  if(!$nativeMode -and !(Test-Id81 $managerId)){throw '請先與原經理完成一回合對話。'}
  if(!$prev.canMove){throw '請使用圖形視窗或網頁終端進行交接。'}
  if($managerBusy -or $nowMeter.busy -or ($pendingTurns.Count -and !($nativeMode -and $vendor -in 'claude','antigravity'))){throw '請等經理完成本次回覆後再交接。'}
  if($prev.sid -ne $nowMeter.sid -or $Request.idle -isnot [bool] -or !$Request.idle){throw '請核對原經理狀態。'}
  if($nativeMode){
   if(!$tty -or $tty.waiting -or $tty.ended -or $tty.page -cne $Request.page -or $tty.n -ne $Request.seq){throw '請等原終端資料送完再交接。'}
   if(![IO.File]::Exists($cli)){throw '找不到 CLI。'}
   if([IO.Directory]::GetFiles($nativeDir,'*.req').Count){throw '經理還在讀取看板，請稍候。'}
  }
 }
 $folder=Get-Directory82;New-Directory81 $folder
 $text=$prev.text
 if($Request.note){$text+="`r`n`r`n## 使用者補充`r`n"+(Hide-Secret82 $Request.note 1200)}
 $type=if($move){'交接請求'}else{'僅存摘要'}
 $text+="`r`n`r`n紀錄類型  $type`r`n"
 $dest=Join-Path $folder $prev.name
 if([IO.File]::Exists($dest)){throw '這筆交接已存檔。'}
 Save-Text81 $dest $text
 $script:preview82=$null
 if(!$move){return @{saved=$true;name=$prev.name;path=$dest}}
 return Start-Relay83 $prev $text $dest
}
