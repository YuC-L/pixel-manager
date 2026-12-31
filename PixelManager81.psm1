#requires -Version 5.1
function Start-PixelOffice {
 param($Vendor,$UseManager,$Classic,$Check,$Native,$Project,$HD,$WebTerminal,$Web,$Paths,$Root,$Tab,$Resume,$FullScreen,$Scrollback)
 if($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage'){throw '請先由 IT 確認模組使用權限。'}
 $configFile=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'PixelManager81\config.json'
 $settings=ConvertFrom-Json ([IO.File]::ReadAllText($configFile))
 if($UseManager -and $Project){throw '請擇一使用 -Manager 或 -Project。經理模式可用 -Root 指定專案上層。'}
 if($Root){
  if(!$UseManager){throw '-Root 請搭配 -Manager，單一專案請使用 -Project。'}
  if(![IO.Path]::IsPathRooted($Root) -or $Root -match '^\\\\|[;\r\n]' -or ($env:OS -eq 'Windows_NT' -and $Root -notmatch '^[a-zA-Z]:[\\/]')){throw '請指定本機完整目錄。'}
  $Root=[IO.Path]::GetFullPath($Root).TrimEnd('\','/')
  if($Root.Length -lt 3 -or ![IO.Directory]::Exists($Root)){throw '請先建立專案上層目錄。'}
 }else{$Root=$settings.root}
 if($Paths){
  $task=Join-Path $Root 'manager-task'
  if($Vendor -eq 'claude'){$task=Join-Path $task 'Claude'}
  if($Vendor -eq 'antigravity'){$task=Join-Path $task 'Antigravity'}
  # A fifth property makes PowerShell format each path as a separate list item.
  [pscustomobject][ordered]@{Platform=$Vendor;Config=$configFile;Root=$Root;Manager=(Join-Path $Root 'manager');Tasks=$task}
  return
 }
 $work=(Get-Location).ProviderPath
 if($Project){$work=(Resolve-Path -LiteralPath $Project -ErrorAction Stop).ProviderPath}
 $engine=Join-Path $PSScriptRoot 'engine\Office.ps1'
 & $engine -Vendor $Vendor -Work $work -Manager:$UseManager -Classic:$Classic -Check:$Check -Native:$Native -HD:$HD -WebTerminal:$WebTerminal -Web:$Web -Tab:$Tab -RootOverride $Root -Resume:([bool]$Resume) -FullScreen:([bool]$FullScreen) -Scrollback:([bool]$Scrollback)
}
function cx {
 [CmdletBinding()]param([switch]$Manager,[switch]$Classic,[switch]$Check,[switch]$Native,[string]$Project,[switch]$HD,[switch]$Paths,[string]$Root,[switch]$WebTerminal,[switch]$Web,[switch]$Tab,
  [switch]$CheckUpdate,[switch]$Update,[switch]$ForgetUpdateAccess,[switch]$Rollback)
 $special=@('CheckUpdate','Update','ForgetUpdateAccess','Rollback'|Where-Object {$PSBoundParameters[$_]})
 if($special.Count){
  if($special.Count -ne 1 -or $Manager -or $Project -or $Root -or $Paths -or $Tab -or $Web -or $WebTerminal -or $Classic -or $Native -or $HD -or $Check){throw '更新指令請單獨使用。'}
  & (Join-Path $PSScriptRoot 'engine/UpdateAgent.ps1') -Mode $special[0]
  return
 }
 Start-PixelOffice codex $Manager $Classic $Check $Native $Project $HD $WebTerminal $Web $Paths $Root $Tab
}
function ccx {
 [CmdletBinding()]param([switch]$Manager,[switch]$Classic,[switch]$Check,[switch]$Native,[string]$Project,[switch]$HD,[switch]$Paths,[string]$Root,[switch]$WebTerminal,[switch]$Web,[switch]$Tab,
  [switch]$CheckUpdate,[switch]$Update,[switch]$ForgetUpdateAccess,[switch]$Rollback,
  [switch]$Resume,[switch]$FullScreen,[switch]$Scrollback)
 if($FullScreen -and $Scrollback){throw '只能選 -FullScreen 或 -Scrollback 其中之一。'}
 if($Resume -or $FullScreen -or $Scrollback){
  if($Web -or $Paths -or $Check -or $CheckUpdate -or $Update -or $ForgetUpdateAccess -or $Rollback){throw '續談及顯示選項只能用於互動終端啟動。'}
  if($Resume -and !$Manager){throw '請用 ccx -Manager -Resume 選擇經理對話。'}
 }
 $special=@('CheckUpdate','Update','ForgetUpdateAccess','Rollback'|Where-Object {$PSBoundParameters[$_]})
 if($special.Count){
  if($special.Count -ne 1 -or $Manager -or $Project -or $Root -or $Paths -or $Tab -or $Web -or $WebTerminal -or $Classic -or $Native -or $HD -or $Check){throw '更新指令請單獨使用。'}
  & (Join-Path $PSScriptRoot 'engine/UpdateAgent.ps1') -Mode $special[0]
  return
 }
 Start-PixelOffice claude $Manager $Classic $Check $Native $Project $HD $WebTerminal $Web $Paths $Root $Tab $Resume $FullScreen $Scrollback
}
function agx {
 [CmdletBinding()]param([switch]$Manager,[switch]$Classic,[switch]$Check,[switch]$Native,[string]$Project,[switch]$HD,[switch]$Paths,[string]$Root,[switch]$WebTerminal,[switch]$Web,[switch]$Tab,
  [switch]$CheckUpdate,[switch]$Update,[switch]$ForgetUpdateAccess,[switch]$Rollback,[switch]$Resume)
 $special=@('CheckUpdate','Update','ForgetUpdateAccess','Rollback'|Where-Object {$PSBoundParameters[$_]})
 if($special.Count){
  if($special.Count -ne 1 -or $Manager -or $Project -or $Root -or $Paths -or $Tab -or $Web -or $WebTerminal -or $Classic -or $Native -or $HD -or $Check -or $Resume){throw '更新指令請單獨使用。'}
  & (Join-Path $PSScriptRoot 'engine/UpdateAgent.ps1') -Mode $special[0]
  return
 }
 if($Resume -and (!$Manager -or $Paths -or $Check -or $Web)){throw '請用 agx -Manager -Resume 續接最近一次原生對話。'}
 Start-PixelOffice antigravity $Manager $Classic $Check $Native $Project $HD $WebTerminal $Web $Paths $Root $Tab $Resume
}
$path81=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'PixelManager81\config.json'
$config81=ConvertFrom-Json ([IO.File]::ReadAllText($path81))
$commands=@()
if($config81.codex){$commands+='cx'}
if($config81.claude){$commands+='ccx'}
if($config81.antigravity){$commands+='agx'}
Export-ModuleMember -Function $commands
