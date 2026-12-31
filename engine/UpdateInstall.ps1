# No executable from an archive is invoked. Only manifest entries for this installation are staged.
function Get-FileDigest84([string]$File){
 Assert-Ordinary84 $File
 (Get-FileHash -LiteralPath $File -Algorithm SHA256 -ErrorAction Stop).Hash.ToLowerInvariant()
}
function Get-Build84([string]$Folder){
 $path=Join-Path $Folder 'PixelManager81.psd1'
 Assert-Ordinary84 $Folder;Assert-Ordinary84 $path
 if((Get-Command Import-PowerShellDataFile).Parameters.ContainsKey('LiteralPath')){$id=Import-PowerShellDataFile -LiteralPath $path}
 else{$id=Import-PowerShellDataFile -Path ([System.Management.Automation.WildcardPattern]::Escape($path))}
 if($id.GUID -ne 'd264ba4a-223c-49c9-97b4-58803cebfd19' -or $id.RootModule -ne 'PixelManager81.psm1' -or $id.ModuleVersion -notmatch '^\d+\.\d+\.\d+\z'){throw '無法核對模組。'}
 [string]$id.ModuleVersion
}
function Get-Layout84 {
 $config=Join-Path $pmData84 'config.json'
 Assert-Ordinary84 $config
 $s=ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($config))
 if(!($s.codex -or $s.claude -or $s.antigravity)){throw '無法辨識原本的安裝平台。'}
 return $s
}
function Test-Included84($Settings,[string]$Key){
 if($Settings.terminalOnly -and ($Key -match '^ui/|^engine/webview/|^engine/(Web|Terminal|View|Window|NativeConsole|ConsoleHost|ConsoleIO|VersionProbe)\.ps1$')){return $false}
 if($Key -match '^ui/codex/'){return [bool]$Settings.codex}
 if($Key -match '^ui/claude/'){return ($Settings.claude -or $Settings.antigravity)}
 return $true
}
function Assert-Entry84([string]$Key){
 if($Key.Length -gt 156 -or $Key -cnotmatch '^[A-Za-z0-9_.-]+(?:/[A-Za-z0-9_.-]+)*\z' -or
     $Key -match '(^|/)(con|prn|aux|nul|com\d|lpt\d)([./]|$)|(^|/)\.{1,2}(/|$)|\.(/|$)'){throw '壓縮檔路徑無效。'}
}
function Get-InstalledFiles84([string]$Base,[string]$Prefix=''){
 Assert-Ordinary84 $Base
 foreach($full in [IO.Directory]::GetFileSystemEntries($Base)){
  if([IO.File]::GetAttributes($full) -band [IO.FileAttributes]::ReparsePoint){throw '安裝內容含有連結。'}
  $key=$Prefix+[IO.Path]::GetFileName($full)
  Assert-Entry84 $key
  if([IO.Directory]::Exists($full)){
   if($key.Split('/').Length -gt 4){throw '模組目錄層級不符。'}
   Get-InstalledFiles84 $full ($key+'/')
  }else{$key}
 }
}
function Get-TreeDigest84($Folder){
 $lines=foreach($name in @(Get-InstalledFiles84 $Folder|Sort-Object)){ $name+'='+(Get-FileDigest84 (Join-Path $Folder $name)) }
 $hasher=[Security.Cryptography.SHA256]::Create()
 try{[BitConverter]::ToString($hasher.ComputeHash([Text.Encoding]::UTF8.GetBytes(($lines -join "`n")))).Replace('-','').ToLowerInvariant()}finally{$hasher.Dispose()}
}
function Confirm-Build84($Folder,$Version,$Settings){
 if((Get-Build84 $Folder) -cne $Version){throw '模組版本與正式發行版本不一致。'}
 $needs=@('PixelManager81.psm1','engine/Office.ps1','engine/Store.ps1','engine/Mcp.ps1','engine/Board.ps1','engine/UpdateCore.ps1','engine/UpdateInstall.ps1','engine/UpdateAgent.ps1','engine/UpdateBoard.ps1')
 if($Settings.antigravity){$needs+='engine/Antigravity.ps1'}
 if(!$Settings.terminalOnly){
  $needs+='engine/Window.ps1'
  foreach($platform in 'codex','claude'){
   if(Test-Included84 $Settings "ui/$platform/"){foreach($leaf in 'app.css','index.html','app.js','bridge.js'){$needs+="ui/$platform/$leaf"}}
   elseif([IO.Directory]::Exists((Join-Path $Folder "ui/$platform"))){throw '備份的平台與現有設定不符。'}
  }
 }elseif([IO.Directory]::Exists((Join-Path $Folder 'ui'))){throw '備份的安裝模式不符。'}
 foreach($file in $needs){if(![IO.File]::Exists((Join-Path $Folder $file))){throw '安裝內容不完整。'}}
 foreach($name in Get-InstalledFiles84 $Folder){
  if($name -notmatch '\.ps(m1|d1|1)$'){continue}
  $tokens=$null;$errors=$null
  $null=[Management.Automation.Language.Parser]::ParseFile((Join-Path $Folder $name),[ref]$tokens,[ref]$errors)
  if($errors.Count){throw 'PowerShell 版本與安裝包不相容。'}
 }
}
function Expand-Verified84($Archive,$Release,$Stage,$Settings){
 Add-Type -AssemblyName System.IO.Compression.FileSystem
 if((Get-FileDigest84 $Archive) -cne $Release.digest -or ([IO.FileInfo]$Archive).Length -ne $Release.bytes){throw 'ZIP 校驗失敗。'}
 $zip=[IO.Compression.ZipFile]::OpenRead($Archive)
 try{
  $index=@{};$size=0L
  if($zip.Entries.Count -gt 500){throw '壓縮檔項目過多。'}
  foreach($entry in $zip.Entries){
   $key=$entry.FullName
   if($key.EndsWith('/')){Assert-Entry84 $key.TrimEnd('/');continue}
   if($key -in 'Remove-Older/移除與還原.txt'){continue}
   Assert-Entry84 $key
   $size+=$entry.Length
   if($entry.Length -gt 64MB -or $size -gt 320MB -or $index.ContainsKey($key) -or (($entry.ExternalAttributes -shr 16) -band 0xf000) -eq 0xa000){throw '檔案大小、類型或名稱異常。'}
   $index[$key]=$entry
  }
  if(!$index['files.json'] -or $index['files.json'].Length -gt 128KB){throw '缺少安裝清單。'}
  $rd=[IO.StreamReader]::new($index['files.json'].Open())
  try{$manifest=ConvertFrom-Json -InputObject $rd.ReadToEnd()}finally{$rd.Dispose()}
  $chosen=@{}
  foreach($property in $manifest.PSObject.Properties){
   $key=$property.Name
   Assert-Entry84 $key
   if($key -cnotmatch '^(PixelManager81\.ps(m1|d1)|engine/.+|ui/(codex|claude)/.+)\z' -or !$index[$key] -or $index[$key].FullName -cne $key -or $property.Value -notmatch '^[a-f0-9]{64}\z'){throw '無效的安裝清單。'}
   if(!(Test-Included84 $Settings $key)){continue}
   $out=Join-Path $Stage $key
   [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($out))
   [IO.Compression.ZipFileExtensions]::ExtractToFile($index[$key],$out,$false)
   if((Get-FileDigest84 $out) -ne $property.Value){throw '程式檔案校驗不符。'}
   $chosen[$key]=$true
  }
  foreach($key in Get-InstalledFiles84 $pmBase84){
   if(!$chosen[$key]){throw '目前安裝含有新版未列出的檔案，請改用完整安裝包。'}
  }
  Confirm-Build84 $Stage $Release.version $Settings
 }finally{$zip.Dispose()}
}
function Read-Previous84 {
 $meta=Read-State84 'previous.json'
 if($meta.path -ne $pmBase84 -or $meta.name -cnotmatch '^PM84-previous-[0-9a-f]{32}\z' -or $meta.digest -notmatch '^[a-f0-9]{64}\z' -or $meta.version -notmatch '^\d+\.\d+\.\d+\z'){return}
 $path=Join-Path (Split-Path $pmBase84 -Parent) $meta.name
 if([IO.Directory]::Exists($path)){Assert-Ordinary84 $path;return $meta}
}
function Switch-Installed84($Ready,$Version,$Digest,$Settings,[switch]$Revert){
 $parent=Split-Path $pmBase84 -Parent
 $old=Read-Previous84
 $name='PM84-previous-'+[guid]::NewGuid().ToString('N')
 $backup=Join-Path $parent $name
 $saved=Get-TreeDigest84 $pmBase84
 $swapped=$false
 if((Get-Build84 $pmBase84) -cne $pmVersion84){throw '使用中的版本已經變更，請重開 PowerShell。'}
 [IO.Directory]::Move($pmBase84,$backup)
 try{
  [IO.Directory]::Move($Ready,$pmBase84)
  $swapped=$true
  Confirm-Build84 $pmBase84 $Version $Settings
  if((Get-TreeDigest84 $pmBase84) -ne $Digest){throw '安裝後校驗不符。'}
  Write-State84 'previous.json' @{name=$name;path=$pmBase84;version=$pmVersion84;digest=$saved}
 }catch{
  if($swapped){[IO.Directory]::Move($pmBase84,$Ready)}
  [IO.Directory]::Move($backup,$pmBase84)
  throw
 }
 # Rotate only the last automatic snapshot. Manual backups never participate.
 if(!$Revert -and $old){
  try{
   $path=Join-Path $parent $old.name
   if((Get-TreeDigest84 $path) -ceq $old.digest){[IO.Directory]::Delete($path,$true)}
  }catch{Write-Warning '已保留較早的自動備份。'}
 }
}

function Invoke-Change84($Request){
 $script:pmError84=''
 $script:pmPhase84='取得更新鎖'
 $guard=Get-Lock84 'office.lock'
 $network=$null;$archive=$null;$stage=$null
 try{
  $network=Get-Lock84 'fetch.lock'
  if([IO.Path]::GetFileName($pmBase84) -cne 'PixelManager81' -or (Get-Build84 $pmBase84) -cne $pmVersion84){Stop-Update84 '請先重開 PowerShell 或使用已安裝的模組。'}
  $settings=Get-Layout84
  $parent=Split-Path $pmBase84 -Parent
  if($Request.kind -ceq 'rollback'){
   $script:pmPhase84='核對自動備份'
   $prev=Read-Previous84
   if(!$prev -or $prev.version -cne $Request.version -or $prev.digest -cne $Request.digest){Stop-Update84 '找不到指定的上一版備份。'}
   $ready=Join-Path $parent $prev.name
   if((Get-TreeDigest84 $ready) -cne $prev.digest){Stop-Update84 '備份已變動，保留現用程式。'}
   Confirm-Build84 $ready $prev.version $settings
   $script:pmPhase84='切換至備份'
   Switch-Installed84 $ready $prev.version $prev.digest $settings -Revert
  }elseif($Request.kind -ceq 'update'){
   $script:pmPhase84='重新確認正式版'
   # Never trust a cached digest, version or asset URL as the source of executable files.
   $live=Get-Release84
   if(!$live.digest -or $live.version -cne $Request.version -or $live.digest -cne $Request.digest -or [version]$live.version -le [version]$pmVersion84){
    Stop-Update84 '正式版已改變，請重新檢查並確認。'
   }
   $stamp=[guid]::NewGuid().ToString('N')
   $archive=Get-LocalPath84 "$stamp.zip"
   $script:pmPhase84='下載安裝包'
   Write-Host "正在下載 Pixel Manager $($live.version)…"
   Invoke-GitHub84 "/releases/assets/$($live.asset)" $archive $live.bytes
   $script:pmPhase84='檢查完整性及相容性'
   $stage=Join-Path $parent "PM84-stage-$stamp"
   [void][IO.Directory]::CreateDirectory($stage)
   Expand-Verified84 $archive $live $stage $settings
   $digest=Get-TreeDigest84 $stage
   $script:pmPhase84='切換與驗證程式'
   Switch-Installed84 $stage $live.version $digest $settings
  }else{throw '未知的更新操作。'}
  $message="已切換至 Pixel Manager $($Request.version)。請關閉並重開 PowerShell。"
  Write-Host $message -ForegroundColor Green
  try{
   Write-State84 'result.json' @{channel='public';message=$message;time=Get-Now84}
   if($Request.kind -eq 'rollback'){Write-State84 'later.json' @{until=(Get-Now84)+86400000}}
  }catch{}
 }catch{
  $reason=if($pmError84){$pmError84}else{"$pmPhase84 失敗，請檢查連線、權限及其他視窗。"}
  try{Write-State84 'result.json' @{channel='public';message=$reason;time=Get-Now84}}catch{}
  throw $reason
 }finally{
  if($network){$network.Dispose()}
  $guard.Dispose()
  try{
   if($archive){[IO.File]::Delete($archive)}
   if($stage -and [IO.Directory]::Exists($stage)){Assert-Ordinary84 $stage;[IO.Directory]::Delete($stage,$true)}
  }catch{Write-Warning '已保留尚在使用的更新暫存檔。'}
 }
}
