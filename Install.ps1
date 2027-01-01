#requires -Version 5.1
[CmdletBinding()]
param(
 [ValidateSet('Codex','Claude','Both','Antigravity','CodexAntigravity','ClaudeAntigravity','All')][string]$Edition,
 [string]$Root,
 [string]$CodexPath,
 [string]$ClaudePath,
 [string]$ModuleRoot,
 [ValidateSet('Ask','Keep','Remove','Purge','KeepLatest834','ClearAll834','KeepLatest84','ClearAll84','KeepLatest841','ClearAll841','KeepLatest842','ClearAll842','KeepLatest843','ClearAll843','KeepLatest844','ClearAll844','KeepLatest845','ClearAll845','KeepLatest846','ClearAll846','KeepLatest847','ClearAll847')][string]$Cleanup,
 [switch]$Remove,
 [switch]$CheckOnly,
 [switch]$TerminalOnly,
 [switch]$Theme,
 [string]$AntigravityPath
)
$ErrorActionPreference='Stop'
if([IO.File]::Exists((Join-Path $PSScriptRoot 'TerminalOnly.txt'))){$TerminalOnly=$true}
if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') { throw '請向 IT 確認是否核准本模組及完整語言模式。' }
if($Remove -and ($CheckOnly -or $PSBoundParameters.ContainsKey('Cleanup'))){
 throw '請分開執行。-Remove 用於停用目前的模組，安裝時清理舊版請使用 -Cleanup。'
}
if(!$PSBoundParameters.ContainsKey('Cleanup')){
 $Cleanup=if($Edition -and $Root){'Keep'}else{'Ask'}
}
function Get-PixelVersion834([string]$Folder){
 $path=Join-Path $Folder 'PixelManager81.psd1'
 $info=Get-Item -LiteralPath $path -Force
 if($info.PSIsContainer -or ($info.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw '模組資訊不是一般檔案。'}
 if((Get-Command -Name Import-PowerShellDataFile).Parameters.ContainsKey('LiteralPath')){
  $meta=Import-PowerShellDataFile -LiteralPath $path
 }else{
  $meta=Import-PowerShellDataFile -Path ([System.Management.Automation.WildcardPattern]::Escape($path))
 }
 if($meta.GUID -ne 'd264ba4a-223c-49c9-97b4-58803cebfd19' -or $meta.RootModule -ne 'PixelManager81.psm1' -or !$meta.ModuleVersion){
  throw "無法核對模組身分，保留 $Folder"
 }
 return [version]$meta.ModuleVersion
}
function Read-PixelCleanup834 {
 Write-Host ''
 Write-Host '安裝後要怎麼處理舊版和備份？' -ForegroundColor Cyan
 Write-Host '  1  全部保留　（Enter 預設）'
 Write-Host '  2  移除選取的舊版，保留備份'
 Write-Host '  3  移除選取的舊版，再逐組清理舊版備份'
 Write-Host '  4  同版備份　只保留最新一組 8.4.7 備份' -ForegroundColor Green
 Write-Host '  5  同版備份　全部清除，包含最新一組' -ForegroundColor Yellow
 Write-Host '  Q  取消整次安裝'
 Write-Host '選 4 或 5 只清理本次模組目錄中可核對的 8.4.7 備份。每組含原模組與同批設定備份。8.4.0 至 8.4.6 備份會保留。'
 Write-Host '同版更新若有新備份，也會一起計算。安裝校驗後會列出路徑，永久刪除前再確認。'
 Write-Host '選 2 或 3 處理較舊版本，不清除 8.3.4 及更新版本的備份。所有選項都保留現用模組、專案、工單及對話。'
 while($true){
  $answer=([string](Read-Host '請選 1 至 5 或 Q')).Trim()
  switch($answer){
   ''  {return 'Keep'}
   '1' {return 'Keep'}
   '2' {return 'Remove'}
   '3' {return 'Purge'}
   '4' {return 'KeepLatest847'}
   '5' {return 'ClearAll847'}
   'Q' {return 'Cancel'}
   default {Write-Warning '輸入無效。請重新選擇，或輸入 Q 取消安裝。'}
  }
 }
}
$cleanupDir=Join-Path $PSScriptRoot 'Remove-Older'
$integrity834=@{
 'Review-PixelBackups834.ps1'='d5f211f76dc79e382efdb1f970c363ffd7c9d392c83eed3e60fed4aace1fbfea'
 'Legacy.json'='548a9a7ac493f0bfc942742ad7488d1365b9c91fa497a8e428455ba1d4f1bf7b'
 'Remove-Older.ps1'='dd1cd340d52b9420d0d4b166eb6487ef904e22f5433c160a58061ed4b716660e'
 'Clear-PixelBackups.ps1'='d166a7f9e9f9c570bea2f7d2ef5e5abdb9c09f555ae59b93719544cf422282f5'
}
function Assert-PixelTools834 {
 if(![IO.Directory]::Exists($cleanupDir) -or ((Get-Item -LiteralPath $cleanupDir -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)){
  throw '找不到完整清理工具，請重新解壓縮 8.4.7 整合版。'
 }
 foreach($file in $integrity834.Keys){
  $path=Join-Path $cleanupDir $file
  if(![IO.File]::Exists($path) -or ((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $integrity834[$file]){
   throw "清理工具校驗失敗，未執行該工具。請將完整安裝包解壓縮到新資料夾。檔案 $file"
  }
 }
}
function Test-PixelDeployment834 {
 if(![IO.Directory]::Exists($target) -or ![IO.File]::Exists($cfgFile)){return $false}
 if(((Get-Item -LiteralPath $target -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -or (Get-PixelVersion834 $target) -ne [version]'8.4.7'){return $false}
 if([IO.File]::ReadAllText($cfgFile) -cne $configJson){return $false}
 foreach($key in $deployment.Keys){
  $file=Join-Path $target $key
  if(![IO.File]::Exists($file) -or (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $deployment[$key]){return $false}
 }
 return $true
}
function Invoke-PixelCleanup834 {
 if($Cleanup -eq 'Keep'){Write-Host '依選擇保留舊版及備份。';return}
 Assert-PixelTools834
 if(!(Test-PixelDeployment834)){throw '8.4.7 的安裝內容或設定有變動，未啟動清理。'}
 Write-Host ''
 if($Cleanup -in 'KeepLatest834','ClearAll834','KeepLatest84','ClearAll84','KeepLatest841','ClearAll841','KeepLatest842','ClearAll842','KeepLatest843','ClearAll843','KeepLatest844','ClearAll844','KeepLatest845','ClearAll845','KeepLatest846','ClearAll846','KeepLatest847','ClearAll847'){
  $policy=if($Cleanup -in 'KeepLatest834','KeepLatest84','KeepLatest841','KeepLatest842','KeepLatest843','KeepLatest844','KeepLatest845','KeepLatest846','KeepLatest847'){'KeepLatest'}else{'ClearAll'}
  Write-Host '已通過安裝校驗。若要先試用再清理，請在確認時按 Enter。'
  & (Join-Path $cleanupDir 'Review-PixelBackups834.ps1') -Version84:($Cleanup -in 'KeepLatest84','ClearAll84') -Version841:($Cleanup -in 'KeepLatest841','ClearAll841') -Version842:($Cleanup -in 'KeepLatest842','ClearAll842') -Version843:($Cleanup -in 'KeepLatest843','ClearAll843') -Version844:($Cleanup -in 'KeepLatest844','ClearAll844') -Version845:($Cleanup -in 'KeepLatest845','ClearAll845') -Version846:($Cleanup -in 'KeepLatest846','ClearAll846') -Version847:($Cleanup -in 'KeepLatest847','ClearAll847') -Retention $policy -ModuleRoot $ModuleRoot -Purge
  return
 }
 Write-Host '清理舊版　｜　先移除仍在安裝位置的其他舊版' -ForegroundColor Cyan
 Write-Host '安裝檔已核對，尚未測試登入和視窗。想先試用 8.4.7 可取消清理，稍後再單獨執行。'
 if($prior){Write-Host '本次升級取代的模組已備份，不需要再移除一次。'}
 $report=@(& (Join-Path $cleanupDir 'Remove-Older.ps1') -ModuleRoot $ModuleRoot -Remove -PassThru)
 if($report.Count -ne 1 -or $report[0] -notin 'None','Completed'){
  Write-Host '舊版移除已取消或未完成。已停止清理，沒有永久刪除備份。' -ForegroundColor Yellow
  return
 }
 if($Cleanup -eq 'Remove'){Write-Host '備份已保留，沒有永久刪除。';return}
 Assert-PixelTools834
 if(!(Test-PixelDeployment834)){throw '8.4.7 的安裝內容或設定有變動，未執行永久清理。'}
 Write-Host ''
 Write-Host '清理備份　｜　請重新核對編號、路徑及容量' -ForegroundColor Cyan
 Write-Host '選取後再輸入畫面指定的 DELETE 加組數，才會永久刪除。直接按 Enter 會保留備份。'
 Write-Host '若清單中有 PowerShell 設定檔備份，請留意可能包含你自己的函式。' -ForegroundColor Yellow
 Write-Host '永久刪除後無法還原。取消刪除會保留備份，已停用的舊版仍會保持停用。' -ForegroundColor Yellow
 & (Join-Path $cleanupDir 'Clear-PixelBackups.ps1') -ModuleRoot $ModuleRoot -Purge
}

$local=[Environment]::GetFolderPath('LocalApplicationData')
$home81=Join-Path $local 'PixelManager81'
$cfgFile=Join-Path $home81 'config.json'
if(!$local){throw '找不到使用者的 LocalApplicationData 目錄。'}
$old=$null
if(Test-Path -LiteralPath $cfgFile){ $old=ConvertFrom-Json ([IO.File]::ReadAllText($cfgFile)) }
if(!$ModuleRoot){
 $docs=[Environment]::GetFolderPath('MyDocuments')
 if(!$docs){throw '請在本機使用者文件目錄安裝，或由 IT 指定 -ModuleRoot。'}
 $family=if($PSVersionTable.PSEdition -eq 'Desktop'){'WindowsPowerShell'}else{'PowerShell'}
 $ModuleRoot=Join-Path $docs "$family\Modules"
}
$ModuleRoot=[IO.Path]::GetFullPath($ModuleRoot)
$target=Join-Path $ModuleRoot 'PixelManager81'
$mark='PixelManager81.psd1'
$installedVersion=$null
if(Test-Path -LiteralPath $target){
 $item=Get-Item -LiteralPath $target -Force
 if(!$item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or !(Test-Path -LiteralPath (Join-Path $target $mark))){throw '目的地已有其他資料，已保留。'}
 $installedVersion=Get-PixelVersion834 $target
 if($installedVersion -gt [version]'8.4.7'){throw "已安裝 $installedVersion，這個安裝包不會降版或移除較新版。"}
}
$tag=Get-Date -Format 'yyyyMMdd-HHmmss-ffff'
$backup=Join-Path $ModuleRoot ("PM81-backup-"+$tag)
if($Remove){
 if(!(Test-Path -LiteralPath $target)){Write-Host '目前沒有安裝本模組。';return}
 Write-Host "這將停用目前版本 $installedVersion  $target。若只清除舊版，請直接按 Enter 取消。" -ForegroundColor Yellow
 if((Read-Host '關閉執行中的經理後，輸入 REMOVE 以停用目前的模組，保留所有資料') -ceq 'REMOVE'){
  [IO.Directory]::Move($target,$backup)
  Write-Host "程式已移至 $backup。重開 PowerShell 生效。"
 }
 return
}
Write-Host 'Pixel Manager 8.4.7   /   PowerShell + WebView2   /   GitHub 自動更新（免 Token）　含同版備份管理' -ForegroundColor Cyan
Write-Host '本安裝器不調整執行原則。公司電腦請先取得核准。'
if($old.terminalOnly -and !$PSBoundParameters.ContainsKey('TerminalOnly')){$TerminalOnly=$true}
if($old.theme -and !$PSBoundParameters.ContainsKey('Theme')){$Theme=$true}
$editions=@{
 Codex=@('codex')
 Claude=@('claude')
 Both=@('codex','claude')
 Antigravity=@('antigravity')
 CodexAntigravity=@('codex','antigravity')
 ClaudeAntigravity=@('claude','antigravity')
 All=@('codex','claude','antigravity')
}
if(!$Edition){
 Write-Host '  1  Codex     2  Claude     3  Codex + Claude'
 Write-Host '  4  Google Antigravity     5  Codex + Google Antigravity'
 Write-Host '  6  Claude + Google Antigravity     7  三者都裝'
 $Edition=switch(Read-Host '請選 1 至 7，Enter 取消'){
  '1'{'Codex'} '2'{'Claude'} '3'{'Both'} '4'{'Antigravity'}
  '5'{'CodexAntigravity'} '6'{'ClaudeAntigravity'} '7'{'All'} default {return}
 }
}
if(!$Edition){return}
$selected=$editions[$Edition]
foreach($platform in 'codex','claude','antigravity'){
 if($old.$platform -and $platform -notin $selected){
  Write-Warning '只啟用本次選擇的平台。其他平台的舊資料會保留。若三者都要啟用，請選 7 或 -Edition All。'
  break
 }
}
if(!$Root){
 $Root=if($old.root){$old.root}else{Join-Path $HOME 'Projects'}
 if($old.root){Write-Host 'Enter 沿用上次安裝設定。若要切換工作區，請輸入所需 manager 的上一層完整路徑。' -ForegroundColor Yellow}
 Write-Host "預設經理位置  $(Join-Path $Root 'manager')"
 $chosen=Read-Host "專案上層資料夾，Enter 使用 $Root"
 if($chosen){$Root=$chosen.Trim('"')}
}
if($env:OS -eq 'Windows_NT' -and $Root -notmatch '^[a-z]:[\\/]'){throw '請提供磁碟機開頭的本機完整路徑。'}
if(![IO.Path]::IsPathRooted($Root)){throw '請指定完整本機路徑。'}
$Root=[IO.Path]::GetFullPath($Root).TrimEnd([IO.Path]::DirectorySeparatorChar)
if(!$Root -or $Root.Length -lt 3 -or $Root -match '^\\\\|[;\r\n]' -or $Root -eq $home81){throw '請選專案上層的本機資料夾。'}
$settings=[ordered]@{version='8.1';root=$Root;codex='';claude='';antigravity='';theme=[bool]$Theme;terminalOnly=[bool]$TerminalOnly}
$cmds=@()
$cliFiles=@{codex='codex.exe';claude='claude.exe';antigravity='agy.exe'}
$cliPaths=@{codex=$CodexPath;claude=$ClaudePath;antigravity=$AntigravityPath}
$commands=@{codex='cx';claude='ccx';antigravity='agx'}
foreach($p in $selected){
 $exe=$cliPaths[$p]
 $leaf=$cliFiles[$p]
 if(!$exe -and $old.$p -and [IO.File]::Exists($old.$p)){$exe=$old.$p}
 if(!$exe){$exe=(Get-Command $leaf -CommandType Application -ErrorAction SilentlyContinue|Select-Object -First 1).Source}
 if(!$exe -and $p -eq 'antigravity'){
  $agyBase=if($env:LOCALAPPDATA){$env:LOCALAPPDATA}else{$local}
  $standalone=Join-Path $agyBase 'agy\bin\agy.exe'
  if([IO.File]::Exists($standalone)){$exe=$standalone}
 }
 if(!$exe -and (Test-Path -LiteralPath (Join-Path $HOME ".local\bin\$leaf"))){$exe=Join-Path $HOME ".local\bin\$leaf"}
 if(!$exe -and $p -eq 'codex'){
  $standalone=Join-Path $local 'Programs\OpenAI\Codex\bin\codex.exe'
  if([IO.File]::Exists($standalone)){$exe=$standalone}
 }
 if(!$exe){$exe=(Read-Host "請提供已核准 $leaf 的完整路徑").Trim('"')}
 if(![IO.File]::Exists($exe) -or ![IO.Path]::IsPathRooted($exe) -or [IO.Path]::GetFileName($exe) -ne $leaf -or $exe -match '(^[\\/]{2}|[\\/]node_modules[\\/])' -or ($env:OS -eq 'Windows_NT' -and $exe -notmatch '^[a-z]:[\\/]')){throw "找不到原生 $leaf，請核對本機完整路徑。"}
 $settings[$p]=[IO.Path]::GetFullPath($exe)
 $name=$commands[$p]
 $cmds+=$name
 Write-Host "  $name     $exe"
 $existing=Get-Command $name -ListImported -ErrorAction SilentlyContinue
 if($existing -and $existing.Source -ne 'PixelManager81'){Write-Warning "$name 已有同名指令，安裝後請使用 PixelManager81\$name。若選擇移除舊版，可在安裝後核對舊啟動區塊。"}
}
$manifest=Join-Path $PSScriptRoot 'files.json'
if((Get-FileHash -LiteralPath $manifest -Algorithm SHA256).Hash -ne '2673ffdf2499512ceb137e0b56da8102f8a0d9ab2ccc9a9b26cb30e379a4bc19'){
 throw '安裝清單與 8.4.7 不符，未安裝或清理。請使用完整解壓縮的安裝包。'
}
$contents=ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($manifest))
$deployment=[ordered]@{}
if($old){
 foreach($field in $old.PSObject.Properties){if(!$settings.Contains($field.Name)){$settings[$field.Name]=$field.Value}}
}
$configJson=$settings|ConvertTo-Json -Depth 20
foreach($e in $contents.PSObject.Properties){
 if($TerminalOnly -and ($e.Name -match '^ui/|^engine/webview/' -or $e.Name -in 'engine/Web.ps1','engine/Terminal.ps1','engine/View.ps1','engine/Window.ps1','engine/NativeConsole.ps1','engine/ConsoleHost.ps1','engine/ConsoleIO.ps1','engine/VersionProbe.ps1')){continue}
 if($e.Name -notmatch '^(engine|ui)/(?!.*\.\.)[a-z0-9._/-]+$|^PixelManager81\.ps(m1|d1)$'){throw '清單路徑無效'}
 if($e.Name -match '^ui/codex/' -and !$settings.codex){continue}
 # Antigravity reuses the Claude terminal assets. Keep 8.4.0's update path allowlist unchanged.
 if($e.Name -match '^ui/claude/' -and !($settings.claude -or $settings.antigravity)){continue}
 $f=Join-Path $PSScriptRoot $e.Name
 if((Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash -ne $e.Value){throw "檔案校驗失敗 $f"}
 $deployment[$e.Name]=$e.Value
}
if($settings.antigravity -and !$deployment.Contains('engine/Antigravity.ps1')){throw '缺少 Google Antigravity 支援檔案。請使用完整安裝包。'}
Write-Host "  上層    $Root`n  經理    $(Join-Path $Root 'manager')`n  任務    $(Join-Path $Root 'manager-task')`n  模組    $target`n  資料    $home81"
if($installedVersion){Write-Host "  現有    $installedVersion"}
if($TerminalOnly){Write-Host '僅安裝終端機模式，使用已核准的 Windows Terminal。'}
if($CheckOnly){
 Assert-PixelTools834
 Write-Host '安裝檔與清理工具校驗通過。未安裝、啟動 CLI、移除或清理。'
 return
}
if($Cleanup -eq 'Ask'){
 $choice834=Read-PixelCleanup834
 if($choice834 -notin 'Keep','Remove','Purge','KeepLatest834','ClearAll834','KeepLatest84','ClearAll84','KeepLatest841','ClearAll841','KeepLatest842','ClearAll842','KeepLatest843','ClearAll843','KeepLatest844','ClearAll844','KeepLatest845','ClearAll845','KeepLatest846','ClearAll846','KeepLatest847','ClearAll847'){Write-Host '已取消安裝。沒有變更程式或備份。';return}
 $Cleanup=$choice834
}
if($Cleanup -ne 'Keep'){Assert-PixelTools834}
$reuse=($installedVersion -eq [version]'8.4.7') -and (Test-PixelDeployment834)
$stage=Join-Path $ModuleRoot "PM81-stage-$tag"
$installLock84=$null;$swapped=$false;$prior=$false
try{
 if(!$reuse){
  [void][IO.Directory]::CreateDirectory($home81)
  try{$installLock84=[IO.File]::Open((Join-Path $home81 'updates84.lock'),'OpenOrCreate','ReadWrite','None')}
  catch{throw '經理或更新程序仍在使用中，請先結束後再安裝。'}
  [void][IO.Directory]::CreateDirectory($stage)
  [void][IO.Directory]::CreateDirectory($home81)
  foreach($key in $deployment.Keys){
   $new=Join-Path $stage $key
   [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($new))
   [IO.File]::Copy((Join-Path $PSScriptRoot $key),$new)
   if((Get-FileHash -LiteralPath $new -Algorithm SHA256).Hash -ne $deployment[$key]){throw "複製失敗 $key"}
  }
 }
 foreach($leaf in @('manager','manager-task')){
  [void][IO.Directory]::CreateDirectory((Join-Path $Root $leaf))
 }
 if($settings.claude){[void][IO.Directory]::CreateDirectory((Join-Path $Root 'manager-task\Claude'))}
 if($settings.antigravity){[void][IO.Directory]::CreateDirectory((Join-Path $Root 'manager-task\Antigravity'))}
 if($settings.codex -and $Theme){
  $ch=if($env:CODEX_HOME){$env:CODEX_HOME}else{Join-Path $HOME '.codex'}
  $dst=Join-Path $ch 'themes\ember-pixel-ink.tmTheme'
  [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dst))
  $themeBase=if($reuse){$target}else{$stage}
  if(![IO.File]::Exists($dst)){[IO.File]::Copy((Join-Path $themeBase 'engine\ember-pixel-ink.tmTheme'),$dst)}
 }
 if(!$reuse){
  $tmp="$cfgFile.$tag.new"
  [IO.File]::WriteAllText($tmp,$configJson,[Text.UTF8Encoding]::new($false))
  if([IO.Directory]::Exists($target)){
   if(!$installedVersion -or (Get-PixelVersion834 $target) -ne $installedVersion){throw '安裝中的模組版本有變動。保留現有目錄，請重新執行安裝。'}
   [IO.Directory]::Move($target,$backup);$prior=$true
  }elseif($installedVersion){throw '安裝期間原本的模組已經移動，已停止。'}
  [IO.Directory]::Move($stage,$target);$swapped=$true
  if([IO.File]::Exists($cfgFile)){[IO.File]::Replace($tmp,$cfgFile,"$cfgFile.$tag.bak")}else{[IO.File]::Move($tmp,$cfgFile)}
 }
}catch{
 if($swapped){[IO.Directory]::Move($target,$stage)}
 if($prior){[IO.Directory]::Move($backup,$target)}
 throw
}finally{if($installLock84){$installLock84.Dispose()}}
if(!(Test-PixelDeployment834)){throw '安裝內容複檢未通過。未執行清理，請保留現有備份。'}
if($reuse){Write-Host '現有 8.4.7 程式與設定一致，直接沿用，未新增模組或設定備份。' -ForegroundColor Green}
else{Write-Host 'Pixel Manager 8.4.7 已安裝，程式與設定校驗通過。' -ForegroundColor Green}
if($prior){Write-Host "本次升級的原模組備份  $backup"}
try{
 Invoke-PixelCleanup834
}catch{
 Write-Warning "8.4.7 已安裝，清理未完成。請檢查上方結果。$($_.Exception.Message)"
 if($Cleanup -in 'KeepLatest834','ClearAll834','KeepLatest84','ClearAll84','KeepLatest841','ClearAll841','KeepLatest842','ClearAll842','KeepLatest843','ClearAll843','KeepLatest844','ClearAll844','KeepLatest845','ClearAll845','KeepLatest846','ClearAll846','KeepLatest847','ClearAll847'){
  $flag=if($Cleanup -like '*847'){' -Version847'}elseif($Cleanup -like '*846'){' -Version846'}elseif($Cleanup -like '*845'){' -Version845'}elseif($Cleanup -like '*844'){' -Version844'}elseif($Cleanup -like '*843'){' -Version843'}elseif($Cleanup -like '*842'){' -Version842'}elseif($Cleanup -like '*841'){' -Version841'}elseif($Cleanup -like '*84'){' -Version84'}else{''}
  Write-Host "可使用 Remove-Older\Review-PixelBackups834.ps1$flag 單獨核對同版備份，不必重裝。"
 }else{Write-Host '可從安裝包的 Remove-Older 資料夾單獨重新掃描，不必重裝。'}
}
if($prior -and [IO.Directory]::Exists($backup)){Write-Host "已保留的原模組備份  $backup"}
Write-Host ''
Write-Host "安裝完成。重開同一版 PowerShell 後可使用 $($cmds -join '、')。" -ForegroundColor Green
Write-Host "若無法自動載入，可執行 Import-Module -Name '$($target.Replace("'","''"))\PixelManager81.psd1'"

foreach($entryPoint in $cmds){
 if(!$TerminalOnly){
  Write-Host "桌面檢查  $entryPoint -Manager -Check    開啟桌面  $entryPoint -Manager"
  Write-Host "瀏覽器原生終端  $entryPoint -Manager -WebTerminal    一般網頁  $entryPoint -Manager -Web"
 }
 Write-Host "Windows Terminal 新分頁  $entryPoint -Manager -Tab    另開終端雙欄  $entryPoint -Manager -Classic"
}

if($cmds.Count){
 $primary84=$cmds[0]
 Write-Host "系統更新　右側 Tab → 9。重開 PowerShell 後執行 $primary84 -CheckUpdate 查詢公開正式版，無需 GitHub Token。" -ForegroundColor Cyan
}
