#requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('codex','claude','antigravity')][string]$Vendor,[string]$Work,[switch]$Manager,[switch]$Check,[switch]$Classic,[switch]$Native,[switch]$HD,[switch]$WebTerminal,[switch]$Web,[string]$RootOverride,[switch]$Tab,[switch]$Resume,[switch]$FullScreen,[switch]$Scrollback)
$ErrorActionPreference='Stop'
$engine=$PSScriptRoot
$utf=[Text.UTF8Encoding]::new($false)
foreach($part in 'Store','Dispatch','Workers','Editing','Desktop','Board','Pane','Telemetry','Handoff','Relay83'){. (Join-Path $engine "$part.ps1")}
$psExe=Join-Path $PSHOME 'powershell.exe'
if($PSVersionTable.PSEdition -eq 'Core'){$psExe=if($env:OS -eq 'Windows_NT'){Join-Path $PSHOME 'pwsh.exe'}else{Join-Path $PSHOME 'pwsh'}}
$home81=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'PixelManager81'
$cfg=Get-Json81 (Join-Path $home81 'config.json')
$root=if($RootOverride){$RootOverride}else{$cfg.root}
$cli=$cfg.$vendor
$tty=$null
$uiVendor=if($Vendor -eq 'antigravity'){'claude'}else{$Vendor}
$appName=if($Vendor -eq 'antigravity'){'Antigravity CLI'}elseif($Vendor -eq 'claude'){'Claude Code'}else{'Codex'}
$entry=if($Vendor -eq 'antigravity'){'agx'}elseif($Vendor -eq 'claude'){'ccx'}else{'cx'}
if($Tab){
 if($Web -or $WebTerminal){throw '-Tab 請單獨使用，不能搭配網頁模式。'}
 $Classic=$true
}
if($HD){$Classic=$true}
if($Web -and ($WebTerminal -or $Classic -or $Native -or $cfg.terminalOnly)){throw '-Web 請單獨使用，不可與其他介面模式並用。'}
$windowMode=(!$Classic -and !$Native -and !$Web -and !$WebTerminal -and !$cfg.terminalOnly)
$win=$null
if($windowMode){$WebTerminal=$true}
if($WebTerminal -and ($Classic -or $Native -or $cfg.terminalOnly)){throw "網頁終端請使用圖形版 $entry -Manager -WebTerminal，勿同時使用 -HD、-Classic、-Tab 或 -Native。"}
if(!$cli -or ![IO.File]::Exists($cli) -or [IO.Path]::GetFileName($cli) -ne $(if($Vendor -eq 'antigravity'){'agy.exe'}else{"$Vendor.exe"}) -or $cli -match '(^\\\\|[\\/]node_modules[\\/])'){throw "請先指定已核准的 $(if($Vendor -eq 'antigravity'){'agy.exe'}else{"$Vendor.exe"})。"}
if($Manager){
 $work=Join-Path $root 'manager'
 if(![IO.Directory]::Exists($work)){throw "找不到 $work。請先建立 manager 子目錄，或用 Install.ps1 -Root 指定專案上層。"}
}
if(![IO.Directory]::Exists($work) -or $work -match '^\\\\|[;\r\n]'){throw '請選擇本機一般目錄。'}
$work=[IO.Path]::GetFullPath($work).TrimEnd('\','/')
if($work.Length -lt 3){throw '請選擇專案資料夾。'}
Assert-Plain81 $work;Assert-Plain81 $root
$instructions=[IO.File]::ReadAllText((Join-Path $engine 'Manager.md'))
if($vendor -eq 'antigravity'){
 . (Join-Path $engine 'Antigravity.ps1')
 $instructions=Get-AgyGuide841
}
$toolDefs=Get-Json81 (Join-Path $engine 'tools.json')
if($cfg.terminalOnly){$Classic=$true}
# Route the request through the installed Terminal alias. WT_SESSION describes
# the caller, not whether Terminal can accept a new tab from another host.
if($Classic){
 $wt=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Microsoft\WindowsApps\wt.exe'
 if(($Tab -or $env:OS -eq 'Windows_NT' -or !$Check) -and ![IO.File]::Exists($wt)){
  $hint=if($cfg.terminalOnly){'請確認已安裝公司核准的 Windows Terminal 並啟用 wt.exe 執行別名。'}else{"請確認 Windows Terminal 與 wt.exe 執行別名。也可改用圖形版 $entry -Manager。"}
  throw "找不到 Windows Terminal 的 wt.exe。$hint"
 }
}
if(!$Classic -and !$windowMode){. (Join-Path $engine 'Web.ps1')}
if($windowMode){. (Join-Path $engine 'Window.ps1');Confirm-WindowFiles813}
if($WebTerminal){
 . (Join-Path $engine 'Terminal.ps1')
 $runtime=Get-ConsoleRuntime813
}
$nativeMode=($Classic -and $vendor -eq 'antigravity') -or $WebTerminal -or $Tab -or $Native -or ($Classic -and $vendor -eq 'codex' -and !$cfg.terminalOnly)
if($Native -and $vendor -eq 'claude' -and !$Classic){throw '原生 Claude 桌面請用 ccx 或 ccx -Manager。終端機雙欄可使用 -Tab 或 -Classic -Native。'}
if($Resume -and (!$nativeMode -or !$Manager -or $vendor -notin 'claude','antigravity')){throw '續談需要原生 Claude 或 Antigravity 經理。'}
if(($FullScreen -or $Scrollback) -and (!$WebTerminal -or $vendor -ne 'claude')){throw '顯示模式選項只適用於 Claude 桌面與 -WebTerminal。'}
if($nativeMode -and $vendor -eq 'claude'){
 if(![IO.File]::Exists((Join-Path $engine 'ClaudeManager.md'))){throw '缺少 Claude 經理說明，請重新安裝。'}
}
$client=Join-Path $engine 'Client.ps1'
$server=$null;$lease=$null;$run=$null;$jobs=@{};$clients=@()
# Only the interactive Codex manager carries per-session MCP and TUI overrides.
# Check the configured CLI, since older versions may not have --no-daemon.
$script:useScrollback834=$false
function Test-CodexNoDaemon818 {
 $probe=$null
 try{
  $probe=Start-Process81 $cli @('--help') $work
  $probe.StandardInput.Close()
  $helpOut=$probe.StandardOutput.ReadToEndAsync()
  $helpErr=$probe.StandardError.ReadToEndAsync()
  if(!$probe.WaitForExit(4500)){return $false}
  if($probe.ExitCode -ne 0 -or !$helpOut.Wait(500) -or !$helpErr.Wait(500)){return $false}
  $helpText=($helpOut.Result+"`n"+$helpErr.Result) -replace '\x1b\[[0-9;]*m',''
  $script:useScrollback834=($WebTerminal -and $helpText -cmatch '(?m)^[ \t]*(?:-\w,[ \t]+)?--no-alt-screen(?=\s|$)')
  return ($helpText -cmatch '(?m)^[ \t]*--no-daemon(?=\s|$)')
 }catch{return $false}
 finally{
  if($probe){
   try{if(!$probe.HasExited){$probe.Kill()}}catch{}
   $probe.Dispose()
  }
 }
}
$explicitEmbedded818=($nativeMode -and $vendor -eq 'codex' -and (Test-CodexNoDaemon818))
if($Check){
 Write-Host "Pixel Manager 8.4.7   /   $vendor   /   PowerShell $($PSVersionTable.PSVersion)"
 Write-Host "工作目錄  $work"
 if($WebTerminal){Write-Host "終端介面  $($runtime.file)"}
 $versionArgs=@('--version')
 if($explicitEmbedded818){$versionArgs=@('--no-daemon','--version')}
 $pr=Start-Process81 $cli $versionArgs $work
 try{
  $pr.StandardInput.Close();$out=$pr.StandardOutput.ReadToEndAsync();$errs=$pr.StandardError.ReadToEndAsync()
  if(!$pr.WaitForExit(9000)){$pr.Kill();throw '查詢 CLI 版本逾時。'}
  if($pr.ExitCode -ne 0){throw '請檢查原生 CLI 是否已核准。'}
  $directText=$out.Result.Trim()
  if(!$directText){$directText=$errs.Result.Trim()}
  if($WebTerminal){
   $directNumber=Get-VersionNumber815 (Clear-VersionText815 $directText)
   if($directNumber){Write-Host "直接查詢  $appName $directNumber"}else{Write-Warning '直接查詢未辨識出版本。'}
  }else{Write-Host $directText}
 }finally{$pr.Dispose()}
 if($nativeMode -and $vendor -eq 'codex'){
  if($explicitEmbedded818){Write-Host 'Codex 互動啟動  --no-daemon（內嵌模式）'}
  else{Write-Host 'Codex 未列出 --no-daemon 或說明無法讀取，沿用原啟動方式。'}
 }
 if($Classic){
  foreach($s in 'plush','toon','pixel'){
   foreach($w in 40,56,80){
    if(![IO.File]::Exists((Join-Path $engine "$s$w.json"))){throw '缺少終端機動畫。'}
    if($HD -and ![IO.File]::Exists((Join-Path $engine "hd-$s$w.txt"))){throw '缺少 HD 終端動畫。'}
   }
  }
  if($Tab){
   Write-Host '分頁目標  最近使用的 Windows Terminal。沒有視窗時會另開一個。檢查模式不開分頁。'
  }
 }else{
 foreach($file in 'index.html','office.jpg','app.js','bridge.js','app.css'){
  if(![IO.File]::Exists((Join-Path (Split-Path $engine -Parent) "ui/$uiVendor/$file"))){throw "缺少 $file"}
 }
 }
 $failures=@()
 if($WebTerminal){
  try{Test-Term81 $runtime $directText}catch{$failures+=@($_.Exception.Message)}
 }
 if($toolDefs.Count -ne 23){throw '工具清單不完整。'}
 if($windowMode){
  try{Test-Window813}catch{$failures+=@($_.Exception.Message)}
 }
 elseif(!$Classic){try{Open-Local81}finally{if($server){$server.Stop()}}}
 if($failures.Count){
  foreach($msg in $failures){Write-Warning $msg}
  throw "檢查未通過。可先用 $entry -Manager -Web 或執行 $entry -Manager -Tab。"
 }
 Write-Host '模組與 CLI 基本檢查通過。未呼叫模型、驗證登入或派工。'
 return
}
foreach($part in 'UpdateCore','UpdateInstall','UpdateBoard'){. (Join-Path $engine "$part.ps1")}
$normal84=$false
try{
 $script:officeLease84=Get-Lock84 'office.lock' -Shared
 if((Get-Build84 $pmBase84) -ne $pmVersion84){throw '程式已更新，請重開 PowerShell。'}
 Initialize-Board81
 try{Start-Survey84}catch{$script:surveyError84='無法啟動更新檢查。'}
 Initialize-Desktop834
 Initialize-Session843
 Save-Board81
 if($nativeMode){
  $nativeDir=Join-Path $run native;New-Directory81 $nativeDir
  $savedManager846=$b.models.manager
  try{
   if($vendor -in 'codex','claude' -and $savedManager846.model){
    try{
     Test-Model81 $savedManager846.model $savedManager846.effort
     $null=Get-EffectiveLevelPreview $savedManager846
    }catch{
     Write-Warning 'CLI 無法核對儲存的經理選項。本次暫用 CLI 預設模型，保留節省額度設定。請開啟模型選單重新確認。'
     $b.models.manager=$null
    }
   }
   $opt=@(Get-Launch82 $nativeDir)
  }finally{$b.models.manager=$savedManager846}
  # Only the first interactive manager gets the picker. Never resume an incoming hand-off.
  if($Resume){if($vendor -eq 'antigravity'){$opt+=@('--continue')}else{$opt+=@('--resume')}}
  if($WebTerminal){Initialize-Term81 $runtime $opt}
  else{Save-Text81 (Join-Path $run 'native.json') (ConvertTo-Text81 @{exe=$cli;argv=$opt})}
  $jobs.native=[pscustomobject]@{role='manager';native=$true;notice=$false;box=$nativeDir}
 }
 Save-Text81 (Join-Path $run 'vendor.txt') $vendor
 $started=Get-Time81;$lastSeen=$started;$seenBrowser=$false
 if($Tab){Write-Host '正在 Windows Terminal 開啟雙欄分頁。若沒有現有視窗會另開一個。請保留啟動用的 PowerShell，左欄輸入 /exit 結束。'}
 elseif($Classic){Write-Host '終端機雙欄已啟動。請保留此視窗，左欄輸入 /exit 結束。'}
 if($windowMode){
  Write-Host "Pixel Manager 8.4.7   /   WebView2 + ConPTY   /   $appName" -ForegroundColor Cyan
  Write-Host "工作目錄  $work"
  Write-Host "請保留本視窗。桌面左欄輸入 /exit 結束。一般網頁模式可用 $entry -Manager -Web。"
  Start-Window813
 }elseif(!$Classic){
  Open-Local81
  Write-Host 'Pixel Manager 8.4.7  ·  本機雙欄已啟動。保留本視窗，請在經理輸入 /exit 結束。'
  Write-Host '瀏覽器未開啟時，可在核准的本機瀏覽器開啟以下一次工作階段專用網址。請勿分享。'
  if($WebTerminal){
   Write-Host "等網頁左欄就緒後啟動原生 $appName。請勿分享網址，使用 /exit 結束。"
  }
  Write-Host $url
  if($env:OS -eq 'Windows_NT'){Start-Process -FilePath $url}
 }
 if(!$WebTerminal -and ($Classic -or $nativeMode)){
  $left=if($nativeMode){'native'}else{'manager'}
  $common=@($psExe,'-NoProfile','-File',$client,'-Session',$run,'-Pane')
  if($Classic){
   $ratio=($b.width/100.0).ToString('0.00',[Globalization.CultureInfo]::InvariantCulture)
   $boardArgs=@('board')
   if($HD){$boardArgs+='-HD'}
   $wtTarget=if($Tab){@('-w','0')}else{@('-w','new','-M')}
   $cmd=@($wtTarget)+@('new-tab','-d',$work,'--title',"$appName Manager")+$common+@($left,';','split-pane','-V','-s',$ratio,'-d',$work,'--title','Board')+$common+$boardArgs+@(';','move-focus','left')
   $wtArgs=($cmd|ForEach-Object {Format-Arg81 $_}) -join ' '
   if($wtArgs.Length -gt 31500 -or $client -match '[;\r\n]' -or $run -match '[;\r\n]'){throw '終端機參數或模組路徑不適用。'}
   $wtLaunch=Start-Process -FilePath $wt -ArgumentList $wtArgs -WorkingDirectory $work -PassThru
   try{if($wtLaunch.WaitForExit(650) -and $wtLaunch.ExitCode -ne 0){throw "Windows Terminal 未接受啟動命令，結束碼 $($wtLaunch.ExitCode)。"}}finally{$wtLaunch.Dispose()}
  }else{
   $cmd=$common[1..($common.Count-1)]+@('native')
   Start-Process -FilePath $psExe -ArgumentList (($cmd|ForEach-Object {Format-Arg81 $_}) -join ' ') -WorkingDirectory $work
  }
 }
 while(!$quit){
  if($windowMode){Update-Window813;if($quit){break}}
  elseif($server){Update-Http81}
  if(!$WebTerminal -and ($nativeMode -or $Classic)){Update-Pane81}
  if($WebTerminal){
   $time=Get-Time81
   if($tty.ended -and $tty.code -eq 0 -and $time-$tty.endTime -gt 1250){break}
   if($tty.ended -and $tty.code -ne 0 -and $time-$lastSeen -gt 300000 -and !($b.tasks|Where-Object state -in 'queued','working')){break}
   if(!$tty.ended -and $tty.proc -and $tty.proc.HasExited -and $time-$tty.seen -gt 10000){
    # If the browser disappeared before the final poll, drain the control frame.
    $null=Invoke-Term81 ([pscustomobject]@{page=$tty.page;seq=($tty.n+1);cols=$tty.cols;rows=$tty.rows;keys=''})
   }
   if(!$tty.page -and $time-$tty.seen -gt 300000 -and !($b.tasks|Where-Object state -in 'queued','working') -and !$pendingTurns.Count){
    Write-Host '啟動後五分鐘內未接到介面，結束本次工作階段。';break
   }
  }
  if($quit){break}
  Update-Work81
  if($vendor -ne 'antigravity'){
   try{Sync-Manager843}catch{if(!$script:meterWarning843){$script:meterWarning843=$true;Show-DesktopNotice834 '無法更新經理對話清單，請確認看板可寫入。'}}
  }
  try{Update-Desktop834}catch{
   $script:openDisabled834=$true
   Stop-DesktopCli834
   Show-DesktopNotice834 '已暫停自動開啟。請從歷史工單確認原對話。'
  }
  if($nativeMode -and [IO.File]::Exists((Join-Path $run 'closed'))){break}
  if(!$Classic -and !$windowMode -and !$nativeMode -and (Get-Time81)-$lastSeen -gt 300000 -and !$jobs.Count -and !$pendingTurns.Count){break}
  if($windowMode){[Threading.Thread]::Sleep(8)}elseif($WebTerminal){Start-Sleep -Milliseconds 17}else{Start-Sleep -Milliseconds 45}
 }
 $normal84=$true
}finally{
 try{
 Stop-DesktopCli834
 if($lease -and $normal84 -and $vendor -ne 'antigravity'){
  try{Close-Manager843}catch{Write-Warning '經理對話未能在桌面開啟。請從下次開啟時的對話清單核對。'}
 }
 if($server){$server.Stop()}
 if($relay83){Stop-Relay83 '工作階段已結束。'}
 if($win){Stop-Window813}
 if($WebTerminal -and $tty){Stop-Term81}
 foreach($socketInfo in $clients){$socketInfo.socket.Dispose()}
 foreach($j in $jobs.Values){if($j.proc){try{if(!$j.proc.HasExited){$j.proc.Kill()};$j.proc.Dispose()}catch{}}}
 if($lease){
  try{
   if($run -and [IO.Directory]::Exists($run) -and [IO.Path]::GetFileName($run) -eq "run-$owner"){
    Save-Text81 (Join-Path $run 'stop') 'stop'
    Start-Sleep -Milliseconds 440
    foreach($item in [IO.Directory]::GetFiles($run)){if([IO.Path]::GetFileName($item) -match '^(stop|closed|vendor\.txt|native\.json|[a-f0-9]{32}\.(pane|busy|result|tmp))$'){Clear-PaneFile834 $item}}
    foreach($folder in [IO.Directory]::GetDirectories($run)){
     if([IO.Path]::GetFileName($folder) -match '^(native(-[a-f0-9]{32})?|[0-9a-f]{32})$'){
      Assert-Plain81 $folder
      if($vendor -eq 'antigravity'){Remove-AgyMcp841 $folder}
      foreach($file in [IO.Directory]::GetFiles($folder)){if([IO.Path]::GetFileName($file) -match '^(dashboard82|signal843\.json|wake843\.json|metrics82\.json|settings82\.json|thread\.json|[0-9a-f]{32}\.(req|out|tmp))$'){[IO.File]::Delete($file)}}
      [IO.Directory]::Delete($folder)
     }
    }
    [IO.Directory]::Delete($run)
   }
  }catch{Write-Warning '部分暫存檔仍在使用，已保留。'}finally{$lease.Dispose()}
  Write-Host '經理已結束。'
 }
 }finally{Finish-Office84 $normal84}
}
