# Desktop transport for one locally spawned WinForms WebView2. No HTTP port.
function Confirm-WindowFiles813{
 $sdk=Join-Path $engine 'webview'
 $approved=@{
  'Microsoft.Web.WebView2.Core.dll'='e6c517412c245c0f0d65fc494d4f7bf883eba3cfd7023c3f66cc1fe774ec0a22'
  'Microsoft.Web.WebView2.WinForms.dll'='362ede7adc427ff631cd313418d6d331c01eb1f7874a5ca54911130739792145'
  'WebView2Loader.dll'='2f965e10aed3b356a408978a0e6d74eb86e3e722dd008fa9ad39f68884479e85'
 }
 Assert-Plain81 $sdk
 foreach($name in $approved.Keys){
  $lib=Join-Path $sdk $name
  Assert-Plain81 $lib
  if(![IO.File]::Exists($lib) -or (Get-FileHash -LiteralPath $lib -Algorithm SHA256).Hash -ne $approved[$name]){throw "WebView2 元件缺少或檔案不符。$name"}
  $sig=Get-AuthenticodeSignature -LiteralPath $lib
  if($sig.Status.ToString() -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch '(^|, )O=Microsoft Corporation(,|$)'){
   throw "無法驗證 Microsoft 簽章。$name　$($sig.Status)。請檢查電腦的憑證信任與安裝來源。"
  }
 }
}
function New-WindowProcess813([bool]$Probing){
 $args81=@('-NoLogo','-NoProfile','-NonInteractive','-STA','-File',(Join-Path $engine 'View.ps1'),'-Vendor',$vendor)
 if($Probing){$args81+='-Probe'}
 Start-Process81 $runtime.file $args81 $engine
}
function Get-WindowError813($ErrTask){
 if($ErrTask -and $ErrTask.IsCompleted -and !$ErrTask.IsFaulted){
  if($ErrTask.Result -cmatch 'VIEW813 ([a-zA-Z0-9_./-]{1,130})'){return "WebView2　$($Matches[1])"}
  if($ErrTask.Result -match 'PSSecurityException|UnauthorizedAccess'){return 'PowerShell 拒絕執行視窗指令碼。請確認執行權限。'}
 }
 'WebView2 視窗未啟動。請確認已安裝 Microsoft Edge WebView2 Runtime。'
}
function New-WindowWriter817([IO.Stream]$Stream){
 # The child reads UTF-8 lines. The AutoFlush on Process.StandardInput
 # does not apply to direct writes into its BaseStream. Keep one UTF-8
 # writer here and wait for each line, including its flush, before reuse.
 $writer=[IO.StreamWriter]::new($Stream,[Text.UTF8Encoding]::new($false),4096,$true)
 $writer.NewLine="`n"
 $writer.AutoFlush=$true
 return $writer
}
function New-WindowLink817($Process){
 return @{
  proc=$Process;line=$Process.StandardOutput.ReadLineAsync()
  err=$Process.StandardError.ReadToEndAsync()
  writer=New-WindowWriter817 $Process.StandardInput.BaseStream
  sent=$null;at=Get-Time81;checked=0;runtimeVersion='';eof=$false
 }
}
function Test-Window813{
 $p=New-WindowProcess813 $true
 $win=$null
 try{
  $win=New-WindowLink817 $p
  $timer=[Diagnostics.Stopwatch]::StartNew()
  while($timer.ElapsedMilliseconds -lt 45000 -and !$win.eof -and !$win.runtimeVersion){
   Update-Window813 -DisplayProbe
   [Threading.Thread]::Sleep(8)
  }
  if(!$win.eof -and !$win.runtimeVersion){throw "PM-W1　桌面連線測試未完成，已送出 $($win.checked)/4 次回覆。"}
  if(!$p.WaitForExit(6000)){throw 'WebView2 自測視窗沒有如期關閉。'}
  if($p.ExitCode -ne 0){throw (Get-WindowError813 $win.err)}
  if($win.checked -ne 4 -or !$win.runtimeVersion){throw "PM-W1　未收到完整的畫面確認，已送出 $($win.checked)/4 次回覆。"}
  Write-Host "WebView2 Runtime  $($win.runtimeVersion)　桌面連續收發 4/4 通過。"
 }finally{
  if($win){Stop-Window813}
  else{try{if(!$p.HasExited){$p.Kill()}}finally{$p.Dispose()}}
 }
}
function Start-Window813{
 $p=New-WindowProcess813 $false
 try{$script:win=New-WindowLink817 $p}
 catch{try{if(!$p.HasExited){$p.Kill()}}finally{$p.Dispose()};throw}
}

function Invoke-WindowMessage813($Json,[switch]$DisplayProbe){
 if(!$Json -or $Json.Length -gt 180000){throw '桌面介面傳輸超出限制。'}
 $m=ConvertFrom-Json -InputObject $Json
 if(!$m -or $m -is [array] -or ($m.serial -isnot [int] -and $m.serial -isnot [long]) -or $m.serial -lt 1){throw '桌面訊息序號不正確。'}
 $script:lastSeen=Get-Time81;$script:seenBrowser=$true
 $request=$m.body
 try{
  if(!$request -or $request -is [array] -or $request.op -isnot [string]){throw '請求格式無效。'}
  if($DisplayProbe){
   # Restrict self-tests to cached synthetic terminal replies. There is no
   # child CLI, generated key, task, or board operation on this path.
   $round=$win.checked+1
   if($request.op -cne 'term' -or $request.format -cne 'vt815' -or $round -gt 4 -or $request.seq -ne $round -or $request.keys -cne '' -or !$request.page){throw '終端測試封包無效。'}
   if($round -eq 1){$win.testPage=$request.page}
   if($request.page -cne $win.testPage){throw '終端測試視窗不符。'}
   $plain=switch($round){
    1 {'PM817'}
    2 {('0123456789abcdef'*768)+'終端'}
    3 {''}
    4 {'-OK'}
   }
   $vt=[Convert]::ToBase64String($utf.GetBytes([string]$plain))
   $tty=@{page=$request.page;n=[long]$round;seen=Get-Time81;waiting=$false;reply=@{seq=$round;vt=$vt;probe817=$true}}
   $reply=Invoke-Term81 $request
  }elseif($request.op -ceq 'term'){
   if(!$WebTerminal){throw '已切換到一般對話。'}
   $reply=Invoke-Term81 $request
  }elseif($request.op -ceq 'fallback'){
   if(!$WebTerminal){throw '已切換到一般對話。'}
   $reply=Switch-Term81 $request.page
   return '@chat'
  }else{
   $reply=Invoke-Board81 $request
   if($request.op -notin 'ping','retro847','history845','update84','purgePreview','cancelPurge','purge','recycle','handoffPreview','handoffRead','handoffList','handoffSave','handoffStart','handoffCancel','handoffCommit','handoffTerm','catalog','brief','plans','memories','detail','audit','trail','read','docs','changes','desktop','export'){Save-Board81}
  }
  return ConvertTo-Text81 @{serial=$m.serial;data=$reply}
 }catch{
  $safe=Limit-Text81 $_.Exception.Message 450
  if($request.op -ceq 'term' -and $safe -notmatch '^(終端識別碼無效|終端封包序號無效|終端測試封包無效|終端輸入格式無效|終端尺寸無效|終端已有連線|此終端已由另一視窗接手|終端輸入順序不符|本工作階段未啟用互動終端|已切換到一般對話)'){
   $safe='PM-H'+[string]$_.InvocationInfo.ScriptLineNumber+'/'+$_.Exception.GetBaseException().GetType().Name
  }
  return ConvertTo-Text81 @{serial=$m.serial;error=$safe}
 }
}
function Update-Window813([switch]$DisplayProbe){
 if(!$DisplayProbe -and $win.proc.HasExited){
  if($win.proc.ExitCode -ne 0){throw (Get-WindowError813 $win.err)}
  $script:quit=$true;return
 }
 for($n=0;$n -lt 10;$n++){
  if($win.sent){
   if(!$win.sent.IsCompleted){
    if((Get-Time81)-$win.at -gt 35000){throw '視窗未回應，終端已停止傳送輸入。'}
    return
   }
   $null=$win.sent.GetAwaiter().GetResult();$win.sent=$null
  }
  if(!$win.line.IsCompleted){return}
  $raw=$win.line.GetAwaiter().GetResult()
  if($null -eq $raw){
   if($DisplayProbe){$win.eof=$true;return}
   if(!$win.proc.WaitForExit(1000) -or $win.proc.ExitCode -ne 0){throw (Get-WindowError813 $win.err)}
   $script:quit=$true;return
  }
  if($DisplayProbe){
   if($raw -cmatch '^PM817-READY ([0-9.]+)$'){$win.runtimeVersion=$Matches[1];return}
   if($win.checked -ge 4 -or !$raw.StartsWith('{') -or $raw.Length -gt 4096){throw 'WebView2 自測封包不符。'}
  }
  $win.line=$win.proc.StandardOutput.ReadLineAsync()
  $reply=Invoke-WindowMessage813 $raw -DisplayProbe:$DisplayProbe
  if($DisplayProbe){
   $result=ConvertFrom-Json -InputObject $reply
   if($result.error -or !$result.data.probe817){throw "WebView2 測試封包未通過。$($result.error)"}
   $win.checked++
  }
  $win.at=Get-Time81
  $win.sent=$win.writer.WriteLineAsync([string]$reply)
  if(!$DisplayProbe -and $quit){return}
 }
}
function Stop-Window813{
 if(!$win){return}
 $p=$win.proc
 try{
  if(!$p.HasExited){
   if($win.sent){
    try{if(!$win.sent.Wait(900)){if(!$p.HasExited){$p.Kill()};return}}catch{}
   }
   if($win.writer){try{$win.writer.Dispose()}catch{}}
   $p.StandardInput.Close()
   if(!$p.WaitForExit(3600)){$p.Kill()}
  }
 }catch{if(!$p.HasExited){try{$p.Kill()}catch{}}}
 finally{$p.Dispose();$script:win=$null}
}
