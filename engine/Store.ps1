# All mutations are serialized by the coordinator holding this board's exclusive lease.
. (Join-Path $PSScriptRoot 'Session843.ps1')
function New-Id81 { [guid]::NewGuid().ToString('N') }
function Get-Time81 { [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }
function Get-Hash81([string]$Text){
 $hash=[Security.Cryptography.SHA256]::Create()
 try{[BitConverter]::ToString($hash.ComputeHash([Text.Encoding]::UTF8.GetBytes($Text))).Replace('-','').ToLowerInvariant()}finally{$hash.Dispose()}
}
function ConvertTo-Text81($Value){ConvertTo-Json -InputObject $Value -Depth 32 -Compress}
function Limit-Text81($Value,$Limit=1200){
 $s=([string]$Value -replace '[\x00-\x08\x0b-\x1f\x7f\u202a-\u202e\u2066-\u2069]','').Trim()
 if($s.Length -gt $Limit){return ($s.Substring(0,$Limit)+'…')}
 $s
}
function Test-Id81([string]$Id){$Id -match '^[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}\z'}
function Assert-Plain81($Path){
 if([IO.File]::Exists($Path) -or [IO.Directory]::Exists($Path)){
  if([IO.File]::GetAttributes($Path) -band [IO.FileAttributes]::ReparsePoint){throw "請使用一般本機檔案或目錄 $Path"}
 }
}
function New-Directory81($Path){
 Assert-Plain81 $Path
 [void][IO.Directory]::CreateDirectory($Path)
}
function Save-Text81($Path,[string]$Text){
 Assert-Plain81 $Path
 $tmp="$Path.$(New-Id81).tmp"
 try{
  [IO.File]::WriteAllText($tmp,$Text,[Text.UTF8Encoding]::new($false))
  if([IO.File]::Exists($Path)){[IO.File]::Replace($tmp,$Path,"$tmp.bak");[IO.File]::Delete("$tmp.bak")}else{[IO.File]::Move($tmp,$Path)}
 }finally{if([IO.File]::Exists($tmp)){[IO.File]::Delete($tmp)}}
}
function Get-Json81($Path){
 Assert-Plain81 $Path
 ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($Path))
}
function Test-Same81([string]$P,[string]$Q){
 [IO.Path]::GetFullPath($P).TrimEnd('\','/') -eq [IO.Path]::GetFullPath($Q).TrimEnd('\','/')
}
function Get-SafePath81($Base,[string]$Relative,[switch]$Editable){
 if(!$Relative -or $Relative.Length -gt 260 -or [IO.Path]::IsPathRooted($Relative) -or $Relative -match '[<>:"|?*\x00-\x1f]'){throw '需要專案內的相對路徑。'}
 $p=$Base;Assert-Plain81 $p
 foreach($k in ($Relative -split '[\\/]')){
  if(!$k -or $k -match '^\.|[. ]$|^(node_modules|manager-task|con|prn|aux|nul|com[0-9]|lpt[0-9])(\.|$)'){throw '不允許此路徑。'}
  if($Editable -and $k -match '^(agents(\.override)?|claude(\.local)?|gemini)\.md$|(\.pem|\.key|\.pfx|\.p12|\.exe|\.dll|\.env)$|credential|password|secret|token|private'){throw '規範、憑證、私密或可執行檔不屬於編輯範圍。'}
  $p=Join-Path $p $k;Assert-Plain81 $p
 }
 $p
}
function Get-Projects81 {
 if(!$central){return [IO.Path]::GetFileName($work)}
 foreach($dir in ([IO.DirectoryInfo]$root).GetDirectories()){
  if($dir.Name -notmatch '^\.|^(manager|manager-task|node_modules)$' -and !($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)){ $dir.Name }
 }
}
function Get-Project81([string]$Name,[string]$Repo,[switch]$Discover){
 if(!$Name -and !$central){$Name=[IO.Path]::GetFileName($work)}
 $found=@(Get-Projects81|Where-Object {$_ -eq $Name})
 if($found.Count -ne 1){throw '找不到指定的專案，請用 dispatch_projects 核對。'}
 $name=$found[0];$base=if($central){Join-Path $root $name}else{$work};Assert-Plain81 $base
 $area=$base;$dirs=@($base);$repo=([string]$repo).Replace('\','/')
 if($repo){
  $area=Get-SafePath81 $base $repo
  if(![IO.Directory]::Exists($area)){throw '指定範圍不存在。'}
  $p=$base;foreach($k in ($repo -split '/')){$p=Join-Path $p $k;$dirs+=$p}
 }
 $rules=@();$total=0
 foreach($p in $dirs){
  $names=@('AGENTS.md')
  if([IO.File]::Exists((Join-Path $p 'AGENTS.override.md'))){$names=@('AGENTS.override.md')}
  if($vendor -eq 'claude'){$names+=@('CLAUDE.md','.claude/CLAUDE.md')}
  if($vendor -eq 'antigravity'){$names+='GEMINI.md'}
  foreach($n in $names){
   $f=Join-Path $p $n
   if(![IO.File]::Exists($f)){continue}
   if($n.Contains('/')){Assert-Plain81 ([IO.Path]::GetDirectoryName($f))}
   Assert-Plain81 $f
   $total+=([IO.FileInfo]$f).Length
   if($total -gt 98304){throw '規範合計超過 96 KiB，請先由經理確認。'}
   $s=[IO.File]::ReadAllText($f,[Text.UTF8Encoding]::new($false,$true))
   $rules+=[pscustomobject]@{path=$f;scope=$p;hash=Get-Hash81 $s;text=$s}
  }
 }
 $repos=@()
 if($Discover){
  $wave=@($base)
  for($i=0;$i -lt 3 -and $wave.Count;$i++){
   $later=@()
   foreach($p in $wave){
    foreach($d in ([IO.DirectoryInfo]$p).GetDirectories()){
     if($d.Name -match '^\.|^(__pycache__|venv|node_modules|build|dist)$' -or ($d.Attributes -band [IO.FileAttributes]::ReparsePoint)){continue}
     if(Test-Path -LiteralPath (Join-Path $d.FullName '.git')){$repos+=$d.FullName.Substring($base.Length+1).Replace('\','/')}
     if($later.Count -lt 120){$later+=$d.FullName}
    }
   }
   $wave=$later
  }
 }
 [pscustomobject]@{project=$name;folder=$base;scope=$repo;scope_dir=$area;repositories=$repos;projectRules=$rules;fingerprint=Get-Hash81 (ConvertTo-Text81 $rules)}
}
# Visible sequence numbers are local to this board. Never reuse internal references.
function Initialize-Counters845 {
 if($vendor -notin 'codex','claude'){return}
 if(!$b.PSObject.Properties['taskSeq844']){
  # Preserve the high water mark on pre-8.4.4 boards, including removed cards.
  Add-Member -InputObject $b -NotePropertyName taskSeq844 -NotePropertyValue ([long]$b.seq)
 }
 if(!$b.PSObject.Properties['qaSeq845']){
  $last=0L
  foreach($ticket in $b.tasks){
   if($ticket.qa -and $ticket.code -match '^QA-([0-9]{1,12})$'){$last=[Math]::Max($last,[long]$Matches[1])}
  }
  Add-Member -InputObject $b -NotePropertyName qaSeq845 -NotePropertyValue $last
 }
}
function Get-ReviewCode845 {
 if($vendor -notin 'codex','claude'){return "QA-$($b.seq+1)"}
 Initialize-Counters845
 $next=[long]$b.qaSeq845
 do{$next++;$code='QA-{0:D3}' -f $next}while($b.tasks.code -contains $code)
 $b.qaSeq845=$next
 $code
}
function Get-Display845($Ticket){
 if($vendor -notin 'codex','claude' -or !$Ticket.code){return $Ticket.id}
 return $Ticket.code
}
function Get-DisplayIds845($Ids){
 foreach($id in $Ids){
  $t=$b.tasks|Where-Object id -eq $id|Select-Object -First 1
  if($t){Get-Display845 $t}else{'已移除的工單'}
 }
}
function Get-Title845($Ticket){
 if($vendor -in 'codex','claude' -and $Ticket.qa -and $Ticket.title -match '^審查 T[0-9]+(、T[0-9]+)*$'){
  $names=if($Ticket.names845){$Ticket.names845}else{Get-DisplayIds845 $Ticket.sources}
  return '審查 '+($names -join '、')
 }
 return $Ticket.title
}
function Initialize-Board81 {
 $script:visitSeq832=0
 $script:visits832=@()
 $script:central=Test-Same81 $work (Join-Path $root 'manager')
 $script:store=Join-Path (Join-Path $home81 $vendor) (Get-Hash81 ($work.ToLowerInvariant())).Substring(0,18)
 $script:taskDir=if($central){Join-Path $root 'manager-task'}else{Join-Path $store 'tasks'}
 if($central -and $vendor -eq 'claude'){$script:taskDir=Join-Path $taskDir 'Claude'}
 if($central -and $vendor -eq 'antigravity'){$script:taskDir=Join-Path $taskDir 'Antigravity'}
 New-Directory81 $store;New-Directory81 $taskDir
 $script:db=Join-Path $store 'board.json'
 try{$script:lease=[IO.File]::Open((Join-Path $store 'board.lock'),'OpenOrCreate','ReadWrite','None')}catch{throw '此專案已有經理，請回到原視窗，或檢查資料夾的權限。'}
 Assert-Plain81 $db
 if([IO.File]::Exists($db)){
  $script:b=Get-Json81 $db
  if($b.schema -ne 81 -or $b.vendor -ne $vendor -or !(Test-Same81 $b.work $work)){throw '無法核對看板。已保留資料。'}
  foreach($t in $b.tasks){
   if($t.audit -eq 'running'){$t.audit='blocked'}
   if($t.state -eq 'ask' -and !$t.reply -and !$t.archived -and !$t.legacy){$t.owner='waiting'}
   if($t.state -in 'queued','working'){
    $t.state='interrupted';$t.rev++;$t.summary='上次工作中斷，請核對執行結果再從原卡接續。'
   }
   if($t.reply -and $t.reply.delivery -in 'sent','read'){$t.reply.delivery='unknown'}
  }
 }else{
  $script:b=[pscustomobject]@{schema=81;vendor=$vendor;work=$work;round=1;seq=0;tasks=@();plans=@();memories=@();notes=@();models=[pscustomobject]@{manager=$null;worker=$null;reviewer=$null};budget=0;managerTokens=0;cue=$null;width=35;teamNote=''}
 }
 Initialize-Counters845
 $script:owner=New-Id81
 foreach($t in $b.tasks){if($t.owner -eq 'waiting'){$t.owner=$owner;$t.rev++}}
 $script:messages=@();$script:pendingTurns=@();$script:jobs=@{};$script:managerId='';$script:seen=@{};$script:pendingNotices=@{}
 $script:clock=0;$script:catalog=@();$script:quit=$false;$script:managerBusy=$false
 $script:run=Join-Path $store ('run-'+$owner);New-Directory81 $run
 Save-Board81
}
function Save-Board81 {
 $raw=ConvertTo-Text81 $b
 if($raw.Length -gt 24000000){throw '看板過大，請先匯出已完成工作。'}
 Save-Text81 $db $raw
 $script:openDirty834=$true
 $script:clock++
}
function Add-Chat81($Who,[string]$Text){
 $script:messages=@(@($messages)+@([pscustomobject]@{who=$Who;text=(Limit-Text81 $Text 30000);at=Get-Time81})|Select-Object -Last 100)
 $script:clock++
}
function Get-Card81($Id,$Rev=$null){
 $a=@($b.tasks|Where-Object id -eq $Id)
 if($a.Count -ne 1){throw '請重新選擇工單。'}
 if($null -ne $Rev -and $a[0].rev -ne $Rev){throw '工單版本已變動，請重新核對。'}
 $a[0]
}
function Get-TaskPath81($T){
 $p=Get-SafePath81 $taskDir $T.project
 New-Directory81 $p
 $folder=Get-SafePath81 $p ($T.code+'-'+$T.ref.Substring(0,12))
 New-Directory81 $folder
 $folder
}
function Add-Event81($T,$By,$Scene,$Text){
 $T.rev++;$T.updated=Get-Time81
 $T.summary=Limit-Text81 $Text 1600
 $entry=[pscustomobject]@{by=$By;scene=$Scene;text=$T.summary;at=$T.updated}
 $T.trail=@(@($T.trail)+@($entry)|Select-Object -Last 100)
 $b.cue=[pscustomobject]@{id=$T.id;at=$T.updated;stage=$Scene}
 if($Scene -eq 'dispatch'){
  $script:visitSeq832++
  $kind=if($T.qa){'audit'}else{'dispatch'}
  $script:visits832=@($script:visits832|Select-Object -Last 15)+@([pscustomobject]@{seq=$script:visitSeq832;at=$T.updated;kind=$kind;batch=$T.batch})
 }
}
function Get-Model81($T){
 $kind=if(!$T){'manager'}elseif($T.qa){'reviewer'}else{'worker'}
 if($T -and $T.model){return [pscustomobject]@{model=$T.model;effort=$T.effort}}
 $m=$b.models.$kind
 if($T -and $T.effort){return [pscustomobject]@{model=$m.model;effort=$T.effort}}
 $m
}
function Get-History81($T){
 "$($T.code)　$($T.title)`n`n$($T.details)`n`n"+(($T.trail|ForEach-Object {"## $($_.by)　$([DateTimeOffset]::FromUnixTimeMilliseconds([long]$_.at).LocalDateTime.ToString('MM-dd HH:mm'))`n`n$($_.text)"}) -join "`n`n")+"`n`n## 證據`n`n$($T.evidence)"
}
function Get-Usage81([string]$Project){
 $list=@($b.tasks|Where-Object {!$Project -or $_.project -eq $Project})
 $known=0;$sum=0;$worker=0;$qa=0
 foreach($t in $list){if($null -ne $t.tokens){$known++;$sum+=$t.tokens;if($t.qa){$qa+=$t.tokens}else{$worker+=$t.tokens}}}
 [ordered]@{total=$sum;known=$known;missing=$list.Count-$known;budget=$b.budget;roles=[ordered]@{worker=$worker;reviewer=$qa};manager=$b.managerTokens;cards=@($list|Select-Object id,project,tokens)}
}
# Only a confirmed new round on an empty board resets both display counters.
# Permanent T identifiers, references and folder suffixes must never be reset.
function Test-TaskCounter844 {
 return ($vendor -in 'codex','claude' -and $null -ne $b.PSObject.Properties['taskSeq844'])
}
function Test-StaleNumber844($Plan){
 if(!(Test-TaskCounter844)){return $false}
 foreach($ticket in $Plan.tickets){
  if($ticket.autoTask844 -and [long]$ticket.autoTask844 -le [long]$b.taskSeq844){return $true}
 }
 return $false
}
function Get-NextTaskNumber844([long]$From,$Reserved){
 do{
  $From++
  $candidate='TASK-{0:D3}' -f $From
 }while($Reserved -contains $candidate -or $b.tasks.code -contains $candidate)
 $From
}
function New-Card81($Item,$Info,$Batch,$Limit,$Links,$QA=''){
 $number844=0L
 if(Test-TaskCounter844){
  if(!$Item.code){$number844=Get-NextTaskNumber844 $b.taskSeq844 @()}
  elseif($Item.autoTask844){$number844=[long]$Item.autoTask844}
  if($number844){$b.taskSeq844=$number844}
 }
 $b.seq++;$id='T{0:D2}' -f [int]$b.seq
 $code=if($Item.code){[string]$Item.code}elseif($number844){'TASK-{0:D3}' -f $number844}else{'TASK-{0:D3}' -f [int]$b.seq}
 $ticket=[pscustomobject]@{id=$id;code=$code;ref=New-Id81;rev=0;round=$b.round;batch=$Batch;limit=$Limit;after=@($Links);title=[string]$Item.title;details=[string]$Item.details;project=$Info.project;cwd=$Info.folder;scope=$Info.scope;scopeDir=$Info.scope_dir;rulesHash=$Info.fingerprint;rules=@($Info.projectRules|ForEach-Object {$_.path});edit=[bool]$Item.edit;model=$Item.model;effort=$Item.effort;state='queued';updated=Get-Time81;thread='';qa=$QA;sources=@();audit='';attempts=0;autoFix=0;fixing=$false;archived=$false;owner=$owner;message='';summary='';question='';reply=$null;trail=@();evidence='';tokens=$null;claims=@();changes=@();turn=0;result='';role='';lastError='';legacy=$false;usedModel='';usedEffort=''}
 $b.tasks+=@($ticket)
 Add-Event81 $ticket '迪西' 'dispatch' '已派工，等候空位或前置工單。'
 $p=Get-TaskPath81 $ticket
 Save-Text81 (Join-Path $p 'request.md') ("# $code　$($ticket.title)`n`n$($ticket.details)`n`n$($ticket.cwd)`n$($ticket.scopeDir)`n"+($ticket.rules -join "`n"))
 $ticket
}

# The pane transport publishes immutable UTF-8 packets. Retry only file I/O,
# never the handler that dispatches a job, replies, archives, or deletes.
function Test-PaneLock834($Exception){
 $reason=$Exception.GetBaseException()
 if($reason -isnot [IO.IOException]){return $false}
 $code=$reason.HResult -band 65535
 return ($code -in 32,33 -or ($env:OS -ne 'Windows_NT' -and $code -eq 11))
}
function Invoke-PaneIo834([scriptblock]$Operation,[int]$LimitMs=4200){
 $watch=[Diagnostics.Stopwatch]::StartNew()
 $backoff=18
 while($true){
  try{return (& $Operation)}
  catch{
   if(!(Test-PaneLock834 $_.Exception)){throw}
   $left=$LimitMs-$watch.ElapsedMilliseconds
   if($left -le 0){throw}
   [Threading.Thread]::Sleep([int][Math]::Min([long]$backoff,[long]$left))
   $backoff=[Math]::Min(200,[int]($backoff*1.7))
  }
 }
}
function Read-PaneJson834([string]$Packet,[int]$LimitMs=4200){
 $text=Invoke-PaneIo834 -LimitMs $LimitMs -Operation {
  Assert-Plain81 $Packet
  $share=[IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete
  $stream=[IO.File]::Open($Packet,[IO.FileMode]::Open,[IO.FileAccess]::Read,$share)
  try{
   $reader=[IO.StreamReader]::new($stream,[Text.UTF8Encoding]::new($false,$true),$true)
   try{$reader.ReadToEnd()}finally{$reader.Dispose()}
  }finally{$stream.Dispose()}
 }
 ConvertFrom-Json -InputObject $text -ErrorAction Stop
}
function Publish-Pane834([string]$Packet,[string]$Body){
 Assert-Plain81 $Packet
 $tmp=Join-Path ([IO.Path]::GetDirectoryName($Packet)) ((New-Id81)+'.tmp')
 try{
  [IO.File]::WriteAllText($tmp,$Body,[Text.UTF8Encoding]::new($false))
  # Create a unique file once. No overwrite of an earlier packet.
  Invoke-PaneIo834 -Operation { [IO.File]::Move($tmp,$Packet) }
 }finally{
  if([IO.File]::Exists($tmp)){Clear-PaneFile834 $tmp}
 }
}
function Clear-PaneFile834([string]$Packet){
 # A consumed response is final even if cleanup has to wait until shutdown.
 try{Invoke-PaneIo834 -LimitMs 160 -Operation { [IO.File]::Delete($Packet) }}
 catch{if(!(Test-PaneLock834 $_.Exception)){throw}}
}
