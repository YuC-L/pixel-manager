#requires -Version 5.1
# Offline. Uses synthetic files and release responses in a unique temporary folder.
param([string]$Base=(Split-Path $PSScriptRoot -Parent))
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$engine=Join-Path $Base 'engine'
foreach($unit in 'UpdateCore','UpdateInstall','UpdateBoard'){. (Join-Path $engine "$unit.ps1")}
$temp=Join-Path ([IO.Path]::GetTempPath()) ('pm84-'+[guid]::NewGuid().ToString('N'))
$script:pmData84=Join-Path $temp 'data'
$script:pmState84=Join-Path $pmData84 'updates'
$script:pmBase84=Join-Path $temp 'PixelManager81'
$script:cases=0
function Expect84($OK,$Case){if(!$OK){throw "Failed $Case"};$script:cases++}
function Reject84([scriptblock]$Code,$Case){
 $failed=$false
 try{& $Code|Out-Null}catch{$failed=$true}
 Expect84 $failed $Case
}
function Put84($Path,[string]$Value){
 [void][IO.Directory]::CreateDirectory((Split-Path $Path -Parent))
 [IO.File]::WriteAllText($Path,$Value,[Text.UTF8Encoding]::new($false))
}
function New-Sample84($Folder,$Build){
 Put84 (Join-Path $Folder 'PixelManager81.psd1') "@{ModuleVersion='$Build';RootModule='PixelManager81.psm1';GUID='d264ba4a-223c-49c9-97b4-58803cebfd19'}"
 foreach($unit in 'UpdateAgent','UpdateInstall','UpdateBoard','UpdateCore','Office','Board','Store','Mcp','Window','Antigravity'){Put84 (Join-Path $Folder "engine/$unit.ps1") "# $Build"}
 Put84 (Join-Path $Folder 'PixelManager81.psm1') "# $Build"
 foreach($platform in 'codex','claude'){
  foreach($name in 'app.js','index.html','bridge.js','app.css'){Put84 (Join-Path $Folder "ui/$platform/$name") $Build}
 }
}
function New-Archive84($Folder,$Archive){
 # Keep slash-separated ZIP names on Windows PowerShell and PowerShell 7.
 $out=[IO.Compression.ZipFile]::Open($Archive,[IO.Compression.ZipArchiveMode]::Create)
 try{
  foreach($name in Get-InstalledFiles84 $Folder){
   [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($out,(Join-Path $Folder $name),$name)
  }
 }finally{$out.Dispose()}
}
# Always offline. Only the fixture generator supplies release and attachment data.
$script:now84=1700000000000L
function Get-Now84 {$script:now84}
function Invoke-GitHub84($Route,$Destination,$Expected){
 $script:calls++
 if($script:fail){throw 'unavailable'}
 if($Route -eq '/releases/latest'){return $script:sample}
 if($Route -eq '/releases?per_page=1'){return $true}
 if($Route -ne '/releases/assets/123'){throw 'unexpected URL'}
 [IO.File]::Copy($zip,$Destination)
}
function Get-Meter82 {return @{busy=$false}}
function Set-Sample84([string]$build){
 $z=[pscustomobject]@{id=123;name="PixelManager-$build-Full.zip";state='uploaded';size=([IO.FileInfo]$zip).Length;digest='sha256:'+(Get-FileDigest84 $zip)}
 $script:sample=[pscustomobject]@{tag_name="v$build";prerelease=$false;draft=$false;published_at='2026-10-02';assets=@($z);body='Example release'}
}
try{
 Initialize-Local84
 $cfg=Join-Path $pmData84 'config.json'
 Put84 $cfg '{"root":"projects","codex":"a","claude":"b","theme":true,"extra":"preserve"}'
 $boardFile=Join-Path $pmData84 'codex/board.json'
 Put84 $boardFile 'keep'
 $cfgHash=Get-FileDigest84 $cfg
 $currentBuild=[version]$pmVersion84
 $next='{0}.{1}.{2}' -f $currentBuild.Major,$currentBuild.Minor,($currentBuild.Build+1)
 $kit=Join-Path $temp 'kit'
 $zip=Join-Path $temp 'release.zip'
 New-Sample84 $pmBase84 $pmVersion84
 New-Sample84 $kit $next
 # Exercise all seven edition choices without contacting any provider.
 $cfgSaved=[IO.File]::ReadAllBytes($cfg)
 foreach($mask in 1..7){
  $edition=@{codex='';claude='';antigravity='';terminalOnly=$false}
  if($mask -band 1){$edition.codex='codex.exe'}
  if($mask -band 2){$edition.claude='claude.exe'}
  if($mask -band 4){$edition.antigravity='agy.exe'}
  Put84 $cfg (ConvertTo-Json $edition)
  $settings=Get-Layout84
  $fixture=Join-Path $temp "layout-$mask"
  foreach($file in Get-InstalledFiles84 $kit){
   if(Test-Included84 $settings $file){Put84 (Join-Path $fixture $file) ([IO.File]::ReadAllText((Join-Path $kit $file)))}
  }
  Confirm-Build84 $fixture $next $settings
  $hasCodex=[IO.Directory]::Exists((Join-Path $fixture 'ui/codex'))
  $hasShared=[IO.Directory]::Exists((Join-Path $fixture 'ui/claude'))
  Expect84 ($hasCodex -eq [bool]($mask -band 1) -and $hasShared -eq [bool]($mask -band 6)) "UI selection for platform set $mask"
  if($mask -eq 4){
   [IO.File]::Delete((Join-Path $fixture 'engine/Antigravity.ps1'))
   Reject84 {Confirm-Build84 $fixture $next $settings} 'require Google support before updating or reverting with agx enabled'
   $settings.terminalOnly=$true
   Expect84 ((Test-Included84 $settings 'engine/Antigravity.ps1') -and !(Test-Included84 $settings 'ui/claude/app.js')) 'Google terminal layout'
  }
 }
 [IO.File]::WriteAllBytes($cfg,$cfgSaved)
 $hashes=@{}
 foreach($f in Get-InstalledFiles84 $kit){$hashes[$f]=Get-FileDigest84 (Join-Path $kit $f)}
 Put84 (Join-Path $kit 'files.json') (ConvertTo-Json $hashes)
 Put84 (Join-Path $kit 'Install.ps1') "throw 'installer must not be executed'"
 New-Archive84 $kit $zip
 $script:calls=0
 $script:sample=$null
 $legacy=Get-LocalPath84 'access.json'
 Expect84 ((Test-Due84) -and ![IO.File]::Exists($legacy)) 'anonymous check due on first launch'
 Update-Index84
 Expect84 ($calls -eq 2 -and (Read-State84 'latest.json').ok -and !(Get-Display84).available) 'readable public repository without a release'
 Update-Index84
 Expect84 ($calls -eq 2) 'daily throttle'
 $script:now84+=86399999
 Expect84 (!(Test-Due84)) 'daily check waits the full 24 hours'
 $script:now84++
 Expect84 (Test-Due84) 'daily check is due after 24 hours'
 $script:fail=$true;Update-Index84
 Expect84 ($calls -eq 3 -and !(Read-State84 'latest.json').ok) 'offline'
 Update-Index84
 Expect84 ($calls -eq 3 -and !(Test-Due84)) 'avoid repeated retries while offline'
 $script:fail=$false
 Set-Sample84 $pmVersion84
 Update-Index84 -Manual
 $current=Get-Display84
 Expect84 (!$current.available -and $current.version -eq $pmVersion84 -and $current.notes -eq 'Example release') 'manual check shows notes for current version'
 Expect84 (![IO.File]::Exists($legacy)) 'anonymous checks never create credentials'
 Write-State84 'latest.json' @{checked=$now84;ok=$true;version=$next;digest=('b'*64);message='legacy'}
 Write-State84 'access.json' @{cipher='obsolete'}
 $oldHash=Get-FileDigest84 $legacy
 Expect84 ((Test-Due84) -and !(Get-Display84).available) 'ignore stale pre-migration offers'
 $held=[IO.File]::Open($legacy,'Open','Read','None')
 try{
  Update-Index84
  Expect84 ((Read-State84 'latest.json').ok -and (Get-Display84).version -eq $pmVersion84) 'migration works with unreadable legacy credential file'
 }finally{$held.Dispose()}
 Expect84 ((Get-FileDigest84 $legacy) -eq $oldHash) 'migration leaves old credentials untouched'
 [IO.File]::Delete($legacy)
 Set-Sample84 $next
 $sample.prerelease=$true;Update-Index84 -Manual
 Expect84 (!(Get-Display84).available) 'preview'
 $sample.prerelease=$false;$sample.draft=$true;Update-Index84 -Manual
 Expect84 (!(Get-Display84).available) 'draft'
 Set-Sample84 '8.3.9';Update-Index84 -Manual
 Expect84 (!(Get-Display84).available) 'downgrade'
 Set-Sample84 $next;$sample.assets[0].digest=$null;Update-Index84 -Manual
 Expect84 (!(Get-Display84).available) 'no digest'
 Set-Sample84 $next;Update-Index84 -Manual
 $result=Get-Display84
 Expect84 ($result.available -and $result.notes -eq 'Example release' -and $result.notify) 'available and notes'
 $script:officeLease84=Get-Lock84 'office.lock' -Shared
 $second=Get-Lock84 'office.lock' -Shared
 $b=@{tasks=@(@{state='working'})}
 $jobs=@{};$entry='cx';$pendingNotices=@{}
 function Start-Survey84([switch]$Manual){$script:requested=[bool]$Manual}
 $script:requested=$false
 $null=Invoke-UpdateBoard84 @{action='check'}
 Expect84 $requested 'board requests a public release check'
 $req=New-Change84 update $next
 Reject84 {Invoke-Change84 $req} 'active session protects module'
 $second.Dispose()
 $r=@{action='now';confirm=$true;version=$next}
 Reject84 {Invoke-UpdateBoard84 $r} 'active ticket blocks exit'
 $r.action='defer'
 Expect84 ((Invoke-UpdateBoard84 $r).queued -eq $next -and !$quit) 'scheduled'
 $null=Invoke-UpdateBoard84 @{action='cancel'}
 Expect84 (!$request84) 'cancel'
 $null=Invoke-UpdateBoard84 @{action='later'}
 Expect84 (!(Get-Display84).notify) 'snooze'
 $null=Invoke-UpdateBoard84 @{action='pause'}
 Expect84 (!(Test-Due84) -and (Get-Display84).paused) 'pause'
 $script:now84+=86400000
 Expect84 (!(Test-Due84)) 'pause persists beyond the normal check interval'
 Update-Index84 -Manual
 Expect84 ((Get-Display84).available -and (Get-Display84).paused -and !(Get-Display84).notify) 'manual checks still work while paused'
 $null=Invoke-UpdateBoard84 @{action='resume'}
 Expect84 (!(Get-Display84).paused -and (Get-Display84).notify) 'resume restores alerts after a manual check'
 $officeLease84.Dispose();$script:officeLease84=$null
 foreach($bad in '/file','../evil','C:/absolute','a/../b','foo\bar','engine/nul.ps1','file:stream'){
  Reject84 {Assert-Entry84 $bad} "reject $bad"
 }
 $before=Get-TreeDigest84 $pmBase84
 $sample.assets[0].digest='sha256:'+('a'*64)
 Reject84 {Invoke-Change84 $req} 'new release must be approved again'
 Set-Sample84 $next
 [IO.File]::AppendAllText($zip,'tamper')
 Reject84 {Invoke-Change84 $req} 'tampered download'
 Expect84 ((Get-TreeDigest84 $pmBase84) -eq $before) 'unchanged after download failure'
 [IO.File]::Delete($zip)
 New-Archive84 $kit $zip
 Set-Sample84 $next;Update-Index84 -Manual
 $ready=Join-Path $temp 'bad-tree'
 New-Sample84 $ready $next
 Reject84 {Switch-Installed84 $ready $next ('0'*64) (Get-Layout84)} 'forced failure after directory move'
 Expect84 ((Get-TreeDigest84 $pmBase84) -eq $before) 'automatic rollback'
 Invoke-Change84 (New-Change84 update $next)
 Expect84 ((Get-Build84 $pmBase84) -eq $next -and (Read-Previous84).version -eq $pmVersion84) 'upgrade and previous'
 $prior=$pmVersion84;$script:pmVersion84=$next
 $script:fail=$true
 $backup=Join-Path $temp (Read-Previous84).name
 $touched=Join-Path $backup 'PixelManager81.psm1'
 $saved=[IO.File]::ReadAllBytes($touched)
 Put84 $touched 'invalid'
 Reject84 {Invoke-Change84 (New-Change84 rollback $prior)} 'changed backup'
 [IO.File]::WriteAllBytes($touched,$saved)
 Invoke-Change84 (New-Change84 rollback $prior)
 Expect84 ((Get-TreeDigest84 $pmBase84) -eq $before) 'manual rollback works offline'
 Expect84 ((Get-FileDigest84 $cfg) -eq $cfgHash -and [IO.File]::ReadAllText($boardFile) -eq 'keep') 'settings and tickets preserved'
 Expect84 (![IO.File]::Exists($legacy)) 'update and rollback leave no credential file'
 Write-Host "PASS $cases update checks"
}finally{
 if($officeLease84){$officeLease84.Dispose()}
 if($second){$second.Dispose()}
 if([IO.Directory]::Exists($temp)){[IO.Directory]::Delete($temp,$true)}
}
