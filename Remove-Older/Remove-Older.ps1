#requires -Version 5.1
<#
.SYNOPSIS
Lists older Pixel Manager programs and shortcuts for the current user.
.DESCRIPTION
Default is a read-only scan. -Remove and -Restore both require interactive confirmation.
Do not dot-source this file. See README.txt for the exact scope.
#>
[CmdletBinding(DefaultParameterSetName='Scan')]
param(
 [Parameter(ParameterSetName='Remove',Mandatory=$true)][switch]$Remove,
 [Parameter(ParameterSetName='Restore',Mandatory=$true)][switch]$Restore,
 [switch]$IncludeBackups,
 [string]$ModuleRoot,
 [switch]$PassThru
)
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

# Only the exact legacy bin entry explicitly managed by the 8.0 installer is eligible.
function Get-BinPathChange([string]$Dir,[string]$Archive,[bool]$IsRestore){
 if($env:OS -ne 'Windows_NT'){return}
 $settings=Join-Path ([IO.Path]::GetDirectoryName($Dir)) 'settings.json'
 $pathInfo=Join-Path $Archive 'user-path.json'
 if($IsRestore){
  if(![IO.File]::Exists($pathInfo)){return}
  if(!(Test-ClearPath $pathInfo)){throw 'PATH 備份路徑異常'}
  $saved=ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($pathInfo))
 }else{
  if(![IO.File]::Exists($settings) -or !(Test-ClearPath $settings)){return}
  $flag=(ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($settings))).path
  if($flag -isnot [bool] -or !$flag){return}
 }
 $reg=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment',$false)
 if(!$reg){return}
 try{
  $old=$reg.GetValue('Path',$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
  if($old -isnot [string]){return}
  $type=$reg.GetValueKind('Path')
  if($type.ToString() -notin 'String','ExpandString'){return}
 }finally{$reg.Dispose()}
 $parts=[Collections.Generic.List[string]]::new()
 foreach($segment in $old.Split([char]';')){$parts.Add($segment)}
 $loc=@(for($i=0;$i -lt $parts.Count;$i++){if($parts[$i] -eq $Dir){$i}})
 if($IsRestore){
  if($loc.Count){return}
  if($saved.after -ne (Get-BytesHash $utf8.GetBytes($old)) -or [int]$saved.index -lt 0 -or [int]$saved.index -gt $parts.Count){
   Write-Warning 'PATH 在停用後已被修改。將只還原程式，保留現行 PATH。';return
  }
  if($old -eq '' -and $saved.alone -eq $true){$parts.Clear()}
  $parts.Insert([int]$saved.index,$Dir)
  $new=$parts -join ';'
 }else{
  if($loc.Count -ne 1){return}
  $parts.RemoveAt($loc[0]);$new=$parts -join ';'
  $saved=@{index=$loc[0];after=(Get-BytesHash $utf8.GetBytes($new));alone=($parts.Count -eq 0)}
 }
 return @{Prev=$old;Next=$new;Kind=$type;Data=$saved}
}
function Set-BinPathChange($Change,[string]$Archive,[bool]$IsRestore){
 if(!$Change){return}
 if(!$IsRestore){[IO.File]::WriteAllText((Join-Path $Archive 'user-path.json'),($Change.Data|ConvertTo-Json),$utf8)}
 $reg=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment',$true)
 if(!$reg){throw '無法儲存使用者 PATH'}
 try{
  if($Change.Prev -cne $reg.GetValue('Path',$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) -or $Change.Kind -ne $reg.GetValueKind('Path')){throw 'PATH 已變動'}
  $reg.SetValue('Path',$Change.Next,$Change.Kind)
 }finally{$reg.Dispose()}
}
function Get-ActionPlan([string]$Dir,[string]$Name,[string]$Kind,[string]$Archive){
 $original=Join-Path $Dir $Name
 $backup=Join-Path $Archive 'payload'
 if(!(Test-ClearPath $Dir) -or !(Test-ClearPath $Archive) -or !(Test-ClearPath $original)){throw '路徑包含連結或非本機位置'}
 if(!$Restore -and (Test-Path -LiteralPath $Archive)){throw '備份位置已存在'}
 $item=if($Restore){$backup}else{$original}
 if($Kind -eq 'Profile'){
  if($Name -notin $profileNames){throw '不支援此設定檔'}
  $info=Get-ProfilePlan $item
  if(!$info){return}
  if($Restore){
   $state=Join-Path $Archive 'profile.sha256'
   if(!(Test-ClearPath $state) -or ![IO.File]::Exists($state) -or [IO.File]::ReadAllText($state) -cne $info.Fingerprint){throw '備份設定檔已異動'}
   if(![IO.File]::Exists($original) -or (Get-BytesHash ([IO.File]::ReadAllBytes($original))) -cne $info.Post){throw '現有設定檔已變更，不能覆寫'}
  }
 }else{
  if($Restore -and (Test-Path -LiteralPath $original)){throw '目前已有相同位置的安裝，不會覆寫'}
  $info=Get-ProgramInfo $item $Name $Kind
 }
 $info.PathChange=$null
 if($Kind -eq 'Bin'){
  $info.PathChange=Get-BinPathChange $original $Archive ([bool]$Restore)
  if($info.PathChange){$info.Title+='，含個人 PATH 中的 8.0 bin 項目'}
 }
 $info.Original=$original;$info.Dir=$Dir;$info.Archive=$Archive;$info.Backup=$backup
 $info.Name=$Name;$info.Kind=$Kind
 return $info
}
function Add-Site([string]$Dir,[string]$Kind){
 if(!$Dir -or ![IO.Directory]::Exists($Dir)){return}
 $Dir=[IO.Path]::GetFullPath($Dir)
 $id=$Kind+'|'+$Dir
 if($seen.ContainsKey($id)){return}
 $seen[$id]=$true
 if(!(Test-ClearPath $Dir)){Write-Warning "略過重新導向或連結 $Dir";return}
 $names=@()
 switch($Kind){
  'Profile' {$names=$profileNames}
  'Bin' {$names=@('bin')}
  'Module' {$names=@('PixelManager81')}
 }
 $tag='PM-retired-'
 $pairs=@()
 if($Restore){
  foreach($entry in [IO.Directory]::GetDirectories($Dir,'PM-retired-*')){
   $leaf=[IO.Path]::GetFileName($entry)
   if($leaf -notmatch '^PM-retired-\d{8}-\d{6}-[0-9a-f]{8}-(.+)$'){continue}
   $n=$Matches[1]
   if($n -notin $names -and !($Kind -in 'Codex','Claude' -and $n -match '^build-[0-9a-f]{12}(-[0-9a-f]{8})?$') -and !($Kind -eq 'Module' -and $n -match '^PM81-backup-\d{8}-\d{6}-\d{4}$')){continue}
   if(![IO.File]::Exists((Join-Path $entry 'payload')) -and ![IO.Directory]::Exists((Join-Path $entry 'payload'))){continue}
   $pairs+=@{N=$n;A=$entry}
  }
 }else{
  if($Kind -in 'Codex','Claude'){
   $names=@(foreach($d in [IO.Directory]::GetDirectories($Dir,'build-*')){[IO.Path]::GetFileName($d)})
  }
  if($Kind -eq 'Module' -and $IncludeBackups){
   foreach($d in [IO.Directory]::GetDirectories($Dir,'PM81-backup-*')){$names+=[IO.Path]::GetFileName($d)}
  }
  foreach($n in $names){
   if(Test-Path -LiteralPath (Join-Path $Dir $n)){$pairs+=@{N=$n;A=(Join-Path $Dir "$tag$stamp-$n")}}
  }
 }
 foreach($pair in $pairs){
  $n=$pair.N
  try{
   $plan=Get-ActionPlan $Dir $n $Kind $pair.A
   if($plan){$choices.Add($plan)}
  }catch{Write-Host "  保留  $(Join-Path $Dir $n)  ($($_.Exception.Message))" -ForegroundColor DarkYellow}
 }
}
function Invoke-SelectedPlan($Plan){
 $p=Get-ActionPlan $Plan.Dir $Plan.Name $Plan.Kind $Plan.Archive
 if(!$p -or $p.Title -cne $Plan.Title -or $p.Fingerprint -ne $Plan.Fingerprint -or $p.Post -ne $Plan.Post -or $p.PathChange.Prev -cne $Plan.PathChange.Prev){throw '掃描後內容已變動，請重新檢查'}
 if(!$Restore){
  if($p.Kind -eq 'Module' -and (Get-Module -Name PixelManager81|Where-Object {$_.ModuleBase -eq $p.Original})){throw '這個模組正在使用中。另開沒有載入它的新 PowerShell 再處理'}
  if($p.Kind -eq 'Bin' -and $env:OS -eq 'Windows_NT'){
   foreach($proc in (Get-Process -Name cx8,ccx8,PixelManager,PixelEngine -ErrorAction SilentlyContinue)){
    if($proc.Path -and [IO.Path]::GetDirectoryName($proc.Path) -eq $p.Original){throw '請先結束使用中的 Pixel Manager 8.0'}
   }
  }
  if([IO.Directory]::Exists($p.Archive)){throw '備份已存在'}
  [void][IO.Directory]::CreateDirectory($p.Archive)
  if(!(Test-ClearPath $p.Archive)){throw '不安全的備份路徑'}
 }
 if($p.Kind -eq 'Profile'){
  if($Restore){
   $stored=[IO.File]::ReadAllBytes($p.Backup)
   if((Get-BytesHash $stored) -cne $p.Fingerprint){throw '備份內容變動'}
   $before=$p.Post;$after=$p.Fingerprint
   $secondary=Join-Path $p.Archive ("pre-restore-"+$stamp+".bak")
  }else{
   $stored=$p.Next;$before=$p.Fingerprint;$after=$p.Post;$secondary=$p.Backup
   [IO.File]::WriteAllText((Join-Path $p.Archive 'profile.sha256'),$before,$utf8)
  }
  $temp=Join-Path $p.Archive ([guid]::NewGuid().ToString('N')+'.tmp')
  [IO.File]::WriteAllBytes($temp,$stored)
  if((Get-BytesHash ([IO.File]::ReadAllBytes($p.Original))) -cne $before -or (Get-BytesHash ([IO.File]::ReadAllBytes($temp))) -cne $after -or [IO.File]::Exists($secondary)){throw '設定檔已變更，保留原檔'}
  [IO.File]::Replace($temp,$p.Original,$secondary)
  if((Get-BytesHash ([IO.File]::ReadAllBytes($secondary))) -cne $before){
   if((Get-BytesHash ([IO.File]::ReadAllBytes($p.Original))) -ceq $after){[IO.File]::Replace($secondary,$p.Original,$temp)}
   throw '偵測到同時寫入，請檢查備份'
  }
 }else{
  if($Restore){$from=$p.Backup;$to=$p.Original}else{$from=$p.Original;$to=$p.Backup}
  if((Test-Path -LiteralPath $to) -or !(Test-ClearPath $from)){throw '原位置或目的地變動'}
  [IO.Directory]::Move($from,$to)
  try{Set-BinPathChange $p.PathChange $p.Archive ([bool]$Restore)}
  catch{[IO.Directory]::Move($to,$from);throw}
 }
 Write-Host "  完成  $($p.Original)" -ForegroundColor Green
 if(!$Restore){Write-Host "  備份  $($p.Archive)"}
}

Write-Host 'Pixel Manager 8.4.6  /  舊版本管理' -ForegroundColor Cyan
if($Restore){Write-Host '僅列出本工具建立且可以安全還原的備份。'}else{
 Write-Host '保留 8.3.4 及之後的版本、登入、對話、工單、設定與專案。'
 Write-Host '舊程式將移入同層的 PM-retired 備份。舊啟動區塊只處理完整且未修改的版本。'
}
foreach($r in ($roots|Select-Object -Unique)){Add-Site $r 'Module'}
foreach($r in $families){Add-Site $r 'Profile'}
if($local){Add-Site (Join-Path $local 'PixelManager8') 'Bin'}
if($HOME){
 Add-Site (Join-Path $HOME '.pixel-manager7') 'Codex'
 Add-Site (Join-Path $HOME '.pixel-claude') 'Claude'
}
if(!$choices.Count){Write-Host '沒有其他需要移除或還原的項目。';if($PassThru){return 'None'};return}
for($j=0;$j -lt $choices.Count;$j++){
 $plan=$choices[$j]
 Write-Host ("[{0}] {1}" -f ($j+1),$plan.Title) -ForegroundColor Cyan
 Write-Host "    $($plan.Original)"
 if($Restore){Write-Host "    來自 $($plan.Archive)"}
}
if(!$Remove -and !$Restore){Write-Host '唯讀掃描結束。需要移除時再執行 .\Remove-Older.ps1 -Remove。';if($PassThru){return 'Preview'};return}
$act=if($Restore){'還原'}else{'移除'}
$code=if($Restore){'RESTORE'}else{'REMOVE'}
Write-Host '請先結束相關的 Pixel Manager 視窗，確認沒有進行中的工單。'
if(!$Restore){Write-Host '若有第 7 版，請同時選取對應的舊啟動區塊及程式項目，避免留下失效的指令。'}
$answer=[string](Read-Host "選取要$act 的編號，例如 1,3 或 ALL 全選。Enter 取消")
if($answer.Trim() -eq 'ALL'){$ids=1..$choices.Count}
elseif($answer -match '^\s*\d{1,5}(\s*[,，]\s*\d{1,5})*\s*$'){$ids=@($answer -split '[,，]'|ForEach-Object {[int]$_.Trim()}|Sort-Object -Unique)}
else{Write-Host '已取消。';if($PassThru){return 'Cancelled'};return}
$targets=@{}
foreach($index in $ids){
 if($index -lt 1 -or $index -gt $choices.Count){Write-Warning '編號超出範圍，已取消。';if($PassThru){return 'Cancelled'};return}
 $one=$choices[$index-1]
 if($targets.ContainsKey($one.Original)){Write-Warning '不能同時還原同一路徑的兩份備份。已取消。';if($PassThru){return 'Cancelled'};return}
 $targets[$one.Original]=$true
 Write-Host "$act  $($one.Title)  $($one.Original)" -ForegroundColor Yellow
}
if((Read-Host "核對以上選取項目，輸入 $code 確認，其他輸入一律取消") -cne $code){Write-Host '已取消。';if($PassThru){return 'Cancelled'};return}
$failed=0
foreach($index in $ids){
 try{Invoke-SelectedPlan $choices[$index-1]}
 catch{$failed++;Write-Warning "未完成 $($choices[$index-1].Original)  $($_.Exception.Message)"}
}
Write-Host "完成 $($ids.Count-$failed) 項，未完成 $failed 項。請重開 PowerShell。"
if($failed){throw '部分項目未處理，請查看上方訊息。'}
if($PassThru){return 'Completed'}
