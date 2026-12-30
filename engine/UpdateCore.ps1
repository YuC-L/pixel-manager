#requires -Version 5.1
# Shared by cx and ccx. No credentials, URLs or command lines cross the board bridge.
$script:pmBase84=Split-Path -Parent $PSScriptRoot
$script:pmData84=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'PixelManager81'
$script:pmState84=Join-Path $pmData84 'updates'
$script:pmRepo84='https://api.github.com/repos/YuC-L/pixel-manager'
$script:pmVersion84='8.4.0'
$script:pmError84=''
$script:pmPhase84=''
function Assert-Ordinary84([string]$Path){
 if([IO.File]::Exists($Path) -or [IO.Directory]::Exists($Path)){
  if(([IO.File]::GetAttributes($Path) -band [IO.FileAttributes]::ReparsePoint) -ne 0){throw '更新位置含連結，已停止。'}
 }
}
function Initialize-Local84 {
 Assert-Ordinary84 $pmData84
 Assert-Ordinary84 $pmState84
 [void][IO.Directory]::CreateDirectory($pmState84)
}
function Get-LocalPath84([string]$Name){
 $path=Join-Path $pmState84 $Name
 Assert-Ordinary84 $path
 $path
}
function Read-State84([string]$Name){
 $file=Get-LocalPath84 $Name
 if([IO.File]::Exists($file)){
  try{
   if(([IO.FileInfo]$file).Length -le 64KB){return (ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($file)))}
  }catch{}
 }
}
function Write-State84([string]$Name,$Data){
 Initialize-Local84
 $file=Get-LocalPath84 $Name
 $temp=Get-LocalPath84 ([guid]::NewGuid().ToString('N')+'.tmp')
 try{
  $json=ConvertTo-Json -InputObject $Data -Depth 6 -Compress
  [IO.File]::WriteAllText($temp,$json,[Text.UTF8Encoding]::new($false))
  if([IO.File]::Exists($file)){
   [IO.File]::Replace($temp,$file,"$temp.old")
   [IO.File]::Delete("$temp.old")
  }else{[IO.File]::Move($temp,$file)}
 }finally{[IO.File]::Delete($temp)}
}
function Get-Lock84([string]$Name,[switch]$Shared){
 Initialize-Local84
 $file=if($Name -eq 'office.lock'){Join-Path $pmData84 'updates84.lock'}else{Get-LocalPath84 $Name}
 Assert-Ordinary84 $file
 if($Shared){
  try{return [IO.File]::Open($file,'OpenOrCreate','Read','Read')}
  catch [IO.IOException]{throw '更新作業正在進行，請稍後再啟動。'}
 }
 try{return [IO.File]::Open($file,'OpenOrCreate','ReadWrite','None')}
 catch [IO.IOException]{throw '其他經理或更新程序仍在使用中。請先結束再試。'}
}
function Get-Now84 {[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()}
function Stop-Update84([string]$Message){
 $script:pmError84=$Message
 throw $Message
}
function New-Client84($Handler){
 [Net.Http.HttpClient]::new($Handler)
}
function Invoke-GitHub84([string]$Route,[string]$Destination,[long]$Expected=0){
 if($Route -cnotmatch '^/releases(?:/latest|[?]per_page=1|/assets/[1-9][0-9]{0,18})\z'){throw '無效的 GitHub 路徑。'}
 if([bool]$Destination -ne $Route.StartsWith('/releases/assets/')){throw '下載類型不符。'}
 Add-Type -AssemblyName System.Net.Http
 $handler=[Net.Http.HttpClientHandler]::new()
 $handler.AllowAutoRedirect=$false
 $handler.UseCookies=$false
 $handler.UseDefaultCredentials=$false
 $handler.PreAuthenticate=$false
 $http=New-Client84 $handler
 $seconds=if($Destination){150}else{12}
 $limit=[Threading.CancellationTokenSource]::new([TimeSpan]::FromSeconds($seconds))
 $http.Timeout=[TimeSpan]::FromSeconds($seconds)
 $uri=[Uri]::new($pmRepo84+$Route)
 try{
  for($n=0;$n -le 3;$n++){
   $req=[Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Get,$uri)
   $res=$null;$stream=$null;$output=$null
   try{
    $req.Headers.UserAgent.ParseAdd("Pixel-Manager/$pmVersion84")
    if($Destination){$req.Headers.Accept.ParseAdd('application/octet-stream')}else{$req.Headers.Accept.ParseAdd('application/vnd.github+json')}
    if(!$n -and $uri.AbsoluteUri -cne "https://api.github.com/repos/YuC-L/pixel-manager$Route"){throw '來源不符。'}
    $res=$http.SendAsync($req,[Net.Http.HttpCompletionOption]::ResponseHeadersRead,$limit.Token).GetAwaiter().GetResult()
    $code=[int]$res.StatusCode
    if($code -in 301,302,303,307,308){
     $next=$res.Headers.Location
     if(!$Destination -or !$next.IsAbsoluteUri -or $next.Scheme -ne 'https' -or $next.Port -ne 443 -or $next.UserInfo -or $next.Host -notin 'release-assets.githubusercontent.com','objects.githubusercontent.com','github-releases.githubusercontent.com'){
      Stop-Update84 '下載轉址不符合 GitHub 來源規則。'
     }
     $uri=$next
     continue
    }
    if($code -eq 404 -and $Route -eq '/releases/latest'){return}
    if($code -in 403,429){Stop-Update84 "GitHub 回傳 $code，存取受限或已達查詢上限，請稍後再試。"}
    if($code -in 401,404){
     if($Destination){Stop-Update84 '無法取得公開安裝包，請重新檢查正式版。'}
     Stop-Update84 '無法讀取公開儲存庫，請確認儲存庫可公開存取及網路連線。'
    }
    if($code -ne 200){Stop-Update84 "GitHub 回傳 $code，請稍後再試。"}
    $max=if($Destination){$Expected}else{2MB}
    if($res.Content.Headers.ContentLength -gt $max){Stop-Update84 '下載超過預期大小。'}
    $stream=$res.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
    if($Destination){$output=[IO.File]::Open($Destination,'CreateNew','Write','None')}else{$output=[IO.MemoryStream]::new()}
    $buffer=[byte[]]::new(65536)
    while($true){
     $read=$stream.ReadAsync($buffer,0,$buffer.Length,$limit.Token)
     if(!$read.Wait(15000)){Stop-Update84 'GitHub 資料讀取逾時。'}
     $size=$read.GetAwaiter().GetResult()
     if(!$size){break}
     if($output.Length+$size -gt $max){Stop-Update84 '下載超過預期大小。'}
     $output.Write($buffer,0,$size)
    }
    if($Destination){
     if($output.Length -ne $Expected){Stop-Update84 '下載檔案不完整。'}
     return
    }
    $json=[Text.Encoding]::UTF8.GetString($output.ToArray())
    if($Route -eq '/releases?per_page=1'){
     if(!$json.TrimStart().StartsWith('[')){Stop-Update84 '未取得版本清單。'}
     $null=ConvertFrom-Json -InputObject $json
     return $true
    }
    if(!$json.TrimStart().StartsWith('{')){Stop-Update84 '正式版資訊格式錯誤。'}
    return ConvertFrom-Json -InputObject $json
   }finally{
    if($output){$output.Dispose()};if($stream){$stream.Dispose()}
    if($res){$res.Dispose()};$req.Dispose()
   }
  }
  Stop-Update84 '下載轉址次數過多。'
 }finally{$http.Dispose();$limit.Dispose()}
}
function Get-Release84 {
 $record=Invoke-GitHub84 '/releases/latest'
 if(!$record){
  # A missing release and a repository that is no longer public can both return 404.
  if(!(Invoke-GitHub84 '/releases?per_page=1')){Stop-Update84 '無法核對版本清單。'}
  return @{version='';message='儲存庫尚未發布正式版。'}
 }
 $tag=[string]$record.tag_name
 if($record.draft -ne $false -or $record.prerelease -ne $false -or !$record.published_at -or $tag -cnotmatch '^v?((?:0|[1-9]\d{0,4})(?:\.(?:0|[1-9]\d{0,4})){2})\z'){
  Stop-Update84 '最新發布項目沒有有效的正式版號。'
 }
 $v=$tag.TrimStart('v')
 $notes=([string]$record.body -replace '[\x00-\x09\x0b-\x0c\x0e-\x1f\x7f-\x9f\u202a-\u202e\u2066-\u2069]','').Trim()
 if($notes.Length -gt 3500){$notes=$notes.Substring(0,3500)+'…'}
 $item=@{version=$v;notes=$notes;message='目前沒有較新的正式版。'}
 if([version]$v -le [version]$pmVersion84){return $item}
 $z=@($record.assets|Where-Object {$_.name -ceq "PixelManager-$v-Full.zip" -and $_.state -ceq 'uploaded'})
 if($z.Count -ne 1 -or [string]$z[0].id -cnotmatch '^[1-9][0-9]{0,18}\z' -or $z[0].digest -cnotmatch '^sha256:[a-f0-9]{64}\z' -or [long]$z[0].size -le 0 -or [long]$z[0].size -gt 150MB){
  $item.message='正式版尚缺完整 ZIP 或 GitHub SHA-256，已暫停安裝。'
  return $item
 }
 $item.digest=$z[0].digest.Substring(7)
 $item.asset=[string]$z[0].id
 $item.bytes=[long]$z[0].size
 $item.message='有正式版可更新。'
 return $item
}
function Read-Index84 {
 # Ignore cached results from older installations that checked with private access.
 $index=Read-State84 'latest.json'
 if($index.channel -ceq 'public'){return $index}
}
function Test-Due84 {
 if((Read-State84 'prefs.json').paused){return $false}
 $index=Read-Index84
 if(!$index){return $true}
 $elapsed=(Get-Now84)-[long]$index.checked
 ($elapsed -lt 0 -or $elapsed -ge 86400000)
}
function Update-Index84([switch]$Manual){
 $guard=Get-Lock84 'fetch.lock'
 try{
  if(!$Manual -and !(Test-Due84)){return}
  $script:pmError84=''
  try{
   $data=Get-Release84
   $data.ok=$true
  }catch{
   $msg=if($pmError84){$pmError84}else{'目前無法讀取 GitHub 公開發行資訊。可離線使用，稍後再試。'}
   $data=@{ok=$false;message=$msg}
  }
  $data.channel='public'
  $data.checked=Get-Now84
  Write-State84 'latest.json' $data
  if($Manual){Write-State84 'later.json' @{until=0}}
 }finally{$guard.Dispose()}
}

function Get-Display84 {
 $pause=[bool](Read-State84 'prefs.json').paused
 $index=Read-Index84
 $prev=Read-Previous84
 $last=Read-State84 'result.json'
 if($last.channel -cne 'public'){$last=$null}
 $later=[long](Read-State84 'later.json').until
 $offer=$index.ok -and $index.digest -match '^[a-f0-9]{64}\z' -and $index.version -match '^\d+\.\d+\.\d+\z' -and [version]$index.version -gt [version]$pmVersion84
 $text=if(!$index){'尚未檢查正式版。'}elseif($index.ok -and $index.version -and [version]$index.version -le [version]$pmVersion84){'目前沒有較新的正式版。'}else{$index.message}
 @{
  current=$pmVersion84;paused=$pause;available=[bool]$offer
  notify=($offer -and !$pause -and $later -le (Get-Now84));previous=[string]$prev.version
  version=[string]$index.version;checked=[long]$index.checked;notes=[string]$index.notes
  status=[string]$text;last=[string]$last.message
 }
}
function New-Change84([string]$Kind,[string]$Version){
 $state=Get-Display84
 if($Kind -eq 'rollback' -and $state.previous -and $state.previous -ceq $Version){$item=Read-Previous84}
 elseif($Kind -eq 'update' -and $state.available -and $state.version -ceq $Version){$item=Read-Index84}
 else{throw '請重新檢查並核對目標版本。'}
 if(!$item.digest -or $item.version -cne $Version){throw '版本已變更，請重新核對。'}
 @{kind=$Kind;version=$Version;digest=$item.digest}
}
