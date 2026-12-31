# Antigravity picks up workspace MCP and instructions from --add-dir.
# The only files created by this adapter live inside the session mailbox.
function Get-AgyServerName841([string]$Box) {
 'pixel'+(Get-Hash81 ([IO.Path]::GetFullPath($Box).ToLowerInvariant())).Substring(0,12)
}
function Get-AgyGuide841([switch]$Interactive) {
 $leaf=if($Interactive){'ClaudeManager.md'}else{'Manager.md'}
 $text=[IO.File]::ReadAllText((Join-Path $PSScriptRoot $leaf))
 $text=$text.Replace('Claude Code','Antigravity CLI').Replace('只有使用者明確要求本機修改才能提出 edit=true 方案。','此平台僅接受唯讀工單，不能派出 edit=true。')
 return "使用本次 Pixel Manager 的 dispatch_* 工具讀取看板與派工。只處理唯讀工作。禁止修改專案檔、執行外部命令、存取憑證與自行放寬權限。工具未就緒時告知使用者使用 /mcp 核對，請勿自行模擬工單。"+[Environment]::NewLine+$text
}
function Get-AgyMcp841([string]$Role,[string]$Box) {
 if($Role -ne 'manager'){throw 'Antigravity 只開放經理工具與唯讀工單。'}
 Assert-Plain81 $Box
 if(![IO.Directory]::Exists($Box)){throw '看板工作階段不存在。'}
 $root841=Join-Path $Box 'agy'
 if(Test-Path -LiteralPath $root841){throw '本次經理設定已存在，請重新啟動。'}
 $active=([IO.Path]::GetFileName($Box) -match '^native(-[a-f0-9]{32})?\z')
 $args841=@('-NoProfile','-NonInteractive','-File',(Join-Path $PSScriptRoot 'Mcp.ps1'),'-Box',$Box,'-Role','manager','-Antigravity')
 $servers=@{}
 $servers[(Get-AgyServerName841 $Box)]=@{command=$psExe;args=$args841}
 New-Directory81 $root841
 $scope841=Join-Path $root841 '.agents'
 New-Directory81 $scope841
 Save-Text81 (Join-Path $scope841 'mcp_config.json') (ConvertTo-Text81 @{mcpServers=$servers})
 Save-Text81 (Join-Path $root841 'AGENTS.md') (Get-AgyGuide841 -Interactive:$active)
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
