#requires -Version 5.1
# Offline. Real board, plans, reviews and task folders. Never start a worker.
param([string]$Base=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$engine=(Resolve-Path -LiteralPath (Join-Path $Base 'engine')).Path
foreach($part in 'Store','Board','Dispatch','Workers'){. (Join-Path $engine "$part.ps1")}
$script:checks844=0
function Expect844($Ok,$Why){
 if(!$Ok){throw "FAIL $vendor $Why"}
 $script:checks844++
}
function Reject844([scriptblock]$Action,$Pattern){
 $error844=''
 try{$null=& $Action}catch{$error844=$_.Exception.Message}
 Expect844 ($error844 -match $Pattern) "expected $Pattern, received '$error844'"
}
function Remove-Card844($Card){
 $null=Invoke-Board81 @{op='drop';id=$Card.id;rev=$Card.rev;key=Get-Key81 $Card;confirm=$Card.id}
}
function Start-Round844 {
 $null=Invoke-Board81 @{op='round';confirm=$b.round}
}
function Draft844($Request){
 $reply=Invoke-ManagerTool81 dispatch_plan $Request $false
 $b.plans|Where-Object id -eq $reply.plan_id
}
function Decide844($Plan,$Decision){
 $null=Invoke-Board81 @{op='decide';id=$Plan.id;key=$Plan.key;action=$Decision}
}
function Launch844($Plan){
 Invoke-ManagerTool81 dispatch_launch_plan @{plan_id=$Plan.id} $false
}
function Reload844 {
 Save-Board81
 $lease.Dispose()
 Initialize-Board81
}
$lease=$null
$box=Join-Path ([IO.Path]::GetTempPath()) ('pm-round-'+(New-Id81))
$null=New-Item -ItemType Directory -Path $box
try{
 $root=Join-Path $box 'work'
 $work=Join-Path $root 'Demo'
 $home81=Join-Path $box 'data'
 New-Directory81 $work
 $auto=[pscustomobject]@{project='Demo';title='Check';details='Read files'}
 $request=[pscustomobject]@{tickets=@($auto)}
 foreach($vendor in 'codex','claude','antigravity'){
  Initialize-Board81
  Reject844 {Invoke-Board81 @{op='round';confirm=$true}} '請先核對'
  Reject844 {Invoke-Board81 @{op='round';confirm=@(1)}} '請先核對'
  $first=(Start-Batch81 $request).jobs[0]
  $old=Get-Card81 $first.id
  $oldFolder=Get-TaskPath81 $old
  $old.state='done'
  Remove-Card844 $old
  Reload844
  $second=(Start-Batch81 $request).jobs[0]
  Expect844 ($first.code -ceq 'TASK-001' -and $second.code -ceq 'TASK-002' -and $second.id -ceq 'T02') 'empty board and restart alone do not reset'
  $card=Get-Card81 $second.id
  Reject844 {Start-Round844} '請先核對'
  $card.state='done'
  $null=Invoke-Board81 @{op='archive';id=$card.id;rev=$card.rev;key=Get-Key81 $card}
  Start-Round844
  $third=(Start-Batch81 $request).jobs[0]
  Expect844 ($card.archived -and $third.code -ceq 'TASK-003' -and $b.round -eq 2) 'archived card prevents reset'
  Remove-Card844 $card
  $source=Get-Card81 $third.id
  $source.state='review'
  $review=Start-Review81 @($source) 'verify' 0
  $qa=Get-Card81 $review.id
  $qa.state='done';$source.audit='pass';$source.state='done'
  Remove-Card844 $source
  Start-Round844
  $next=(Start-Batch81 $request).jobs[0]
  if($vendor -eq 'antigravity'){
   Expect844 ($qa.code -ceq 'QA-4' -and $next.code -ceq 'TASK-005' -and $b.round -eq 3) 'original numbering'
  }else{
   Expect844 ($qa.code -ceq 'QA-001' -and $next.code -ceq 'TASK-004' -and $b.round -eq 3 -and $b.qaSeq845 -eq 1) 'QA has an independent counter'
  }
  $card=Get-Card81 $next.id
  $card.state='done'
  Remove-Card844 $card
  Remove-Card844 $qa
  Expect844 ($b.tasks.Count -eq 0 -and $b.seq -eq 5) 'card removal preserves permanent sequence'
  Reject844 {Invoke-Board81 @{op='round';confirm=2}} '請先核對'
  $managerBusy=$true
  Reject844 {Start-Round844} '請先核對'
  $managerBusy=$false
  $plan=Draft844 $request
  Reject844 {Start-Round844} '請先核對'
  Decide844 $plan approve
  if($vendor -in 'codex','claude'){Reject844 {Start-Round844} '核准'}
  $launched=(Launch844 $plan).jobs[0]
  Expect844 ($launched.code -ceq $(if($vendor -eq 'antigravity'){'TASK-006'}else{'TASK-005'}) -and $b.round -eq 3) 'rejected rounds do not change numbers'
  $card=Get-Card81 $launched.id
  $card.state='done'
  Remove-Card844 $card
  Start-Round844
  Reload844
  $reset=(Start-Batch81 $request).jobs[0]
  if($vendor -eq 'antigravity'){
   Expect844 ($reset.id -ceq 'T07' -and $reset.code -ceq 'TASK-007') 'Antigravity numbering unchanged'
   continue
  }
  $source=Get-Card81 $reset.id
  Expect844 ($reset.code -ceq 'TASK-001' -and $reset.id -ceq 'T07' -and $source.round -eq 4) 'only confirmed empty round resets the display code'
  Expect844 ($source.ref -cne $old.ref -and (Get-TaskPath81 $source) -ne $oldFolder -and [IO.File]::Exists((Join-Path $oldFolder 'request.md'))) 'reused display code cannot overwrite prior request'
  $source.state='review'
  $review=Start-Review81 @($source) 'verify again' 0
  Expect844 ($review.id -ceq 'T08' -and $review.code -ceq 'QA-001' -and $review.sources[0] -ceq 'T07') 'permanent review ID and source link'
  $qa=Get-Card81 $review.id
  Expect844 ((Get-Title845 $qa) -ceq '審查 TASK-001') 'current review uses the displayed source code'
  $older845=[pscustomobject]@{title='審查 T07';qa=$true;sources=@('T07')}
  Expect844 ((Get-Title845 $older845) -ceq '審查 TASK-001' -and $older845.title -ceq '審查 T07') 'old QA titles resolve without changing the request'
  $qa.state='done';$source.audit='pass';$source.state='done'
  Start-Round844
  $plan=Draft844 $request
  Expect844 ($plan.tickets[0].code -ceq 'TASK-002') 'QA and nonempty round do not reset or consume automatic codes'
  Decide844 $plan cancel
  $custom=[pscustomobject]@{project='Demo';title='Reserved';details='Read';code='TASK-002';autoTask844=900}
  $last=[pscustomobject]@{project='Demo';title='Follow';details='Read';after=@(1)}
  $mixed=[pscustomobject]@{tickets=@($auto,$custom,$last)}
  $plan=Draft844 $mixed
  Expect844 (($plan.tickets.code -join ',') -ceq 'TASK-003,TASK-002,TASK-004' -and !$plan.tickets[1].autoTask844) 'reserve explicit codes and ignore client counter fields'
  Decide844 $plan approve
  Save-Board81
  $script:b=Get-Json81 $db
  $out=Launch844 $plan
  Expect844 (($out.jobs.code -join ',') -ceq 'TASK-003,TASK-002,TASK-004' -and ($out.jobs.id -join ',') -ceq 'T09,T10,T11' -and $out.jobs[2].after[0] -ceq 'T09') 'approved codes and dependencies survive serialization'
  foreach($ticket in $b.tasks){$ticket.state='done'}
  foreach($ticket in @($b.tasks)){Remove-Card844 $ticket}
  Reload844
  $next=(Start-Batch81 $request).jobs[0]
  Expect844 ($next.id -ceq 'T12' -and $next.code -ceq 'TASK-005') 'cleanup alone preserves independent numbering'
  $card=Get-Card81 $next.id
  $card.state='done'
  Remove-Card844 $card
  Start-Round844
  $legacy=Invoke-ManagerTool81 dispatch_create @{tasks=@(@{title='Legacy';accept='Read'})} $false
  $card=Get-Card81 $legacy.ids[0]
  Expect844 ($card.legacy -and $card.code -ceq 'TASK-001' -and $card.id -ceq 'T13') 'second reset and direct task creation'
  $approved=Draft844 $request
  Decide844 $approved approve
  $stale=Draft844 $request
  $other=(Start-Batch81 $request).jobs[0]
  Expect844 ($other.code -ceq 'TASK-002' -and $other.id -ceq 'T14') 'preview does not consume numbers'
  Reject844 {Decide844 $stale approve} '預覽'
  Expect844 ($stale.state -eq 'draft') 'obsolete preview can still be cancelled'
  Decide844 $stale cancel
  Reject844 {Launch844 $approved} '預覽|重複'
  Expect844 ($b.seq -eq 14 -and $b.tasks.Count -eq 2) 'stale approved code cannot create another task'
  foreach($ticket in @($b.tasks)){$ticket.state='done';Remove-Card844 $ticket}
  Start-Round844
  Expect844 ($approved.state -eq 'cancelled') 'obsolete approval cannot cross an empty round'
  Reject844 {Launch844 $approved} '核准'
  $next=(Start-Batch81 $request).jobs[0]
  Expect844 ($next.code -ceq 'TASK-001' -and $next.id -ceq 'T15') 'retired plan does not block a fresh round'
  $lease.Dispose()
 }
 "PASS $checks844 round and numbering assertions"
}finally{
 if($lease){$lease.Dispose()}
 if([IO.Directory]::Exists($box)){[IO.Directory]::Delete($box,$true)}
}
