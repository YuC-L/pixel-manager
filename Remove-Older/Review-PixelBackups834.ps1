#requires -Version 5.1
<#
.SYNOPSIS
  核對 Pixel Manager 同版備份。-Version847 只處理 8.4.7，-Version846 只處理 8.4.6，-Version845 只處理 8.4.5，-Version844 只處理 8.4.4，-Version843 只處理 8.4.3，-Version842 只處理 8.4.2，-Version841 只處理 8.4.1，-Version84 只處理 8.4.0，未指定版本時只處理 8.3.4。預設只顯示預覽。
.DESCRIPTION
  先關閉經理。每組必須有原版模組和同一時間代碼的設定備份。
  -ModuleRoot 指定安裝時的 Modules 完整路徑，省略則檢查使用者的標準位置。
  -Retention KeepLatest 保留每個目錄最新的完整一組。ClearAll 包含最新一組。
  不指定 -Retention 時可手動選編號，使用 -IncludeLatest 才會列入最新一組。
  只有加上 -Purge 並輸入指定確認文字才會刪除。Enter 取消，-WhatIf 僅預覽。
  永久刪除不經資源回收筒，操作中斷時部分檔案可能已移除。
#>
[CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact='Medium')]
param(
 [switch]$Purge,
 [switch]$IncludeLatest,
 [switch]$Version84,
 [switch]$Version841,
 [switch]$Version842,
 [switch]$Version843,
 [switch]$Version844,
 [switch]$Version845,
 [switch]$Version846,
 [switch]$Version847,
 [string]$ModuleRoot,
 [ValidateSet('Manual','KeepLatest','ClearAll')][string]$Retention='Manual'
)
if(@($Version84,$Version841,$Version842,$Version843,$Version844,$Version845,$Version846,$Version847 | Where-Object {$_}).Count -gt 1){throw '每次只能選取一個版本。'}
if($IncludeLatest -and $Retention -ne 'Manual'){throw '-IncludeLatest 僅供手動選取時使用。'}
$protectNewest=($Retention -eq 'KeepLatest' -or ($Retention -eq 'Manual' -and !$IncludeLatest))
$ErrorActionPreference='Stop'
if($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage'){throw '目前的 PowerShell 環境不支援此工具。'}
$utf8=[Text.UTF8Encoding]::new($false,$true)
$choices=[Collections.Generic.List[object]]::new()
$build847=@{
 'b62ddc6c5e6eb39f420dede159a75d7d07182d96c76d24879fb0d493c77b798d'='Codex'
 'd5210619812d8cb3d3fc691895d60238a48efc65d7cd31f74112e34d2f0ebb7f'='Claude'
 '227c90af5f69026cb9dab1b09e5600a00c10752056b3870eae449d88e3f2b980'='Both'
 '2c3962c58ce8c1bda9c64fbf906b1da06f7121cb26b939e04af74ab6040755c8'='Terminal'
}
$build846=@{
 '72a5e2619c6e8c1b81bc1529b4a4ee2df26da63174aa6066651b68a938fb159e'='Codex'
 '662d2dac1971d5d25df5e221b3f71384ff0ce284bcea85a36d9c128b9fdd93ec'='Claude'
 '3417db4129fa9b5993b8f693c44f64801da7582f7b25c75ad76a4bdf12f273ba'='Both'
 '8d9cb705d2088f53a91789579d91775b93ff41267ba0b18ac86edbadd41f5cd8'='Terminal'
}
$build845=@{
 '5a9dfee47075db76c8cc9c338e7f72a173e695975949d066a3c2a000d1a8f0d4'='Codex'
 'e69bdefe7009af5a05a2603e52d6bd5c19fbc365a5660f91569ebd9440053d7c'='Claude'
 'c1c1fb9bc8e2431ac9176e0a245d021bbbb2a18f886fd9a1d628494dfaec87c7'='Both'
 'c611358728066fa419ba6d62843698fafa3a9ed77be717ae2fd2434232fa1992'='Terminal'
}
$build844=@{
 'f7b13a6545d00d98b7ef901ece80bf6152b0c581eb85c1eece18c7c3318ca9ad'='Codex'
 'da87cb8a35245eaf34fba3faa3ef95b79b7dce07c3bd0701216cec6b76748ff5'='Claude'
 '12449e9b503e650757babbd828e3339905fd1422f2eb169908278a47c12ae722'='Both'
 '9f366faf493bee65e33ed39529e4e5963c9bc0f125b8e525ff0892f292e1e8b7'='Terminal'
}
$build843=@{
 'eac1fca5f03244777c166e2ba151b9ee30d1eca332442f224cec40292caf53cc'='Codex'
 '4fd406bf94b01b97d1f4f0765b797d482638d6b3dd79c36d82341e83ee6553b8'='Claude'
 '8da0c6bb0b510049a6d529cb84196f33c6db7072fbd7d2107bb65ebfb9d1bfa7'='Both'
 '2b1fc0b5eb8f79887bf50321e5d03ceb9072d9562397e47918c1d74f7ef59802'='Terminal'
}
$build842=@{
 '7529cfd1fd91b9421461e543d4cacd17f705e062ecc9c313cb150a25dbf858bc'='Codex'
 'fd564bd452dc6a85d2470fcba67ec1ce50806307f793a3d721d3d43c8365bb1f'='Claude'
 'e8bca14d4349574b929b3c8e37e44d3fc864e550628400ba9bdfc0106d903cbb'='Both'
 'ad0c5c2744faedcba8c2538aaa9978159d8d8d88d9d9eb90fbd6a2fc0091e9f7'='Terminal'
}
$build841=@{
 '6f64f0ac484fc6c92f2f81d83740846cc13ff33a4e4fd3206ab6a83682b3a1c7'='Codex'
 'c513f0b63e0591829789a8cf3e508350fe8f7949b4849cb315b5026295904288'='Claude'
 'e183b8d987ccd692bb646ab40d5b536e024c47e68714520c1c1f7570d4892aee'='Both'
 '748f560525c04648fc6580d13a4a846566fa24544584a7ebfb7eb8e32bff9f49'='Terminal'
}
$build84=@{
 '83559585ad4bea1f5785dfcda979a0572d4ff382a869e0e3894b4e7ea341d70a'='Codex'
 'b9ec3f3ae3e46b9f78c27ee00afdced53d53a83c1ffc933dcf208ff0af96df7d'='Claude'
 'e7eb602d0dd435fb5d11e26591ad27a2d6dd7974dd5631de0cb6dfe2c2c2b4a9'='Both'
 'b2cbf0b2cee873e7946ef9d02750bd08c8b5eed48bd92aa093970e05705833e1'='Terminal'
 '294fafea6af5f4eb355786af97a03de0bfce769cd2032be52268631d0f75af5f'='Codex'
 '323a1c0df33990872e38b38e713dde89b10a61bdc85d5e4fc4b67b6f618299f8'='Claude'
 'fe448a6fc696345933517be6a81351666f517cd63f7bedce86f73de85360a6c1'='Both'
 '4165258b0e3ab9abf3cac2714d992887dc3c6ccfdbc551c7abb7b7ce1c128223'='Terminal'
 '23a0df221619c0bb016c18d35e623b0b0b25a8faa5990b8f3067b2f263b97a55'='Codex'
 '424af428aaa36806cfa1f0268fec26214ea47706121648ab896d700ddb05aef6'='Claude'
 '3609f0cda33ecdaf86f96125f21a9119b3d9260368180cb385cb253c67e45f28'='Both'
 'cd5f325b3db6deed33066ad44b680b738e795b0b1c6a2b21e62cf78bdd257d25'='Terminal'
}
$catalog=@{
 'c950a61a9b47d2e0af262de8a57b70282c2daef89b98a5ba37e95d6e89ba9209'='Codex'
 '8fe10aac3599b8ff602c1124aa1ed26e96098a22253d2534d698a8a4e22c30a9'='Claude'
 '797b4e6eda36b8a7298b3b2bd17de244ae5d27029de5d5182d928ccea4bf9b56'='Both'
 '07cc28b1a553ea354be1619c13a49b55359b0f1ec9283c64e422221b376f276c'='Terminal'
 'ced0d07f8c84944cb38f126cbd41f40514481a19026192cf75a6ad70880443e2'='Codex'
 'c7ee45624de5d9876fa59e10956091cfb3c4ebf4c90101ee03398e4bd5ddfa73'='Claude'
 '8627c35da0f2f26df44f22cb48113e627fb55263499d642fc32d888561c40295'='Both'
 'e1c99d07b36bae0eaf51590f58174e7e4c0494f40bb357af74e68734b8d62745'='Terminal'
 '02e6a36f10c2cf0e450c6e4b4976f8944b10feca53f748e1bc537c6e56ac0df3'='Codex'
 '07996b7a342f2583db72135bbe82f1e65468dc16f61d6eeb92d97b4190b8bc97'='Both'
 '2832e3191ae7753bf471f863b86a265afe1fdd0f084ebec385c6c7825eff85a5'='Both'
 '2a3c87d1345ac92dd20abf3627e12fc410254084361d27f1ba145882cbcb7003'='Both'
 '2fabcd3943e7a224e2bc4e13aa0ae332a548ddf9a45fdd2f037fb92ad4ff08a5'='Both'
 '4468cdd492488c7aaea4d7e5dd4e7ca663cf85c7e0a8b29945873057607800ab'='Codex'
 '570a130006d53557e60cc19188e00882202edbec7bb0deec97c5c854b382fcb7'='Terminal'
 '656f5750b37bd5b17431aa282417810401d5007445d2d01f3bcf32b18a2fa4e1'='Claude'
 '6673df528ac5d1ae75fc0d4d56a03f87c5e4609fddf7acd0b4d7ffb9893dc9ed'='Codex'
 '6dcb75c0823a3af01f0f9a37a1292ee50f6bf57accd351f06655b8997ac83ce9'='Claude'
 '7d0e2b300de4875214c9f18804431881d7df8b78de78e1e461731d1528c61925'='Claude'
 '82cf4a40ac617db8999cc81a794a6f2050284d4904e3b6c74800fa65449ce771'='Codex'
 '91f210cb693cd504fd9dba93514decb5302feffc3b0f7658fb121ef6e79ea307'='Both'
 '931d2603c2e368a5e755dadd3e95d6742a82552843cb87b10ca9322d62c1c03f'='Both'
 '98657dad3750bf0c084c5ed4e83d2d884e4441a8b63c07115ebfa09c016e3a26'='Claude'
 'a5815e52198da94652ba21e28e65a6a21f31729ae3c8b121c83d4d9a661a9d10'='Codex'
 'af12887085f4cb1de4444552bcf470c42f9b04ad750679527d6e45b044c69f3e'='Claude'
 'b50e239fa962be3415807aa918948acb05ec796c16ca7cd77f1e65facee0dcd6'='Codex'
 'e2d73aa6ffcd7845d0448b5ce91e6f7c7d6fa90bfcd8708ce1f92698ed7c6f24'='Terminal'
 'fc27a665dda024fa665dadf6a07dc490829f2c323f112c528b72660ae40fa32a'='Claude'
}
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
function Get-Pm834Layout($Snap,[switch]$Active){
 if($Snap.Single -or !$Snap.Hash.ContainsKey('PixelManager81.psd1')){throw '缺少 Pixel Manager 模組'}
 [string[]]$names=@($Snap.Hash.Keys)
 [Array]::Sort($names,[StringComparer]::Ordinal)
 $lines=foreach($k in $names){"$k=$($Snap.Hash[$k])"}
 $sig=Get-BytesHash $utf8.GetBytes(($lines -join "`n"))
 if($build847.ContainsKey($sig)){$version='8.4.7';$layout=$build847[$sig]}
 elseif($build846.ContainsKey($sig)){$version='8.4.6';$layout=$build846[$sig]}
 elseif($build845.ContainsKey($sig)){$version='8.4.5';$layout=$build845[$sig]}
 elseif($build844.ContainsKey($sig)){$version='8.4.4';$layout=$build844[$sig]}
 elseif($build843.ContainsKey($sig)){$version='8.4.3';$layout=$build843[$sig]}
 elseif($build842.ContainsKey($sig)){$version='8.4.2';$layout=$build842[$sig]}
 elseif($build841.ContainsKey($sig)){$version='8.4.1';$layout=$build841[$sig]}
 elseif($build84.ContainsKey($sig)){$version='8.4.0';$layout=$build84[$sig]}
 elseif($catalog.ContainsKey($sig)){$version='8.3.4';$layout=$catalog[$sig]}
 else{throw '備份不符合已知的模組內容'}
 if(!$Active -and $version -ne $edition84){throw '非選取的版本，保留備份'}
 foreach($d in $Snap.Dirs){
  if($d -ceq $Snap.Path){continue}
  $head=$d.Substring($Snap.Path.Length+1).Replace('\','/')+'/'
  $ok=$false
  foreach($k in $names){if($k.StartsWith($head,[StringComparison]::Ordinal)){$ok=$true;break}}
  if(!$ok){throw '有額外空資料夾'}
 }
 return $layout
}
function Assert-Pm834Config($Snap,[string]$Layout){
 if(!$Snap.Single -or $Snap.Size -gt 32KB){throw '設定檔大小或類型異常'}
 $cfg=Read-PmBackupJson $Snap '.'
 if(!$cfg -or $cfg -is [array] -or $cfg.version -cne '8.1' -or $cfg.root -isnot [string] -or ![IO.Path]::IsPathRooted($cfg.root) -or $cfg.theme -isnot [bool] -or $cfg.terminalOnly -isnot [bool]){throw '設定內容格式不符'}
 $fields=@($cfg.PSObject.Properties.Name)
 # Auto-updates preserve legacy six-field settings. 8.4.1 and later can include agy.exe.
 $cli=@{codex='codex.exe';claude='claude.exe'}
 if($edition84 -in '8.4.1','8.4.2','8.4.3','8.4.4','8.4.5','8.4.6','8.4.7' -and $fields -ccontains 'antigravity'){$cli.antigravity='agy.exe'}
 $allowed=@('root','version','theme','terminalOnly')+@($cli.Keys)
 if($fields.Count -ne $allowed.Count -or @($fields|Where-Object {$_ -cnotin $allowed}).Count -ne 0){throw '設定欄位不同'}
 foreach($field in $cli.Keys){
  $v=$cfg.$field
  if($v -isnot [string] -or ($v -and (![IO.Path]::IsPathRooted($v) -or [IO.Path]::GetFileName($v) -ine $cli[$field] -or $v -match '^[\\/]{2}' -or ($env:OS -eq 'Windows_NT' -and $v -notmatch '^[a-z]:[\\/]')))){throw 'CLI 設定格式不符'}
 }
 if(!$cfg.claude -and !$cfg.codex -and !$cfg.antigravity){throw '無法辨識所安裝平台'}
 $shared=$cfg.claude -or $cfg.antigravity
 $expected=if($cfg.terminalOnly){'Terminal'}elseif($cfg.codex -and $shared){'Both'}elseif($cfg.codex){'Codex'}else{'Claude'}
 if($Layout -ne $expected){throw '設定平台與模組備份不符'}
 $label=(@('Codex','Claude','Antigravity')|Where-Object {$cfg.$_}) -join ' + '
 if($cfg.terminalOnly){$label+=' (Terminal)'}
 return $label
}
function Assert-Pm834NotInUse([string]$Folder){
 $head=$Folder+[IO.Path]::DirectorySeparatorChar
 foreach($m in @(Get-Module -All)){
  if($m.Path -and $m.Path.StartsWith($head,[StringComparison]::OrdinalIgnoreCase)){throw '此視窗正在使用該備份'}
 }
 if(([IO.Path]::GetFullPath($PWD.Path)+[IO.Path]::DirectorySeparatorChar).StartsWith($head,[StringComparison]::OrdinalIgnoreCase)){throw '目前所在位置為備份資料夾'}
}
$docs=[Environment]::GetFolderPath('MyDocuments')
$localDir=[Environment]::GetFolderPath('LocalApplicationData')
if(!$localDir -or !$HOME){throw '找不到使用者資料夾'}
$cfgFolder=Join-Path $localDir 'PixelManager81'
$mainPath=Join-Path $cfgFolder 'config.json'
$homeDocs=Join-Path $HOME 'Documents'
$bases=@(@($docs,$homeDocs)|Where-Object {$_}|Select-Object -Unique)
$search=@(foreach($base in $bases){foreach($family in 'WindowsPowerShell','PowerShell'){Join-Path (Join-Path $base $family) 'Modules'}})
function Resolve-Pm834Root([string]$Dir){
 if(!$Dir -or ![IO.Path]::IsPathRooted($Dir) -or $Dir.StartsWith('\\') -or ($env:OS -eq 'Windows_NT' -and $Dir -notmatch '^[a-z]:[\\/]')){throw '請指定安裝時使用的本機 Modules 完整路徑。'}
 $abs=[IO.Path]::GetFullPath($Dir)
 if($abs -eq [IO.Path]::GetPathRoot($abs)){throw '不得使用磁碟根目錄。'}
 return $abs.TrimEnd([char[]]@([IO.Path]::DirectorySeparatorChar,[IO.Path]::AltDirectorySeparatorChar))
}
$onlyRoot=$null
if($PSBoundParameters.ContainsKey('ModuleRoot')){
 $onlyRoot=Resolve-Pm834Root $ModuleRoot
 if(!(Test-ClearPath $onlyRoot)){throw '安裝根目錄含連結，已停止清理。'}
 $search=@($onlyRoot)+$search
}
# Other standard roots are inspected for duplicate time codes only.
$rootKeys=@{}
$roots=@(foreach($dir in $search){
 if($dir.StartsWith('\\')){continue}
 $absolute=Resolve-Pm834Root $dir
 if(!$rootKeys.ContainsKey($absolute)){$rootKeys[$absolute]=$true;$absolute}
})
if(!(Test-ClearPath $cfgFolder)){throw '設定檔目錄含連結，已停止清理。'}

function Get-Pm834Groups {
 foreach($r in $roots){
  if(![IO.Directory]::Exists($r) -or !(Test-ClearPath $r)){continue}
  foreach($p in @([IO.Directory]::GetDirectories($r,'PM81-backup-*'))){
   $leaf=[IO.Path]::GetFileName($p)
   if($leaf -cnotmatch '^PM81-backup-([0-9]{8}-[0-9]{6}-[0-9]{4})\z'){continue}
   $tag=$Matches[1]
   $date=[datetime]::MinValue
   if(![datetime]::TryParseExact($tag,'yyyyMMdd-HHmmss-ffff',[Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None,[ref]$date)){continue}
   [pscustomobject]@{Tag=$tag;Root=$r;Folder=$p;Cfg=(Join-Path $cfgFolder "config.json.$tag.bak")}
  }
 }
}
function Assert-Pm834Pair($entry,$groups){
 $one=@($groups|Where-Object {$_.Tag -eq $entry.Tag})
 if($one.Count -ne 1 -or $one[0].Folder -cne $entry.Items[0].Path -or $one[0].Cfg -cne $entry.Items[1].Path){throw '備份配對已變動'}
 if($onlyRoot -and $one[0].Root -ne $onlyRoot){throw '超出本次安裝範圍'}
 Assert-Pm834NotInUse $entry.Items[0].Path
 foreach($snap in $entry.Items){Assert-PmSameSnapshot $snap}
}
function Assert-Pm834Choice($entry){
 $groups=@(Get-Pm834Groups)
 $live=$liveByRoot[$entry.Root]
 if(!$live -or $live.Program.Path -cne (Join-Path $entry.Root 'PixelManager81') -or $live.Config.Path -cne $mainPath){throw '現用模組路徑不符'}
 Assert-PmSameSnapshot $live.Program
 Assert-PmSameSnapshot $live.Config
 if($protectNewest){
  $pinned=$latestByRoot[$entry.Root]
  if(!$pinned -or [string]::CompareOrdinal($pinned.Tag,$entry.Tag) -le 0){throw '需保留最新一組，已停止清理'}
  Assert-Pm834Pair $pinned $groups
 }
 Assert-Pm834Pair $entry $groups
}
$edition84=if($Version847){'8.4.7'}elseif($Version846){'8.4.6'}elseif($Version845){'8.4.5'}elseif($Version844){'8.4.4'}elseif($Version843){'8.4.3'}elseif($Version842){'8.4.2'}elseif($Version841){'8.4.1'}elseif($Version84){'8.4.0'}else{'8.3.4'}
Write-Host "Pixel Manager $edition84　｜　同版備份清理" -ForegroundColor Cyan
if($onlyRoot){Write-Host "本次模組目錄　$onlyRoot"}
Write-Host '每一組都包含原模組和同批設定備份。現用程式、現用設定、專案、工單和對話會保留。'
if($protectNewest){Write-Host '將保留最新一組通過核對的同版備份。' -ForegroundColor Green}
else{Write-Host '範圍包含最新一組。若全部刪除，將無法使用這些備份還原。' -ForegroundColor Yellow}
$all=@(Get-Pm834Groups)
$inScope=@($all|Where-Object {!$onlyRoot -or $_.Root -eq $onlyRoot}|Sort-Object Tag)
$valid=[Collections.Generic.List[object]]::new()
$liveByRoot=@{}
$latestByRoot=@{}
foreach($item in $inScope){
 try{
  if(@($all|Where-Object {$_.Tag -eq $item.Tag}).Count -ne 1){throw '多個模組使用相同時間代碼'}
  if(!$liveByRoot.ContainsKey($item.Root)){
   $rootActive=Join-Path $item.Root 'PixelManager81'
   if(![IO.Directory]::Exists($rootActive) -or ![IO.File]::Exists($mainPath)){throw '缺少現用模組或設定'}
   $current=Get-PmBackupSnapshot $rootActive
   $currentConfig=Get-PmBackupSnapshot $mainPath
   $null=Get-Pm834Layout $current -Active
   if(!$currentConfig.Single -or $currentConfig.Size -gt 32KB){throw '無法核對現用設定'}
   $live=Read-PmBackupJson $currentConfig '.'
   if(!$live.root -or $live.version -ne '8.1' -or (!$live.codex -and !$live.claude -and !$live.antigravity)){throw '現用設定不符'}
   $liveByRoot[$item.Root]=@{Program=$current;Config=$currentConfig}
  }
  if(![IO.File]::Exists($item.Cfg)){throw '未找到同批設定備份'}
  Assert-Pm834NotInUse $item.Folder
  $program=Get-PmBackupSnapshot $item.Folder
  $layout=Get-Pm834Layout $program
  $cfg=Get-PmBackupSnapshot $item.Cfg
  $platformLabel=Assert-Pm834Config $cfg $layout
  $entry=@{Title="$edition84　$platformLabel　$($item.Tag)";Tag=$item.Tag;Root=$item.Root;Items=@($program,$cfg);Size=($program.Size+$cfg.Size)}
  $valid.Add($entry)
  $prev=$latestByRoot[$item.Root]
  if(!$prev -or [string]::CompareOrdinal($entry.Tag,$prev.Tag) -gt 0){$latestByRoot[$item.Root]=$entry}
 }catch{Write-Host "略過並保留　$($item.Folder)　$($_.Exception.Message)" -ForegroundColor Yellow}
}
if($protectNewest){
 foreach($keep in $latestByRoot.Values){
  Write-Host ("保留最新一組　{0}　{1}" -f $keep.Title,(Format-PmBackupSize $keep.Size)) -ForegroundColor Green
  foreach($part in $keep.Items){Write-Host "    $($part.Path)"}
 }
}
[long]$total=0
foreach($entry in $valid){
 if($latestByRoot[$entry.Root].Tag -eq $entry.Tag){
  if($protectNewest){continue}
  $entry.Title+='（最新一組）'
 }
 $choices.Add($entry)
 $total+=$entry.Size
}
Write-Host "找到 $($inScope.Count) 組備份目錄，通過核對 $($valid.Count) 組。"
if(!$choices.Count){Write-Host '沒有要刪除的同版備份。未刪除任何檔案。';return}
if($Retention -eq 'Manual'){Write-Host "可選 $($choices.Count) 組。"}
else{Write-Host ("預計永久刪除 {0} 組，共 {1}。" -f $choices.Count,(Format-PmBackupSize $total)) -ForegroundColor Yellow}
for($n=1;$n -le $choices.Count;$n++){Show-PmBackupItem $n}
if(!$Purge -or $WhatIfPreference){Write-Host '唯讀檢查完成。未刪除任何檔案。';return}
Write-Host '永久刪除不經資源回收筒。請先關閉經理，核對上方路徑及組數。' -ForegroundColor Yellow
if($Retention -eq 'Manual'){
 $answer=([string](Read-Host '請輸入要移除的編號，如 1,2。直接按 Enter 取消')).Trim()
 if($answer -notmatch '^[1-9][0-9]{0,3}(\s*[,，]\s*[1-9][0-9]{0,3})*$'){Write-Host '已取消。';return}
 $selection=@($answer -split '[,，]'|ForEach-Object {[int]$_.Trim()}|Sort-Object -Unique)
 foreach($no in $selection){
  if($no -lt 1 -or $no -gt $choices.Count){Write-Host '編號不在清單內，已取消。';return}
  Show-PmBackupItem $no
 }
}else{$selection=@(1..$choices.Count)}
$phrase="DELETE $($selection.Count)"
if((Read-Host "請輸入 $phrase 確認永久刪除，按 Enter 取消") -cne $phrase){Write-Host '已取消清理。所有備份均保留。';return}
# Recheck all proposed pairs and the protected pair before changing anything.
foreach($no in $selection){Assert-Pm834Choice $choices[$no-1]}
$completed=0
foreach($no in $selection){
 $choice=$choices[$no-1]
 if(!$PSCmdlet.ShouldProcess(($choice.Items.Path -join ' + '),'永久刪除已確認的同版備份')){continue}
 try{
  Assert-Pm834Choice $choice
  foreach($s in $choice.Items){Assert-PmSameSnapshot $s;Clear-PmCheckedBackup $s}
  $completed++
  Write-Host "已清除　$($choice.Tag)" -ForegroundColor Green
 }catch{throw "清理停止。已完成 $completed 組，目前這一組也可能已移除部分檔案。$($_.Exception.Message)"}
}
Write-Host "同版備份清理完成。已清除 $completed 組。"

