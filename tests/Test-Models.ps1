#requires -Version 5.1
param([string]$Base=(Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference='Stop'
$engine=Join-Path $Base 'engine'
$utf=[Text.UTF8Encoding]::new($false)
foreach($unit in 'Store','Dispatch','Workers','Desktop','Board','Telemetry','Handoff'){. (Join-Path $engine "$unit.ps1")}
$script:checks=0
function Assert-PreviewCase($Yes,$Title){if(!$Yes){throw "FAIL $Title"};$script:checks++}
function Assert-PreviewDenied([scriptblock]$Command,$Title){
 $denied=$false
 try{ $null=& $Command }catch{$denied=$true}
 Assert-PreviewCase $denied $Title
}
function Invoke-Server81($Action){
 if($Action -ne 'catalog' -or $failGet){throw 'private internal data'}
 [pscustomobject]@{model='new-test.A';efforts=@('low','medium','ultra','persistent','per','new-effort','--bad',"x`"bad",@{e=1})}
 [pscustomobject]@{model='other';efforts=@('low')}
 [pscustomobject]@{model='--invalid';efforts=@('low')}
}
function Read-ClaudeCatalogPreview(){
 ConvertFrom-ClaudeListPreview @(
  [pscustomobject]@{value='default';supportedEffortLevels=@('medium')},
  [pscustomobject]@{value='opus[1m]';supportsEffort=$true;supportedEffortLevels=@('medium','xhigh','future')},
  [pscustomobject]@{value='no-report'},
  [pscustomobject]@{value='no-effort';supportsEffort=$false;supportedEffortLevels=@('wrong')})
}
function Set-TestChoice($Scope,$Model,$Level){
 $null=Invoke-Board81 ([pscustomobject]@{op='model';scope=$Scope;model=$Model;effort=$Level})
}
$script:catalog=@()
$vendor='codex'
$nativeMode=$false
$pendingTurns=@()
$managerBusy=$false
$b=[pscustomobject]@{models=[pscustomobject]@{manager=$null;worker=$null;reviewer=$null};economy843=$false}
$d=Invoke-Board81 @{op='catalog'}
Assert-PreviewCase ($d.catalog.Count -eq 2 -and $d.catalog[0].efforts.Count -eq 6) 'sanitize catalog'
foreach($level in 'ultra','persistent','per','new-effort'){
 foreach($role in 'manager','worker','reviewer'){
  Set-TestChoice $role 'new-test.A' $level
  $actual=@(Get-ModelArgs81 $b.models.$role)
  Assert-PreviewCase (($actual -join ' ') -ceq ('--model new-test.A -c model_reasoning_effort="'+$level+'"')) "$role $level"
 }
}
Assert-PreviewDenied {Set-TestChoice 'manager' 'other' 'persistent'} 'no cross-model effort'
Assert-PreviewDenied {Set-TestChoice 'manager' 'new-test.A' 'Per'} 'preserve exact casing'
Assert-PreviewDenied {Set-TestChoice 'manager' 'new-test.A' 'bad"}'} 'reject injection'
Assert-PreviewDenied {Set-TestChoice 'manager' 'new-test.A' 'unknown'} 'unreported level'
Assert-PreviewDenied {Set-TestChoice 'manager' '--invalid' 'low'} 'flag as model'
Assert-PreviewDenied {Test-Model81 'new-test.A' @('per')} 'array effort'
Assert-PreviewDenied {Test-Model81 '' 'low'} 'no effort without model'
Assert-PreviewCase ($b.models.manager.effort -ceq 'new-effort') 'unchanged on error'
$b.economy843=$true
Assert-PreviewCase ((Get-ModelArgs81 $b.models.manager) -contains 'model_reasoning_effort="medium"') 'economy'
Assert-PreviewDenied {Set-TestChoice 'worker' 'other' ''} 'no forced unsupported medium'
$b.economy843=$false
$script:catalogTickPreview=1
$failGet=$true
Assert-PreviewDenied {Get-ModelArgs81 $b.models.manager} 'expired invalidated'
$d=Invoke-Board81 @{op='catalog'}
Assert-PreviewCase (!$d.catalog.Count -and $d.problem -and $d.problem -notmatch 'private') 'no cache reuse and no raw error'
Assert-PreviewCase ($b.models.manager.model -ceq 'new-test.A') 'failed query keeps saved choice'
$failGet=$false
$vendor='claude'
$d=Invoke-Board81 @{op='catalog'}
Assert-PreviewCase ($d.catalog.Count -eq 3 -and !$d.catalog[1].efforts.Count -and !$d.catalog[2].efforts.Count) 'optional levels'
foreach($role in 'manager','worker','reviewer'){
 Set-TestChoice $role 'opus[1m]' 'future'
 Assert-PreviewCase (((Get-ModelArgs81 $b.models.$role) -join ' ') -ceq '--model opus[1m] --effort future') 'native claude argv'
}
Assert-PreviewDenied {Set-TestChoice 'manager' 'new-test.A' 'persistent'} 'no cross provider'
Assert-PreviewDenied {Set-TestChoice 'worker' 'no-report' 'high'} 'absent capability'
Set-TestChoice 'manager' 'no-report' ''
Assert-PreviewCase (((Get-ModelArgs81 $b.models.manager) -join ' ') -ceq '--model no-report') 'model default'
Set-TestChoice 'manager' '' ''
Assert-PreviewCase ($null -eq $b.models.manager -and !(Get-ModelArgs81 $null)) 'CLI default'
"PASS $checks model checks"
