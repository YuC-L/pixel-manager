#requires -Version 5.1
param([Parameter(Mandatory)][string]$Box,[switch]$Signal843)
$ErrorActionPreference='Stop'
try{
 . (Join-Path $PSScriptRoot 'Telemetry.ps1')
 $reader=[IO.StreamReader]::new([Console]::OpenStandardInput(),[Text.UTF8Encoding]::new($false))
 try{$d=ConvertFrom-Json -InputObject ($reader.ReadToEnd())}finally{$reader.Dispose()}
 if($Signal843){
  # No shell/PTY input, message contents or permission decisions. One bounded watcher per native session.
  $sid=[string]$d.session_id
  if($sid -cnotmatch '^[0-9a-f]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}$' -or $d.agent_id){exit 0}
  $stage=switch($d.hook_event_name){
   'UserPromptSubmit'{'turn'}
   'PermissionRequest'{'permission'}
   'Stop'{'stop'}
   'Interrupt'{'interrupted'}
   'StopFailure'{'failure'}
   default{exit 0}
  }
  $signal=@{sid=$sid;stage=$stage;token=[guid]::NewGuid().ToString('N');at=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()}
  if($stage -eq 'permission'){
   $prevPath=Join-Path $Box signal843.json
   if([IO.File]::Exists($prevPath)){
    $prev=ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($prevPath))
    $signal.automatic=($prev.sid -ceq $sid -and ($prev.stage -eq 'waking' -or $prev.automatic))
   }
  }
  Write-Meter82 $Box $signal signal843.json
  if($stage -ne 'stop'){exit 0}
  $signalPath=Join-Path $Box signal843.json
  $wakePath=Join-Path $Box wake843.json
  $stopPath=Join-Path (Split-Path -Parent $Box) stop
  $timer=[Diagnostics.Stopwatch]::StartNew()
  $last=0
  while($timer.Elapsed.TotalSeconds -lt 720){
   Start-Sleep -Milliseconds 400
   if(![IO.File]::Exists($signalPath) -or [IO.File]::Exists($stopPath)){break}
   $active=ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($signalPath))
   if($active.token -cne $signal.token){break}
   if($timer.Elapsed.TotalSeconds-$last -gt 12){break}
   if(![IO.File]::Exists($wakePath)){continue}
   $wake=ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($wakePath))
   if($wake.token -cne $signal.token -or $wake.sid -cne $sid){continue}
   $now=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
   if($now-$wake.at -gt 8000 -or $now -lt $wake.at -or !$wake.watch){break}
   $last=$timer.Elapsed.TotalSeconds
   if($wake.wake -ne $true -or $wake.group -cnotmatch '^[0-9a-f]{32}$' -or $now-$wake.at -gt 2500){continue}
   # A new turn, interrupted session or changed lease cancels this reminder.
   if((ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($signalPath))).token -cne $signal.token){break}
   $signal.stage='waking';$signal.at=$now;$signal.group=$wake.group
   Write-Meter82 $Box $signal signal843.json
   [Console]::Error.WriteLine('Pixel Manager: Read dispatch_list once. Verify pending reports and replies under the existing instructions. Do not create new work or answer pending questions. Stop after this check.')
   exit 2
  }
  exit 0
 }
 $total=if($null -ne $d.context_window.total_input_tokens -and $null -ne $d.context_window.total_output_tokens){[long]$d.context_window.total_input_tokens+[long]$d.context_window.total_output_tokens}
 $m=@{total843=$total;sid=[string]$d.session_id;model=Get-Name82 $d.model.display_name $d.model.id;modelId=Get-Name82 $d.model.id;effort=Get-Effort834 $d.effort $d.reasoning_effort $d.model.reasoning_level;context=Get-Percent82 $d.context_window.used_percentage;short=Get-Percent82 $d.rate_limits.five_hour.used_percentage;week=Get-Percent82 $d.rate_limits.seven_day.used_percentage;at=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()}
 if($m.sid -match '^[0-9a-f-]{36}$'){Write-Meter82 $Box $m}
}catch{if($Signal843){exit 0}}
[Console]::Out.WriteLine(' ')
