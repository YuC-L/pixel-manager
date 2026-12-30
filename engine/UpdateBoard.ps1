# The desktop, browser and terminal clients share this controller. No update action is an MCP tool.
$script:officeLease84=$null
$script:request84=$null
$script:survey84=$null
$script:surveyError84=''
function Test-Work84 {
 if($relay83 -or $managerBusy -or $pendingTurns.Count -or $pendingNotices.Count){return $true}
 if($jobs -and @($jobs.Keys|Where-Object {$_ -ne 'native'}).Count){return $true}
 foreach($ticket in $b.tasks){if($ticket.state -in 'queued','working' -or $ticket.audit -eq 'running'){return $true}}
 return $false
}
function Start-Survey84([switch]$Manual){
 if($survey84){return}
 if(!$Manual -and !(Test-Due84)){return}
 $mode=if($Manual){'Refresh'}else{'Auto'}
 $script:surveyError84=''
 try{
  $p=Start-Process81 $psExe @('-NoProfile','-NonInteractive','-File',(Join-Path $engine 'UpdateAgent.ps1'),'-Mode',$mode) $pmState84
  $p.StandardInput.Close()
  $script:survey84=@{p=$p;out=$p.StandardOutput.ReadToEndAsync();err=$p.StandardError.ReadToEndAsync();start=Get-Now84}
 }catch{$script:surveyError84='背景檢查無法啟動，仍可離線使用。'}
}
function Complete-Survey84([switch]$Closing){
 if(!$survey84){return}
 $p=$survey84.p
 if(!$Closing -and !$p.HasExited -and (Get-Now84)-$survey84.start -lt 42000){return}
 try{
  if(!$p.HasExited){
   if(!$Closing -or !$p.WaitForExit(800)){if(!$p.HasExited){$p.Kill();$null=$p.WaitForExit(1200)}}
  }
  if(!$p.HasExited -or $p.ExitCode -ne 0){$script:surveyError84='檢查逾時或已有檢查進行中。可稍後再試。'}
 }catch{$script:surveyError84='無法完成檢查。'}finally{$p.Dispose();$script:survey84=$null}
}
function Get-BoardUpdate84 {
 if(!$officeLease84){return}
 try{
  Complete-Survey84
  $view=Get-Display84
  $view.busy=(Test-Work84) -or $survey84 -ne $null
  $view.checking=($null -ne $survey84)
  $view.queued=[string]$request84.version
  if($survey84){$view.status='正在檢查 GitHub 正式版…';$view.notify=$false}
  elseif($surveyError84){$view.status=$surveyError84}
  if($request84){$view.notify=$false}
  return $view
 }catch{return @{current=$pmVersion84;status='更新狀態暫時無法讀取，仍可使用經理。'}}
}
function Invoke-UpdateBoard84($R){
 if(!$officeLease84){throw '更新器未啟用。'}
 $state=Get-BoardUpdate84
 switch -CaseSensitive ([string]$R.action){
  'view' {}
  'check' {Start-Survey84 -Manual}
  'pause' {Write-State84 'prefs.json' @{paused=$true}}
  'resume' {Write-State84 'prefs.json' @{paused=$false};Start-Survey84}
  'later' {Write-State84 'later.json' @{until=(Get-Now84)+86400000}}
  'cancel' {$script:request84=$null}
  {$_ -in 'now','defer','rollback'} {
   if($state.checking -or $request84 -or $R.confirm -isnot [bool] -or !$R.confirm){throw '請先核對版本及確認操作。'}
   $kind=if($R.action -eq 'rollback'){'rollback'}else{'update'}
   $wanted=New-Change84 $kind ([string]$R.version)
   if($R.action -ne 'defer'){
    $script:meterCache82=$null
    if((Test-Work84) -or (Get-Meter82).busy){throw '仍在執行任務或交接，請改選結束後更新。'}
    $script:quit=$true
   }
   $script:request84=$wanted
  }
  default {throw '未知的更新選項。'}
 }
 Get-BoardUpdate84
}
function Finish-Office84([bool]$Normal){
 try{Complete-Survey84 -Closing}finally{if($officeLease84){$officeLease84.Dispose();$script:officeLease84=$null}}
 if(!$request84){return}
 if(!$Normal -or (Test-Work84)){
  Write-Warning '有未完成的工作或經理異常結束，未套用更新。請待工作完成後再更新。'
  return
 }
 try{Invoke-Change84 $request84}catch{Write-Warning "版本切換未完成。$($_.Exception.Message)"}
}
