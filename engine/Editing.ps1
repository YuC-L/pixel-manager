function Invoke-Edit81($T,$Name,$R){
 $googleEdit=($vendor -eq 'antigravity')
 if(!$T.edit -or $T.state -ne 'working' -or $T.qa -or $T.scope -or $T.owner -ne $owner){throw '無修改權限。'}
 $info=Get-Project81 $T.project ''
 if(!(Test-Same81 $info.folder $T.cwd) -or $info.fingerprint -ne $T.rulesHash){throw '專案位置或規範改變，暫停。'}
 if($googleEdit){$approval=Get-AgyApproval842 $T}
 if($Name -eq 'dispatch_claim_files'){
  if($googleEdit -and $R.files -isnot [array]){throw '請用 files 陣列登記。'}
  if($null -eq $R.files -or $R.files.Count -gt 32){throw '清單需在 32 個檔案內。'}
  $paths=@()
  foreach($f in $R.files){
   $path=Get-SafePath81 $T.cwd $f -Editable
   $rel=([string]$f).Replace('\','/')
   if($googleEdit){
    if($f -isnot [string] -or $rel -in $paths){throw '需要不重複的相對路徑。'}
    $null=Assert-AgyTarget842 $T $approval $info $rel
   }
   foreach($other in $b.tasks){
    if($other.id -ne $T.id -and $other.project -eq $T.project -and $other.state -notin 'done','cancelled' -and $rel -in $other.claims){throw "和 $($other.id) 衝突，請先由經理協調。"}
   }
   $paths+=$rel
  }
  if($googleEdit){
   foreach($c in $T.changes){if($c.file -notin $paths){$paths+=$c.file}}
  }
  $T.claims=$paths;Add-Event81 $T '小波' work "已登記 $($paths.Count) 個檔案"
  return @{files=$paths}
 }
 if($Name -ne 'dispatch_edit_file'){throw '不允許的工具。'}
 $rel=([string]$R.path).Replace('\','/')
 if($rel -notin $T.claims -or $null -eq $R.old_text -or $null -eq $R.new_text -or $R.new_text.Length -gt 64000 -or $R.old_text.Length -gt 64000){throw '請先登記完整路徑並核對內容。'}
 if($googleEdit){
  if($R.old_text -isnot [string] -or $R.new_text -isnot [string] -or $R.path -isnot [string]){throw '請傳入文字參數。'}
  if([string]::Equals($R.old_text,$R.new_text,[StringComparison]::Ordinal)){throw '新舊內容相同。'}
  $baseDigest=Assert-AgyTarget842 $T $approval $info $rel
 }
 $p=Get-SafePath81 $T.cwd $rel -Editable
 $enc=[Text.UTF8Encoding]::new($false,$true)
 if(![IO.Directory]::Exists([IO.Path]::GetDirectoryName($p))){throw '僅能寫入已存在的目錄。'}
 $old=[string]$R.old_text;$new=[string]$R.new_text
 if(!$new -and !$old){throw '未指定內容。'}
 if($new.Contains([char]0)){throw '限 UTF-8 文字檔。'}
 if(!$old){
  if($googleEdit -and ($baseDigest -ne 'new' -or [string]::IsNullOrWhiteSpace($new))){throw '請提供新檔的完整內容或既有檔案的原文。'}
  $bytes=$enc.GetBytes($new)
  $stream=[IO.File]::Open($p,'CreateNew','Write','None')
  try{$stream.Write($bytes,0,$bytes.Length)}finally{$stream.Dispose()}
 }else{
  if(![IO.File]::Exists($p) -or ([IO.FileInfo]$p).Length -gt 1048576){throw '無法核對舊檔。'}
  $bytes=[IO.File]::ReadAllBytes($p)
  if($googleEdit -and (Get-AgyDigest842 $bytes) -cne $baseDigest){throw '檔案已變更，暫停寫入。'}
  $orig=$enc.GetString($bytes)
  $pos=$orig.IndexOf($old,[StringComparison]::Ordinal)
  if($pos -lt 0 -or $orig.LastIndexOf($old,[StringComparison]::Ordinal) -ne $pos -or $orig.Contains([char]0)){throw '原文必須完全相符且只有一處。'}
  $updated=$orig.Remove($pos,$old.Length).Insert($pos,$new)
  if([string]::IsNullOrWhiteSpace($updated)){throw '不可清空檔案。'}
  $bytes=$enc.GetBytes($updated)
  if($googleEdit -and ($bytes.Length -gt 1MB -or [string]::IsNullOrWhiteSpace($updated.TrimStart([char]0xfeff)))){throw '寫入結果不能超過 1 MiB 或清空檔案。'}
  $tmp="$p.$(New-Id81).tmp"
  try{
   [IO.File]::WriteAllBytes($tmp,$bytes)
   if(![string]::Equals($enc.GetString([IO.File]::ReadAllBytes($p)),$orig,[StringComparison]::Ordinal)){throw '檔案在編輯期間已改變。'}
   [IO.File]::Replace($tmp,$p,"$tmp.bak")
   [IO.File]::Delete("$tmp.bak")
  }finally{if([IO.File]::Exists($tmp)){[IO.File]::Delete($tmp)}}
 }
 $minus=@();$plus=@()
 if($old){$minus=@($old -split "\r?\n"|ForEach-Object {"- $_"})}
 if($new){$plus=@($new -split "\r?\n"|ForEach-Object {"+ $_"})}
 $T.changes+=@([pscustomobject]@{file=$rel;lines=@(($minus+$plus)|Select-Object -First 80|ForEach-Object {Limit-Text81 $_ 200});plus=$plus.Count;minus=$minus.Count;limited=($minus.Count+$plus.Count -gt 80)})
 if($googleEdit){
  $receipt=$T.changes[-1]
  $receipt|Add-Member NoteProperty before $baseDigest
  $receipt|Add-Member NoteProperty after (Get-AgyDigest842 $bytes)
  $receipt|Add-Member NoteProperty turn $T.turn
  $null=Assert-AgyTarget842 $T $approval $info $rel
  Add-Event81 $T '小波' work "已核對 $rel　SHA-256 $($receipt.after)"
  return @{saved=$rel;sha256=$receipt.after}
 }
 Add-Event81 $T '小波' work "已寫入 $rel"
 @{saved=$rel}
}
function Process-Inbox81($Job){
 if(!$Job.box -or ![IO.Directory]::Exists($Job.box)){return}
 foreach($q in [IO.Directory]::GetFiles($Job.box,'*.req')){
  if([IO.Path]::GetFileName($q) -notmatch '^[a-f0-9]{32}\.req$'){continue}
  $sent=[IO.Path]::ChangeExtension($q,'out')
  $failed=$false;$before=$null;$take=0
  try{
   if(([IO.FileInfo]$q).Length -gt 1200000){throw '請求過大。'}
   $req=Get-Json81 $q
   $nativeInbox=($Job.native -and $Job.role -eq 'manager' -and $vendor -in 'claude','antigravity' -and $nativeMode)
   if($relay83 -and $Job.role -eq 'manager' -and $req.name -notin 'dispatch_relay','dispatch_list','dispatch_report'){throw '交接核對中，限查詢清單、工單及核對。'}
   if($nativeInbox -and $req.name -eq 'dispatch_wait'){
    if(@($req.arguments.PSObject.Properties.Name|Where-Object {$_}).Count){throw 'dispatch_wait 不接受參數。'}
    # Defer only this request, so work, board and terminal remain responsive.
    $elapsed=([DateTime]::UtcNow-[IO.File]::GetLastWriteTimeUtc($q)).TotalSeconds
    if(!$pendingTurns.Count -and $elapsed -ge 0 -and $elapsed -lt 20){continue}
    $text=ConvertTo-Text81 @{available=($pendingTurns.Count -gt 0);count=$pendingTurns.Count}
    Save-Text81 $sent (ConvertTo-Text81 @{failed=$false;text=$text})
    [IO.File]::Delete($q)
    continue
   }
   $spec=$toolDefs|Where-Object name -eq $req.name|Select-Object -First 1
   if(!$spec){throw '工具不在可用清單。'}
   foreach($field in $spec.inputSchema.required){if($null -eq $req.arguments.$field){throw "需要 $field"}}
   foreach($field in $req.arguments.PSObject.Properties.Name){if($field -and $field -notin $spec.inputSchema.properties.PSObject.Properties.Name){throw '工具參數不符。'}}
   if($req.name -eq 'dispatch_relay'){
    if($Job.role -ne 'manager'){throw '僅供經理核對。'}
    if($req.arguments.action -eq 'wait' -and $relay83 -and $Job.native -and !$relay83.halt -and !$relay83.oldOK -and (Get-Side83 $Job) -ne $relay83.side){
     $age=([datetime]::UtcNow-[IO.File]::GetLastWriteTimeUtc($q)).TotalSeconds
     if($age -ge 0 -and $age -lt 15){continue}
    }
    $result=Invoke-Relay83 $Job $req.arguments
    $text=ConvertTo-Text81 $result
    Save-Text81 $sent (ConvertTo-Text81 @{failed=$false;text=$text})
    [IO.File]::Delete($q)
    continue
   }
   if($Job.role -eq 'manager'){
    $before=ConvertTo-Text81 $b
    $notice843=[bool]$Job.notice
    if($nativeInbox -and $vendor -eq 'claude' -and $WebTerminal){
     $signal843=Read-Signal843
     if($signal843.stage -eq 'waking' -or $signal843.automatic){$notice843=$true}
    }
    $result=Invoke-ManagerTool81 $req.name $req.arguments $notice843
    if(!$relay83 -and $nativeInbox -and $req.name -eq 'dispatch_list'){
     $take=$pendingTurns.Count
     $result.notifications=@($pendingTurns|ForEach-Object {$_.text})
    }
   }elseif($Job.role -eq 'edit'){
    if($Job.editFailure842){throw '本回合修改已暫停。'}
    $result=Invoke-Edit81 (Get-Card81 $Job.card) $req.name $req.arguments
   }
   else{throw '無此工具權限。'}
   Save-Board81
   $text=if($result -is [string]){$result}else{ConvertTo-Text81 $result}
  }catch{
   $text=$_.Exception.Message;$failed=$true
   if($Job.role -eq 'edit' -and $vendor -eq 'antigravity'){
    $Job.editFailure842='本回合修改工具失敗，請核對已寫入檔案與未完成項目。'+(Limit-Text81 $text 200)
   }
   if($before){$script:b=ConvertFrom-Json $before}
  }
  [IO.File]::Delete($q)
  Save-Text81 $sent (ConvertTo-Text81 @{failed=$failed;text=$text})
  if(!$failed -and $take){
   $script:pendingTurns=@($pendingTurns|Select-Object -Skip $take)
   $script:clock++
  }
 }
}
