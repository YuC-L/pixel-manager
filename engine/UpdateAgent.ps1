#requires -Version 5.1
[CmdletBinding()]param([ValidateSet('Auto','Refresh','CheckUpdate','Update','ForgetUpdateAccess','Rollback')][string]$Mode)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'UpdateCore.ps1')
. (Join-Path $PSScriptRoot 'UpdateInstall.ps1')
Initialize-Local84
if($Mode -eq 'Auto'){Update-Index84;return}
if($Mode -eq 'Refresh'){Update-Index84 -Manual;return}
if($Mode -eq 'ForgetUpdateAccess'){
 $lock=Get-Lock84 'fetch.lock'
 try{
  # Only explicit cleanup touches the obsolete credential. Never read its contents.
  $old=Get-LocalPath84 'access.json'
  if([IO.File]::Exists($old)){
   [IO.File]::Delete($old)
   Write-Host '已移除舊版儲存的本機授權。若需撤銷舊 Token，請到 GitHub 設定頁刪除。'
  }else{Write-Host '沒有舊版的本機授權需要移除。'}
 }finally{$lock.Dispose()}
 return
}
if($Mode -ne 'Rollback'){Update-Index84 -Manual}
$state=Get-Display84
Write-Host "Pixel Manager $pmVersion84　$($state.status)"
if($state.version){Write-Host "GitHub　$($state.version)`n$($state.notes)"}
if($state.previous){Write-Host "可回復　$($state.previous)"}
if($Mode -eq 'Update' -and $state.available){$request=New-Change84 update $state.version}
elseif($Mode -eq 'Rollback' -and $state.previous){$request=New-Change84 rollback $state.previous}
else{if($Mode -eq 'Rollback'){Write-Host '目前沒有可用的自動備份。'};return}
if((Read-Host "關閉所有 Pixel Manager 視窗後，輸入 Y 確認切換到 $($request.version)") -ieq 'y'){Invoke-Change84 $request}
