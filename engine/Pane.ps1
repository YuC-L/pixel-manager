function Update-Pane81{
 foreach($q in [IO.Directory]::GetFiles($run,'*.pane')){
  if([IO.Path]::GetFileName($q) -notmatch '^[a-f0-9]{32}\.pane$'){continue}
  $busy=[IO.Path]::ChangeExtension($q,'busy')
  $answer=[IO.Path]::ChangeExtension($q,'result')
  # Claim before invoking any operation. A locked response or interrupted
  # cleanup can never put a completed operation back in the *.pane queue.
  try{
   Assert-Plain81 $q
   [IO.File]::Move($q,$busy)
  }catch{
   if((Test-PaneLock834 $_.Exception) -or $_.Exception.GetBaseException() -is [IO.FileNotFoundException]){continue}
   throw
  }
  try{
   if([IO.File]::Exists($answer)){continue}
   try{
    $r=Read-PaneJson834 $busy
    $d=Invoke-Board81 $r
    if($r.op -notin 'ping','retro847','update84','purgePreview','cancelPurge','purge','recycle','handoffPreview','handoffRead','handoffList','handoffSave','handoffStart','handoffCancel','handoffCommit','handoffTerm'){Save-Board81}
    $out=ConvertTo-Text81 @{data=$d}
   }catch{$out=ConvertTo-Text81 @{error=$_.Exception.Message}}
   try{Publish-Pane834 $answer $out}
   catch{
    if(!(Test-PaneLock834 $_.Exception)){throw}
    Write-Warning '無法交付看板回覆。未重送操作，請核對工單狀態。'
   }
   $script:lastSeen=Get-Time81;$script:seenBrowser=$true
  }finally{Clear-PaneFile834 $busy}
 }
}
