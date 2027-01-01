#requires -Version 5.1
# Isolated state. No user data, CLI launches, or persisted tasks.
param([string]$Base=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$engine=(Resolve-Path -LiteralPath (Join-Path $Base 'engine')).Path
foreach($name in 'Store','Board','Desktop'){. (Join-Path $engine "$name.ps1")}
$script:checked=0
function Check847($Condition,[string]$Name){
 if(!$Condition){throw "FAIL $vendor $Name"}
 $script:checked++
}
function Reject847($Request,$Why){
 $rejected=$false
 try{$null=Invoke-Board81 $Request}catch{$rejected=($_.Exception.Message -match $Why)}
 Check847 $rejected "expected rejection $Why"
}
function Key847($Card,[string]$Action){
 @{op=$Action;id=$Card.id;rev=$Card.rev;key=Get-Key81 $Card}
}
$jobs=@{};$pendingNotices=@{}
foreach($vendor in 'codex','claude','antigravity'){
 $t=[pscustomobject]@{id='T01';code='TASK-001';ref=New-Id81;owner='demo';rev=3;state='done';audit='running';thread=[guid]::NewGuid().ToString();desktop834=@{state='manual'};archived=$false}
 $other=[pscustomobject]@{id='T02';code='TASK-001';ref=New-Id81;owner='demo';rev=3;state='done';archived=$false}
 $b=[pscustomobject]@{tasks=@($t,$other);width=27}
 Reject847 (Key847 $t 'archive') '審查'
 Check847 (!$t.archived -and $t.rev -eq 3) 'active review cannot be archived'
 $t.audit='pass'
 $wrong=Key847 $other 'archive';$wrong.id=$t.id
 Reject847 $wrong '工單已有更新'
 $once=Key847 $t 'archive'
 $null=Invoke-Board81 $once
 Check847 ($t.archived -and !$other.archived) 'only selected row'
 Reject847 $once '版本'
 $null=Invoke-Board81 (Key847 $t 'archive')
 Check847 (!$t.archived -and $t.rev -eq 5) 'restore'
 $t.desktop834.state='sending'
 $drop=Key847 $t 'drop';$drop.confirm=$t.id
 Reject847 $drop '開啟'
 $t.desktop834.state='manual'
 $drop.confirm=$other.id
 Reject847 $drop '卡號'
 $drop.confirm=$t.id
 $null=Invoke-Board81 $drop
 Check847 ($b.tasks.Count -eq 1 -and $b.tasks[0].ref -ceq $other.ref) 'drop by identity'
 if($vendor -eq 'antigravity'){
  Check847 (!(Test-BoardDelete834 $other 'full') -and !(Test-BoardDelete834 $other 'chat')) 'no provider deletion'
 }
}
$art=Invoke-Board81 @{op='retro847';path='unrelated'}
foreach($name in 'idle','dispatch','work','ask','review','return','pass','conflict'){
 $frames=$art.frames.$name
 Check847 ($frames.Count -eq 12 -and !@($frames|Where-Object {$_ -cnotmatch '^[0-9a-f]{11520}$'}).Count) "retro $name"
}
foreach($ui in 'codex','claude'){
 $dir=Join-Path (Join-Path $Base 'ui') $ui
 $index=[IO.File]::ReadAllText((Join-Path $dir 'index.html'))
 $app=[IO.File]::ReadAllText((Join-Path $dir 'app.js'))
 $bridge=[IO.File]::ReadAllText((Join-Path $dir 'bridge.js'))
 Check847 (!$index.Contains('id="classic"') -and !$app.Contains('PM81.classic(') -and !$bridge.Contains('classicMode')) "$ui single board"
 Check847 ($app.Contains('PM81.bind847') -and $bridge.Contains('function commands847') -and $bridge.Contains('function context847')) "$ui shared commands"
}
$client=[IO.File]::ReadAllText((Join-Path $engine 'Client.ps1'))
Check847 ($client.Contains('Show-Menu81') -and $client.Contains('Show-Strip81')) 'native terminal board retained'
"PASS $checked unified board checks"
