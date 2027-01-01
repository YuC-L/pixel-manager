function Get-Label81($T){
 if($T.archived){return '已封存'}
 if($T.state -eq 'working' -and $T.qa){return '審查中'}
 if($nativeMode -and $vendor -in 'claude','antigravity' -and $T.reply -and $T.state -in 'ask','blocked'){
  if($T.reply.delivery -eq 'sent'){return '等候讀取'}
  if($T.reply.delivery -eq 'read'){return '等候轉交'}
 }
 if($T.reply -and $T.state -eq 'ask'){return '已回覆'}
 @{working='執行中';queued='排隊中';ask='待確認';blocked='受阻';review='待驗收';done='已完成';cancelled='已取消';interrupted='已中斷'}[$T.state]
}
function Test-Reply81($T){!$T.archived -and $T.question -and $T.state -in 'ask','blocked' -and !$T.reply -and $T.owner -eq $owner}
function Get-Key81($T){Get-Hash81 "$($T.ref) $($T.rev) $($T.state) $($T.question) $($T.owner)"}
function Get-Visible81($T){
 $ask=Test-Reply81 $T
 $inTransit=($nativeMode -and $vendor -in 'claude','antigravity' -and !$T.archived -and $T.owner -eq $owner -and $T.state -in 'ask','blocked' -and $T.reply.delivery -in 'sent','read')
 $kind=if($inTransit){'pending'}elseif($ask){'question'}elseif($T.state -eq 'working'){'running'}else{'history'}
 $can=(!$T.cleared834) -and (Test-Id81 $T.thread) -and $T.state -notin 'working','queued' -and $T.audit -ne 'running'
 $displayTitle=Get-Title845 $T
 $related=($T.sources -join '、')
 if($T.qa -and $vendor -in 'codex','claude'){
  $related=if($T.names845){$T.names845 -join '、'}else{(Get-DisplayIds845 $T.sources) -join '、'}
 }
 $row=[ordered]@{id=$T.id;key=Get-Key81 $T;ref=$T.ref;title=$displayTitle;code=$T.code;rev=$T.rev;round=$T.round;archived=$T.archived;project=$T.project;scope=$T.scope;label=Get-Label81 $T;thread=$T.thread;kind=$kind
  state=if($T.qa -and $T.state -eq 'working'){'qa'}else{$T.state}
  summary=Limit-Text81 $T.summary 400;question=$T.question;canReply=$ask;resend=($T.reply.delivery -eq 'local' -and $T.owner -eq $owner)
  access=if($T.edit){'可修改'}else{'唯讀'}
  role=if($T.qa){3}elseif($ask){1}else{2}
  time=[DateTimeOffset]::FromUnixTimeMilliseconds([long]$T.updated).LocalDateTime.ToString('HH:mm')
  updated=$T.updated;steps=Limit-Text81 $T.details 560;check=$T.audit;live=(!$T.archived -and $T.state -notin 'done','cancelled')
  draft=(!$T.qa -and $T.state -eq 'done');limit=$T.limit;note=$T.question;focus=($T.claims -join '、');feed=@($T.trail|Select-Object -Last 4)
  after=@(foreach($d in $T.after){[ordered]@{id=$d;ok=([bool]($b.tasks|Where-Object {$_.id -eq $d -and $_.state -eq 'done'}))}})
  corrections=$T.attempts;reviewOf=$related;desktopState847=$T.desktop834.state;desktopLabel=Get-DesktopLabel834 $T;resumeOK=$can;recycleOK=Test-BoardDelete834 $T 'chat';purgeOK=Test-BoardDelete834 $T 'full';clearing=[bool]$T.cleared834
 }
 [pscustomobject]$row
}
function Get-Conflicts81{
 $open=@($b.tasks|Where-Object {$_.edit -and !$_.archived -and $_.state -notin 'cancelled','done'})
 $table=@{}
 foreach($t in $open){
  $map=@{}
  foreach($m in [regex]::Matches($t.details+' '+$t.message,'[\w./\\-]+\.(js|py|ts|java|go|rs|cpp|cs|html|ps1|md|json|txt|vue|tsx|css|sql|yml|yaml|xml|ini|ipynb)\b','IgnoreCase')){$map[$m.Value.Replace('\','/').TrimStart('/')] = '需求提及'}
  if($t.approval842){foreach($f in (Get-AgyApproval842 $t).files){$map[$f]='核准範圍'}}
  foreach($f in $t.changes){$map[$f.file]='本輪變更'}
  foreach($f in $t.claims){$map[$f]='已登記'}
  $table[$t.id]=$map
 }
 for($i=0;$i -lt $open.Count;$i++){
  $left=$open[$i]
  for($k=$i+1;$k -lt $open.Count;$k++){
   $right=$open[$k];if($left.project -ne $right.project){continue}
   $paths=@();$hint=$false
   foreach($f in ($table[$left.id].Keys|Sort-Object)){
    if(!$table[$right.id].ContainsKey($f)){continue}
    $l=$table[$left.id][$f];$r=$table[$right.id][$f]
    if($l -eq '需求提及' -or $r -eq '需求提及'){$hint=$true}
    $paths+=[ordered]@{path=$f;left=$l;right=$r}
   }
   if($paths.Count){
    $token=Get-Hash81 "$($left.ref) $($right.ref) $($paths.path -join '|')"
    [ordered]@{token=$token;keys=@($left.ref,$right.ref);names=@((Get-Display845 $left),(Get-Display845 $right));project=$left.project;paths=$paths;count=$paths.Count;hint=$hint;same=($left.owner -eq $owner -and $right.owner -eq $owner)}
   }
  }
 }
}
function Get-Plans81{$b.plans|Where-Object {$_.state -eq 'draft' -and $_.owner -eq $owner -and (Get-Time81)-$_.at -lt 86400000}}
function Get-Snapshot81{
 $all=@($b.tasks|ForEach-Object {Get-Visible81 $_})
 $past=@($all|Where-Object kind -eq 'history'|Sort-Object updated -Descending)
 $active=@($all|Where-Object kind -ne 'history'|Sort-Object canReply -Descending)
 $bill=Get-Usage81
 $byRole=@()
 foreach($qaFlag in $false,$true){
  $set=@($b.tasks|Where-Object {[bool]$_.qa -eq $qaFlag -and $_.round -eq $b.round})
  $known=@($set|Where-Object {$null -ne $_.tokens})
  $byRole+=@{name=if($qaFlag){'拉拉'}else{'小波'};total=[long]($known|Measure-Object tokens -Sum).Sum;count=$set.Count;known=$known.Count}
 }
 $bill.roles=$byRole;$bill.total=[long]($byRole|ForEach-Object {$_.total}|Measure-Object -Sum).Sum
 $bill.warning=($bill.budget -gt 0 -and $bill.total -ge $bill.budget)
 $bill.Remove('cards')
 if($vendor -in 'codex','claude'){
  if(!$b.totalKnown843 -and !$bill.manager){$bill.manager=$null}
  foreach($role in $byRole){if(!$role.known){$role.total=$null}}
  $bill.economy843=[bool]$b.economy843
  $bill.combined843=if($null -ne $bill.manager -or ($byRole|Where-Object known)){[long]$bill.manager+$bill.total}else{$null}
 }
 [ordered]@{desktop843=if($vendor -in 'codex','claude'){Get-ManagerInfo843};desktopMode=$b.desktopMode834;desktopNotice=$openNotice834;desktopPending=@($b.tasks|Where-Object {$_.desktop834.state -eq 'pending'}).Count
  updates=if($officeLease84){Get-BoardUpdate84};relay=Get-Public83;meter=Get-Meter82;cwd=$work;root=$root;manager=$work;tasks=$taskDir;vendor=$vendor;native=[bool]$nativeMode;round=$b.round;active=$active;past=@($past|Select-Object -First 300);pastTotal=$past.Count
  needs=@($past|Where-Object {$_.state -in 'review','blocked','interrupted' -and !$_.archived}).Count;work=@($active|Where-Object kind -eq 'running').Count;ask=@($active|Where-Object kind -eq 'question').Count
  queue=@($past|Where-Object state -eq 'queued').Count;qa=@($active|Where-Object role -eq 3).Count;plans=@(Get-Plans81).Count;collisions=@(Get-Conflicts81)
  inboxCount=if($nativeMode -and $vendor -in 'claude','antigravity'){$pendingTurns.Count}else{0}
  managerState=if($managerBusy -or ($pendingTurns.Count -and !($nativeMode -and $vendor -in 'claude','antigravity'))){'working'}else{'ready'}
  visits=@($script:visits832 | Where-Object { ((Get-Time81)-$_.at) -lt 15000 });cue=$b.cue;note=$b.teamNote;warnings=0;bill=$bill;width=$b.width;version=$clock;messages=$messages;managerId=$managerId
 }
}
function Get-Detail81($T){
 $s=Get-Label81 $T
 $items=@()
 $title=Get-Title845 $T
 $items+=,@('工單',"$(Get-Display845 $T)　$title　$s")
 $items+=,@('專案與範圍',"$($T.cwd)`n$($T.scopeDir)")
 $items+=,@('工作對話',"$($T.thread)`n$($T.role)　$($T.usedModel)　$($T.usedEffort)")
 $label834=Get-DesktopLabel834 $T
 if($label834){$items+=,@('原對話開啟',$label834)}
 $items+=,@('原始需求',$T.details)
 $items+=,@('工作進度',$T.summary)
 if($T.question){$items+=,@('待答問題',$T.question)}
 if($T.reply){$items+=,@('已答覆',"$($T.reply.text)　$($T.reply.delivery)")}
 $items+=,@('專案規範',($T.rules -join "`n"))
 $items+=,@('證據與限制',$T.evidence)
 if($T.approval842){$items+=,@('核准修改範圍',((Get-AgyApproval842 $T).files -join "`n"))}
 $items+=,@('修改登記',($T.claims -join "`n"))
 $items+=,@('回報資料夾',(Get-TaskPath81 $T))
 $items+=,@('版本',"第 $($T.round) 輪　rev $($T.rev)")
 @{items=$items}
}
function Invoke-Board81($R){
 if($R.op -in 'handoffCommit','handoffTerm','handoffCancel'){return Invoke-Transfer83 $R}
 if($relay83 -and ($R.op -in 'handoffPreview','handoffSave','handoffStart' -or ($R.op -eq 'chat' -and $R.value -ne '/exit'))){throw '請等候交接完成，或取消本次核對。'}
 switch($R.op){
  'update84'{return Invoke-UpdateBoard84 $R}
  'handoffPreview'{return New-Preview82}
  'handoffSave'{return Complete-Transfer82 $R}
  'handoffStart'{return Complete-Transfer82 $R}
  'handoffList'{return Get-Archive82 $R}
  'handoffRead'{return Get-Archive82 $R}
  'ping'{Update-Input843 $R;if($null -ne $R.version -and $R.version -eq $clock){return @{same=$true;updates=if($officeLease84){Get-BoardUpdate84};relay=Get-Public83;meter=Get-Meter82}};return Get-Snapshot81}
  'quit'{$script:quit=$true;return @{message='經理與看板已結束。'}}
  'chat'{
   $text=([string]$R.value).Trim()
   if($nativeMode -and $text -eq '/exit'){throw '請在原生終端機左欄輸入 /exit 以結束兩側。'}
   if($text -eq '/exit'){$script:explicitExit843=$true;$script:quit=$true;return @{quit=$true}}
   if($text -eq '/status'){Add-Chat81 '系統' "$vendor　$work`n$managerId　目前 $($jobs.Count) 個處理程序。"}
   elseif($text -eq '/help'){Add-Chat81 '系統' '直接描述專案與任務。/status 查看狀態，/exit 結束經理，模型請在更多功能選取。'}
   else{New-Turn81 $text}
   return @{message='已送給經理'}
  }
  'retro847'{
   # Fixed, existing terminal artwork only. No caller-supplied file names.
   return @{frames=Get-Json81 (Join-Path $PSScriptRoot 'retro80.json')}
  }
  'plans'{return @{plans=@(Get-Plans81)}}
  'decide'{
   $plan=Get-Plans81|Where-Object {$_.id -eq $R.id -and $_.key -ceq $R.key}|Select-Object -First 1
   if(!$plan){throw '預覽已變動、已使用或已到期。'}
   if($R.action -eq 'cancel'){$plan.state='cancelled';return @{message='已取消預覽。'}}
   if($R.action -ne 'approve'){throw '請先確認方案。'}
   if(Test-StaleNumber844 $plan){throw '預覽票號已使用。請取消這份預覽，再重新建立。'}
   $plan.state='approved'
   New-Turn81 "使用者已在右側核准此案。請呼叫 dispatch_launch_plan 一次，plan_id=$($plan.id) 。若失敗請先確認，禁止重開票。" $true
   return @{message='已核准，等候經理啟動。'}
  }
  'cancelPurge'{
   if($R.token -is [string]){Revoke-Preview843 $R.token}
   return @{closed=$true}
  }
  'history845'{return Invoke-History845 $R}
  'openManager843'{return Open-Manager843 $R.id}
  'economy843'{
   if($R.value -isnot [bool] -or $vendor -notin 'codex','claude' -or $relay83){throw '請在交接結束後核對平台及設定。'}
   $b.economy843=$R.value
   return @{message=if($b.economy843){'已開啟節省額度模式。新工作立即套用，經理於下次啟動套用。'}else{'已恢復原本設定。經理於下次啟動套用。'}}
  }
  'desktopMode'{return Set-DesktopMode834 $R}
  'catalog'{
   $issue=''
   try{Update-CatalogPreview}catch{$issue=$_.Exception.Message}
   return @{catalog=@($script:catalog);settings=$b.models;problem=$issue;economy=[bool]$b.economy843}
  }
  'model'{
   if($R.scope -isnot [string] -or $R.scope -cnotin 'manager','worker','reviewer'){throw '角色無效。'}
   if($R.model -and (!$script:catalog.Count -or $script:catalogProviderPreview -cne $vendor)){throw '請先取得這個平台的模型清單。'}
   if($vendor -eq 'antigravity' -and $R.model){
    $m=$catalog|Where-Object model -eq $R.model|Select-Object -First 1
    if(!$m -or ($R.effort -and $R.effort -notin $m.efforts)){throw '模型選項已變動。'}
   }
   Test-Model81 $R.model $R.effort
   $selected=if($R.model){[pscustomobject]@{model=$R.model;effort=$R.effort}}else{$null}
   $null=Get-EffectiveLevelPreview $selected
   $b.models.($R.scope)=$selected
   $script:meterCache82=$null
   $when=if($R.scope -eq 'manager'){'下次啟動經理時套用，本次經理維持原設定。'}else{'該角色下次啟動時套用。'}
   return @{message="設定已儲存。$when"}
  }
  'memories'{
   $items=@();foreach($m in $b.memories){$items+=,@("$($m.project) · $($m.kind)",$m.text)}
   return @{items=$items;entries=$b.memories}
  }
  'forget'{
   $match=@($b.memories|Where-Object {$_.id -eq $R.id -and $_.rev -eq $R.rev})
   if($match.Count -ne 1 -or $match[0].id -cne $R.confirm){throw '請重新確認項目。'}
   $b.memories=@($b.memories|Where-Object id -ne $R.id)
   return @{message='已移除記憶。'}
  }
  'brief'{return @{text=Get-Summary81 $R.project $R.view}}
  'budget'{
   if([string]$R.value -notmatch '^\d{1,10}$'){throw '請輸入整數。'}
   $b.budget=[long]$R.value;return @{message='已更新工單 Token 預警。'}
  }
  'width'{if($R.value -notin 27,32,35,40){throw '不支援的寬度。'};$b.width=[int]$R.value;return @{message='下次啟動經典模式生效。'}}
  'round'{
   if(($R.confirm -isnot [int] -and $R.confirm -isnot [long]) -or $R.confirm -ne $b.round -or @($b.tasks|Where-Object {$_.state -in 'working','queued','ask' -or $_.audit -eq 'running'}).Count -or $managerBusy -or @(Get-Plans81).Count){throw '請先核對經理、執行中及待答工單。'}
   if($vendor -in 'codex','claude' -and @($b.tasks).Count -eq 0){
    $approved844=@($b.plans|Where-Object {$_.owner -eq $owner -and $_.state -eq 'approved' -and (Get-Time81)-$_.at -le 86400000})
    foreach($plan in $approved844){if(!(Test-StaleNumber844 $plan)){throw '仍有已核准未啟動的派工，請先核對。'}}
    # Never let resetting the display counter revive an obsolete approval.
    foreach($plan in $approved844){$plan.state='cancelled'}
    Add-Member -InputObject $b -NotePropertyName qaSeq845 -NotePropertyValue 0L -Force
    Add-Member -InputObject $b -NotePropertyName taskSeq844 -NotePropertyValue 0L -Force
   }
   $b.managerTokens=0;if($b.PSObject.Properties['totalKnown843']){$b.totalKnown843=$false};$b.round++;$b.cue=$null;return @{message="進入第 $($b.round) 輪。已保留歷史。"}
  }
  'cross'{
   $targets=@()
   foreach($source in $R.targets){
    $ticket=Get-Card81 $source.id $source.rev
    if($source.key -cne (Get-Key81 $ticket)){throw '工單已變更，請重新核對。'}
    $targets+=$ticket
   }
   if($targets.Count -lt 2 -or !([string]$R.focus).Trim()){throw '需要至少兩張工單與驗收重點。'}
   $review=Start-Review81 $targets (Limit-Text81 $R.focus 900) 0
   if($review.reused){return @{message="相同報告已有審查 $($review.code)，未重複啟動。"}}
   return @{message="已啟動交叉驗收 $($review.code) 。"}
  }
  'coordinate'{
   $hit=Get-Conflicts81|Where-Object token -eq $R.token|Select-Object -First 1
   if(!$hit -or !$hit.same -or $seen[$R.token]){throw '已通知或衝突內容改變，請核對。'}
   $seen[$R.token]=$true
   New-Turn81 "請核對 $($hit.names -join '、') 的登記與修改衝突，提出協調建議，不要授權改動或新派工。" $true
   return @{message='已通知經理。'}
  }
 }
 $t=Get-Card81 $R.id $R.rev
 if(!$R.key -or $R.key -cne (Get-Key81 $t)){throw '問題或工單已有更新，請重新選取。'}
 switch($R.op){
  'trail'{return @{rows=$t.trail}}
  'detail'{return Get-Detail81 $t}
  'audit'{return @{items=@(@('工作內容',$t.details),@('審查狀態',$t.audit),@('證據',$t.evidence),@('修正次數',[string]$t.attempts))}}
  'changes'{return @{diff=$t.changes;limited=[bool]@($t.changes|Where-Object limited)}}
  'read'{return @{items=@(,@('工作紀錄',(Get-History81 $t)))}}
  'docs'{
   $items=@()
   foreach($kind in 'jira','pr','changes','tests'){$items+=,@($kind,(Get-Document81 $t $kind))}
   return @{items=$items}
  }
  'export'{
   if($R.kind -notin 'reader','jira','pr','changes','tests'){throw '文件類別無效。'}
   $f=Join-Path (Get-TaskPath81 $t) ("$($R.kind)-$(Get-Date -Format yyyyMMdd-HHmmss-ffff).md")
   Save-Text81 $f (Get-Document81 $t $R.kind);return @{message=$f}
  }
  {$_ -in 'reply','resend'}{
   if($t.owner -ne $owner){throw '請先透過經理確認續接原票。'}
   if($R.op -eq 'reply'){
    $answer=([string]$R.value).Trim()
    if(!(Test-Reply81 $t) -or !$answer -or $answer.Length -gt 600){throw '問題已更新、已回答或答案不合長度。'}
    $t.reply=[pscustomobject]@{id=New-Id81;text=$answer;delivery='local'}
    Add-Event81 $t '你' ask $answer
    Save-Board81
   }elseif($t.reply.delivery -ne 'local'){throw '本則已送出或狀態不明，請先核對。'}
   New-Turn81 "右欄回覆 $($t.id)，請用 dispatch_read_reply 讀取 reply_id=$($t.reply.id) ，用最新 rev 透過 dispatch_message 轉交同一張工單一次。不可重開。" $true
   $t.reply.delivery='sent'
   if($nativeMode -and $vendor -in 'claude','antigravity'){return @{message='已存入看板。若經理閒置，請在左欄說「讀取看板」。'}}
   return @{message='已送交經理，等候轉交原票。'}
  }
  'archive'{
   if($t.audit -eq 'running' -or $t.cleared834 -or $jobs.ContainsKey($t.id)){throw '請等候審查或清理結束後再封存或還原。'}
   if($t.state -notin 'done','cancelled'){throw '只能封存已完成或已取消的票。'}
   if($t.desktop834.state -eq 'pending'){Set-DesktopMark834 $t 'skipped'}
   $t.archived=!$t.archived;$t.rev++;return @{message=if($t.archived){'已封存。'}else{'已還原。'}}
  }
  'desktop'{
   if($t.desktop834.state -eq 'sending'){throw '開啟要求處理中，請稍候。'}
   if($vendor -eq 'claude'){
    Assert-Chat81 $t
    if($openProbe834 -or $relay83){throw '已有桌面要求或交接正在進行，請稍後再試。'}
    Set-DesktopMark834 $t 'sending'
    if(!(Save-DesktopState834)){throw '無法保存開啟要求。'}
    try{Start-DesktopCli834 $t 'launch'}catch{Complete-Desktop834 $t $false (Get-DesktopError843 $_.Exception.Message)}
    return @{message='請在本卡查看 Claude 桌面續談結果。'}
   }
   try{$ok=Open-Chat81 $t}catch{
    if($vendor -ne 'codex'){throw}
    $note843=Get-DesktopError843 $_.Exception.Message
    Set-DesktopMark834 $t 'failed'
    Add-Member -InputObject $t.desktop834 -NotePropertyName note -NotePropertyValue $note843 -Force
    Save-Board81
    throw $note843
   }
   Set-DesktopMark834 $t 'opened'
   Save-Board81
   return $ok
  }
  'purgePreview'{return New-DeletePreview834 $t ($R.multi -is [bool] -and $R.multi) ($R.inspect -is [bool] -and $R.inspect)}
  {$_ -in 'recycle','purge'}{return Remove-BoardTicket834 $t $R}
  'drop'{
   if($t.desktop834.state -eq 'sending' -or $t.cleared834){throw '請先核對對話開啟或清理進度。'}
   if($t.state -notin 'done','cancelled' -or $t.audit -eq 'running' -or $jobs.ContainsKey($t.id)){throw '請先完成或取消原票。'}
   if(@($b.tasks|Where-Object {$_.state -notin 'done','cancelled' -and ($_.after -contains $t.id -or $_.sources -contains $t.id)}).Count){throw '尚有任務依賴這張票。'}
   if($R.confirm -isnot [string] -or $R.confirm -cne $t.id){throw '請確認卡號。'}
   $b.tasks=@($b.tasks|Where-Object id -ne $t.id)
   $pendingNotices.Remove($t.id)
   return @{message='已移除卡片，保留對話、專案與工單文件。';location=''}
  }
  default {throw '不支援此操作。'}
 }
}
