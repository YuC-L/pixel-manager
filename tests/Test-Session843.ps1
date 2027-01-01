#requires -Version 5.1
# Synthetic in-memory managers and tickets. Never invoke a vendor CLI, UI handler or account.
[CmdletBinding()]param([string]$Base=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$engine=Join-Path $Base 'engine'
foreach($part in 'Store','Dispatch','Desktop','Board','Workers','Handoff','Relay83'){. (Join-Path $engine "$part.ps1")}
$script:checks=0
function Check843($Ok,$Reason){if(!$Ok){throw "FAIL $Reason"};$script:checks++}
function Save-Board81 { $script:clock++ }
# Real local transcript and manager deletion coverage is in Test-History845.
function Get-Activity845 {if(!$script:fixture.total843){return @{state='empty'}};return @{state='valid';title='fixture';path='fixture'}}
function Invoke-Server81($Operation){if($Operation -ne 'resume845'){throw 'unexpected operation'};return 'verified845'}
function Get-Meter82 {return $script:fixture}
function Get-NativeId83 {return $script:fixture.sid}
function Get-Project81 {return [pscustomobject]@{folder=$work;project='demo';scope='';scope_dir=$work;fingerprint='rules';projectRules=@()}}
function Start-Process {param($FilePath,$ArgumentList,$WorkingDirectory,$ErrorAction);$script:target=$FilePath}
function Start-Process81($file,$argv,$cwd) {
 $script:target=($argv -join ' ')
 $stub=[pscustomobject]@{StandardOutput=[IO.StringReader]::new('');StandardError=[IO.StringReader]::new('');StandardInput=[IO.StringWriter]::new();ExitCode=0}
 $stub|Add-Member ScriptMethod WaitForExit {param($m) $true}
 $stub|Add-Member ScriptMethod Dispose {}
 return $stub
}
$jobs=@{};$work=$PSScriptRoot;$cli='unused';$clock=0;$owner='demo';$WebTerminal=$true
foreach($vendor in 'codex','claude'){
 $b=[pscustomobject]@{round=1;seq=0;tasks=@();managerTokens=0;models=[pscustomobject]@{manager=$null;worker=$null;reviewer=$null}}
 $nativeMode=$true;$Resume=$false
 Initialize-Desktop834;Initialize-Session843
 Check843 ($b.desktopMode834 -ceq 'each' -and $b.managerDesktop843 -is [bool] -and $b.managerDesktop843 -eq ($vendor -eq 'claude') -and !$b.reviewDesktop843) "$vendor new board defaults"
 $fixture=@{sid=[guid]::NewGuid().ToString();total843=0}
 $normal84=$true;$tty=@{ended=$true;code=0};$target=''
 if($vendor -eq 'codex'){
  Close-Manager843
  Check843 (!$target) 'new Codex board does not open manager on exit'
 }
 $batch=New-Id81
 $cards=@(foreach($n in 1..4){
  [pscustomobject]@{id="T0$n";ref=New-Id81;batch=$batch;state=if($n -eq 2){'ask'}else{'done'};thread=[guid]::NewGuid().ToString();qa=($n -eq 4)}
 })
 $b.tasks=$cards
 foreach($t in $cards){Add-DesktopReady834 $t}
 Check843 (@($cards|Where-Object {Test-DesktopEligible834 $_}).Count -eq 2) 'do not wait for pending sibling'
 $mode=[pscustomobject]@{op='desktopMode';value='batch';manager843=$true;review843=$true}
 $null=Invoke-Board81 $mode
 Add-DesktopReady834 $cards[3]
 Check843 (!(Test-DesktopEligible834 $cards[0]) -and (Test-DesktopEligible834 $cards[3])) 'review opens independently'
 Initialize-Desktop834;Initialize-Session843
 Check843 ($b.desktopMode834 -ceq 'batch' -and $b.managerDesktop843 -and $b.reviewDesktop843) 'existing board selections retained'
 $cards[1].state='done';Add-DesktopReady834 $cards[1]
 Check843 (@($cards|Where-Object {Test-DesktopEligible834 $_}).Count -eq 4) 'all eligible'
 Complete-Desktop834 $cards[0] $false (Get-DesktopError843 'currently open in another terminal')
 Check843 ((Get-DesktopLabel834 $cards[0]) -match '占用') 'safe launch error'
 $fixture=@{sid=[guid]::NewGuid().ToString();total843=101}
 Sync-Manager843 -Force;Sync-Manager843 -Force
 Check843 ($b.managerTokens -eq 101 -and $b.managers843.Count -eq 1) 'no double counting'
 $fixture.total843=135;Sync-Manager843 -Force
 Check843 ($b.managerTokens -eq 135) 'delta'
 $b.managerTokens=0;Sync-Manager843 -Force
 Check843 ($b.managerTokens -eq 0) 'no prior round leak'
 $first=$fixture.sid;$fixture.sid=[guid]::NewGuid().ToString();$fixture.total843=53
 Sync-Manager843 -Force
 Check843 ($b.managers843.Count -eq 2 -and $b.managerTokens -eq 53) 'handoff'
 $blocked=$false;try{$null=Open-Manager843 $cards[0].thread}catch{$blocked=$true}
 Check843 $blocked 'reject worker ID'
 $target=''
 if($vendor -eq 'claude'){
  $blocked=$false;try{$null=Open-Manager843 $fixture.sid}catch{$blocked=$true}
  Check843 ($blocked -and !$target) 'never take over active native Claude'
 }
 # The manual selection submits both checkboxes off. Only the manager can be re-enabled here.
 $manual=[pscustomobject]@{op='desktopMode';value='manual';manager843=$false;review843=$false}
 $null=Invoke-Board81 $manual
 Initialize-Desktop834;Initialize-Session843
 $prefs=Get-ManagerInfo843
 Check843 ($b.desktopMode834 -ceq 'manual' -and !$prefs.auto -and !$prefs.review) 'manual opt-out survives initialization'
 Check843 (@($cards|Where-Object {$_.desktop834.state -eq 'pending' -or (Test-DesktopEligible834 $_)}).Count -eq 0) 'manual cancels queued worker and review launches'
 Close-Manager843
 Check843 (!$target) 'explicit manager opt-out skips graceful native exit'
 $bad=$false
 try{$null=Invoke-Board81 ([pscustomobject]@{op='desktopMode';value='each';manager843='false';review843=$false})}catch{$bad=$_.Exception.Message -match '核對'}
 Check843 ($bad -and !$b.managerDesktop843 -and $b.desktopMode834 -ceq 'manual') 'manager setting must be a boolean'
 $manual.manager843=$true
 $null=Invoke-Board81 $manual
 Initialize-Desktop834;Initialize-Session843
 $prefs=Get-ManagerInfo843
 Check843 ($prefs.auto -and !$prefs.review -and $b.desktopMode834 -ceq 'manual') 'manual worker mode permits an explicit manager opt-in'
 $tty.ended=$false;Close-Manager843
 $tty.ended=$true;$tty.code=1;Close-Manager843
 $tty.code=0;$normal84=$false;Close-Manager843
 $normal84=$true;$relay83=$true;Close-Manager843
 $relay83=$false
 Check843 (!$target) 'unfinished, failed, abnormal and handoff exits never launch'
 Close-Manager843
 if($vendor -eq 'claude'){Check843 ($target -ceq "--desktop --resume $($fixture.sid)") 'open current Claude only on graceful exit'}
 else{Check843 ($target -ceq "codex://threads/$($fixture.sid)") 'open codex manager'}
 $target='';Close-Manager843
 Check843 (!$target) 'one shot'
 $Resume=$true;Initialize-Session843;$fixture.sid=[guid]::NewGuid().ToString();$fixture.total843=600
 Sync-Manager843 -Force;$fixture.total843=650;Sync-Manager843 -Force
 Check843 ($b.managerTokens -eq 103) 'resume baseline'
 $null=Invoke-Board81 ([pscustomobject]@{op='economy843';value=$true})
 Check843 ((@(Get-ModelArgs81 $null) -join ' ') -match 'medium') 'default model economy'
 $script:catalogTickPreview=Get-Time81
 $script:catalogProviderPreview=$vendor
 $script:catalog=@([pscustomobject]@{model='sonnet';efforts=@('low','medium')})
 $low=@(Get-ModelArgs81 ([pscustomobject]@{model='sonnet';effort='low'}))
 Check843 (($low -join ' ') -match 'low') 'retain low'
 $ref=New-Id81
 $source=[pscustomobject]@{id='T11';ref=$ref;project='demo';scope='';state='review';owner=$owner;rev=5;turn=1;result='report';evidence='A';thread=[guid]::NewGuid().ToString();audit='pass'}
 $b.tasks=@($source)
 $key=Get-ReviewKey843 @('T11') 'verify'
 $b.tasks+=@([pscustomobject]@{id='QA';qa='review';round=1;state='done';reviewKey843=$key})
 $reuse=Start-Review81 @($source) 'verify' 0
 Check843 ($reuse.reused -and $b.tasks.Count -eq 2) 'reuse exact review'
 $source.turn=2;Check843 ((Get-ReviewKey843 @('T11') 'verify') -cne $key) 'new delivery requires new review'
 # Headless managers require an explicit /exit and an idle turn.
 $nativeMode=$false;$target='';$managerId=$fixture.sid
 $null=Invoke-Board81 @{op='quit'}
 Close-Manager843
 Check843 (!$target) 'ordinary board close does not launch the manager'
 $null=Invoke-Board81 @{op='chat';value='/exit'}
 $managerBusy=$true;Close-Manager843;$managerBusy=$false
 Check843 (!$target) 'busy manager suppressed'
 $mode.manager843=$false
 $null=Invoke-Board81 $mode
 Initialize-Desktop834;Initialize-Session843
 $null=Invoke-Board81 @{op='chat';value='/exit'}
 Close-Manager843
 Check843 (!$target -and !$b.managerDesktop843 -and $b.reviewDesktop843) 'batch and review preferences do not override explicit manager opt-out'
 $mode.manager843=$true
 $null=Invoke-Board81 $mode
 Close-Manager843
 $expected=if($vendor -eq 'claude'){"--desktop --resume $managerId"}else{"codex://threads/$managerId"}
 Check843 ($target -ceq $expected) 'explicit idle /exit sends only current manager'
 $target='';Close-Manager843
 Check843 (!$target) 'headless /exit one shot'
}
Write-Output "PASS $checks desktop, manager and usage checks"
