# Loopback only. Explicit asset allowlist. Terminal byte exchange only for the locally configured CLI in opt-in mode.
function Open-Local81{
 $script:assetDir=Join-Path (Split-Path $engine -Parent) "ui/$uiVendor"
 $script:server=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
 $server.Start(16)
 $script:authority='127.0.0.1:'+$server.LocalEndpoint.Port
 $script:origin='http://'+$authority
 $script:secret=(New-Id81)+(New-Id81)
 $script:clients=@()
 $script:url=if($WebTerminal){$origin+'/#term-'+$secret}else{$origin+'/#'+$secret}
 if($vendor -eq 'antigravity'){$script:url=$script:url.Replace('/#','/#agy-')}
 $script:seenBrowser=$false;$script:lastSeen=Get-Time81
}
function Send-Http81($Stream,$Code,$Type,[byte[]]$Body){
 $headers="HTTP/1.1 $Code`r`nContent-Type: $Type`r`nContent-Length: $($Body.Length)`r`nConnection: close`r`nCache-Control: no-store`r`nX-Content-Type-Options: nosniff`r`nX-Frame-Options: DENY`r`nReferrer-Policy: no-referrer`r`nContent-Security-Policy: default-src 'none'; connect-src 'self'; script-src 'self'; img-src 'self' data: blob:; style-src 'self' 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'`r`n`r`n"
 $head=[Text.Encoding]::ASCII.GetBytes($headers)
 $Stream.Write($head,0,$head.Length)
 if($Body.Length){$Stream.Write($Body,0,$Body.Length)}
}
function Read-Http81($Client){
 $s=$Client.GetStream();$s.ReadTimeout=1800;$s.WriteTimeout=2500
 $head=[Collections.Generic.List[byte]]::new()
 while($head.Count -lt 12288){
  $v=$s.ReadByte()
  if($v -lt 0){return}
  $head.Add([byte]$v)
  if($v -eq 10 -and $head.Count -gt 3 -and $head[$head.Count-2] -eq 13 -and $head[$head.Count-3] -eq 10 -and $head[$head.Count-4] -eq 13){break}
 }
 if($head.Count -ge 12288){return}
 $rows=[Text.Encoding]::ASCII.GetString($head.ToArray()).Split([char]10)
 $first=$rows[0].Trim()
 $headers=@{}
 foreach($line in ($rows|Select-Object -Skip 1)){
  if(!$line.Trim()){continue}
  $pair=$line.Split([char[]]@(':'),2)
  if($pair.Length -ne 2 -or $headers.ContainsKey($pair[0])){return}
  $headers[$pair[0]]=$pair[1].Trim()
 }
 if($headers['Host'] -ne $authority -or $headers['Transfer-Encoding']){Send-Http81 $s '403 Forbidden' 'text/plain' @();return}
 if($first -cmatch '^GET /(index\.html|app\.css|bridge\.js|app\.js|office\.jpg)? HTTP/1\.[01]$'){
  $asset=if($Matches[1]){$Matches[1]}else{'index.html'}
  $mime=@{'.html'='text/html; charset=utf-8';'.css'='text/css; charset=utf-8';'.js'='text/javascript; charset=utf-8';'.jpg'='image/jpeg'}[[IO.Path]::GetExtension($asset)]
  Send-Http81 $s '200 OK' $mime ([IO.File]::ReadAllBytes((Join-Path $assetDir $asset)))
  return
 }
 if($first -notmatch '^POST /api HTTP/1\.[01]$' -or $headers.Origin -cne $origin -or $headers['X-Pixel'] -cne $secret -or $headers['Content-Type'] -notmatch '^application/json' -or $headers['Content-Length'] -notmatch '^\d{1,6}$'){
  Send-Http81 $s '403 Forbidden' 'text/plain' @();return
 }
 $len=[int]$headers['Content-Length'];if($len -gt 160000){return}
 $buf=[byte[]]::new($len);$off=0
 while($off -lt $len){$n=$s.Read($buf,$off,$len-$off);if(!$n){return};$off+=$n}
 $script:lastSeen=Get-Time81;$script:seenBrowser=$true
 try{
  $request=ConvertFrom-Json ($utf.GetString($buf))
  if($request.op -isnot [string] -or $request -is [array]){throw '請求格式無效。'}
  if($request.op -ceq 'term'){
   if(!$WebTerminal){throw '本次工作階段未開啟互動終端。'}
   $reply=Invoke-Term81 $request
  }elseif($request.op -ceq 'fallback'){
   if(!$WebTerminal){throw '本次工作階段未開啟互動終端。'}
   $reply=Switch-Term81 $request.page
  }else{
   $reply=Invoke-Board81 $request
  if($request.op -notin 'ping','retro847','history845','update84','purgePreview','cancelPurge','purge','recycle','handoffPreview','handoffRead','handoffList','handoffSave','handoffStart','handoffCancel','handoffCommit','handoffTerm','catalog','brief','plans','memories','detail','audit','trail','read','docs','changes','desktop','export'){Save-Board81}
  }
  $payload=ConvertTo-Text81 @{data=$reply}
 }catch{$payload=ConvertTo-Text81 @{error=Limit-Text81 $_.Exception.Message 450}}
 Send-Http81 $s '200 OK' 'application/json; charset=utf-8' $utf.GetBytes($payload)
}
function Update-Http81{
 while($server.Pending() -and $clients.Count -lt 18){$script:clients+=@{socket=$server.AcceptTcpClient();at=Get-Time81}}
 $rest=@()
 foreach($c in $clients){
  try{
   if($c.socket.Available){Read-Http81 $c.socket}
   elseif((Get-Time81)-$c.at -lt 3000){$rest+=$c;continue}
  }catch{}
  $c.socket.Dispose()
 }
 $script:clients=$rest
}
