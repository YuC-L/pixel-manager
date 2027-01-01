#requires -Version 5.1
param([string]$Session,[ValidateSet('native','manager','board')][string]$Pane,[switch]$HD)
$ErrorActionPreference='Stop'
$utf=[Text.UTF8Encoding]::new($false)
. (Join-Path $PSScriptRoot 'Store.ps1')
function Request-Office81($Req){
 if(![IO.Directory]::Exists($Session) -or [IO.File]::Exists((Join-Path $Session 'stop'))){throw '經理已結束。'}
 $qid=Join-Path $Session (New-Id81)
 $replyPath="$qid.result"
 Publish-Pane834 "$qid.pane" (ConvertTo-Text81 $Req)
 $timer=[Diagnostics.Stopwatch]::StartNew()
 while(![IO.File]::Exists($replyPath)){
  if(![IO.Directory]::Exists($Session) -or [IO.File]::Exists((Join-Path $Session 'stop'))){throw '經理已結束。'}
  if($timer.ElapsedMilliseconds -ge 25000){throw '等候看板回覆逾時。請先核對工單狀態，避免重複操作。'}
  Start-Sleep -Milliseconds 65
 }
 # Only the original response is reopened. Never republish the request here.
 try{
  $res=Read-PaneJson834 $replyPath ([Math]::Max(0,25000-[int]$timer.ElapsedMilliseconds))
 }catch{
  if(!(Test-PaneLock834 $_.Exception)){throw}
  if($Req.op -eq 'ping'){throw [TimeoutException]::new('看板回覆暫時被占用。')}
  throw '看板回覆持續被占用，無法確認結果。未重送操作，請先核對工單狀態。'
 }
 Clear-PaneFile834 $replyPath
 if($res.error){throw $res.error}
 $res.data
}

function Show-Code845($Row){
 if($vendor -eq 'antigravity'){return $Row.id}
 $Row.code
}
function Short-Line81($Line){
 $plain=([string]$Line -replace '[\x00-\x1f\x7f-\x9f\u202a-\u202e\u2066-\u2069]',' ')
 $max=[math]::Max(1,[Console]::WindowWidth-1)
 $used=0;$i=0
 while($i -lt $plain.Length){
  $ch=[int]$plain[$i]
  $step=if($ch -lt 128){1}else{2}
  $next=if([char]::IsSurrogatePair($plain,$i)){$i+2}else{$i+1}
  if($used+$step -gt $max -or ($used+$step -eq $max -and $next -lt $plain.Length)){return $plain.Substring(0,$i)+'~'}
  $used+=$step;$i=$next
 }
 $plain
}
$vendor=[IO.File]::ReadAllText((Join-Path $Session 'vendor.txt'))
if($vendor -notin 'codex','claude','antigravity'){throw '未知的終端機種類。'}
if($Pane -eq 'native'){
 . (Join-Path $PSScriptRoot 'Workers.ps1')
 $setup=Get-Json81 (Join-Path $Session 'native.json')
 if([IO.Path]::GetFileName($setup.exe) -ne $(if($Vendor -eq 'antigravity'){'agy.exe'}else{"$Vendor.exe"}) -or $setup.exe -match '(^\\\\|[\\/]node_modules[\\/])' -or ![IO.Path]::IsPathRooted($setup.exe) -or ![IO.File]::Exists($setup.exe)){throw '請核對原生 CLI。'}
 try{
  $quoted=($setup.argv|ForEach-Object {Format-Arg81 $_}) -join ' '
  $pr=Start-Process -FilePath $setup.exe -ArgumentList $quoted -NoNewWindow -PassThru
  while(!$pr.WaitForExit(700)){if(![IO.Directory]::Exists($Session) -or [IO.File]::Exists((Join-Path $Session 'stop'))){break}}
 }finally{if([IO.Directory]::Exists($Session)){Save-Text81 (Join-Path $Session 'closed') 'closed'}}
 return
}
$state=$null;$version=-1;$shown=0;$historyMode=$false;$index=0;$frame=0
if($Pane -eq 'manager'){
 Write-Host "迪西　/　$vendor   ·   /paste 多行   /send 送出   /exit 結束" -ForegroundColor Cyan
 try{
  while([IO.Directory]::Exists($Session)){
   if(![Console]::IsInputRedirected){
    Write-Host '輸入任務，或輸入 /exit 結束' -ForegroundColor DarkGray
    while(![Console]::KeyAvailable){
     if(![IO.Directory]::Exists($Session) -or [IO.File]::Exists((Join-Path $Session 'stop'))){return}
     $snap=Request-Office81 @{op='ping';version=$version}
     if(!$snap.same){
      $version=$snap.version
      foreach($m in $snap.messages){
       if($m.at -gt $shown -and $m.who -ne '你'){Write-Host ($m.text -replace '[\x00-\x09\x0b-\x1f\x7f]','') -ForegroundColor Cyan}
       $shown=$m.at
      }
      $state=$snap
     }
     for($n=0;$n -lt 10 -and ![Console]::KeyAvailable;$n++){Start-Sleep -Milliseconds 50}
    }
   }
   $line=Read-Host '›'
   if($null -eq $line){break}
   if($line -eq '/exit'){
    if(($state.work -or $state.queue -or $state.managerState -eq 'working') -and (Read-Host '工單或經理仍在處理，輸入 Y 確認結束') -ne 'Y'){continue}
    break
   }
   if($line -eq '/paste'){
    $parts=@()
    while(($part=Read-Host '·') -ne '/send'){if($null -eq $part -or $part -eq '/exit'){return};$parts+=$part}
    $line=$parts -join "`n"
   }
   if($line){$null=Request-Office81 @{op='chat';value=$line}}
   do{
    Start-Sleep -Milliseconds 350
    $snap=Request-Office81 @{op='ping';version=$version}
    if(!$snap.same){
     $version=$snap.version
     foreach($m in $snap.messages){
      if($m.at -gt $shown -and $m.who -ne '你'){Write-Host ($m.text -replace '[\x00-\x09\x0b-\x1f\x7f]','') -ForegroundColor Cyan}
      $shown=$m.at
     }
     $state=$snap
    }
   }while(($state.managerState -eq 'working' -or $state.work -gt 0) -and ([Console]::IsInputRedirected -or ![Console]::KeyAvailable))
  }
 }finally{try{$null=Request-Office81 @{op='quit'}}catch{}}
 return
}
. (Join-Path $PSScriptRoot 'Frames.ps1')
[Console]::OutputEncoding=$utf
$artMode=if($HD){'plush'}else{'retro'}
$restoreRetro=$false;$artId='';$cacheFrames=@{}
$hdEnabled=[bool]$HD;$hdProblem=$false;$hdId='';$lastScreen=''
$esc81=[char]27
function Show-Footer81([int]$Height,[int]$Width,[bool]$History){
 $h=if($History){'返回'}else{'歷史'}
 $a=if($Width -ge 46){"↑↓ 選取    Enter 詳情    R 回覆    H $h"}elseif($Width -ge 32){"↑↓ 選取   Enter 詳情   R 回覆"}elseif($Width -ge 22){"↑↓ 選取  Enter 詳情"}else{'↑↓ Enter R'}
 $z=if($Width -ge 46){'Tab 更多   Q 關閉看板'}elseif($Width -ge 32){"H $h  Tab 更多  Q 關閉看板"}elseif($Width -ge 22){'R 回覆 H Tab 更多 Q'}else{'H  Tab  Q'}
 $a=Short-Line81 $a;$z=Short-Line81 $z
 if($Host.UI.SupportsVirtualTerminal -and $Height -ge 3){
  # Absolute rows. No newline or right-margin wrap at the bottom of the viewport.
  $style="$esc81[38;2;125;227;203;48;2;33;49;57m"
  $reset="$esc81[0m"
  [Console]::Write("$esc81[$($Height-1);1H$style$esc81[2K$a$reset$esc81[$Height;1H$style$esc81[2K$z$reset$esc81[H")
 }else{
  try{[Console]::SetCursorPosition(0,[Console]::WindowTop+[math]::Max(0,$Height-2))}catch{}
  Write-Host $a -ForegroundColor Cyan
  Write-Host $z -ForegroundColor Cyan -NoNewline
 }
}
function Show-Menu81{
 Clear-Host
 $mode=@{retro='經典';plush='立體';toon='Q 版';pixel='像素';off='關閉'}[$artMode]
 $graphic=if($hdEnabled){'HD'}else{'點陣'}
 Write-Host "看板選單   $mode / $graphic" -ForegroundColor Cyan
 Write-Host 'V 切換風格   Z 畫質   W 寬度'
 Write-Host 'P 派工預覽   N 新一輪'
 Write-Host 'A 封存或還原   G 三工單'
 Write-Host 'D 路徑   L 模型強度   B 用量'
 Write-Host 'S 摘要   O 開啟對話   T 紀錄'
 Write-Host 'J 匯出文件   U 用量預警'
 Write-Host 'I 專案記憶   K 驗收   F 差異'
 Write-Host 'Y 回放   C 交叉驗收'
 Write-Host '7 對話開啟方式'
 Write-Host '8 刪對話、卡與文件   9 系統更新'
 Write-Host 'X 刪對話與卡   Delete 移卡' -ForegroundColor Yellow
 Write-Host 'Esc 返回' -ForegroundColor Cyan
}
function Show-Message81($Text){Write-Host ($Text -replace '[\x00-\x09\x0b-\x1f\x7f]','') -ForegroundColor Cyan;$null=Read-Host 'Enter 返回'}
while([IO.Directory]::Exists($Session) -and ![IO.File]::Exists((Join-Path $Session 'stop'))){
 try{
  try{$snap=Request-Office81 @{op='ping';version=$version}}
  catch [TimeoutException]{
   if(![IO.Directory]::Exists($Session) -or [IO.File]::Exists((Join-Path $Session 'stop'))){return}
   Clear-Host
   Write-Host '看板暫時忙碌，正在重新整理。' -ForegroundColor Yellow
   $lastScreen='';$version=-1
   Start-Sleep -Milliseconds 500
   continue
  }
  if($snap.updates){$up84=$snap.updates}
  if(!$snap.same){$state=$snap;$version=$snap.version}
  $rows=@(if($historyMode){$state.past}else{$state.active})
  $index=[math]::Max(0,[math]::Min($index,$rows.Count-1))
  $card=$rows[$index]
  $width=[Console]::WindowWidth;$height=[Console]::WindowHeight
  $screen="$width $height $artMode $hdEnabled"
  if($Host.UI.SupportsVirtualTerminal -and $screen -eq $lastScreen){[Console]::Write("$esc81[H")}else{Clear-Host}
  $lastScreen=$screen
  try{Show-Strip81 $state $frame}catch{$artMode='off';$stripHeight=0;Clear-Host}
  if($Host.UI.SupportsVirtualTerminal){[Console]::Write("$esc81[J")}
  $room=$height-$stripHeight-3
  if($hdProblem -and $room -gt 2){Write-Host (Short-Line81 'HD 圖檔無法讀取，已切換點陣圖。') -ForegroundColor Yellow;$hdProblem=$false;$room--}
  if($room -ge 6 -and $width -ge 22){
   $face=if($frame%5 -eq 4){'- -'}else{'• •'}
   $names='迪西','丁丁','小波','拉拉';$colors='Green','Magenta','Red','Yellow'
   $flag=@(($state.managerState -eq 'working'), $state.ask, $state.work, $state.qa)
   if($artMode -eq 'retro' -and $stripHeight -and $stripWidth -ge 48){
    $roles='經理','秘書','執行者','審查員'
    $inks='181;233;111','206;166;255','255;139;148','255;221;110'
    $slot=[int]($stripWidth/4)
    $offset=1+[int][math]::Floor(($width-$stripWidth)/2)
    for($k=0;$k -lt 4;$k++){
     $who=if($flag[$k] -and $frame%2){@('派工','提問','執行','審查')[$k]}else{$roles[$k]}
     $caption="$($names[$k]) $who"
     $column=$offset+$k*$slot+[int][math]::Floor(($slot-($caption.Length*2-1))/2)
     [Console]::Write("$esc81[$($stripHeight+1);$($column)H$esc81[38;2;$($inks[$k])m$caption$esc81[0m")
    }
    [Console]::Write("$esc81[$($stripHeight+2);1H")
   }else{
    for($k=0;$k -lt 4;$k++){
     $icon=if($flag[$k] -and $frame%2){@('派工','提問','執行','審查')[$k]}else{$face}
     $label=if($width -ge 49){" $($names[$k])($icon)"}else{" $($names[$k])"}
     Write-Host $label -NoNewline -ForegroundColor $colors[$k]
    }
    Write-Host ''
   }
   $room--
  }
  if($room -ge 2){
   $scope=if($historyMode){'歷史工單'}else{"第 $($state.round) 輪"}
   Write-Host (Short-Line81 "$scope   執行 $($state.work)   待答 $($state.ask)   排隊 $($state.queue)") -ForegroundColor Cyan
   $room--
  }
  if($room -ge 4){
   Write-Host (Short-Line81 "經理  $($state.manager)")
   Write-Host (Short-Line81 "任務  $($state.tasks)") -ForegroundColor DarkCyan
   $room-=2
  }
  if($state.inboxCount -and $room -gt 2){Write-Host (Short-Line81 '待讀通知。若經理閒置，請說「讀取看板」') -ForegroundColor Yellow;$room--}
  if($up84.notify -and $room -gt 2){Write-Host (Short-Line81 "新版 $($up84.version)  請見更多選單") -ForegroundColor Green;$room--}
  if($state.plans -and $room -gt 2){Write-Host (Short-Line81 'Tab  選 P 檢查派工方案') -ForegroundColor Yellow;$room--}
  $showAsk=$card.question -and $room -ge 2
  if($showAsk){$room--}
  if(!$rows.Count -and $room -ge 1){
   $hint=if($historyMode){'目前沒有歷史工單。H 返回。'}else{'目前沒有工單。H 查看歷史。'}
   Write-Host (Short-Line81 $hint)
  }
  $take=[math]::Max(0,[math]::Min(8,$room))
  $first=[math]::Max(0,[math]::Min($rows.Count-$take,$index-[math]::Min(3,$take-1)))
  for($k=$first;$k -lt [math]::Min($rows.Count,$first+$take);$k++){
   $row=$rows[$k];$color=if($index -eq $k){'Yellow'}else{'Gray'}
   $cursor=if($index -eq $k){'›'}else{' '}
   Write-Host (Short-Line81 "$cursor $(if($vendor -eq 'antigravity'){$row.id}) $($row.code) $($row.label) $($row.title)") -ForegroundColor $color
  }
  if($showAsk){Write-Host (Short-Line81 $card.question) -ForegroundColor Yellow}
  Show-Footer81 $height $width $historyMode
  $frame++
  for($step=0;$step -lt 7 -and ![Console]::KeyAvailable;$step++){Start-Sleep -Milliseconds 65}
  if(![Console]::KeyAvailable){continue}
  $key=[Console]::ReadKey($true).Key.ToString()
  $lastScreen=''
  $viaMenu834=($key -eq 'Tab')
  if($viaMenu834){
   Show-Menu81
   while(![Console]::KeyAvailable){
    if(![IO.Directory]::Exists($Session) -or [IO.File]::Exists((Join-Path $Session 'stop'))){return}
    Start-Sleep -Milliseconds 75
   }
   $key=[Console]::ReadKey($true).Key.ToString()
  }
  if($key -notin 'H','UpArrow','DownArrow','Escape','V','Z','Q'){Clear-Host}
  $req=@{id=$card.id;rev=$card.rev;key=$card.key}
  switch($key){
   { $viaMenu834 -and $_ -in 'D9','NumPad9' }{
    $view84=Request-Office81 @{op='update84';action='view'}
    Write-Host "Pixel Manager $($view84.current)  系統更新" -ForegroundColor Green
    Write-Host '公開正式版  ·  YuC-L / pixel-manager'
    Write-Host $view84.status
    if($view84.last){Write-Host $view84.last}
    if($view84.version){Write-Host "GitHub $($view84.version)";Write-Host $view84.notes}
    $opt84=@{}
    if($view84.paused){$opt84['2']='resume';Write-Host '2 恢復每日檢查'}else{$opt84['2']='pause';Write-Host '2 暫停每日檢查'}
    if(!$view84.checking -and !$view84.queued){Write-Host '1 檢查更新';$opt84['1']='check'}
    if($view84.queued){Write-Host "6 取消排定的 $($view84.queued)";$opt84['6']='cancel'}
    elseif(!$view84.checking){
     if($view84.available){
      if(!$view84.busy){$opt84['3']='now';Write-Host '3 立即更新'}
      $opt84['4']='defer';$opt84['5']='later'
      Write-Host '4 結束後更新   5 稍後提醒'
     }
     if($view84.previous -and !$view84.busy){Write-Host "7 回復至 $($view84.previous)";$opt84['7']='rollback'}
    }
    $act84=$opt84[(Read-Host '輸入編號，Enter 返回')]
    if(!$act84){continue}
    $call84=@{op='update84';action=$act84}
    if($act84 -in 'now','defer','rollback'){
     $call84.version=if($act84 -eq 'rollback'){$view84.previous}else{$view84.version}
     if($act84 -ne 'defer'){Write-Host '即將關閉本次經理。請先確認沒有在工作、沒有未送出的文字。'}
     if((Read-Host "輸入 Y 確認切換至 $($call84.version)") -ine 'y'){continue}
     $call84.confirm=$true
    }
    $result84=Request-Office81 $call84
    if($act84 -in 'now','rollback'){return}
    if($act84 -eq 'defer'){Show-Message81 '已排定。結束其他視窗並完成工單後，以 /exit 離開經理。'}
    elseif($act84 -eq 'check'){Show-Message81 '已開始檢查。稍後再進入系統更新查看結果。'}
    else{Show-Message81 '已更新選擇。'}
   }

   { $viaMenu834 -and $_ -in 'D7','NumPad7' }{
    $modes834=@{manual='手動';each='逐張驗收後';batch='整批完成後'}
    if($vendor -eq 'antigravity'){Show-Message81 '請選有對話的工單後按 O 進行終端續談。此平台不自動開啟原對話。';continue}
    Write-Host "開啟原對話　目前為 $($modes834[$state.desktopMode])"
    Write-Host '1 手動   2 逐張驗收後（預設）   3 整批完成後'
    Write-Host '改為手動會取消尚未送出的開啟要求，不影響工單。'
    $idx834=Read-Host '輸入 1、2、3，Enter 取消'
    if($idx834 -in '1','2','3'){
     $selection834=@('manual','each','batch')[([int]$idx834-1)]
     Show-Message81 (Request-Office81 @{op='desktopMode';value=$selection834}).message
    }
   }
   { $viaMenu834 -and $_ -in 'D8','NumPad8' }{
    if(!$card.purgeOK){Show-Message81 '請選擇已結案或尚未回覆的待答工單。';continue}
    $req.op='purgePreview'
    $view834=Request-Office81 $req
    Write-Host "$(Show-Code845 $card)  $($view834.project)  $($view834.title)"
    Write-Host $view834.thread
    Write-Host $view834.notice -ForegroundColor Yellow
    Write-Host $view834.folder
    foreach($leaf834 in $view834.files){Write-Host "  $leaf834"}
    Write-Host "刪除 $($view834.files.Count) 份需求與回報。保留其他 $($view834.keepCount) 項及專案檔案。"
    $req.pin=Read-Host "請確認原對話已關閉，輸入 $($view834.phrase) 確認，Enter 取消"
    if($req.pin -cne $view834.phrase){
     $null=Request-Office81 @{op='cancelPurge';token=$view834.token};Show-Message81 '已取消。';continue
    }
    $req.op='purge';$req.closed=$true;$req.confirm=$card.thread;$req.token=$view834.token
    Show-Message81 (Request-Office81 $req).message
   }
   'Q'{return}
   'Z'{
    $hdEnabled=!$hdEnabled
    if($hdEnabled -and $artMode -eq 'retro'){$artMode='plush';$restoreRetro=$true}
    elseif(!$hdEnabled -and $restoreRetro){$artMode='retro';$restoreRetro=$false}
   }
   'V'{
    $restoreRetro=$false
    $artMode=@{retro='plush';plush='toon';toon='pixel';pixel='off';off='retro'}[$artMode]
    if($artMode -eq 'retro'){$hdEnabled=$false}
   }
   'J'{$req.op='export';$req.kind=Read-Host 'reader / jira / pr / changes / tests';Show-Message81 (Request-Office81 $req).message}
   'U'{$null=Request-Office81 @{op='budget';value=Read-Host '工單預警 Token 數，0 關閉'}}
   'I'{
    $mem=(Request-Office81 @{op='memories'}).entries
    $mem|Format-Table id,project,kind,text -Wrap|Out-Host
    $which=Read-Host '如需移除，輸入完整 ID，Enter 返回'
    $chosen=$mem|Where-Object id -eq $which|Select-Object -First 1
    if($chosen -and (Read-Host "確認移除 $($chosen.text) 請輸入 DELETE") -ceq 'DELETE'){
     $null=Request-Office81 @{op='forget';id=$chosen.id;confirm=$chosen.id;rev=$chosen.rev}
    }
   }
   'K'{$req.op='audit';Show-Message81 (((Request-Office81 $req).items|ForEach-Object {$_ -join '　'}) -join "`n")}
   'F'{$req.op='changes';Show-Message81 (((Request-Office81 $req).diff|ForEach-Object {$_.file;"$($_.plus) 新增，$($_.minus) 移除";$_.lines}) -join "`n")}
   'C'{
    $ids=(Read-Host '請輸入兩張以上待驗收或已完成的原卡號，用空格分隔') -split '\s+'
    $targets=@(foreach($entry in $ids){
     $matches845=@($state.past|Where-Object {(Show-Code845 $_) -eq $entry})
     if($matches845.Count -ne 1){throw '票號重複或不存在，請在圖形版選取原票。'}
     $matches845[0]|Select-Object id,rev,key
    })
    if($targets.Count -ne $ids.Count -or $targets.Count -lt 2){throw '請先核對原票。'}
    $focus=Read-Host '審查重點'
    if($focus -and (Read-Host '啟動獨立唯讀審查會使用模型額度，輸入 Y 繼續') -eq 'Y'){
     Show-Message81 (Request-Office81 @{op='cross';targets=$targets;focus=$focus}).message
    }
   }
   'Y'{
    $req.op='trail';$steps=@((Request-Office81 $req).rows)
    foreach($event in $steps){
     if(![IO.Directory]::Exists($Session)){return}
     Clear-Host
     Show-Strip81 ([pscustomobject]@{cue=@{stage=$event.scene;at=Get-Time81}}) $frame
     Write-Host "$(Show-Code845 $card)   回放紀錄　·　按任意鍵返回"
     Write-Host "$($event.by)　$($event.text)";$frame++
     for($tick=0;$tick -lt 20 -and ![Console]::KeyAvailable;$tick++){Start-Sleep -Milliseconds 90}
     if([Console]::KeyAvailable){$null=[Console]::ReadKey($true);break}
    }
   }
   'H'{$historyMode=!$historyMode;$index=0}
   'UpArrow'{$index=[math]::Max(0,$index-1)}
   'DownArrow'{$index++}
   'D'{Show-Message81 "$($state.manager)`n$($state.tasks)`n$($card.project) $($card.scope)"}
   'G'{Show-Message81 (($rows|Select-Object -First 3|ForEach-Object {"$(Show-Code845 $_) $($_.title) $($_.summary)"}) -join "`n")}
   'S'{Show-Message81 (Request-Office81 @{op='brief';view='today'}).text}
   'B'{Show-Message81 "工單用量 $($state.bill.total)　經理 $($state.bill.manager)"}
   'W'{$null=Request-Office81 @{op='width';value=[int](Read-Host '寬度 27 32 35 40')}}
   'P'{
    foreach($p in (Request-Office81 @{op='plans'}).plans){
     foreach($ticket in $p.tickets){
      $ticket|Format-List code,project,repo,title,details,edit,selection,after|Out-Host
      if($ticket.files){Write-Host '核准修改範圍（僅下列檔案）' -ForegroundColor Yellow;foreach($f in $ticket.files){Write-Host "  $f"}}
     }
     $s=Read-Host 'Y 核准  N 取消  Enter 返回'
     if($s -in 'Y','N'){$null=Request-Office81 @{op='decide';id=$p.id;key=$p.key;action=if($s -eq 'Y'){'approve'}else{'cancel'}}}
    }
   }
   'N'{if((Read-Host '輸入 NEW 繼續') -ceq 'NEW'){$null=Request-Office81 @{op='round';confirm=$state.round}}}
   {$_ -in 'L','E'}{
    $d=Request-Office81 @{op='catalog'}
    $d.catalog|Format-Table model,efforts|Out-Host
    $null=Request-Office81 @{op='model';scope=Read-Host 'manager / worker / reviewer';model=Read-Host '模型，空白沿用預設';effort=Read-Host '強度'}
   }
   'Enter'{$req.op='detail';$result=Request-Office81 $req;Show-Message81 (($result.items|ForEach-Object {$_ -join '　'}) -join "`n")}
   'T'{$req.op='read';Show-Message81 ((Request-Office81 $req).items[0][1])}
   'A'{$req.op='archive';$null=Request-Office81 $req}
   'O'{$req.op='desktop';$null=Request-Office81 $req}
   'R'{
    if(!$card.canReply){Show-Message81 '此工單沒有待答問題。';continue}
    Write-Host ($card.question -replace '[\x00-\x09\x0b-\x1f\x7f]',' ') -ForegroundColor Yellow
    $req.op='reply';$req.value=Read-Host '回覆經理';if($req.value){$null=Request-Office81 $req}}
   'Delete'{$req.op='drop';$req.confirm=Read-Host "只移除 $(Show-Code845 $card) $($card.title)，輸入票號";if($req.confirm -cne (Show-Code845 $card)){throw '票號不符。' };$req.confirm=$card.id;$null=Request-Office81 $req}
   'X'{
    if(!$card.recycleOK -or !$card.thread -or $card.thread.Length -lt 6){Show-Message81 '請先確認工單已完成或取消，並有原對話。';continue}
    Write-Host "移除對話與工單 $(Show-Code845 $card)  $($card.title)`n$($card.thread)"
    if((Read-Host '確認已關閉對話，輸入 DELETE') -ceq 'DELETE'){
     $req.op='recycle';$req.closed=$true;$req.confirm=$card.thread;$req.pin=Read-Host "請手動輸入 $(Show-Code845 $card) 的對話 ID 末六碼（$($card.thread.Substring($card.thread.Length-6))）"
     Show-Message81 (Request-Office81 $req).message
    }
   }
  }
 }catch{if(![IO.Directory]::Exists($Session)){return};Show-Message81 $_.Exception.Message}
}
