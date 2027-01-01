function Test-Model81($Model,$Effort){
 if($null -ne $Model -and $Model -isnot [string]){throw '模型必須是文字。'}
 if($null -ne $Effort -and $Effort -isnot [string]){throw '推理強度必須是文字。'}
 if(!$Model -and !$Effort){return}
 if($vendor -in 'codex','claude'){
  Confirm-PairPreview $Model $Effort
  return
 }
 if($Model -notmatch '^[a-zA-Z0-9][A-Za-z0-9._/-]{0,110}$' -or ($Effort -and $Effort -notin 'minimal','low','medium','high','xhigh','max','none')){throw '無效的模型或推理強度。'}
 if($vendor -eq 'antigravity' -and $Effort -and $Effort -cnotin 'low','medium','high','xhigh','max'){throw '請確認 agy models 支援此推理強度。'}
}
function Start-Batch81($Request,[switch]$Preview,[switch]$Approved){
 $items=@($Request.tickets)
 if(!$Request.tickets -or $items.Count -gt 8){throw '每批需 1 到 8 張票。'}
 $limit=if($Request.parallel){[int]$Request.parallel}else{3}
 if($limit -lt 1 -or $limit -gt 8){throw '並行數需為 1 到 8。'}
 $list=@();$projects=@();$codes=@();$must=($items.Count -ge 4);$i=0
 $separate844=Test-TaskCounter844
 if($separate844){$cursor844=[long]$b.taskSeq844;$reserved844=@($items.code)}
 foreach($item in $items){
  $i++;$info=Get-Project81 $item.project $item.repo
  if($Approved -and $item.rulesHash -ne $info.fingerprint){throw '專案規範已改變，請重新預覽。'}
  $projects+=$info
  $auto844=0L
  if($separate844 -and !$item.code){
   $cursor844=Get-NextTaskNumber844 $cursor844 $reserved844
   $auto844=$cursor844
   $code='TASK-{0:D3}' -f $cursor844
  }elseif($item.code){
   $code=[string]$item.code
   # Only a previously saved preview may supply this internal field.
   if($separate844 -and $Approved -and $item.autoTask844){
    $auto844=[long]$item.autoTask844
    if($auto844 -le $cursor844 -or $code -cne ('TASK-{0:D3}' -f $auto844)){throw '預覽票號已使用，請重新預覽。'}
    $cursor844=$auto844
   }
  }else{$code='TASK-{0:D3}' -f ($b.seq+$i)}
  if($code -notmatch '^[A-Za-z0-9][A-Za-z0-9_-]{0,69}$' -or $codes -contains $code -or @($b.tasks|Where-Object {$_.code -eq $code -and $_.project -eq $info.project -and $_.round -eq $b.round}).Count){throw "票號 $code 重複或無效，請核對原票。"}
  $codes+=$code
  if(!([string]$item.title).Trim() -or !([string]$item.details).Trim() -or $item.details.Length -gt 16000 -or $item.title.Length -gt 240){throw '請提供完整的工單標題與需求。'}
  if($null -ne $item.edit -and $item.edit -isnot [bool]){throw 'edit 只接受布林值。'}
  if($item.edit -and $item.repo){throw '修改票請使用專案根目錄並列出相對路徑。'}
  if($vendor -eq 'antigravity' -and $item.edit){
   $targets=@(Get-AgyScope842 $info $item.files)
   if($Approved -and (ConvertTo-Text81 $targets) -cne (ConvertTo-Text81 $item.targets)){throw '核准後檔案或規範已變動，請重新預覽。'}
  }
  $deps=@()
  foreach($v in $item.after){if([int]$v -lt 1 -or [int]$v -ge $i){throw '前置工單請填本批較早工單的位置，從 1 開始。'};$deps+=[int]$v}
  $model=$item.model;$effort=$item.effort
  if(!$model -and !$Approved){$model=$b.models.worker.model;if(!$effort){$effort=$b.models.worker.effort}}
  Test-Model81 $model $effort
  if($item.edit -or ($effort -and $effort -notin 'none','minimal','low','medium','high')){$must=$true}
  $list+=[pscustomobject]@{project=$info.project;repo=$info.scope;code=$code;title=[string]$item.title;details=[string]$item.details;after=$deps;edit=[bool]$item.edit;model=$model;effort=$effort;rulesHash=$info.fingerprint;selection=if($model){"$model $effort"}else{'CLI 預設'}}
  if($auto844){$list[-1]|Add-Member NoteProperty autoTask844 $auto844}
  if($vendor -eq 'antigravity' -and $item.edit){
   $list[-1]|Add-Member NoteProperty files @($targets|ForEach-Object {$_.file})
   $list[-1]|Add-Member NoteProperty targets $targets
  }
 }
 if(!$Approved -and ($Preview -or $must)){
  $p=[pscustomobject]@{id='P-'+(New-Id81).Substring(0,8);key=New-Id81;limit=$limit;tickets=$list;owner=$owner;at=Get-Time81;state='draft'}
  $b.plans+=@($p)
  return @{status='preview';plan_id=$p.id;message='請使用者在右欄的派工預覽核准。請勿重建或拆單。'}
 }
 $batch=New-Id81;$created=@()
 for($j=0;$j -lt $list.Count;$j++){
  $links=@($list[$j].after|ForEach-Object {$created[([int]$_-1)].id})
  $created+=New-Card81 $list[$j] $projects[$j] $batch $limit $links
 }
 @{jobs=@($created|Select-Object id,code,rev,state,project,after);parallel=$limit}
}
function Start-Review81($Sources,$Focus,$AutoFix){
 $sourceItems=@($Sources)
 if(!$Focus -or !$Sources -or $sourceItems.Count -gt 8){throw '請列出待核對的工作與審查重點。'}
 $members=@();$body="獨立核對下列成果。逐項檢查證據和限制。`n$Focus"
 foreach($s in $sourceItems){
  $t=Get-Card81 $s.id $s.rev
  if($t.qa -or $t.legacy -or $t.archived -or $t.owner -ne $owner -or $t.id -in $members -or $t.audit -eq 'running' -or $t.state -notin 'review','done'){throw '原票尚未交付或已有審查。'}
  if($sourceItems.Count -eq 1 -and $t.state -ne 'review'){throw '單票審查需要待驗收票。'}
  if($members.Count -and ($t.project -ne $baseProject -or $t.scope -ne $baseRepo)){throw '交叉驗收須在同一專案與範圍內。'}
  $baseProject=$t.project;$baseRepo=$t.scope
  if($vendor -eq 'antigravity' -and $t.edit){
   Assert-AgyDelivery842 $t
   $body+="`n$($t.id)　看板已核對下列寫入，請獨立檢查檔案、需求及測試限制。`n"+((Get-AgyReceipts842 $t) -join "`n")
  }
  $body+="`n`n$(Get-Display845 $t)　$($t.details)`n工作回報（僅供比對）`n$($t.result)`n$($t.evidence)"
  $members+=$t.id
 }
 $info=Get-Project81 $baseProject $baseRepo
 $type=if($members.Count -eq 1){'review'}else{'cross'}
 $reviewKey843=''
 if($vendor -in 'codex','claude'){
  $reviewKey843=Get-ReviewKey843 $members $Focus
  $prior843=$b.tasks|Where-Object {$_.qa -and $_.round -eq $b.round -and $_.reviewKey843 -ceq $reviewKey843 -and !$_.archived -and $_.state -eq 'done'}|Select-Object -Last 1
  if($prior843 -and $b.economy843){
   return @{id=$prior843.id;code=$prior843.code;state='done';sources=$members;reused=$true;message='報告與審查重點相同，請讀取這張已有審查。需重審時請指定新證據或不同重點。'}
  }
  if($b.economy843 -and $null -ne $AutoFix){$AutoFix=[Math]::Min(1,[int]$AutoFix)}
 }
 $names845=if($vendor -in 'codex','claude'){@(Get-DisplayIds845 $members)}else{$members}
 $new=New-Card81 ([pscustomobject]@{code=(Get-ReviewCode845);title="審查 $($names845 -join '、')";details=(Limit-Text81 $body 44000)}) $info (New-Id81) 1 @() $type
 if($reviewKey843){Add-Member -InputObject $new -NotePropertyName reviewKey843 -NotePropertyValue $reviewKey843}
 $new.sources=$members
 if($vendor -in 'codex','claude'){$new|Add-Member NoteProperty names845 @($names845)}
 foreach($mid in $members){
  $original=Get-Card81 $mid
  $original.audit='running'
  if($type -eq 'review' -and !$original.fixing){$original.attempts=0;$original.autoFix=if($null -eq $AutoFix){1}else{[math]::Min(2,[math]::Max(0,[int]$AutoFix))}}
  $original.fixing=$false
  Add-Event81 $original '拉拉' review ("審查中 "+(Get-Display845 $new))
 }
 @{id=$new.id;code=$new.code;state=$new.state;sources=$members}
}
function Send-Again81($T,$Text,[switch]$Retry){
 if($T.state -in 'working','queued','cancelled','done' -or $T.archived -or $T.legacy -or $T.qa){throw '目前狀態不接受續談。'}
 if($T.audit -eq 'running'){throw '審查尚未完成。'}
 if(!$Retry -and !(Test-Id81 $T.thread)){throw '尚未取得原對話 ID，請先核對啟動紀錄。'}
 if($T.reply -and $T.reply.delivery -in 'sent','read','local','unknown'){
  if($T.reply.delivery -notin 'read','sent'){throw '請先核對尚未送達的回覆。'}
  $Text="使用者看板原答（只處理此工單）`n$($T.reply.text)`n經理補充`n$Text"
  $T.reply.delivery='forwarded'
 }elseif($T.state -eq 'ask' -and $T.question -and !$T.reply){throw '請等右欄使用者作答，不可代答。'}
 $T.message=Limit-Text81 $Text 12000
 if($T.approval842){$T.reviewReason842=''}
 $T.state='queued';$T.owner=$owner;$T.question='';$T.audit='';$T.lastError=''
 Add-Event81 $T '迪西' dispatch $T.message
}
function Get-Report81($T){
 [ordered]@{id=$T.id;code=$T.code;title=$T.title;state=$T.state;rev=$T.rev;requirements=$T.details;thread=$T.thread;chat_cwd=$T.cwd;scope_dir=$T.scopeDir;project_rules=$T.rules;after=$T.after;progress=$T.summary;question=$T.question;reply=$T.reply;result=$T.result;evidence=$T.evidence;role=$T.role;model=$T.usedModel;effort=$T.usedEffort;access=if($T.edit){'edit'}else{'read-only'};claimed=$T.claims;changes=@($T.changes|Select-Object file,plus,minus,before,after,turn);review_reason=$T.reviewReason842;transcript=$(if($vendor -in 'codex','claude' -and $b.economy843){,@($T.trail|Select-Object -Last 3)}else{,@($T.trail)});audit=$T.audit;reviewSources=$T.sources;fixes=$T.attempts;error=$T.lastError;tokens=$T.tokens}
}
function Get-Summary81($Project,$View){
 $rows=@($b.tasks|Where-Object {!$Project -or $_.project -eq $Project})
 if($View -eq 'alerts'){$rows=@($rows|Where-Object state -in 'ask','blocked','interrupted','review')}
 if($View -eq 'today'){$rows=@($rows|Where-Object {[DateTimeOffset]::FromUnixTimeMilliseconds($_.updated).LocalDateTime.Date -eq [datetime]::Today -or $_.state -notin 'done','cancelled'})}
 $lines=@("# 丁丁工作摘要　$(Get-Date -Format yyyy-MM-dd)")
 foreach($t in $rows){
  $lines+="$($t.project)　$(Get-Display845 $t) $(Get-Title845 $t)　$(Get-Label81 $t)　$($t.summary)"
  if($View -eq 'activity'){$lines+=@($t.trail|Select-Object -Last 4|ForEach-Object {"$($_.by)　$($_.text)"})}
 }
 foreach($n in $b.notes){if(!$Project -or $Project -eq $n.project){$lines+="$($n.project)　$($n.kind)　$($n.text)"}}
 $lines -join "`n`n"
}
function Get-Document81($T,$Kind){
 if($Kind -eq 'reader'){return Get-History81 $T}
 if($T.qa -or $T.state -ne 'done' -or $Kind -notin 'jira','pr','changes','tests'){throw '文件草稿限已驗收的原票。'}
 $title=@{jira='Jira 回覆';pr='PR 說明';changes='變更清單';tests='測試與限制'}[$Kind]
 $parts=@("# $title　$($T.code)　$(Get-Title845 $T)")
 if($Kind -in 'jira','pr'){$parts+=@("## 需求",$T.details,"## 成果",$T.result)}
 if($Kind -ne 'tests'){
  $parts+='## 已記錄的修改'
  $parts+=if($T.changes.Count){($T.changes|ForEach-Object {"$($_.file)  +$($_.plus)  -$($_.minus)"}) -join "`n"}else{'未記錄檔案修改。'}
 }
 $parts+=@('## 驗證證據與限制',$T.evidence,'## 經理驗收',$T.summary)
 ($parts -join "`n`n")
}
function Invoke-ManagerTool81($Name,$R,[bool]$Notice){
 if($Notice -and $Name -in 'dispatch_tickets','dispatch_create','dispatch_plan','dispatch_retry','dispatch_resume'){throw '自動通知不可開票或重試。'}
 switch($Name){
  'dispatch_handoff'{
   if(!$transfer82){throw '本對話目前沒有交接。'}
   $transfer82.read=$true;$script:meterCache82=$null
   return @{name=$transfer82.name;summary=$transfer82.text;check='dispatch_list'}
  }
  'dispatch_projects'{
   if(!$R.project){return @{central=$central;projects=@(Get-Projects81)}}
   return Get-Project81 $R.project $R.repo -Discover
  }
  'dispatch_list'{return @{round=$b.round;tasks=@($b.tasks|Where-Object {!$_.archived}|Select-Object id,project,code,title,state,rev,question,reply,audit,thread,after);plans=@($b.plans|Where-Object owner -eq $owner|Select-Object id,state)}}
  'dispatch_plan'{return Start-Batch81 $R -Preview}
  'dispatch_tickets'{return Start-Batch81 $R}
  'dispatch_launch_plan'{
   $plan=$b.plans|Where-Object id -eq $R.plan_id|Select-Object -First 1
   if(!$plan -or $plan.state -ne 'approved' -or $plan.owner -ne $owner -or (Get-Time81)-$plan.at -gt 86400000){throw '方案未核准、已使用或已過期。'}
   $result=Start-Batch81 ([pscustomobject]@{tickets=$plan.tickets;parallel=$plan.limit}) -Approved
   if($vendor -eq 'antigravity'){
    for($i=0;$i -lt $plan.tickets.Count;$i++){
     if(!$plan.tickets[$i].edit){continue}
     $card=Get-Card81 $result.jobs[$i].id
     $plan.tickets[$i]|Add-Member NoteProperty cardRef $card.ref
     $card|Add-Member NoteProperty approval842 $plan.id
     $card|Add-Member NoteProperty reviewReason842 ''
    }
   }
   $plan.state='launched';return $result
  }
  'dispatch_create'{
   $cards=@()
   foreach($item in $R.tasks){
    $info=[pscustomobject]@{project=[IO.Path]::GetFileName($work);folder=$work;scope='';scope_dir=$work;projectRules=@()}
    $new=New-Card81 ([pscustomobject]@{title=$item.title;details=$item.accept}) $info (New-Id81) 1 @()
    $new.legacy=$true;$new.state='review';$new.role=$item.role;$new.summary='本機清單，無工作對話'
    $cards+=$new.id
   }
   return @{ids=$cards}
  }
  'dispatch_report'{return Get-Report81 (Get-Card81 $R.id)}
  'dispatch_review'{return Start-Review81 @($R) $R.focus $R.auto_fix}
  'dispatch_cross_review'{if($R.sources.Count -lt 2){throw '請選至少兩張。'};return Start-Review81 $R.sources $R.focus 0}
  'dispatch_read_reply'{
   $t=Get-Card81 $R.id
   if($t.owner -ne $owner -or !$t.reply -or $t.reply.id -ne $R.reply_id -or $t.reply.delivery -notin 'sent','read'){throw '未找到本次回覆。'}
   $t.reply.delivery='read';return @{task=Get-Report81 $t}
  }
  'dispatch_message'{
   $t=Get-Card81 $R.id $R.rev
   if($t.owner -ne $owner){throw '請先核對原票，再明確要求續接。'}
   Send-Again81 $t $R.message
   return Get-Report81 $t
  }
  {$_ -in 'dispatch_resume','dispatch_retry'}{
   $t=Get-Card81 $R.id $R.rev
   if($t.code -ne $R.code -or $t.state -in 'done','cancelled','working','queued' -or $t.qa){throw '請確認原工單與狀態。'}
   if($R.repo -and $t.scope -ne $R.repo){throw '工單範圍無法更換。'}
   if((Get-Project81 $t.project $t.scope).fingerprint -ne $t.rulesHash){throw '規範已改變，請重新核對需求。'}
   $t.owner=$owner
   if($Name -eq 'dispatch_retry'){
    if($t.thread -or $t.edit -or $t.state -notin 'blocked','interrupted'){throw '無法使用無對話重試。'}
    Send-Again81 $t '依原始唯讀需求啟動。' -Retry
   }elseif($t.state -eq 'ask' -or $t.state -eq 'review'){
    if($t.reply -and $t.reply.delivery -eq 'unknown'){$t.reply.delivery='local'}
    Add-Event81 $t '迪西' dispatch '已重新接管原票。'
   }else{ Send-Again81 $t '請核對進度，按原需求接續。' }
   return Get-Report81 $t
  }
  'dispatch_update'{
   $t=Get-Card81 $R.id $R.rev
   if($t.owner -ne $owner -or $t.archived -or $t.state -in 'done','cancelled','working','queued' -or $t.audit -eq 'running'){throw '工單無法更新。'}
   if($R.state -notin 'ask','blocked','review','done','cancelled'){throw '請以原工作對話續接。'}
   if(!$t.legacy -and $R.state -eq 'done'){
    if($t.state -ne 'review' -or !$t.thread -or !$R.evidence -or $t.audit -in 'return','blocked' -or ($t.audit -ne 'pass' -and !$R.review_reason)){throw '需待驗收、實際證據及獨立審查通過或免審理由。'}
    if($vendor -eq 'antigravity' -and $t.edit){
     Assert-AgyDelivery842 $t
     if($R.evidence -isnot [string] -or !(Limit-Text81 $R.evidence)){throw '需要經理核對的證據。'}
     if($t.audit -ne 'pass'){
      if($R.review_reason -isnot [string] -or !(Limit-Text81 $R.review_reason)){throw '未啟動獨立審查時須說明免審理由。'}
      $t.reviewReason842=Limit-Text81 $R.review_reason 1000
      $t.evidence+="`n經理免審理由　$($t.reviewReason842)"
     }
    }
   }
   if($t.state -eq 'ask' -and $R.state -ne 'cancelled' -and !$t.legacy){throw '收到答案後請轉交原對話。'}
   if($R.state -eq 'review' -and !$t.legacy -and $t.state -ne 'review'){throw '僅工作對話可以提交驗收。'}
   $t.state=$R.state;$t.question=$R.next
   if($R.evidence){$t.evidence+="`n經理核對　$($R.evidence)"}
   $scene=if($t.state -eq 'done'){'pass'}elseif($t.state -eq 'ask'){'ask'}else{'review'}
   Add-Event81 $t '迪西' $scene $R.progress
   if($t.state -eq 'done'){Add-DesktopReady834 $t}
   return Get-Report81 $t
  }
  'dispatch_brief'{return Get-Summary81 $R.project $R.view}
  'dispatch_usage'{return Get-Usage81 $R.project}
  'dispatch_document'{return Get-Document81 (Get-Card81 $R.id) $R.kind}
  'dispatch_note'{
   $info=Get-Project81 $R.project ''
   $b.notes+=@([pscustomobject]@{project=$info.project;id=$R.id;kind=$R.kind;text=Limit-Text81 $R.text 1400;at=Get-Time81})
   return @{saved=$true}
  }
  'dispatch_memory'{
   $info=Get-Project81 $R.project $R.repo
   if($R.action -eq 'list'){return @{items=@($b.memories|Where-Object project -eq $info.project)}}
   if($Notice -or !$R.text){throw '只接受使用者明確要求的記憶操作。'}
   if($R.action -eq 'add'){
    $m=[pscustomobject]@{id=New-Id81;rev=1;project=$info.project;scope=$info.scope;text=Limit-Text81 $R.text 900;kind=$R.kind}
    $b.memories+=@($m);return $m
   }
   $m=$b.memories|Where-Object id -eq $R.id|Select-Object -First 1
   if(!$m -or $m.rev -ne $R.rev -or $m.project -ne $info.project -or $R.action -ne 'change'){throw '請核對記憶項目和版本。'}
   $m.text=Limit-Text81 $R.text 900;$m.rev++;return $m
  }
  default {throw '未知的經理工具。'}
 }
}
