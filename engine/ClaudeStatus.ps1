#requires -Version 5.1
param([Parameter(Mandatory)][string]$Box)
$ErrorActionPreference='Stop'
try{
 . (Join-Path $PSScriptRoot 'Telemetry.ps1')
 $d=ConvertFrom-Json ([Console]::In.ReadToEnd())
 $m=@{sid=[string]$d.session_id;model=Get-Name82 $d.model.display_name $d.model.id;modelId=Get-Name82 $d.model.id;effort=Get-Effort834 $d.effort $d.reasoning_effort $d.model.reasoning_level;context=Get-Percent82 $d.context_window.used_percentage;short=Get-Percent82 $d.rate_limits.five_hour.used_percentage;week=Get-Percent82 $d.rate_limits.seven_day.used_percentage;at=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()}
 if($m.sid -match '^[0-9a-f-]{36}$'){Write-Meter82 $Box $m}
}catch{}
[Console]::Out.WriteLine(' ')
