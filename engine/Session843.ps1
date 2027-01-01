# Keep the ID separate from worker tickets. No transcript text is copied into this list.
. (Join-Path $PSScriptRoot 'History845.ps1')
function Initialize-Session843 {
 if($vendor -notin 'codex','claude'){return}
 $script:lastMeter843=0L
 $script:activityCache845=@{};$script:managerPreview845=$null;$script:undoManager845=$null
 $script:seenSid843=''
 $script:explicitExit843=$false
 $fields=@{
  managers843=@();managerDesktop843=($vendor -eq 'claude' -and $b.desktopMode834 -ne 'manual')
  reviewDesktop843=$false;economy843=$false;totalKnown843=([long]$b.managerTokens -gt 0)
 }
 foreach($k in $fields.Keys){
  if(!$b.PSObject.Properties[$k]){Add-Member -InputObject $b -NotePropertyName $k -NotePropertyValue $fields[$k]}
 }
}
function Get-CurrentManager843 {
 if($nativeMode){
  $id=Get-NativeId83 $nativeDir
  if(!$id -and $vendor -eq 'claude'){$id=(Read-Signal843).sid}
  return $id
 }
 return $managerId
}
function Sync-Manager843([switch]$Force) {
 if($vendor -notin 'codex','claude' -or !$b.PSObject.Properties['managers843']){return}
 $now=Get-Time81
 if(!$Force -and $now-$script:lastMeter843 -lt 2100){return}
 $script:lastMeter843=$now
 if($Force){$script:meterCache82=$null;$script:logCache82=$null}
 $metric=Get-Meter82
 $sid=[string]$metric.sid
 if(!(Test-Id81 $sid) -or $sid -cne (Get-CurrentManager843) -or @($b.tasks|Where-Object thread -eq $sid).Count){return}
 $list=@($b.managers843)
 $record=$list|Where-Object id -ceq $sid|Select-Object -First 1
 if($script:seenSid843 -cne $sid -or !$record){
  # A CLI status line, usage delta, or local slash command is not evidence of a user turn.
  $verified=Get-Activity845 $sid $now
  if($verified.state -ne 'valid' -or $record.deletePending834){return}
 }
 $changed=$false
 if(!$record){
  $record=[pscustomobject]@{id=$sid;at=$now;phase='ready';tokens=$null;baseline=[bool]($Resume -and !$script:seenSid843)}
  $changed=$true
 }
 if(!$script:seenSid843 -or $script:seenSid843 -cne $sid){
  $record.at=$now
  $record.phase='ready'
  Add-Member -InputObject $record -NotePropertyName note -NotePropertyValue '' -Force
  $prior=@($list|Where-Object id -cne $sid)
  $b.managers843=@($record)+@($prior|Where-Object deletePending834)+@($prior|Where-Object { !$_.deletePending834 }|Select-Object -First 19)
  $script:seenSid843=$sid
  $changed=$true
 }
 # Record a cumulative native meter only once per increment. Headless jobs use their own counts.
 if($nativeMode -and $null -ne $metric.total843 -and "$($metric.total843)" -match '^\d{1,15}$'){
  $value=[long]$metric.total843
  if($null -eq $record.tokens -or $value -gt [long]$record.tokens){
   if(!$record.baseline -and !($null -eq $record.tokens -and $value -eq 0)){
    $b.managerTokens=[long]$b.managerTokens+($value-[long]$record.tokens)
    $b.totalKnown843=$true
   }
   $record.tokens=$value;$record.baseline=$false
   $changed=$true
  }
 }
 if($changed){Save-Board81}
}
function Get-DesktopError843([string]$Text,[bool]$Timeout=$false){
 if($Timeout){return '桌面程式逾時，結果未知。請先核對桌面版，避免重送。'}
 if($Text -match '^本機紀錄待核對'){return $Text}
 switch -Regex ($Text){
  '(?i)already running|active session|another terminal|currently open|in use|still running|another process|busy' {return '原對話仍在執行或被占用，請先結束原終端的該對話。'}
  '(?i)not logged|login|sign.in|subscription|entitlement|unauthorized' {return '請確認桌面版與 CLI 登入相同帳戶，且支援桌面續談。'}
  '(?i)not found|no conversation|unknown (thread|session)|missing session' {return '未找到本機對話。請核對帳戶、工作目錄及對話 ID。'}
  '(?i)unknown option|unrecognized|--desktop|does not support' {return '請更新 Claude Code 並確認支援 --desktop 與 --resume。'}
  '(?i)access.*denied|forbidden|not permitted|policy' {return '啟動受限，請檢查桌面應用程式或管理原則。'}
 }
 if($vendor -eq 'codex'){return '桌面連結未能送出。請確認已安裝 Codex 桌面版並已註冊 codex://。'}
 return 'Claude 桌面續談未成功。請檢查桌面版與 CLI 版本，或從本機 Code 視窗使用 /resume。'
}
function Get-ManagerInfo843 {
 if($vendor -notin 'codex','claude'){throw '此平台不支援桌面續談。'}
 $active=Get-CurrentManager843
 $rows=@(foreach($rec in $b.managers843){
  if(Test-Id81 $rec.id){
   @{id=$rec.id;at=$rec.at;active=($rec.id -ceq $active);phase=$rec.phase;note=$rec.note}
  }
 })
 return @{items=$rows;auto=[bool]$b.managerDesktop843;review=[bool]$b.reviewDesktop843;economy=[bool]$b.economy843}
}
function Open-Manager843([string]$Sid,[switch]$AfterExit){
 if($vendor -notin 'codex','claude' -or $relay83 -or !(Test-Id81 $Sid)){throw '暫時不能開啟經理對話。'}
 $rows=@($b.managers843|Where-Object id -ceq $Sid)
 if($rows.Count -ne 1 -or @($b.tasks|Where-Object thread -eq $Sid).Count){throw '無法核對經理身分，請重新選取。'}
 $row=$rows[0]
 if(!$AfterExit -and $Sid -ceq (Get-CurrentManager843)){
  if($vendor -eq 'claude'){throw 'Claude 無法同時在兩邊接管同一對話。請啟用離開後開啟，等工作完成後輸入 /exit。'}
  if((Get-Meter82).busy){throw '請等經理回合完成。'}
 }
 if($row.deletePending834){throw '請先核對上次刪除的結果。'}
 Assert-Open845 $Sid $row.at $work -Manager
 $row.phase='sending'
 $note='已送出要求，請在本機桌面版核對原對話。'
 try{
  if($vendor -eq 'codex'){
   Start-Process -FilePath "codex://threads/$Sid" -ErrorAction Stop
  }else{
   if($null -ne $openHelp834 -and !$openHelp834){throw 'missing --desktop'}
   if($AfterExit){
    # The office is already closing. Wait for the short-lived launcher, never for the app.
    $p=Start-Process81 $cli @('--desktop','--resume',$Sid) $work
    try{
     $out=$p.StandardOutput.ReadToEndAsync();$err=$p.StandardError.ReadToEndAsync()
     $p.StandardInput.Close()
     if(!$p.WaitForExit(12000)){$row.phase='unknown';$note=Get-DesktopError843 '' $true}
     elseif($p.ExitCode -ne 0){
      $why=if($err.IsCompleted){[string]$err.Result}else{''}
      $row.phase='failed';$note=Get-DesktopError843 $why
     }
    }finally{$p.Dispose()}
   }else{
    Start-Process -FilePath $cli -ArgumentList @('--desktop','--resume',$Sid) -WorkingDirectory $work -ErrorAction Stop
   }
  }
  if($row.phase -eq 'sending'){$row.phase='sent'}
 }catch{$note=Get-DesktopError843 $_.Exception.Message;$row.phase='failed'}
 Add-Member -InputObject $row -NotePropertyName note -NotePropertyValue $note -Force
 Save-Board81
 return @{message=$note}
}
function Close-Manager843 {
 if($vendor -notin 'codex','claude' -or !$normal84 -or $relay83){return}
 if($nativeMode -and !($WebTerminal -and $tty.ended -and $tty.code -eq 0)){return}
 if(!$nativeMode -and (!$script:explicitExit843 -or $managerBusy)){return}
 Sync-Manager843 -Force
 if(!$b.managerDesktop843){Write-Host '結束經理　自動開啟已關閉，未送出經理對話的桌面開啟要求。';return}
 $last=Get-CurrentManager843
 if(!(Test-Id81 $last) -or $last -cne $script:seenSid843){Write-Host '結束經理　未取得可核對的經理 ID，未送出桌面開啟要求。';return}
 $item=$b.managers843|Where-Object id -ceq $last|Select-Object -First 1
 if($item -and $item.phase -eq 'ready'){
  if((Get-Activity845 $last $item.at -Fresh).state -ne 'valid'){Write-Host '沒有可核對的經理訊息，已略過桌面續談。';return}
  $result=Open-Manager843 $last -AfterExit
  Write-Host "經理桌面續談　ID 末六碼 $($last.Substring($last.Length-6))　$($result.message)"
 }else{
  Write-Host '結束經理　這次沒有另送經理對話的開啟要求。'
 }
}
function Test-Economy843 {
 return ($vendor -in 'codex','claude' -and $b.economy843 -eq $true)
}
function Get-ReviewKey843($Members,[string]$Focus){
 $rows=@(foreach($id in ($Members|Sort-Object)){
  $t=Get-Card81 $id
  @($t.ref,$t.thread,$t.turn,$t.result,$t.rulesHash,$t.changes)
 })
 Get-Hash81 (ConvertTo-Text81 @($rows,(($Focus -replace '\s+',' ').Trim())))
}
