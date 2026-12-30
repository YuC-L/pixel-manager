#requires -Version 5.1
# No network. Only the HttpClient factory is replaced. Requests and responses are real .NET objects.
param([string]$Base=(Split-Path $PSScriptRoot -Parent))
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Net.Http
. (Join-Path $Base 'engine/UpdateCore.ps1')
$body84=(Get-Command Invoke-GitHub84 -CommandType Function).Definition
if($body84 -notmatch '\bNew-Client84\b' -or $body84 -match 'HttpClient\]::new|Invoke-WebRequest|Invoke-RestMethod'){
 throw 'HTTP implementation changed. Refusing to run the offline test without a verified client stub.'
}
$script:cases=0
$script:requests=0
$script:unsafeRequest=$false
$script:redirect=''
$script:status=200
$script:json='[]'
$script:asset=[byte[]](0,1,2,3,4)
function Expect84($OK,$Case){
 if(!$OK -or $script:unsafeRequest){throw "Failed $Case"}
 $script:cases++
}
function Reject84([scriptblock]$Code,$Case){
 $failed=$false
 try{& $Code|Out-Null}catch{$failed=$true}
 Expect84 $failed $Case
}
function New-Client84($Handler){
 try{
  if($Handler.AllowAutoRedirect -or $Handler.UseCookies -or $Handler.UseDefaultCredentials -or
    $Handler.Credentials -or $Handler.PreAuthenticate){$script:unsafeRequest=$true}
 }finally{$Handler.Dispose()}
 $mock=[pscustomobject]@{Timeout=$null}
 $mock|Add-Member ScriptMethod Dispose {}
 $mock|Add-Member ScriptMethod SendAsync {
  param($Request,$Kind,$Cancel)
  $script:requests++
  $uri=$Request.RequestUri
  $headers=$Request.Headers
  $api=$uri.Host -ceq 'api.github.com'
  if($Request.Method.Method -cne 'GET' -or $uri.Scheme -cne 'https' -or $uri.UserInfo -or
     $headers.Authorization -or $headers.ProxyAuthorization -or $headers.Contains('Cookie') -or
     !$headers.UserAgent.Count){$script:unsafeRequest=$true}
  if($api){
   if($uri.AbsoluteUri -cnotmatch '^https://api\.github\.com/repos/YuC-L/pixel-manager/releases(?:/latest|\?per_page=1|/assets/23)$'){$script:unsafeRequest=$true}
  }elseif($uri.AbsoluteUri -cne 'https://release-assets.githubusercontent.com/file'){$script:unsafeRequest=$true}

  $download=!$api -or $uri.AbsolutePath.EndsWith('/assets/23')
  $accept=if($download){'application/octet-stream'}else{'application/vnd.github+json'}
  if($headers.Accept.ToString() -cne $accept){$script:unsafeRequest=$true}
  $response=[Net.Http.HttpResponseMessage]::new()
  if($api -and $script:redirect){
   $response.StatusCode=302
   $response.Headers.Location=[Uri]$script:redirect
  }elseif($download){
   $response.Content=[Net.Http.ByteArrayContent]::new($script:asset)
  }else{
   $response.StatusCode=$script:status
   $response.Content=[Net.Http.StringContent]::new($script:json)
  }
  $result=[Threading.Tasks.TaskCompletionSource[Net.Http.HttpResponseMessage]]::new()
  $result.SetResult($response)
  return $result.Task
 }
 return $mock
}
$temp=Join-Path ([IO.Path]::GetTempPath()) ('pm84-http-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($temp)
$dest=Join-Path $temp 'asset.bin'
try{
 $script:pmData84=$temp
 $script:pmState84=Join-Path $temp 'updates'
 Expect84 (Invoke-GitHub84 '/releases?per_page=1') 'public listing'
 $script:json='{"tag_name":"v8.4.1","title":"更新"}'
 Expect84 ((Invoke-GitHub84 '/releases/latest').title -ceq '更新') 'UTF-8 release details'
 $script:status=404
 Expect84 ($null -eq (Invoke-GitHub84 '/releases/latest')) 'no stable release'
 Reject84 {Invoke-GitHub84 '/releases?per_page=1'} 'repository is unavailable'
 foreach($code in 401,403,429,500){
  $script:status=$code
  Reject84 {Invoke-GitHub84 '/releases/latest'} "HTTP $code"
 }
 $script:status=200
 $script:json='{}'
 Reject84 {Invoke-GitHub84 '/releases?per_page=1'} 'malformed listing'
 $prior=$requests
 Reject84 {Invoke-GitHub84 '/releases/latest?unexpected=1'} 'unsupported route'
 Expect84 ($requests -eq $prior) 'route rejected before transport'

 # GitHub can serve bytes directly or redirect to an asset host.
 Invoke-GitHub84 '/releases/assets/23' $dest 5
 Expect84 (([IO.File]::ReadAllBytes($dest) -join ',') -ceq '0,1,2,3,4') 'direct download'
 [IO.File]::Delete($dest)
 Reject84 {Invoke-GitHub84 '/releases/assets/23' $dest 4} 'oversized download'
 [IO.File]::Delete($dest)
 Reject84 {Invoke-GitHub84 '/releases/assets/23' $dest 6} 'truncated download'
 [IO.File]::Delete($dest)

 $script:redirect='https://release-assets.githubusercontent.com/file'
 Reject84 {Invoke-GitHub84 '/releases/latest'} 'metadata cannot redirect'
 $prior=$requests
 Invoke-GitHub84 '/releases/assets/23' $dest 5
 Expect84 ($requests -eq ($prior+2) -and ([IO.File]::ReadAllBytes($dest) -join ',') -ceq '0,1,2,3,4') 'redirected download'
 [IO.File]::Delete($dest)
 foreach($url in 'https://example.invalid/file','http://release-assets.githubusercontent.com/file',
   'https://release-assets.githubusercontent.com.invalid/file','https://release-assets.githubusercontent.com:81/file',
   'https://user@release-assets.githubusercontent.com/file'){
  $script:redirect=$url
  $prior=$requests
  Reject84 {Invoke-GitHub84 '/releases/assets/23' $dest 5} 'invalid destination'
  Expect84 ($requests -eq ($prior+1) -and ![IO.File]::Exists($dest)) 'no request to invalid destination'
 }
 Expect84 ($requests -gt 0 -and !$unsafeRequest) 'anonymous requests only'
 Write-Host "PASS $cases public HTTP checks"
}finally{
 if([IO.Directory]::Exists($temp)){[IO.Directory]::Delete($temp,$true)}
}
