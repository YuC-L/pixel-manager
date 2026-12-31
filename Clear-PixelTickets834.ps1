#requires -Version 5.1
<#
.SYNOPSIS
  Inspect three selected Pixel Manager 8.4.4 Codex tickets. Only -Clean with a local typed confirmation can delete.
.DESCRIPTION
  Requires the original local board. Close the manager and the target chats first.
  Only the identified worker threads, generated requests/reports and their three cards are in scope.
#>
[CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact='Medium')]
param(
 [string]$Project,
 [string]$Root,
 [switch]$ProjectBoard,
 [string]$Cards,
 [switch]$Clean
)
$ErrorActionPreference='Stop'
if($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage'){throw '目前的 PowerShell 環境不支援此工具。'}
$utf=[Text.UTF8Encoding]::new($false,$true)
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
function Read-Local834([string]$Path){
 Confirm-Plain834 $Path
 if(![IO.File]::Exists($Path) -or [IO.FileInfo]::new($Path).Length -gt 96MB){throw "找不到或無法核對 $Path"}
 ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($Path,$utf))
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
function Assert-Same834($Plan){
 if((Get-FileSum834 $db) -cne $script:stamp){throw '看板已改變，請重新預覽。'}
 Confirm-Plain834 $Plan.folder
 foreach($file in $Plan.files){
  if((Get-FileSum834 $file.path) -cne $file.hash){throw '文件在確認期間有變動，已停止。'}
 }
}
function Save-LocalBoard834{
 $tmp="$db.$([guid]::NewGuid().ToString('N')).tmp"
 try{
  $new=ConvertTo-Json -Compress -Depth 40 -InputObject $board
  $test=ConvertFrom-Json -InputObject $new
  if($test.schema -ne 81 -or $test.vendor -ne 'codex' -or $test.tasks.Count -ne $board.tasks.Count){throw '看板序列化核對失敗。'}
  [IO.File]::WriteAllText($tmp,$new,$utf)
  if((Get-FileSum834 $db) -cne $script:stamp){throw '看板已變動，停止寫入。'}
  $fresh=Get-FileSum834 $tmp
  [IO.File]::Replace($tmp,$db,"$tmp.bak")
  $script:stamp=$fresh
  [IO.File]::Delete("$tmp.bak")
 }finally{if([IO.File]::Exists($tmp)){[IO.File]::Delete($tmp)}}
}
function Invoke-LocalRpc834([string]$Method,$Params){
 $script:seq++
 $number=$script:seq
 $json=ConvertTo-Json -Compress -Depth 10 -InputObject @{method=$Method;id=$number;params=$Params}
 $process.StandardInput.WriteLine($json)
 $process.StandardInput.Flush()
 $timer=[Diagnostics.Stopwatch]::StartNew()
 while($timer.ElapsedMilliseconds -lt 15000){
  $read=$process.StandardOutput.ReadLineAsync()
  if(!$read.Wait([int][Math]::Max(1,15000-$timer.ElapsedMilliseconds)) -or !$read.Result){break}
  $reply=ConvertFrom-Json -InputObject $read.Result
  if($reply.method -or $reply.id -ne $number){continue}
  if($reply.error -or $null -eq $reply.result){throw "Codex 未確認 $Method，已停止。請確認對話仍在這台電腦、已關閉且 CLI 支援此操作。"}
  return $reply.result
 }
 throw "本機 Codex 未回應 $Method，請核對原對話。"
}
function Start-LocalRpc834{
 $exe=[string]$config.codex
 if(!$exe -or ![IO.File]::Exists($exe) -or [IO.Path]::GetFileName($exe) -ine 'codex.exe' -or $exe.StartsWith('\\') -or ![IO.Path]::IsPathRooted($exe)){throw '找不到已安裝的原生 Codex。'}
 $psi=[Diagnostics.ProcessStartInfo]::new()
 $psi.FileName=$exe;$psi.Arguments='app-server --listen stdio://';$psi.WorkingDirectory=$work
 $psi.UseShellExecute=$false;$psi.CreateNoWindow=$true
 $psi.RedirectStandardInput=$true;$psi.RedirectStandardOutput=$true;$psi.RedirectStandardError=$true
 $psi.StandardOutputEncoding=$utf;$psi.StandardErrorEncoding=$utf
 foreach($k in 'CODEX_THREAD_ID','CODEX_SESSION_ID','PIXEL_TICKET'){$psi.EnvironmentVariables.Remove($k)}
 $script:process=[Diagnostics.Process]::Start($psi)
 $script:errRead=$process.StandardError.ReadToEndAsync()
 $init=Invoke-LocalRpc834 'initialize' @{clientInfo=@{name='pixel_cleanup';title='Pixel Manager';version='8.4.4'};capabilities=@{experimentalApi=$true}}
 $process.StandardInput.WriteLine('{"method":"initialized"}');$process.StandardInput.Flush()
 $want=if($env:CODEX_HOME){$env:CODEX_HOME}else{Join-Path $HOME '.codex'}
 if(!(Test-PathMatch834 $init.codexHome $want)){throw '無法核對 Codex 使用者目錄。'}
}
function Assert-Thread834($Card){
 $row=(Invoke-LocalRpc834 'thread/read' @{threadId=$Card.thread;includeTurns=$false}).thread
 if(!$row -or $row.id -cne $Card.thread -or $row.ephemeral -or $row.parentThreadId -or $row.source -ne 'exec' -or !(Test-PathMatch834 $row.cwd $Card.cwd) -or $row.status.type -notin 'notLoaded','idle'){throw "工單 $($Card.id) 的對話來源、目錄或狀態不符，已停止。"}
 foreach($archiveFlag in $false,$true){
  $page=Invoke-LocalRpc834 'thread/list' @{parentThreadId=$Card.thread;limit=1;modelProviders=@();archived=$archiveFlag;sourceKinds=@('cli','vscode','exec','appServer','subAgent','subAgentReview','subAgentCompact','subAgentThreadSpawn','subAgentOther','unknown')}
  if($null -eq $page.data -or $page.data.Count -or $page.nextCursor){throw "無法排除 $($Card.id) 的下層對話，已停止以保留其他對話。"}
 }
}


if([string]::IsNullOrWhiteSpace($Project) -or $Project -notmatch '^[^\\/:*?"<>|\x00-\x1f.][^\\/:*?"<>|\x00-\x1f]*\z' -or $Project -match '[. ]$' -or $Project -in 'manager','manager-task'){throw '請指定單一專案資料夾名稱。'}
$home81=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'PixelManager81'
$config=Read-Local834 (Join-Path $home81 'config.json')
if(!$Root){$Root=[string]$config.root}
Confirm-Plain834 $Root
$Root=[IO.Path]::GetFullPath($Root).TrimEnd('\','/')
$projectDir=Join-Path $Root $Project
$work=if($ProjectBoard){$projectDir}else{Join-Path $Root 'manager'}
Confirm-Plain834 $projectDir;Confirm-Plain834 $work
$store=Join-Path (Join-Path $home81 'codex') (Get-Sum834 $utf.GetBytes($work.ToLowerInvariant())).Substring(0,18)
$db=Join-Path $store 'board.json'
$docs=if($ProjectBoard){Join-Path $store 'tasks'}else{Join-Path $Root 'manager-task'}
$docs=Join-Path $docs $Project
Confirm-Plain834 $db;Confirm-Plain834 $docs
if(![IO.File]::Exists($db)){throw '找不到這個 Codex 看板。請核對專案上層及原啟動方式。若在專案內直接用 cx，請加 -ProjectBoard。'}
$lock=$null;$script:process=$null;$script:seq=0
try{
 if($Clean -and !$WhatIfPreference){
  $lease=Join-Path $store 'board.lock'
  Confirm-Plain834 $lease
  try{$lock=[IO.File]::Open($lease,'Open','ReadWrite','None')}catch{throw '請先用 /exit 關閉本次經理，確認使用原本的看板目錄。'}
 }
 $script:stamp=Get-FileSum834 $db
 $board=Read-Local834 $db
 if($board.schema -ne 81 -or $board.vendor -ne 'codex' -or !(Test-PathMatch834 $board.work $work)){throw '看板與工作位置不符。'}
 $all=@($board.tasks|Where-Object {$_.project -eq $Project -and !$_.legacy -and !$_.qa}|Sort-Object updated -Descending)
 Write-Host "Pixel Manager 8.4.4　｜　Codex　三張工單清理" -ForegroundColor Cyan
 Write-Host "看板　$work　　專案　$projectDir"
 if(!$all.Count){Write-Host '此看板找不到對應工單。未刪除任何資料。';return}
 foreach($card in $all){
  $date=[DateTimeOffset]::FromUnixTimeMilliseconds([long]$card.updated).LocalDateTime.ToString('yyyy-MM-dd HH:mm')
  $batch=if($card.batch -match '^[a-f0-9]{32}\z'){$card.batch.Substring(0,6)}else{'--'}
  Write-Host (Format-Label834 "$date　$($card.id)　$($card.code)　$($card.state)　批次 $batch　$($card.title)")
 }
 if(!$Cards){
  if(!$Clean -or $WhatIfPreference){Write-Host '唯讀清單。加 -Cards "T01,T02,T03" 可預覽指定的三張工單，請替換為實際卡號。';return}
  $Cards=Read-Host '請核對日期與標題，輸入三個看板卡號，用逗號分隔。按 Enter 取消'
 }
 if(!([string]$Cards).Trim()){Write-Host '已取消。';return}
 $ids=@($Cards.Trim().ToUpperInvariant() -split '[,，\s]+'|Select-Object -Unique)
 if($ids.Count -ne 3 -or @($ids|Where-Object {$_ -cnotmatch '^T[0-9]{2,9}\z'}).Count -or @($Cards.Trim() -split '[,，\s]+').Count -ne 3){throw '請指定三個不同的看板卡號。'}
 $selected=@()
 foreach($i in $ids){
  $match=@($all|Where-Object id -ceq $i)
  if($match.Count -ne 1 -or @($board.tasks|Where-Object id -eq $i).Count -ne 1){throw "找不到唯一的 $i。"}
  $t=$match[0]
  if($t.state -notin 'done','cancelled','ask' -or ($t.state -eq 'ask' -and $t.reply) -or $t.audit -eq 'running'){throw "$i 尚未結案或有未送達答覆。請先在原經理完成或取消此票。"}
  if(!(Test-PathMatch834 $t.cwd $projectDir) -or $t.batch -cnotmatch '^[a-f0-9]{32}\z'){throw "$i 的工作位置或批次不符。"}
  if($t.thread -cnotmatch '^[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}\z' -or @($board.tasks|Where-Object thread -eq $t.thread).Count -ne 1){throw "$i 缺少可核對的獨立對話 ID，已保留。"}
  if(@($board.tasks|Where-Object {$_.id -notin $ids -and $_.state -notin 'done','cancelled' -and ($_.after -contains $i -or $_.sources -contains $i)}).Count){throw "其他未結案工單仍依賴 $i。"}
  $selected+=$t
 }
 $cancel=@($selected|Where-Object state -eq 'ask'|ForEach-Object {$_.id})
 if($cancel.Count){Write-Host ("同時取消待答工單　"+($cancel -join '、')+'。不代答，也不再派工。') -ForegroundColor Yellow}
 $group=($selected.ref|Sort-Object) -join ','
 $plans=@()
 foreach($card in $selected){
  if($card.cleared834 -and $card.cleared834 -cne "$group/$($card.thread)"){throw '先前未完整清理，請選擇原來的三張工單。'}
  $plans+=Get-Inputs834 $card
 }
 if(@($selected.batch|Select-Object -Unique).Count -ne 1){Write-Warning '所選卡片來自不同批次，請核對是否全是這次的工單。'}
 Write-Host '將永久移除以下三張卡、對應的原對話及列出的需求與回報檔案。' -ForegroundColor Yellow
 foreach($p in $plans){
  $card=$p.ticket
  Write-Host (Format-Label834 "$($card.id)　$($card.code)　$($card.title)") -ForegroundColor Cyan
  Write-Host "  對話　$($card.thread)"
  if($card.cleared834){Write-Host '  已記錄 Codex 確認刪除。只接續清理文件及卡片。'}
  Write-Host "  位置　$($p.folder)"
  foreach($a in $p.files){Write-Host "  移除　$([IO.Path]::GetFileName($a.path))"}
  foreach($leaf in $p.kept){Write-Host "  保留　$leaf"}
 }
 Write-Host '保留經理對話、其他工單、專案檔案、匯出文件、交接摘要、設定及備份。'
 if(!$Clean -or $WhatIfPreference){Write-Host '唯讀預覽結束。未開啟 Codex 或刪除任何資料。';return}
 if(!$PSCmdlet.ShouldProcess(($ids -join ', '),'永久刪除三張工單、對話和指定文件')){return}
 $phrase='DELETE '+($ids -join ' ')
 if($cancel.Count){$phrase='CANCEL '+($cancel -join ' ')+' '+$phrase}
 Write-Host '請先關閉這三個原對話。永久清除無法復原。中途失敗時可能已刪除部分對話，請以相同三張卡接續核對。' -ForegroundColor Yellow
 if((Read-Host "請輸入 $phrase 確認，按 Enter 取消") -cne $phrase){Write-Host '已取消，沒有刪除。';return}
 foreach($p in $plans){Assert-Same834 $p}
 if(@($selected|Where-Object {!$_.cleared834}).Count){
  Start-LocalRpc834
  foreach($card in $selected){if(!$card.cleared834){Assert-Thread834 $card}}
 }
 foreach($p in $plans){
  $card=$p.ticket
  if($card.cleared834){continue}
  Assert-Same834 $p
  Assert-Thread834 $card
  $confirm=Invoke-LocalRpc834 'thread/delete' @{threadId=$card.thread}
  if((ConvertTo-Json -Compress -InputObject $confirm) -cne '{}'){throw "無法確認 $($card.id) 的刪除結果，已保留文件和卡片。"}
  Add-Member -InputObject $card -NotePropertyName cleared834 -NotePropertyValue "$group/$($card.thread)" -Force
  if($card.state -eq 'ask'){$card.state='cancelled';$card.question=''}
  Save-LocalBoard834
  Write-Host "$($card.id)　Codex 已確認刪除原對話。"
 }
 foreach($p in $plans){Assert-Same834 $p}
 foreach($p in $plans){
  Assert-Same834 $p
  foreach($a in $p.files){
   if((Get-FileSum834 $a.path) -cne $a.hash){throw '回報內容已變動，已停止。'}
   [IO.File]::Delete($a.path)
  }
  Confirm-Plain834 $p.folder
  if([IO.Directory]::Exists($p.folder) -and ![IO.Directory]::GetFileSystemEntries($p.folder).Length){[IO.Directory]::Delete($p.folder,$false)}
 }
 $board.tasks=@($board.tasks|Where-Object {$_.id -notin $ids})
 Save-LocalBoard834
 Write-Host "完成。已清除 $($ids -join '、') 三張卡片、三個原對話及核對過的需求與回報。" -ForegroundColor Green
}finally{
 if($process){
  try{if(!$process.HasExited){$process.StandardInput.Close();if(!$process.WaitForExit(2000)){$process.Kill()}}}catch{}finally{$process.Dispose()}
 }
 if($lock){$lock.Dispose()}
}

