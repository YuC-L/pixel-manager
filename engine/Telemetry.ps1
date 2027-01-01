# Only display measurements actually supplied by the active CLI.
function Get-Percent82 {
 foreach($x in $args){
  if($null -ne $x -and "$x" -match '^\d+(\.\d+)?$'){
   $v=[double]$x
   if($v -le 100){return [math]::Round($v,1)}
  }
 }
 return $null
}
function Get-Name82 {
 foreach($x in $args){if($x -is [string] -and $x -match '^[\w .:/()@+_\[\]-]{1,127}\z'){return $x.Trim()}}
 return ''
}
# Only accept a level string. Status providers also use objects such as {level:"high"}.
function Get-Effort834 {
 foreach($item in $args){
  if($null -eq $item){continue}
  $level=if($item -is [string]){$item}else{$item.level}
  if($level -isnot [string]){continue}
  $level=$level.Trim()
  if($level -match '^[a-zA-Z0-9][a-zA-Z0-9 ._+-]{0,47}\z' -and $level -notin 'null','unknown','undefined','unavailable'){return $level}
 }
 return ''
}
function Get-CodexEffort834($Thread){
 # In the MCP statusline payload this is thread.model.reasoning_level.
 Get-Effort834 $Thread.model.reasoning_level $Thread.model.reasoningLevel $Thread.reasoning_level $Thread.reasoningLevel `
  $Thread.reasoning_effort $Thread.reasoningEffort $Thread.model.reasoning_effort $Thread.model.reasoningEffort `
  $Thread.model.reasoning.effort $Thread.reasoning.effort $Thread.model.effort $Thread.effort
}
function Write-Meter82($Folder,$Info,[ValidateSet('metrics82.json','signal843.json','wake843.json')][string]$Leaf='metrics82.json'){
 $dest=Join-Path $Folder $Leaf
 $tmp=Join-Path $Folder ([guid]::NewGuid().ToString('N')+'.tmp')
 try{
  [IO.File]::WriteAllText($tmp,(ConvertTo-Json $Info -Depth 4 -Compress),[Text.UTF8Encoding]::new($false))
  if([IO.File]::Exists($dest)){[IO.File]::Replace($tmp,$dest,"$tmp.bak");[IO.File]::Delete("$tmp.bak")}else{[IO.File]::Move($tmp,$dest)}
 }finally{if([IO.File]::Exists($tmp)){[IO.File]::Delete($tmp)}}
}
function Get-CodexMeter82($Ctx){
 $th=$Ctx.thread;$u=$th.usage.context
 $level=Get-Percent82 $u.used_percentage $u.used_percent $th.usage.context_window.used_percentage $th.usage.context_window.used_percent $th.context_window.used_percentage $th.context_window_used_percent
 if($null -eq $level -and $null -ne $u.remaining_percentage){$level=Get-Percent82 (100-$u.remaining_percentage)}
 $m=@{sid=[string]$th.id;context=$level;model=Get-Name82 $th.model.display_name $th.model.id $th.model.slug $th.model $th.model_name;modelId=Get-Name82 $th.model.id $th.model.slug $th.model;effort=Get-CodexEffort834 $th;short=$null;week=$null;at=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()}
 foreach($p in $Ctx.account.rate_limits){
  if($p.limit_id -eq 'codex' -or !$p.limit_id){
   foreach($w in $p.primary_limit,$p.secondary_limit,$p.primary,$p.secondary){
    if(!$w){continue}
    $v=Get-Percent82 $w.used_percent $w.used_percentage
    if($w.window_minutes -eq 300){$m.short=$v}
    if($w.window_minutes -eq 10080){$m.week=$v}
   }
  }
 }
 return $m
}
