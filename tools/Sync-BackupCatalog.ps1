#requires -Version 5.1
# Maintainers only. Run on the reviewed 8.4.7 source before updating the top-level SHA256SUMS.txt.
# Reads the build tree only. Never scan an installed module or learn a signature from a backup.
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$modulePath=Join-Path $root 'PixelManager81.psd1'
$version=(Import-PowerShellDataFile -Path ([Management.Automation.WildcardPattern]::Escape($modulePath))).ModuleVersion
if($version -cne '8.4.7'){throw 'This catalog generator is specific to release 8.4.7.'}
$cleanup=Join-Path $root 'Remove-Older'
$review=Join-Path $cleanup 'Review-PixelBackups834.ps1'
$installer=Join-Path $root 'Install.ps1'
$catalog=[IO.File]::ReadAllText($review)
$install=[IO.File]::ReadAllText($installer)
$utf8=[Text.UTF8Encoding]::new($false)
$bom=[Text.UTF8Encoding]::new($true)
$manifestPath=Join-Path $root 'files.json'
$manifestHash=(Get-FileHash -LiteralPath $manifestPath -Algorithm SHA256).Hash.ToLowerInvariant()
if(!$install.Contains("if((Get-FileHash -LiteralPath `$manifest -Algorithm SHA256).Hash -ne '$manifestHash'){")){throw 'Update the installer manifest pin first.'}
$manifest=[IO.File]::ReadAllText($manifestPath) | ConvertFrom-Json
$files=@{}
foreach($item in $manifest.PSObject.Properties){
 $name=$item.Name
 if($name -notmatch '^(engine|ui)/(?!.*\.\.)[a-z0-9._/-]+\z|^PixelManager81\.ps(m1|d1)\z' -or $files.ContainsKey($name)){throw "Invalid path $name"}
 $file=Join-Path $root $name
 if((Get-Item -LiteralPath $file -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link $name"}
 $hash=(Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
 if($hash -cne $item.Value){throw "Update files.json first for $name."}
 $files[$name]=$hash
}
[string[]]$names=@($files.Keys)
[Array]::Sort($names,[StringComparer]::Ordinal)
# All seven platform selections map to four file layouts. Claude and Antigravity share UI files.
if(!$files.ContainsKey('engine/Antigravity.ps1')){throw 'Missing engine/Antigravity.ps1 in files.json.'}
$entries=@('$build847=@{')
$sha=[Security.Cryptography.SHA256]::Create()
try{
 foreach($layout in 'Codex','Claude','Both','Terminal'){
  # Mirror the file selection in Install.ps1 and the signature input in Get-Pm834Layout.
  $lines=foreach($name in $names){
   if($layout -eq 'Codex' -and $name -match '^ui/claude/'){continue}
   if($layout -eq 'Claude' -and $name -match '^ui/codex/'){continue}
   if($layout -eq 'Terminal' -and $name -match '^ui/|^engine/webview/|^engine/(Web|Terminal|View|Window|NativeConsole|ConsoleHost|ConsoleIO|VersionProbe)\.ps1\z'){continue}
   "$name=$($files[$name])"
  }
  if(!$lines -or !($lines -match '^PixelManager81\.psd1=')){throw "Missing manifest in $layout"}
  $digest=$sha.ComputeHash($utf8.GetBytes(($lines -join "`n")))
  $sig=[BitConverter]::ToString($digest).Replace('-','').ToLowerInvariant()
  if($entries -match $sig){throw "Duplicate layout $layout"}
  $entries+=" '$sig'='$layout'"
 }
}finally{$sha.Dispose()}
$entries+='}'
$block=[regex]::Matches($catalog,'(?ms)^\$build847=@\{\r?\n.*?^\}')
$pin=[regex]::Matches($install,"'Review-PixelBackups834\.ps1'='[0-9a-f]{64}'")
if($block.Count -ne 1 -or $pin.Count -ne 1){throw 'Check the catalog and installer structure.'}
$catalog=$catalog.Replace($block[0].Value,($entries -join "`r`n"))
[IO.File]::WriteAllText($review,$catalog,$bom)
$hash=(Get-FileHash -LiteralPath $review -Algorithm SHA256).Hash.ToLowerInvariant()
$install=$install.Replace($pin[0].Value,"'Review-PixelBackups834.ps1'='$hash'")
$checks=foreach($name in 'Clear-PixelBackups.ps1','Legacy.json','README.txt','Remove-Older.ps1','Review-PixelBackups834.ps1','移除與還原.txt'){
 $hash=(Get-FileHash -LiteralPath (Join-Path $cleanup $name) -Algorithm SHA256).Hash.ToLowerInvariant()
 if($name -notlike '*.txt' -and !$install.Contains("'$name'='$hash'")){throw "Review the static installer pin for $name."}
 "$hash  $name"
}
[IO.File]::WriteAllText((Join-Path $cleanup 'SHA256SUMS.txt'),(($checks -join "`r`n")+"`r`n"),$utf8)
[IO.File]::WriteAllText($installer,$install,$bom)
Write-Host 'Refreshed four 8.4.7 layouts, the cleanup checksum list and the installer cleanup pin.'
