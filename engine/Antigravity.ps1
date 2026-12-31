# Antigravity picks up workspace MCP and instructions from --add-dir.
# The only files created by this adapter live inside the session mailbox.
function Get-AgyServerName841([string]$Box) {
 'pixel'+(Get-Hash81 ([IO.Path]::GetFullPath($Box).ToLowerInvariant())).Substring(0,12)
}
function Get-AgyGuide841([switch]$Interactive) {
 $leaf=if($Interactive){'ClaudeManager.md'}else{'Manager.md'}
 $text=[IO.File]::ReadAllText((Join-Path $PSScriptRoot $leaf))
 $text=$text.Replace('Claude Code','Antigravity CLI')
 return "使用本次 Pixel Manager 的 dispatch_* 工具讀取看板與派工。預設唯讀。明確要求程式修改時，先查專案，確認目標，提出 edit=true 並在 files 列出每個相對檔名（1 至 32 個，含新檔）。範圍不明先唯讀查證或詢問。等右側核准後，僅原票可透過看板工具修改。核對 changes、實際檔案和證據，按風險決定是否獨立唯讀審查。禁止直接寫檔、執行外部命令、存取憑證與自行放寬權限。工具未就緒時告知使用者使用 /mcp 核對，請勿自行模擬工單。"+[Environment]::NewLine+$text
}
function Get-AgyMcp841([string]$Role,[string]$Box) {
 if($Role -notin 'manager','edit'){throw '此角色不可使用工作工具。'}
 Assert-Plain81 $Box
 if(![IO.Directory]::Exists($Box)){throw '看板工作階段不存在。'}
 $root841=Join-Path $Box 'agy'
 if(Test-Path -LiteralPath $root841){throw '本次工作設定已存在，請重新啟動。'}
 $active=([IO.Path]::GetFileName($Box) -match '^native(-[a-f0-9]{32})?\z')
 $args841=@('-NoProfile','-NonInteractive','-File',(Join-Path $PSScriptRoot 'Mcp.ps1'),'-Box',$Box,'-Role',$Role,'-Antigravity')
 $servers=@{}
 $servers[(Get-AgyServerName841 $Box)]=@{command=$psExe;args=$args841}
 New-Directory81 $root841
 $scope841=Join-Path $root841 '.agents'
 New-Directory81 $scope841
 Save-Text81 (Join-Path $scope841 'mcp_config.json') (ConvertTo-Text81 @{mcpServers=$servers})
 if($Role -eq 'manager'){Save-Text81 (Join-Path $root841 'AGENTS.md') (Get-AgyGuide841 -Interactive:$active)}
 @('--no-server','--add-dir',$root841)
}
function Remove-AgyMcp841([string]$Box) {
 if(!$Box){return}
 $base=Join-Path $Box 'agy'
 if(![IO.Directory]::Exists($base)){return}
 try{
  Assert-Plain81 $Box
  Assert-Plain81 $base
  $scope841=Join-Path $base '.agents'
  Assert-Plain81 $scope841
  foreach($target in @((Join-Path $scope841 'mcp_config.json'),(Join-Path $base 'AGENTS.md'))){
   Assert-Plain81 $target
   if([IO.File]::Exists($target)){[IO.File]::Delete($target)}
  }
  foreach($dir in $scope841,$base){
   if([IO.Directory]::Exists($dir) -and ![IO.Directory]::GetFileSystemEntries($dir).Length){[IO.Directory]::Delete($dir)}
  }
 }catch{Write-Warning '部分 Antigravity 暫存設定仍在使用，已保留。'}
}

# Only the Google manager advertises the required per-ticket file list.
function Set-AgyPlanSchema842($Tools){
 foreach($spec in $Tools){
  if($spec.name -notin 'dispatch_plan','dispatch_tickets'){continue}
  $fields=$spec.inputSchema.properties.tickets.items.properties
  $fields.edit.description='Default false. For explicit local edits only, set true and list every proposed path in files. Wait for board approval.'
  $fields|Add-Member NoteProperty files ([pscustomobject]@{
   type='array';minItems=1;maxItems=32;items=@{type='string';minLength=1;maxLength=260}
   description='Only for edit=true. Exact project-relative UTF-8 paths. Include new files, without globs or directories.'
  })
 }
}
function Get-AgyDigest842([byte[]]$Bytes){
 $hash=[Security.Cryptography.SHA256]::Create()
 try{[BitConverter]::ToString($hash.ComputeHash($Bytes)).Replace('-','').ToLowerInvariant()}finally{$hash.Dispose()}
}
function Get-AgyTarget842($Info,$Name){
 if($Name -isnot [string] -or $Name -match '[\p{Cf}\p{Cc}\p{Zl}\p{Zp}]|~[0-9]' -or $Name -ne $Name.Trim()){throw '請使用完整、可見的相對檔名。'}
 $rel=$Name.Replace('\','/')
 $p=Get-SafePath81 $Info.folder $rel -Editable
 if(![IO.Directory]::Exists([IO.Path]::GetDirectoryName($p)) -or [IO.Directory]::Exists($p)){throw "請指定現有目錄中的檔案 $rel"}
 $rules=$Info
 if($rel.Contains('/')){$rules=Get-Project81 $Info.project $rel.Substring(0,$rel.LastIndexOf('/'))}
 $digest='new'
 if([IO.File]::Exists($p)){
  if(([IO.FileInfo]$p).Length -gt 1MB){throw "檔案超過 1 MiB 上限 $rel"}
  $raw=[IO.File]::ReadAllBytes($p)
  if([Text.UTF8Encoding]::new($false,$true).GetString($raw).Contains([char]0)){throw "限 UTF-8 文字檔 $rel"}
  $digest=Get-AgyDigest842 $raw
 }
 [pscustomobject]@{file=$rel;sha256=$digest;rules=$rules.fingerprint}
}
function Get-AgyScope842($Info,$Files){
 if($Files -isnot [array] -or !$Files.Count -or $Files.Count -gt 32){throw '修改票需要 files 清單，列出 1 至 32 個專案相對檔名。範圍未定時請先唯讀查詢。'}
 $seen=@{}
 foreach($name in $Files){
  $target=Get-AgyTarget842 $Info $name
  if($seen.ContainsKey($target.file)){throw '修改清單中有重複路徑。'}
  $seen[$target.file]=$true
  $target
 }
}
function Get-AgyApproval842($T){
 if(!$T.edit -or $T.qa -or $T.legacy -or $T.scope -or !$T.approval842){throw '未取得修改方案核准。'}
 $plans=@($b.plans|Where-Object {$_.id -ceq $T.approval842 -and $_.state -eq 'launched'})
 if($plans.Count -ne 1){throw '找不到原核准方案。'}
 $items=@($plans[0].tickets|Where-Object {$_.edit -and $_.cardRef -ceq $T.ref -and $_.project -ceq $T.project -and $_.code -ceq $T.code -and $_.rulesHash -ceq $T.rulesHash})
 if($items.Count -ne 1 -or !$items[0].targets -or ![string]::Equals($items[0].details,$T.details,[StringComparison]::Ordinal)){throw '工單與核准範圍不符。'}
 $items[0]
}
function Assert-AgyTarget842($T,$Approval,$Info,$Relative){
 $entries=@($Approval.targets|Where-Object {[string]::Equals($_.file,$Relative,[StringComparison]::Ordinal)})
 if($entries.Count -ne 1){throw "檔案未列在核准方案 $Relative"}
 $current=Get-AgyTarget842 $Info $Relative
 $expected=$entries[0].sha256
 foreach($change in $T.changes){
  if($change.file -cne $Relative){continue}
  if($change.before -cne $expected -or $change.after -cnotmatch '^[a-f0-9]{64}$'){throw '修改紀錄不連續，請先核對。'}
  $expected=$change.after
 }
 if($current.rules -cne $entries[0].rules -or $current.sha256 -cne $expected){throw "檔案或規範已變更，請重新核對 $Relative"}
 $expected
}
function Assert-AgyDelivery842($T){
 if($vendor -ne 'antigravity' -or !$T.edit){return}
 $approval=Get-AgyApproval842 $T
 $info=Get-Project81 $T.project ''
 if(!(Test-Same81 $info.folder $T.cwd) -or $info.fingerprint -ne $T.rulesHash){throw '專案位置或規範已改變。'}
 if(!($T.evidence -is [string]) -or !$T.evidence.Trim() -or !$T.changes.Count){throw '缺少實際修改或驗證證據，請核對原工單。'}
 $net=$false;$fresh=$false
 $visited=@{}
 foreach($c in $T.changes){
  if($c.turn -eq $T.turn){$fresh=$true}
  if($visited.ContainsKey($c.file)){continue}
  $visited[$c.file]=$true
  $final=Assert-AgyTarget842 $T $approval $info $c.file
  if($final -cne $c.before){$net=$true}
  if($T.evidence.Replace('\','/').IndexOf($c.file,[StringComparison]::Ordinal) -lt 0){throw "驗證證據缺少實際修改的檔案 $($c.file)"}
 }
 if(!$fresh -or !$net){throw '本回合沒有可核對的實際修改，不能提交驗收。'}
}
function Get-AgyReceipts842($T){
 foreach($c in $T.changes){
  "$($c.file)  +$($c.plus) -$($c.minus)  SHA-256 $($c.before) → $($c.after)"
 }
}

