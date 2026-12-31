#requires -Version 5.1
# First update files.json and the installer manifest pin, run Sync-BackupCatalog.ps1, then refresh SHA256SUMS.txt.
[CmdletBinding()]param([string]$OutputDirectory=(Join-Path (Split-Path $PSScriptRoot -Parent) 'dist'))
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root=Split-Path -Parent $PSScriptRoot
$version=(Import-PowerShellDataFile -Path ([Management.Automation.WildcardPattern]::Escape((Join-Path $root 'PixelManager81.psd1')))).ModuleVersion
if($version -notmatch '^\d+\.\d+\.\d+\z'){throw '模組版本無效。'}
$manifest=Join-Path $root 'files.json'
$installer=[IO.File]::ReadAllText((Join-Path $root 'Install.ps1'))
if(!$installer.Contains((Get-FileHash -LiteralPath $manifest).Hash.ToLowerInvariant())){throw '請更新 Install.ps1 的安裝清單校驗值。'}
$files=[ordered]@{}
foreach($line in [IO.File]::ReadAllLines((Join-Path $root 'SHA256SUMS.txt'))){
 if($line -cnotmatch '^([a-f0-9]{64})  ([^:\\]+)$'){throw '校驗表格式錯誤。'}
 $key=$Matches[2];$expected=$Matches[1]
 if($key.StartsWith('/') -or $key -match '(^|/)\.{1,2}(/|$)|(^|/)\.git(/|$)' -or $files.Contains($key)){throw "檔名不符 $key"}
 $file=Join-Path $root $key
 if(((Get-Item -LiteralPath $file -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -or (Get-FileHash -LiteralPath $file).Hash -ne $expected){throw "校驗失敗 $key"}
 $files[$key]=$file
}
$files['SHA256SUMS.txt']=Join-Path $root 'SHA256SUMS.txt'
foreach($pair in (ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($manifest))).PSObject.Properties){
 if(!$files.Contains($pair.Name) -or (Get-FileHash -LiteralPath $files[$pair.Name]).Hash -ne $pair.Value){throw "模組內容不符 $($pair.Name)"}
}
foreach($key in 'Install.ps1','files.json','Manual.zh-TW.md',"PixelManager-$version-Guide.html"){
 if(!$files.Contains($key)){throw "缺少 $key"}
}
[void][IO.Directory]::CreateDirectory($OutputDirectory)
$archive=Join-Path $OutputDirectory "PixelManager-$version-Full.zip"
$part="$archive.$([guid]::NewGuid().ToString('N')).tmp"
try{
 $zip=[IO.Compression.ZipFile]::Open($part,[IO.Compression.ZipArchiveMode]::Create)
 try{
  foreach($pair in $files.GetEnumerator()){
   [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$pair.Value,$pair.Key,[IO.Compression.CompressionLevel]::Optimal)
  }
 }finally{$zip.Dispose()}
 [IO.File]::Move($part,$archive)
}finally{[IO.File]::Delete($part)}
Get-FileHash -LiteralPath $archive -Algorithm SHA256 | Select-Object Path,Hash
