#requires -Version 5.1
function Start-PixelOffice {
 param($Vendor,$UseManager,$Classic,$Check,$Native,$Project,$HD,$WebTerminal,$Web,$Paths,$Root,$Tab)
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
  [pscustomobject][ordered]@{Config=$configFile;Root=$Root;Manager=(Join-Path $Root 'manager');Tasks=$task}
  return
 }
 $work=(Get-Location).ProviderPath
 if($Project){$work=(Resolve-Path -LiteralPath $Project -ErrorAction Stop).ProviderPath}
 $engine=Join-Path $PSScriptRoot 'engine\Office.ps1'
 & $engine -Vendor $Vendor -Work $work -Manager:$UseManager -Classic:$Classic -Check:$Check -Native:$Native -HD:$HD -WebTerminal:$WebTerminal -Web:$Web -Tab:$Tab -RootOverride $Root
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
  [switch]$CheckUpdate,[switch]$Update,[switch]$ForgetUpdateAccess,[switch]$Rollback)
 $special=@('CheckUpdate','Update','ForgetUpdateAccess','Rollback'|Where-Object {$PSBoundParameters[$_]})
 if($special.Count){
  if($special.Count -ne 1 -or $Manager -or $Project -or $Root -or $Paths -or $Tab -or $Web -or $WebTerminal -or $Classic -or $Native -or $HD -or $Check){throw '更新指令請單獨使用。'}
  & (Join-Path $PSScriptRoot 'engine/UpdateAgent.ps1') -Mode $special[0]
  return
 }
 Start-PixelOffice claude $Manager $Classic $Check $Native $Project $HD $WebTerminal $Web $Paths $Root $Tab
}
$path81=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'PixelManager81\config.json'
$config81=ConvertFrom-Json ([IO.File]::ReadAllText($path81))
$commands=@()
if($config81.codex){$commands+='cx'}
if($config81.claude){$commands+='ccx'}
Export-ModuleMember -Function $commands
