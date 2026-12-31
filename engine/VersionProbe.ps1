#requires -Version 5.1
# Used only by -Check. The CLI inherits the real ConPTY. This helper stays
# attached after --version so a short-lived process cannot take the screen with it.
[CmdletBinding()]
param(
 [Parameter(Mandatory)][ValidateSet('codex','claude','antigravity')][string]$Vendor,
 [Parameter(Mandatory)][string]$CliPath
)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
if($CliPath -notmatch '^[A-Za-z]:[\\/]' -or $CliPath -match '[\\/]node_modules[\\/]' -or
 [IO.Path]::GetFileName($CliPath) -ine $(if($Vendor -eq 'antigravity'){'agy.exe'}else{"$Vendor.exe"}) -or ![IO.File]::Exists($CliPath)){exit 81}
if([Console]::IsOutputRedirected -or [Console]::IsInputRedirected){exit 82}
try{
 [Console]::WriteLine('PM815BEGIN')
 [Console]::Out.Flush()
 $psi=[Diagnostics.ProcessStartInfo]::new()
 $psi.FileName=$CliPath
 $psi.Arguments='--version'
 $psi.WorkingDirectory=[Environment]::CurrentDirectory
 $psi.UseShellExecute=$false
 $p=[Diagnostics.Process]::Start($psi)
 try{
  if(!$p.WaitForExit(9000)){try{$p.Kill()}catch{};exit 83}
  $exitCode=$p.ExitCode
 }finally{$p.Dispose()}
 if($exitCode -ne 0){[Console]::WriteLine("PM815FAIL$exitCode");[Console]::Out.Flush();[Threading.Thread]::Sleep(180);exit 84}
 [Console]::WriteLine()
 [Console]::WriteLine('PM815END')
 [Console]::Out.Flush()
 # The only test key goes to this helper after the CLI has exited.
 $timer=[Diagnostics.Stopwatch]::StartNew()
 while($timer.ElapsedMilliseconds -lt 4500){
  if([Console]::KeyAvailable){
   if([Console]::ReadKey($true).KeyChar -ceq 'K'){exit 0}
  }
  [Threading.Thread]::Sleep(20)
 }
 exit 85
}catch{exit 86}
