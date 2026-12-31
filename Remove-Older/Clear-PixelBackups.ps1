#requires -Version 5.1
# Current-user Pixel Manager backup cleaner. Preview is the default.
[CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact='Medium')]
param([switch]$Purge,[string]$ModuleRoot,[string]$InstallerFolder)
$Remove=$false
$Restore=$false
$ErrorActionPreference='Stop'
if($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage'){throw '請先向管理員確認可使用此工具。'}
$catalogPath=Join-Path $PSScriptRoot 'Legacy.json'
if((Get-FileHash -Algorithm SHA256 -LiteralPath $catalogPath).Hash -ne '548a9a7ac493f0bfc942742ad7488d1365b9c91fa497a8e428455ba1d4f1bf7b'){throw 'Legacy.json 校驗失敗。請重新解壓縮整份移除包。'}
$known=ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($catalogPath))
$docs=[Environment]::GetFolderPath('MyDocuments')
$local=[Environment]::GetFolderPath('LocalApplicationData')
$utf8=[Text.UTF8Encoding]::new($false,$true)
$choices=[Collections.Generic.List[object]]::new()
$seen=@{}
$stamp=(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,8)
$standard=@()
if($docs){$standard+=@($docs)}
if($HOME){$standard+=@(Join-Path $HOME 'Documents')}
$families=@(foreach($folder in ($standard|Select-Object -Unique)){foreach($fam in 'WindowsPowerShell','PowerShell'){Join-Path $folder $fam}})
$roots=@(foreach($f in $families){Join-Path $f 'Modules'})
if($ModuleRoot){
 if(![IO.Path]::IsPathRooted($ModuleRoot) -or $ModuleRoot.StartsWith('\\')){throw '-ModuleRoot 只能指定本機使用者安裝時的 Modules 絕對路徑。'}
 $roots+=[IO.Path]::GetFullPath($ModuleRoot)
}
$profileNames=@('Microsoft.PowerShell_profile.ps1','profile.ps1','Microsoft.PowerShellISE_profile.ps1','Microsoft.VSCode_profile.ps1')
function Get-BytesHash([byte[]]$Bytes){
 $alg=[Security.Cryptography.SHA256]::Create()
 try{return [BitConverter]::ToString($alg.ComputeHash($Bytes)).Replace('-','').ToLowerInvariant()}finally{$alg.Dispose()}
}
function Test-ClearPath([string]$Path){
 if(!$Path -or $Path.StartsWith('\\')){return $false}
 $p=[IO.Path]::GetFullPath($Path)
 while($p){
  if([IO.Directory]::Exists($p) -or [IO.File]::Exists($p)){
   if(([IO.File]::GetAttributes($p) -band [IO.FileAttributes]::ReparsePoint) -ne 0){return $false}
  }
  $parent=[IO.Directory]::GetParent($p)
  if(!$parent){break}
  $p=$parent.FullName
 }
 return $true
}
function Get-PieceHash([string]$Directory,[string]$Piece){
 $p=Join-Path $Directory $Piece
 if(![IO.File]::Exists($p) -or !(Test-ClearPath $p)){throw "缺少一般檔案 $Piece，或遇到連結"}
 return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
}
function Get-ProgramInfo([string]$Folder,[string]$Name,[string]$Kind){
 if(!(Test-ClearPath $Folder) -or ![IO.Directory]::Exists($Folder)){throw '程式資料夾不存在或含連結'}
 if($Kind -eq 'Module'){
  if($Name -notmatch '^(PixelManager81|PM81-backup-\d{8}-\d{6}-\d{4})$'){throw '模組名稱不符'}
  $part='PixelManager81.psd1'
  $sum=Get-PieceHash $Folder $part
  $datafile=Join-Path $Folder $part
  if((Get-Command -Name Import-PowerShellDataFile).Parameters.ContainsKey('LiteralPath')){
   $m=Import-PowerShellDataFile -LiteralPath $datafile
  }else{
   $m=Import-PowerShellDataFile -Path ([System.Management.Automation.WildcardPattern]::Escape($datafile))
  }
  if($m.GUID -ne 'd264ba4a-223c-49c9-97b4-58803cebfd19' -or $m.RootModule -ne 'PixelManager81.psm1' -or $m.ModuleVersion -notmatch '^8\.\d+\.\d+$'){throw '產品或版本無法辨識'}
  $v=[version]$m.ModuleVersion
  if($v -ge [version]'8.3.4' -or $v -lt [version]'8.1.0'){throw "保護版本 $v"}
  $psm=Get-PieceHash $Folder 'PixelManager81.psm1'
  $eng=Get-PieceHash $Folder 'engine/Office.ps1'
  $ep=[IO.File]::ReadAllText((Join-Path $Folder 'engine/Office.ps1'))
  if($ep -match 'Pixel Manager\s+(\d+\.\d+\.\d+)' -and $Matches[1] -ne $v.ToString()){throw '模組與引擎版本不符'}
  $label=if($Name -eq 'PixelManager81'){"模組 $v"}else{"已停用的模組備份 $v"}
  return @{Title=$label;Fingerprint=($sum+$psm+$eng)}
 }
 if($Kind -eq 'Bin'){
  $mark=Get-PieceHash $Folder '.pixel8'
  if($Name -ne 'bin' -or [IO.File]::ReadAllText((Join-Path $Folder '.pixel8')).Trim() -cne 'Pixel Manager 8.0'){throw '8.0 產品標記不符'}
  foreach($f in 'PixelManager','PixelEngine'){
   if((Get-PieceHash $Folder "$f.exe") -ne $known.eight.$f){throw '8.0 程式與發行檔不一致'}
  }
  $launch=@(foreach($f in 'cx8','ccx8'){
   if([IO.File]::Exists((Join-Path $Folder "$f.exe"))){
    if((Get-PieceHash $Folder "$f.exe") -ne $known.eight.Launcher){throw '8.0 啟動器已變更'}
    $f
   }
  })
  if(!$launch.Count){throw '缺少 8.0 啟動器'}
  return @{Title="8.0 程式 ($($launch -join ', '))";Fingerprint=($mark+($launch -join '-'))}
 }
 if($Kind -notin 'Codex','Claude' -or $Name -notmatch '^build-([a-f0-9]{12})(?:-[a-f0-9]{8})?$'){throw '無法確認舊程式類型'}
 $prefix7=$Matches[1]
 $db=@($known.seven|Where-Object {$_.vendor -eq $Kind -and $_.tag -eq $prefix7})
 if($db.Count -ne 1){throw '未列入已知的第 7 版發行清單'}
 $sum=Get-PieceHash $Folder 'bridge.cjs'
 if($sum -ne $db[0].bridge){throw '第 7 版程式已變更'}
 $uiSum=Get-PieceHash $Folder 'ui/app.js'
 return @{Title="$Kind $($db[0].version) 程式";Fingerprint=($sum+$uiSum)}
}
function Get-ProfilePlan([string]$Path){
 if(!(Test-ClearPath $Path) -or ![IO.File]::Exists($Path)){throw '設定檔不存在或含連結'}
 $fi=[IO.FileInfo]::new($Path)
 if($fi.Length -gt 2097152){throw '設定檔超過 2 MB'}
 if($fi.Length -lt 10){return}
 $raw=[IO.File]::ReadAllBytes($Path)
 $offset=0
 $enc=[Text.Encoding]::GetEncoding(28591)
 if($raw[0] -eq 255 -and $raw[1] -eq 254){$offset=2;$enc=[Text.UnicodeEncoding]::new($false,$false,$true)}
 elseif($raw[0] -eq 254 -and $raw[1] -eq 255){$offset=2;$enc=[Text.UnicodeEncoding]::new($true,$false,$true)}
 elseif($raw[0] -eq 239 -and $raw[1] -eq 187 -and $raw[2] -eq 191){$offset=3;$enc=$utf8}
 else{
  try{$null=$utf8.GetString($raw);$enc=$utf8}catch{}
 }
 $text=$enc.GetString($raw,$offset,$raw.Length-$offset)
 if($text -notmatch '(?i)Pixel Manager'){return}
 if($text.Contains([char]0) -or $text -match '# SIG # Begin signature block'){throw '含簽章或不支援的編碼'}
 $tokens=$null;$issues=$null
 $null=[System.Management.Automation.Language.Parser]::ParseInput($text,[ref]$tokens,[ref]$issues)
 if($issues.Count){throw '原設定檔語法無法確認'}
 $comments=@($tokens|Where-Object {$_.Kind -eq 'Comment' -and $_.Extent.StartColumnNumber -eq 1})
 $cuts=@()
 foreach($block in $known.blocks){
  $body=$block.body
  $rows=$body -split "`n"
  $first=$rows[0];$last=$rows[-1]
  if(!$text.Contains($first) -and !$text.Contains($last)){continue}
  $i=$text.IndexOf($first,[StringComparison]::Ordinal);$j=$text.IndexOf($last,[StringComparison]::Ordinal)
  if($i -lt 0 -or $j -le $i -or $i -ne $text.LastIndexOf($first,[StringComparison]::Ordinal) -or $j -ne $text.LastIndexOf($last,[StringComparison]::Ordinal) -or $first -cnotin $comments.Text -or $last -cnotin $comments.Text){
   throw "舊版 $($block.key) 標記不完整、重複或不在獨立註解列"
  }
  $count=$j+$last.Length-$i
  $actual=$text.Substring($i,$count).Replace("`r`n","`n")
  if($body.Contains('BUILD_TAG')){
   if($actual -cnotmatch '\\(build-[0-9a-f]{12}(?:-[0-9a-f]{8})?)\\bridge\.cjs'){throw '無法確認第 7 版路徑'}
   $body=$body.Replace('BUILD_TAG',$Matches[1])
  }
  if($actual.Contains('# PM71-Node ')){
   $node=@($rows|Where-Object {$_ -match '^\s+\$(pixelNode|nodePath) = \(Get-Command '})
   $tagged=@($actual -split "`n"|Where-Object {$_.Contains('# PM71-Node ')})
   if($node.Count -ne 1 -or $tagged.Count -ne 1 -or $tagged[0] -cnotmatch "^(.+) # PM71-Node ([0-9a-f]{20})$"){throw '無法核對 Node 路徑'}
   $plain=$Matches[1];$signature=$Matches[2]
   $prefix=($node[0] -split ' = ')[0]+" = '"
   if(!$plain.StartsWith($prefix) -or !$plain.EndsWith("\node.exe'") -or (Get-BytesHash $utf8.GetBytes($plain)).Substring(0,20) -cne $signature){throw '啟動行已改寫'}
   $actual=$actual.Replace($tagged[0],$node[0])
  }
  if($actual -cne $body){throw "偵測到自訂 $($block.key) 區塊"}
  if($text.Substring($i+$count).StartsWith("`r`n")){$count+=2}elseif($text.Substring($i+$count).StartsWith("`n")){$count++}
  $cuts+=[pscustomobject]@{Start=$i;Length=$count;Key=$block.key}
 }
 if(!$cuts.Count){return}
 $next=$text
 foreach($c in ($cuts|Sort-Object Start -Descending)){$next=$next.Remove($c.Start,$c.Length)}
 $null=[System.Management.Automation.Language.Parser]::ParseInput($next,[ref]$tokens,[ref]$issues)
 if($issues.Count){throw '移除後的設定檔語法檢查不通過'}
 [byte[]]$bytes=$enc.GetBytes($next)
 if($offset){$bytes=[byte[]]($raw[0..($offset-1)]+$bytes)}
 return @{Title="舊啟動區塊 $($cuts.Key -join ', ')";Fingerprint=(Get-BytesHash $raw);Next=$bytes;Post=(Get-BytesHash $bytes)}
}

# The backup cleaner deliberately has no code path for removing an active installation.
$allowed= @{}
foreach($set in $known.tables.PSObject.Properties){
 $table=@{}
 foreach($file in $set.Value.PSObject.Properties){$table[$file.Name]=$file.Value}
 $allowed[$set.Name]=$table
}
$approvedInstallers=@{}
foreach($it in $known.downloads.PSObject.Properties){$approvedInstallers[$it.Name]=$it.Value}
$ignored=[Collections.Generic.List[string]]::new()
$paired=@{}
$used=@{}
if($InstallerFolder){
 if(![IO.Path]::IsPathRooted($InstallerFolder) -or !(Test-ClearPath $InstallerFolder) -or ![IO.Directory]::Exists($InstallerFolder)){
  throw '-InstallerFolder 請指定放置舊安裝檔的本機資料夾完整路徑，不可使用連結。'
 }
}
function Get-PmBackupHash([string]$File){
 $stream=[IO.File]::Open($File,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
 $alg=[Security.Cryptography.SHA256]::Create()
 try{return [BitConverter]::ToString($alg.ComputeHash($stream)).Replace('-','').ToLowerInvariant()}
 finally{$alg.Dispose();$stream.Dispose()}
}
function Get-PmBackupSnapshot([string]$Path){
 if(!(Test-ClearPath $Path)){throw '非本機或路徑包含連結'}
 $Path=[IO.Path]::GetFullPath($Path)
 $single=[IO.File]::Exists($Path)
 $todo=[Collections.Generic.Queue[string]]::new()
 $dirs=[Collections.Generic.List[string]]::new()
 $sums=@{};$files=@{}
 $todo.Enqueue($Path)
 [long]$total=0
 while($todo.Count -gt 0){
  $f=$todo.Dequeue()
  $attrs=[IO.File]::GetAttributes($f)
  if($attrs -band ([IO.FileAttributes]::ReparsePoint -bor [IO.FileAttributes]::System -bor [IO.FileAttributes]::Offline)){throw '包含連結、系統或離線檔案'}
  if(!$single -and !$f.StartsWith($Path+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase) -and $f -cne $Path){throw '超出備份邊界'}
  if($attrs -band [IO.FileAttributes]::Directory){
   $dirs.Add($f)
   if($dirs.Count -gt 96){throw '目錄結構異常'}
   foreach($leaf in [IO.Directory]::EnumerateFileSystemEntries($f)){
    if($todo.Count -gt 256){throw '超出預期的項目數量'}
    $todo.Enqueue($leaf)
   }
   continue
  }
  if($attrs -band [IO.FileAttributes]::ReadOnly){throw '遇到唯讀檔案'}
  $key=if($single){'.'}else{$f.Substring($Path.Length+1).Replace('\','/')}
  if($sums.ContainsKey($key) -or $sums.Count -gt 192 -or $key -match '[\r\n]'){throw '偵測到重複或非標準檔名'}
  $total+=[IO.FileInfo]::new($f).Length
  if($total -gt 256MB){throw '超過備份容量上限'}
  $sums[$key]=Get-PmBackupHash $f
  $files[$key]=$f
 }
 $stampText=@($dirs|Sort-Object)
 foreach($key in ($sums.Keys|Sort-Object)){$stampText+=("$key="+$sums[$key])}
 return @{Path=$Path;Single=$single;Files=$files;Hash=$sums;Dirs=$dirs;Size=$total;Stamp=(Get-BytesHash $utf8.GetBytes(($stampText -join "`n")))}
}
function Read-PmBackupJson($Snap,[string]$Key){
 if(!$Snap.Files.ContainsKey($Key)){throw "缺少 $Key"}
 if([IO.FileInfo]::new($Snap.Files[$Key]).Length -gt 512KB){throw '紀錄超過大小限制'}
 return ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($Snap.Files[$Key]))
}
function Test-PmProgramArchive($Snap,[string]$Prefix,[string]$Name,[string]$Kind){
 $folder=$Snap.Path
 if($Prefix){$folder=Join-Path $folder $Prefix.TrimEnd('/')}
 $detail=Get-ProgramInfo $folder $Name $Kind
 if($Kind -eq 'Module'){
  $version=[regex]::Match($detail.Title,'8\.\d+\.\d+').Value
  $key=$version
 }elseif($Kind -eq 'Bin'){$key='bin8'}
 else{$key=$Name.Substring(6,12)}
 $index=$allowed[$key]
 if(!$index){throw "未取得 $key 的發行校驗表，請保留並個別核對"}
 foreach($k in $Snap.Hash.Keys){
  if(!$k.StartsWith($Prefix,[StringComparison]::Ordinal)){continue}
  $leaf=$k.Substring($Prefix.Length)
  if($Kind -eq 'Bin' -and $leaf -ceq '.pixel8'){continue}
  if($Kind -eq 'Claude' -and $leaf -ceq 'pixel-manager.json'){
   $cfg=Read-PmBackupJson $Snap $k
   if(!$cfg.root -or $cfg.version -ne 2){throw 'Claude 7 設定格式不符'}
   continue
  }
  if(($Kind -eq 'Claude' -and $leaf -ceq 'ClaudeOffice71.exe') -or ($Kind -eq 'Codex' -and $leaf -ceq 'PixelOffice71.exe')){
   # A locally compiled 7.1 host has no fixed hash. Require its matching source and Windows file signature.
   if($key -notin '4e5f4c192a9a','54111f8ed93e' -or !$Snap.Hash.ContainsKey($Prefix+'Host.cs')){throw '無法核對第 7 版視窗程式'}
   $stream=[IO.File]::OpenRead($Snap.Files[$k])
   try{if($stream.ReadByte() -ne 77 -or $stream.ReadByte() -ne 90){throw '視窗程式的檔頭不符'}}finally{$stream.Dispose()}
   continue
  }
  if(!$index.ContainsKey($leaf) -or $index[$leaf] -ne $Snap.Hash[$k]){throw "非原版或另有檔案 $k"}
 }
 return $detail.Title
}
function Confirm-PmArchive($Snap,$Kind,$Name){
 $title=''
 $pre='payload/'
 if($Snap.Single){throw '此項應為備份資料夾'}
 foreach($dir in $Snap.Dirs){
  if($dir -eq $Snap.Path){continue}
  $sub=$dir.Substring($Snap.Path.Length+1).Replace('\','/')+'/'
  if(!@($Snap.Hash.Keys|Where-Object {$_.StartsWith($sub,[StringComparison]::Ordinal)}).Count){throw '有額外的空目錄'}
 }
 if(!$Snap.Hash.Count){throw '空目錄，不占用檔案空間'}
 if($Kind -eq 'Profile'){
  if($Name -notin $profileNames){throw '非標準設定檔'}
  if(!$Snap.Hash.ContainsKey('payload') -or !$Snap.Hash.ContainsKey('profile.sha256')){throw '缺少設定檔核對資料'}
  $plan=Get-ProfilePlan $Snap.Files['payload']
  if(!$plan -or $plan.Fingerprint -cne [IO.File]::ReadAllText($Snap.Files['profile.sha256'])){throw '設定檔備份內容不符'}
  foreach($n in $Snap.Hash.Keys){
   if($n -in 'payload','profile.sha256'){continue}
   if($n -notmatch '^pre-restore-\d{8}-\d{6}-[a-f0-9]{8}\.bak$' -or $Snap.Hash[$n] -ne $plan.Post){throw '另有無法辨認的設定檔'}
  }
  return "PowerShell 整份舊設定檔備份 ($($plan.Title))"
 }
 if($Kind -eq 'BackupModule'){
  return Test-PmProgramArchive $Snap '' $Name 'Module'
 }
 if($Kind -eq 'Bin8'){
  $hasProgram=$false
  foreach($n in $Snap.Hash.Keys){
   if($n.StartsWith('bin/')){$hasProgram=$true;continue}
   if($n -notmatch '^config-[0-2]\.json$'){throw '8.0 備份內另有檔案'}
   $cfg=Read-PmBackupJson $Snap $n
   if(!$cfg.root -or ($cfg.version -ne 2 -and !$cfg.codex -and !$cfg.claude)){throw '8.0 備份設定格式不符'}
  }
  if($hasProgram){$null=Test-PmProgramArchive $Snap 'bin/' 'bin' 'Bin'}
  return '8.0 原安裝器的程式或設定備份'
 }
 if($Kind -in 'EarlyCodex','EarlyClaude'){
  $rec=Read-PmBackupJson $Snap 'restore.json'
  $checked=@{'restore.json'=$true}
  if($Kind -eq 'EarlyClaude'){
   if($rec.product -cne 'ClaudePixelManager6'){throw '不是 Claude 6 備份'}
   $list=$rec.entries
  }else{
   if($rec.product -cnotin 'PixelManager3','PixelManager331'){throw '無法核對早期產品'}
   $list=$rec.log
  }
  if(!$rec.root -or !$list){throw '還原紀錄不完整'}
  foreach($line in $list){
   $key=if($Kind -eq 'EarlyClaude'){$line.key}else{$line.k}
   if($key -notmatch '^(?:[a-z0-9_-]+\.(?:cjs|json)|settings|profile|rule|hooks|receipt)$' -or $line.to -notmatch '^[a-f0-9]{64}$'){throw '舊安裝紀錄有未知項目'}
   if($null -ne $line.from){
    if($line.from -notmatch '^[a-f0-9]{64}$' -or $Snap.Hash[$key] -ne $line.from){throw '還原檔已修改或缺少'}
    $checked[$key]=$true
   }
  }
  foreach($n in $Snap.Hash.Keys){if(!$checked.ContainsKey($n)){throw "額外檔案 $n"}}
  return "$($rec.product) 還原備份（可能包含舊規則或設定）"
 }
 foreach($n in $Snap.Hash.Keys){
  if($n.StartsWith($pre)){continue}
  if($Kind -eq 'Bin' -and $n -eq 'user-path.json'){
   $pathRecord=Read-PmBackupJson $Snap $n
   if($pathRecord.after -notmatch '^[a-f0-9]{64}$'){throw '8.0 路徑紀錄不符'}
   continue
  }
  throw "額外檔案 $n"
 }
 return Test-PmProgramArchive $Snap $pre $Name $Kind
}

function Add-PmChoice($Snap,[string]$Title,[string]$Name){
 if($used.ContainsKey($Snap.Path)){return}
 $group=@($Snap)
 if($Name -match '^PM81-backup-(\d{8}-\d{6}-\d{4})$' -and $local){
  $when=$Matches[1]
  $config=Join-Path $local "PixelManager81/config.json.$when.bak"
  if([IO.File]::Exists($config)){
   $paired[$config]=$true
   if($used.ContainsKey($config)){throw '設定備份時間有重複，需個別確認'}
   $cfgSnap=Get-PmBackupSnapshot $config
   $cfg=Read-PmBackupJson $cfgSnap '.'
   if($cfg.version -ne '8.1' -or !$cfg.root -or (!$cfg.codex -and !$cfg.claude) -or @($cfg.PSObject.Properties.Name|Where-Object {$_ -notin 'root','version','codex','claude','theme','terminalOnly'}).Count){throw '同時建立的設定備份內容不符合預期'}
   $group+=$cfgSnap
   $Title+=' + 同批設定備份'
  }
 }
 [long]$size=0
 foreach($item in $group){$used[$item.Path]=$true;$size+=$item.Size}
 $choices.Add(@{Items=$group;Title=$Title;Size=$size})
}
function Find-PmBackup([string]$Parent,[string]$Kind){
 if(!$Parent -or ![IO.Directory]::Exists($Parent)){return}
 $Parent=[IO.Path]::GetFullPath($Parent)
 $id=$Kind+'|'+$Parent
 if($seen.ContainsKey($id)){return}
 $seen[$id]=$true
 if(!(Test-ClearPath $Parent)){$ignored.Add("$Parent  路徑含連結或非本機");return}
 foreach($dir in ([IO.Directory]::GetDirectories($Parent)|Sort-Object)){
  $leaf=[IO.Path]::GetFileName($dir)
  $type=$Kind;$name=$leaf
  if($leaf -match '^PM-retired-\d{8}-\d{6}-[0-9a-f]{8}-(.+)$'){
   $name=$Matches[1]
   if($Kind -eq 'Module' -and $name -notmatch '^(?:PixelManager81|PM81-backup-\d{8}-\d{6}-\d{4})$'){continue}
   if($Kind -eq 'Profile' -and $name -notin $profileNames){continue}
   if($Kind -in 'Codex','Claude' -and $name -notmatch '^build-[a-f0-9]{12}(?:-[a-f0-9]{8})?$'){continue}
   if($Kind -eq 'Bin' -and $name -ne 'bin'){continue}
   if($Kind -notin 'Profile','Module','Codex','Claude','Bin'){continue}
   if(![IO.File]::Exists((Join-Path $dir 'payload')) -and ![IO.Directory]::Exists((Join-Path $dir 'payload'))){continue}
  }elseif($Kind -eq 'Module' -and $leaf -match '^PM81-backup-\d{8}-\d{6}-\d{4}$'){$type='BackupModule'}
  elseif($Kind -eq 'Bin' -and $leaf -match '^backup-\d{8}-\d{6}-[0-9a-f]{6}$'){$type='Bin8'}
  elseif($Kind -in 'EarlyCodex','EarlyClaude' -and $leaf -cmatch '^\d{13}-[a-zA-Z0-9]{6}$'){}
  else{continue}
  try{
   $snapshot=Get-PmBackupSnapshot $dir
   $title=Confirm-PmArchive $snapshot $type $name
   Add-PmChoice $snapshot $title $name
  }catch{$ignored.Add("$dir  $($_.Exception.Message)")}
 }
 if($Kind -notin 'Codex','Claude','Kit','Installers'){return}
 foreach($file in ([IO.Directory]::GetFiles($Parent)|Sort-Object)){
  $name=[IO.Path]::GetFileName($file)
  $expected='';$title=''
  if($Kind -eq 'Installers'){
   if(!$approvedInstallers.ContainsKey($name)){continue}
   $expected=$approvedInstallers[$name];$title='已下載的舊版安裝來源'
  }elseif($Kind -eq 'Codex' -and $name -match '^profile-([a-f0-9]{16})\.bak$'){
   $expected=$Matches[1];$title='Codex 7 舊 PowerShell 設定檔備份'
  }elseif($Kind -eq 'Claude' -and $name -match '^ccx7-profile-([a-f0-9]{16})\.bak$'){
   $expected=$Matches[1];$title='Claude 7 舊 PowerShell 設定檔備份'
  }elseif($Kind -eq 'Kit' -and $name -match '^(?:profile|codex-mcp)-[a-f0-9]{12}-([a-f0-9]{16})\.bak$'){
   $expected=$Matches[1];$title='7.1 組合包的 PowerShell 或 MCP 設定備份'
  }else{continue}
  try{
   $s=Get-PmBackupSnapshot $file
   if(!$s.Single -or !$s.Hash['.'].StartsWith($expected.ToLowerInvariant())){throw '內容與備份名稱或發行校驗值不符'}
   Add-PmChoice $s $title ''
  }catch{$ignored.Add("$file  $($_.Exception.Message)")}
 }
}
function Assert-PmSameSnapshot($Saved){
 $fresh=Get-PmBackupSnapshot $Saved.Path
 if($fresh.Single -ne $Saved.Single -or $fresh.Stamp -cne $Saved.Stamp -or $fresh.Size -ne $Saved.Size){throw "內容在掃描後已改變 $($Saved.Path)"}
}
function Clear-PmCheckedBackup($Saved){
 # No wildcard deletion. No recursive directory deletion. Only the verified file list is used.
 foreach($key in ($Saved.Files.Keys|Sort-Object)){
  $file=$Saved.Files[$key]
  if(!(Test-ClearPath $file) -or !(Test-ClearPath $Saved.Path) -or $Saved.Hash[$key] -ne (Get-PmBackupHash $file)){throw "檔案已變動 $file"}
  [IO.File]::Delete($file)
 }
 for($pos=$Saved.Dirs.Count-1;$pos -ge 0;$pos--){
  $dir=$Saved.Dirs[$pos]
  if(!(Test-ClearPath $dir)){throw "目錄已變動 $dir"}
  [IO.Directory]::Delete($dir,$false)
 }
}
function Format-PmBackupSize([long]$Value){
 if($Value -ge 1MB){return ('{0:N2} MiB' -f ($Value/1MB))}
 if($Value -ge 1KB){return ('{0:N1} KiB' -f ($Value/1KB))}
 return "$Value B"
}
function Show-PmBackupItem([int]$Number){
 $entry=$choices[$Number-1]
 Write-Host ("[{0}] {1}    {2}" -f $Number,$entry.Title,(Format-PmBackupSize $entry.Size)) -ForegroundColor Cyan
 foreach($obj in $entry.Items){Write-Host "    $($obj.Path)"}
}
Write-Host 'Pixel Manager 8.4.3  /  舊版備份清理' -ForegroundColor Cyan
Write-Host '清單只包含已停用的舊程式及能核對的備份。請保留仍要用來復原的項目。'
foreach($dir in $roots){Find-PmBackup $dir 'Module'}
foreach($dir in $families){Find-PmBackup $dir 'Profile'}
if($local){
 Find-PmBackup (Join-Path $local 'PixelManager8') 'Bin'
 $cfgFolder=Join-Path $local 'PixelManager81'
 if([IO.Directory]::Exists($cfgFolder) -and (Test-ClearPath $cfgFolder)){
  foreach($p in [IO.Directory]::GetFiles($cfgFolder,'config.json.*.bak')){
   if(!$paired.ContainsKey($p)){$ignored.Add("$p  沒有可核對的同批舊版模組，保留")}
  }
 }
}
if($HOME){
 Find-PmBackup (Join-Path $HOME '.pixel-manager7') 'Codex'
 Find-PmBackup (Join-Path $HOME '.pixel-claude') 'Claude'
 Find-PmBackup (Join-Path $HOME '.pixel-manager-kit/backups') 'Kit'
 Find-PmBackup (Join-Path $HOME '.pixel-claude/backups') 'EarlyClaude'
 $codexBase=if($env:CODEX_HOME){$env:CODEX_HOME}else{Join-Path $HOME '.codex'}
 if([IO.Path]::IsPathRooted($codexBase) -and (Test-ClearPath $codexBase)){
  Find-PmBackup (Join-Path $codexBase 'ember-pixel/manager-backups') 'EarlyCodex'
 }
}
if($InstallerFolder){Find-PmBackup $InstallerFolder 'Installers'}
foreach($note in $ignored){Write-Host "  保留  $note" -ForegroundColor DarkYellow}
[long]$totalBytes=0
for($i=1;$i -le $choices.Count;$i++){Show-PmBackupItem $i;$totalBytes+=$choices[$i-1].Size}
Write-Host ("可選 {0} 組，檔案合計 {1}。未列入的項目一律保留。" -f $choices.Count,(Format-PmBackupSize $totalBytes))
if(!$choices.Count){Write-Host '未發現可安全處理的舊備份。未刪除任何檔案。';return}
if(!$Purge -or $WhatIfPreference){Write-Host '唯讀預覽完成。要永久刪除請加上 -Purge。';return}
Write-Host '注意：永久刪除不經資源回收筒，原來的 -Restore 將無法還原所選內容。' -ForegroundColor Yellow
$ans=([string](Read-Host '輸入本次編號，如 1,3 或 ALL 全選。Enter 取消')).Trim()
if($ans -eq 'ALL'){$selection=@(1..$choices.Count)}
elseif($ans -match '^\d{1,5}(\s*[,，]\s*\d{1,5})*$'){$selection=@($ans -split '[,，]'|ForEach-Object {[int]$_.Trim()}|Sort-Object -Unique)}
else{Write-Host '已取消。';return}
[long]$selectedBytes=0
foreach($id in $selection){
 if($id -lt 1 -or $id -gt $choices.Count){Write-Host '編號不正確，已取消。';return}
 Show-PmBackupItem $id
 $selectedBytes+=$choices[$id-1].Size
}
$phrase="DELETE $($selection.Count)"
Write-Host ("即將永久刪除 {0} 組（{1}）。不產生新備份。" -f $selection.Count,(Format-PmBackupSize $selectedBytes)) -ForegroundColor Yellow
if((Read-Host "請輸入 $phrase 確認，其餘輸入取消") -cne $phrase){Write-Host '已取消。';return}
foreach($id in $selection){foreach($snapshot in $choices[$id-1].Items){Assert-PmSameSnapshot $snapshot}}
$successful=0;$failed=0
foreach($id in $selection){
 $choice=$choices[$id-1]
 if(!$PSCmdlet.ShouldProcess(($choice.Items.Path -join ' + '),'永久刪除已選取的 Pixel Manager 備份')){continue}
 try{
  foreach($snapshot in $choice.Items){Assert-PmSameSnapshot $snapshot}
  foreach($snapshot in $choice.Items){Clear-PmCheckedBackup $snapshot}
  $successful++
  Write-Host "已清除 [$id]  $($choice.Title)" -ForegroundColor Green
 }catch{
  $failed++
  Write-Warning "[$id] 未完成，部分檔案可能已移除。$($_.Exception.Message)"
 }
}
Write-Host "已清除 $successful 組，未完成 $failed 組。請再執行一次唯讀掃描核對。"
if($failed){throw '部分項目未完成。請先核對上方訊息。'}
