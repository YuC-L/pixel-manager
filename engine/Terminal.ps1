# Starts only the built-in Windows PowerShell 5.1 in an independent process.
function Get-ConsoleRuntime813 {
 if($env:OS -ne 'Windows_NT' -or ![Environment]::Is64BitProcess -or $env:PROCESSOR_ARCHITECTURE -ne 'AMD64'){
  throw '此桌面版需 x64 Windows 與 64 位元 PowerShell。一般網頁模式可使用 -Web。'
 }
 $shell=Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
 if(![IO.File]::Exists($shell)){throw '找不到 Windows PowerShell 5.1。請使用 -Web。'}
 foreach($name in 'ConsoleHost.ps1','NativeConsole.ps1','VersionProbe.ps1','ConsoleIO.ps1'){
  if(![IO.File]::Exists((Join-Path $engine $name))){throw "缺少 $name"}
 }
 [pscustomobject]@{file=$shell;arguments=@('-NoLogo','-NoProfile','-NonInteractive','-File',(Join-Path $engine 'ConsoleHost.ps1'),'-Vendor',$vendor)}
}
function Initialize-Term81($Runtime,$Arguments){
 # A real TUI may request the cursor position immediately. Delay CreateProcess
 # until the authenticated renderer is ready to answer (including on cold start).
 $script:tty=@{waiting=$true;runtime=$Runtime;launch=@($Arguments);proc=$null;line=$null
  page='';n=0L;reply=$null;seen=Get-Time81;ended=$false;code=0;error='';source=''
  cols=0;rows=0;endTime=0L;started=0L;output=$false;hint='';probeBytes=0;announced=$false;ack=0L}
}
function Start-Term81([int]$Cols,[int]$Rows){
 $tty.waiting=$false
 $tty.started=Get-Time81
 $tty.cols=$Cols;$tty.rows=$Rows
 $tty.proc=Start-Process81 $tty.runtime.file $tty.runtime.arguments $engine
 $tty.line=$tty.proc.StandardOutput.ReadLineAsync()
 $tty.stderr=$tty.proc.StandardError.ReadToEndAsync()
 $config=@{exe=$cli;argv=@($tty.launch);cwd=$work;cols=$Cols;rows=$Rows}
 if($vendor -eq 'claude'){
  if($FullScreen){$config.renderer='fullscreen'}elseif($Scrollback){$config.renderer='scrollback'}
 }
 Write-Input81 $tty.proc (ConvertTo-Text81 $config)
}
function Stop-Term81{
 if(!$tty){return}
 $p=$tty.proc
 if(!$p){$script:tty=$null;return}
 try{
  if(!$p.HasExited){
   $p.StandardInput.Close()
   if(!$p.WaitForExit(4800)){$p.Kill()}
  }
 }catch{}finally{$p.Dispose();$script:tty=$null}
}
function Set-TermIssue81([string]$Reason){
 $tty.ended=$true;$tty.source='bridge';$tty.code=$null;$tty.error=$Reason
}
function Get-TermHint81([string]$Chunk){
 # Match a small set of startup diagnostics. Do not send raw terminal text to the launcher.
 $out=$utf.GetString([Convert]::FromBase64String($Chunk)) -replace '\x1b\[[0-?]*[ -/]*[@-~]',''
 switch -Regex ($out){
  '(cursor position|terminal response|terminal query).{0,64}(time|read)|could not be read.{0,14}duration' {return '啟動訊息提到終端回應逾時。'}
  'not a terminal|not a tty|raw mode|unsupported terminal' {return '啟動訊息提到互動終端無法使用。'}
  '(failed|error|invalid).{0,60}(config|toml)|could not parse.{0,40}(override|config)' {return '啟動訊息提到設定檔或設定參數。'}
  'unexpected argument|unrecognized option|unknown option|invalid value for' {return '啟動訊息提到不支援的命令列參數。'}
  'mcp.{0,80}(failed|error|timeout|timed out)|failed.{0,50}mcp' {return '啟動訊息提到 MCP 工具連線失敗。'}
  'access is denied|permission denied|access denied|os error 5\b' {return '啟動訊息提到存取被拒。'}
  'error.{0,60}(authentication|not logged in)|authentication failed' {return '啟動訊息提到登入驗證失敗。'}
  default {return ''}
 }
}
function Write-TermIssue81{
 if(!$tty.ended -or $tty.announced -or $tty.code -eq 0){return}
 $tty.announced=$true
 $name=if($tty.source -eq $vendor){"$appName 結束碼 $($tty.code)"}else{'互動終端連線中斷'}
 Write-Warning "$name。$($tty.error)"
 Write-Host '看板仍開啟。可在左欄切換一般對話，或選擇結束。'
}
function Switch-Term81([string]$Page){
 if($relay83){throw '請先取消本次交接。'}
 if(!$WebTerminal -or !$tty -or !$tty.ended -or $tty.code -eq 0 -or !$Page -or $tty.page -cne $Page){
  throw '只有原視窗可以在互動終端異常結束後切換。'
 }
 if($tty.proc -and !$tty.proc.HasExited -and !$tty.proc.WaitForExit(750)){throw '終端仍在結束中，請稍候再切換。'}
 Write-TermIssue81
 Stop-Term81
 $jobs.Remove('native')
 $script:nativeMode=$false;$script:WebTerminal=$false
 $script:clock++
 Write-Host '已切換到一般網頁對話。保留看板，未重送終端輸入。'
 return @{switched=$true}
}
function Invoke-Term81($Packet){
 if(!$WebTerminal -or !$tty){throw '本工作階段未啟用互動終端。'}
 if($Packet.page -isnot [string] -or $Packet.page -cnotmatch '\A[a-f0-9]{32}\z'){throw '終端識別碼無效。'}
 if($Packet.seq -isnot [int] -and $Packet.seq -isnot [long] -and $Packet.seq -isnot [double] -and $Packet.seq -isnot [decimal]){throw '終端封包序號無效。'}
 if($Packet.seq -lt 1 -or $Packet.seq -gt 9007199254740991 -or $Packet.seq -ne [long]$Packet.seq){throw '終端封包序號無效。'}
 if($Packet.keys -isnot [string] -or $Packet.keys.Length -gt 43692 -or $Packet.keys.Length%4 -ne 0 -or
    $Packet.keys -cnotmatch '\A[A-Za-z0-9+/]*={0,2}\z' -or [Convert]::FromBase64String([string]$Packet.keys).Length -gt 32768){throw '終端輸入格式無效。'}
 if($Packet.cols -lt 15 -or $Packet.cols -gt 600 -or $Packet.rows -lt 4 -or $Packet.rows -gt 260){throw '終端尺寸無效。'}
 $cols=[int]$Packet.cols;$lines=[int]$Packet.rows
 if($cols -ne $Packet.cols -or $lines -ne $Packet.rows){throw '終端尺寸無效。'}
 $now=Get-Time81
 $repaint=$false
 if($tty.page -cne $Packet.page){
  if($tty.page -and $now-$tty.seen -lt 8000){throw '終端已有連線。請回原視窗，若剛重新整理請等候 8 秒。'}
  if($Packet.seq -ne 1){throw '此終端已由另一視窗接手。'}
  $repaint=[bool]$tty.page
  $tty.page=$Packet.page;$tty.n=0L;$tty.reply=$null
 }
 $tty.seen=$now
 # One outstanding request per tab. Replaying a lost HTTP reply must not retype Enter.
 if($Packet.seq -eq $tty.n){return $tty.reply}
 if($Packet.seq -ne $tty.n+1){throw '終端輸入順序不符，暫停輸入以免重複送出。'}
 $parts=[Collections.Generic.List[string]]::new()
 $size=0;$warning=''
 $step='start'
 try{
  if($tty.waiting){Start-Term81 $cols $lines}
  $step='receive'
  while($tty.line -and $tty.line.IsCompleted -and $size -lt 131072){
   $raw=$tty.line.GetAwaiter().GetResult()
   if($null -eq $raw){
    $tty.line=$null
    if(!$tty.ended){
     $endStatus=if($tty.proc.HasExited){"，PowerShell 終端程序結束碼 $($tty.proc.ExitCode)"}else{''}
     Set-TermIssue81 "未收到 $appName 結束碼$endStatus。"
    }
    break
   }
   $tty.line=$tty.proc.StandardOutput.ReadLineAsync()
   # Legitimate channel records are ASCII. Never echo a leaked process
   # line to the diagnostics, treat it as a key or turn it into a VT frame.
   if($raw -match '^\s*(?:(?:[Aa]gy|Antigravity(?: CLI)?)\s+v?\d+\.|codex(?:-cli)?\s+v?\d+\.\d+|\d+\.\d+\.\d+[^\r\n]{0,50}\(Claude Code\)|PM815(?:BEGIN|END|FAIL))'){
    Set-TermIssue81 'PM-IO1　CLI 直接寫入控制通道，尚未正確連接 ConPTY。'
    break
   }
   if($raw.StartsWith('O',[StringComparison]::Ordinal)){
    if($raw.Length -lt 5 -or $raw.Length -gt 21849 -or ($raw.Length-1)%4 -ne 0 -or $raw -cnotmatch '^O[A-Za-z0-9+/]+={0,2}$'){
     Set-TermIssue81 'PM-IO2　終端輸出封包格式有誤。'
     break
    }
    $bytes=$raw.Substring(1)
    [void]$parts.Add($bytes);$size+=$bytes.Length
    $tty.output=$true
    if(!$tty.hint -and $tty.probeBytes -lt 65536 -and ($now-$tty.started) -lt 15000){
     $tty.probeBytes+=$bytes.Length
     $tty.hint=Get-TermHint81 $bytes
    }
   }elseif($raw -ceq 'I'){
    $tty.ack++
   }elseif($raw -cmatch '^W(0x[A-F0-9]{8})$'){
    $warning="ConPTY 調整大小失敗（$($Matches[1])），已保留原尺寸。"
    Write-Warning $warning
   }elseif($raw -cmatch '^X[0-9]{1,10}$'){
    $tty.code=[long]$raw.Substring(1);$tty.ended=$true;$tty.source=$vendor
    if($tty.code -ne 0){
     $tty.error=if(!$tty.output){'未收到終端輸出，原因未知。'}elseif($tty.hint -and $now-$tty.started -lt 30000){$tty.hint}else{'已收到終端輸出，無法單憑結束碼判定原因。'}
    }
    break
   }elseif($raw.Length -le 261 -and $raw -cmatch '^E[A-Za-z0-9+/]+={0,2}$' -and ($raw.Length-1)%4 -eq 0){
    $tag=$utf.GetString([Convert]::FromBase64String($raw.Substring(1)))
    if($tag -cnotmatch '^(input|output|protocol|channel|launch|ConPTY)/[a-zA-Z0-9_]{1,48}(/[0-9]{1,12})?$'){$tag='adapter'}
    Set-TermIssue81 "PowerShell / ConPTY 回報 $tag。"
    break
   }else{
    Set-TermIssue81 "PM-IO3　收到非預期的控制訊息（長度 $($raw.Length)）。"
    break
   }
  }
  $step='send'
  if(!$tty.ended -and !$tty.proc.HasExited){
   if($repaint){Write-Input81 $tty.proc (ConvertTo-Text81 @{cols=if($cols -gt 15){$cols-1}else{16};rows=$lines})}
   if($repaint -or $cols -ne $tty.cols -or $lines -ne $tty.rows -or $Packet.keys.Length){
    Write-Input81 $tty.proc (ConvertTo-Text81 @{keys=$Packet.keys;cols=$cols;rows=$lines})
    $tty.cols=$cols;$tty.rows=$lines
   }
  }
 }catch{
  $kind=$_.Exception.GetBaseException().GetType().Name
  Set-TermIssue81 "終端 $step 階段失敗（$kind）。不會自動重送輸入。"
  if($tty.proc){try{$tty.proc.StandardInput.Close()}catch{}}
 }
 if($tty.ended -and !$tty.endTime){
  $tty.endTime=Get-Time81
  if(!$tty.probing){Write-TermIssue81}
 }
 $tty.n=[long]$Packet.seq
 $tty.reply=@{seq=$tty.n;ended=$tty.ended;code=$tty.code;reason=$tty.error;source=$tty.source;warning=$warning;ack=$tty.ack}
 if($tty.probing -or $Packet.format -cne 'vt815'){$tty.reply.frames=$parts.ToArray()}
 else{$tty.reply.vt=[string]::Join(',',$parts.ToArray())}
 return $tty.reply
}
function Clear-VersionText815([string]$Text){
 # Work on the merged stream to handle split UTF-8, CSI and OSC sequences.
 $s=$Text -replace '(?s)(?:\x1b\]|\x9d).*?(?:\x07|\x1b\\|\x9c)',''
 $s=$s -replace '(?s)\x1b[PX^_].*?(?:\x1b\\|\x9c)',''
 $s=$s -replace '(?:\x1b\[|\x9b)[0-?]*[ -/]*[@-~]',''
 $s=$s -replace '\x1b[ -/]*[@-~]',''
 $s=$s -replace '[\x00-\x08\x0b\x0c\x0e-\x1f\x7f-\x9f\ufeff]',''
 return $s.Trim()
}
function Get-VersionNumber815([string]$Text){
 # Prefer a vendor-labelled version, and never accept a number from a window title.
 $v='(?<![0-9.])(\d{1,8}\.\d{1,8}\.\d{1,10}(?:[-+][A-Za-z0-9_.+-]{1,64})?)(?![A-Za-z0-9.+-])'
 if($vendor -eq 'codex' -and $Text -match ('(?i)\bcodex(?:-cli)?[ \t]+v?'+$v)){return $Matches[1]}
 if($vendor -eq 'antigravity' -and $Text -match ('(?im)^[ \t]*(?:agy|Antigravity(?: CLI)?)(?: version)?[ \t:]+v?'+$v)){return $Matches[1]}
 if($vendor -eq 'claude' -and $Text -match ('(?i)'+$v+'[^\r\n]{0,60}?\(Claude Code\)')){return $Matches[1]}
 if($Text -match ('(?im)^[ \t]*(?:Claude(?: Code)?[ \t]+)?v?'+$v+'[ \t]*\r?$')){return $Matches[1]}
 return ''
}
function Invoke-VersionProbe815($Runtime,[switch]$Hold){
 $id=New-Id81;$seq=0L
 $data=[IO.MemoryStream]::new()
 $ack='';$sent=$false;$text='';$frames=0
 $adapter=$Runtime
 if($Hold){
  $adapter=[pscustomobject]@{file=$Runtime.file;arguments=@($Runtime.arguments)+@('-VersionProbe')}
 }
 try{
  Initialize-Term81 $adapter @('--version')
  $tty.probing=$true
  $watch=[Diagnostics.Stopwatch]::StartNew()
  $limit=if($Hold){20200}else{13000}
  do{
   $seq++
   $r=Invoke-Term81 ([pscustomobject]@{seq=$seq;page=$id;rows=31;cols=95;keys=$ack})
   $ack=''
   if($r.source -eq 'bridge' -and $r.reason){
    $stepName=if($Hold){'雙向測試'}else{'版本查詢'}
    throw "ConPTY $stepName 未通過。$($r.reason)"
   }
   foreach($chunk in $r.frames){
    $bytes=[Convert]::FromBase64String($chunk)
    if($data.Length+$bytes.Length -gt 131072){throw 'ConPTY 版本檢查輸出超過 128 KiB，已停止。'}
    $data.Write($bytes,0,$bytes.Length)
    $frames++
   }
   if($r.frames.Count){$text=Clear-VersionText815 ($utf.GetString($data.ToArray()))}
   if($r.ended){break}
   if($Hold -and !$sent -and $text.Contains('PM815END')){
    # Only the private probe process can receive this byte. No board, UI or interactive session exists here.
    $ack=[Convert]::ToBase64String($utf.GetBytes('K'));$sent=$true
   }
   [Threading.Thread]::Sleep(25)
  }while($watch.ElapsedMilliseconds -lt $limit)
  $stats="位元組 $($data.Length)，區塊 $frames"
  if(!$r.ended){throw "ConPTY 測試逾時（$stats）。"}
  if($r.source -ne $vendor -or $null -eq $r.code){throw "ConPTY 未收到有效的程序狀態（$stats）。"}
  if($r.code -ne 0){
   if($Hold){
    $what=switch($r.code){
     81 {'CLI 路徑驗證失敗'}
     82 {'檢查程序未連上互動終端'}
     83 {'CLI 版本查詢逾時'}
     84 {if($text -match 'PM815FAIL(-?[0-9]+)'){"CLI 結束碼 $($Matches[1])"}else{'CLI 版本查詢失敗'}}
     85 {if($sent){'檢查程序未收到終端回應'}else{'未讀到終端結束標記'}}
     86 {'檢查程序無法存取終端或啟動 CLI'}
     default {'檢查程序異常'}
    }
    throw "ConPTY 複測未通過。$what（檢查碼 $($r.code)，$stats）。"
   }
   throw "ConPTY 的 $appName --version 結束碼 $($r.code)（$stats）。"
  }
  if($Hold){
   $start=$text.IndexOf('PM815BEGIN',[StringComparison]::Ordinal)
   $end=$text.LastIndexOf('PM815END',[StringComparison]::Ordinal)
   if(!$sent -or $start -lt 0 -or $end -lt ($start+10)){throw "ConPTY 雙向複測缺少必要標記（$stats）。"}
   $text=$text.Substring($start+10,$end-$start-10).Trim()
  }
  $reason=if(!$data.Length){'未收到輸出'}elseif(!$text -and $Hold){'沒有版本文字'}elseif(!$text){'只收到控制碼'}else{'無法辨識版本'}
  return [pscustomobject]@{version=Get-VersionNumber815 $text;info="$reason（$stats）"}
 }finally{Stop-Term81;$data.Dispose()}
}
function Test-Term81($Runtime,[string]$DirectText){
 $expected=Get-VersionNumber815 (Clear-VersionText815 $DirectText)
 if(!$expected){throw "直接執行 $appName --version 也無法辨識版本。請核對 CLI 路徑。"}
 $check=Invoke-VersionProbe815 $Runtime
 if($check.version -and $check.version -cne $expected){throw "版本不一致。直接查詢 $expected，ConPTY $($check.version)。"}
 if(!$check.version){
  Write-Host "ConPTY 短命令結束碼 0，$($check.info)。正在保留終端複測。" -ForegroundColor Yellow
 }
 $check=Invoke-VersionProbe815 $Runtime -Hold
 if(!$check.version){throw "ConPTY 複測$($check.info)。"}
 if($check.version -cne $expected){throw "版本不一致。直接查詢 $expected，ConPTY $($check.version)。"}
 Write-Host "ConPTY 建立、$appName 版本 $expected、雙向收發與結束測試通過。"
}
