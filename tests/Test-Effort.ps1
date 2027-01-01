#requires -Version 5.1
# Runs offline in a private temporary directory. Does not launch either CLI.
param([string]$Base=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$engine=(Resolve-Path (Join-Path $Base 'engine')).Path
$utf=[Text.UTF8Encoding]::new($false)
foreach($part in 'Store','Dispatch','Workers','Editing','Desktop','Board','Pane','Telemetry','Handoff','Relay83'){. (Join-Path $engine "$part.ps1")}
$script:trials=0
function Expect($a,$b,$detail){
 if($a -cne $b){throw "FAIL $detail (got $a, expected $b)"}
 $script:trials++
}
$sandbox834=Join-Path ([IO.Path]::GetTempPath()) ('pm-test-'+[guid]::NewGuid().ToString('N'))
$before834=$env:CODEX_HOME
$null=New-Item -ItemType Directory -Path $sandbox834 -ErrorAction Stop
try {
 $env:CODEX_HOME=Join-Path $sandbox834 'codex'
 New-Directory81 $env:CODEX_HOME
 $work=Join-Path $sandbox834 'mgr'
 $nativeMode=$true;$WebTerminal=$true;$vendor='codex';$psExe=if($PSVersionTable.PSEdition -eq 'Desktop'){Join-Path $PSHOME 'powershell.exe'}elseif($IsWindows){Join-Path $PSHOME 'pwsh.exe'}else{Join-Path $PSHOME 'pwsh'}
 $nativeDir=Join-Path $sandbox834 'native'
 New-Directory81 $work; New-Directory81 $nativeDir
 $sid=[guid]::NewGuid().ToString()
 $b=[pscustomobject]@{models=[pscustomobject]@{manager=[pscustomobject]@{model='gpt-6.3-astra';effort='high'};worker=[pscustomobject]@{model='gpt-5.4';effort='xhigh'}}}
 $script:catalog=@([pscustomobject]@{model='gpt-6.3-astra';efforts=@('low','medium','high','xhigh')})
 $script:catalogTickPreview=Get-Time81
 $script:catalogProviderPreview=$vendor
 function Refresh{$script:meterCache82=$null;$script:logCache82=$null;Get-Meter82}
 function CodexPacket($model,$id,$usage=$null){
  $ctx=[pscustomobject]@{thread=@{model=$model;id=$id;usage=$usage};account=@{rate_limits=@(@{limit_id='codex';primary_limit=@{window_minutes=300;used_percent=0};secondary_limit=@{window_minutes=10080;used_percent=6}})}}
  Get-CodexMeter82 $ctx
 }
 Expect (Get-Name82 'opus[1m]') 'opus[1m]' 'model identifier with context suffix'
 Expect (Get-Name82 'bad<script>') '' 'reject invalid model identifier'
 $m=Refresh;Expect $m.effortSource 'missing' 'No selected value before launch'
 $params=@(Get-Launch82 $nativeDir)
 Expect ($params -contains 'model_reasoning_effort="high"') $true 'actual launch argument unchanged'
 $m=Refresh;Expect $m.effort 'high' 'actual launch preference';Expect $m.effortSource 'launch' 'annotated'
 $null=Invoke-Board81 ([pscustomobject]@{op='model';scope='manager';model='gpt-6.3-astra';effort='low'})
 $m=Refresh;Expect $m.effort 'high' 'pending settings never replace active'
 foreach($level in 'low','medium','high','xhigh','none','minimal','max','persistent'){
  $packet=CodexPacket @{id='gpt-6.3-astra';display_name='GPT-6.3 Astra';reasoning_level=$level;reasoning_effort='legacy'} $sid
  Write-Meter82 $nativeDir $packet
  $m=Refresh;Expect $m.effort $level 'native level precedence';Expect $m.effortSource 'live' 'current live';Expect $m.model 'GPT-6.3 Astra' 'model';Expect $m.short 0 '0%';Expect $m.week 6 'weekly portion'
 }
 foreach($entry in @(@{reasoningEffort='low'},@{reasoningLevel='low'},@{reasoning_effort='low'},@{reasoning_level=@{level='low'}},@{effort=@{level='low'}},@{reasoning=@{effort='low'}})){
  Expect (CodexPacket $entry $sid).effort 'low' 'compat model'
  Expect (Get-CodexEffort834 $entry) 'low' 'compat thread'
 }
 Expect (CodexPacket @{reasoning_level='bad<script>'} $sid).effort '' 'invalid'
 Expect (CodexPacket @{reasoning_level=$false} $sid).effort '' 'not string'
 $sessionDir=Join-Path (Join-Path $env:CODEX_HOME 'sessions') ([datetime]::Now.ToString('yyyy/MM/dd',[CultureInfo]::InvariantCulture))
 New-Directory81 $sessionDir
 $lines=(ConvertTo-Text81 @{type='session_meta';payload=@{id=$sid;cwd=$work}})+"`n"+(ConvertTo-Text81 @{type='turn_context';payload=@{model='gpt-6.3-astra';effort='medium'}})+"`n"
 Save-Text81 (Join-Path $sessionDir "rollout-2026-$sid.jsonl") $lines
 Write-Meter82 $nativeDir (CodexPacket @{id='gpt-6.3-astra';display_name='GPT-6.3 Astra'} $sid)
 $m=Refresh;Expect $m.effort 'medium' 'rollout';Expect $m.effortSource 'turn' 'label'
 Write-Meter82 $nativeDir (CodexPacket @{id='gpt-5.4';display_name='GPT-5.4'} $sid)
 $m=Refresh;Expect $m.effortSource 'missing' 'changed model';Expect $m.effort '' 'no previous effort'
 Write-Meter82 $nativeDir (CodexPacket @{id='gpt-6.3-astra';display_name='GPT-6.3 Astra';reasoning_level='persistent'} $sid @{context=@{used_percentage=27.6}})
 $m=Refresh;Expect $m.effort 'persistent' 'live preferred';Expect $m.context 27.6 'context'
 $new=Join-Path $sandbox834 ('native-'+(New-Id81));New-Directory81 $new;$newSid=[guid]::NewGuid().ToString()
 $cmd=@(Get-Launch82 $new);Expect ($cmd -contains 'model_reasoning_effort="low"') $true 'new setting on launch'
 $m=Refresh;Expect $m.effort 'persistent' 'handover not committed'
 $nativeDir=$new;$m=Refresh;Expect $m.effort 'low' 'switch on commit';Expect $m.effortSource 'launch' 'never use old'
 Write-Meter82 $nativeDir (CodexPacket @{id='gpt-6.3-astra';reasoning_level='xhigh'} $newSid)
 $m=Refresh;Expect $m.effort 'xhigh' 'new reporter';Expect $m.sid $newSid 'new id'
 $nativeMode=$false;$managerId=$sid;$m=Refresh;Expect $m.effortSource 'turn' 'web fallback'
 $nativeMode=$true;$vendor='claude';$nativeDir=Join-Path $sandbox834 'claudebox';New-Directory81 $nativeDir
 $hook=Join-Path $engine 'ClaudeStatus.ps1'
 ( ConvertTo-Text81 @{session_id=$newSid;model=@{display_name='Claude';id='test'};effort=@{level='max'};context_window=@{used_percentage=12.5}} ) | & $psExe -NoProfile -File $hook -Box $nativeDir |Out-Null
 $m=Refresh;Expect $m.effort 'max' 'claude live';Expect $m.effortSource 'live' 'claude source';Expect $m.context 12.5 'claude context'
 ( ConvertTo-Text81 @{session_id=$newSid;model=@{display_name='Claude';id='test'}} ) | & $psExe -NoProfile -File $hook -Box $nativeDir |Out-Null
 $m=Refresh;Expect $m.effortSource 'missing' 'no placeholder escalation'
 Write-Host "PASS $trials meter checks"
}finally{
 $env:CODEX_HOME=$before834
 Remove-Item -LiteralPath $sandbox834 -Recurse -Force
}
