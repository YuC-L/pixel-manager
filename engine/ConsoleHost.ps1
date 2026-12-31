#requires -Version 5.1
param([Parameter(Mandatory)][ValidateSet('codex','claude','antigravity')][string]$Vendor,[switch]$VersionProbe)
# Runs in its own Windows PowerShell process. The first line comes from Office,
# never from WebView2. Later lines are bounded keyboard/resize packets only.
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$utf=[Text.UTF8Encoding]::new($false)
# Windows PowerShell may emit a BOM when it creates a redirected stdin writer.
$rx=[IO.StreamReader]::new([Console]::OpenStandardInput(),$utf,$true,8192,$false)
$tx=[IO.StreamWriter]::new([Console]::OpenStandardOutput(),$utf,8192,$false)
$tx.AutoFlush=$true
$tx=[IO.TextWriter]::Synchronized($tx)
$phase='launch'
function Start-Pump815([string]$Direction,[IO.Stream]$Pipe){
 $ps=[PowerShell]::Create()
 try{
  $null=$ps.AddCommand((Join-Path $PSScriptRoot 'ConsoleIO.ps1')).AddParameter('Direction',$Direction).AddParameter('Pipe',$Pipe).AddParameter('Channel',$tx).AddParameter('Queue',$packets).AddParameter('Signal',$signal)
  $task=$ps.BeginInvoke()
  return @{ps=$ps;task=$task}
 }catch{$ps.Dispose();throw}
}
function Stop-Pump815($Worker){
 if(!$Worker){return}
 if(!$Worker.task.IsCompleted){$null=$Worker.task.AsyncWaitHandle.WaitOne(200)}
 if($Worker.task.IsCompleted){
  try{$null=$Worker.ps.EndInvoke($Worker.task)}catch{if(!$signal.closing){throw}}finally{$Worker.ps.Dispose()}
 }
}
function Assert-Pump815($Worker,[string]$Label){
 if($Worker.task.IsCompleted -and !$signal.closing){
  $state=$Worker.ps.InvocationStateInfo.State
  if($Worker.ps.HadErrors -or $state -eq 'Failed'){throw "$Label/WorkerSetup"}
  throw "$Label/WorkerClosed"
 }
}

function Wait-Reader815($Worker){
 $timer=[Diagnostics.Stopwatch]::StartNew()
 while(!$signal.readerReady){
  Assert-Pump815 $Worker 'output'
  if($timer.ElapsedMilliseconds -gt 3500){throw 'output/WorkerTimeout'}
  [Threading.Thread]::Sleep(5)
 }
}

function Start-Console813($Cfg){
 $z=[IntPtr]::Zero;$pc=$z;$child=$z;$status=[uint32]0
 $fromCli=$null;$toCli=$null;$readWorker=$null;$writeWorker=$null
 $file=$Cfg.exe;$dir=$Cfg.cwd
 if($file -isnot [string] -or $file -notmatch '^[A-Za-z]:[\\/]' -or [IO.Path]::GetFileName($file) -ine $(if($Vendor -eq 'antigravity'){'agy.exe'}else{"$Vendor.exe"}) -or
  ![IO.File]::Exists($file) -or $dir -notmatch '^[A-Za-z]:[\\/]' -or ![IO.Directory]::Exists($dir) -or $cfg.argv -isnot [array]){throw 'launch/Configuration'}
 foreach($val in $Cfg.argv){if($val -isnot [string]){throw 'launch/Argument'}}
 $argv81=[string[]]@($Cfg.argv)
 $isCheck=($argv81.Count -eq 1 -and $argv81[0] -ceq '--version')
 if($VersionProbe){
  if(!$isCheck){throw 'launch/ProbeArguments'}
  $helper=Join-Path $PSScriptRoot 'VersionProbe.ps1'
  if(![IO.File]::Exists($helper)){throw 'launch/ProbeFile'}
  $argv81=@('-NoLogo','-NoProfile','-NonInteractive','-File',$helper,'-Vendor',$Vendor,'-CliPath',$file)
  $file=Join-Path $PSHOME 'powershell.exe'
 }
 $dim=Get-ConsoleSize813 $Cfg.cols $Cfg.rows
 $lib=New-ConsoleApi813
 # One dedicated synchronous reader and one independent writer. Never wait
 # for a read result in the resize/input loop, including during shutdown.
 $signal=[hashtable]::Synchronized(@{readerReady=$false;writerReady=$false;closing=$false;readError='';writeError=''})
 $packets=[Collections.Concurrent.BlockingCollection[object]]::new(8)
 $endProblem='' 
 try{
  $toCli=[IO.Pipes.AnonymousPipeServerStream]::new([IO.Pipes.PipeDirection]::Out,[IO.HandleInheritability]::None,65536)
  $fromCli=[IO.Pipes.AnonymousPipeServerStream]::new([IO.Pipes.PipeDirection]::In,[IO.HandleInheritability]::None,65536)
  $hin=$toCli.ClientSafePipeHandle.DangerousGetHandle()
  $hout=$fromCli.ClientSafePipeHandle.DangerousGetHandle()
  $hr=$lib::CreatePseudoConsole($dim,$hin,$hout,0,[ref]$pc)
  if($hr -lt 0){throw ('ConPTY/0x{0:X8}' -f $hr)}
  # Initialise runspaces serially before the child starts. Some PS hosts initialise
  # shared type metadata lazily the first time a script is loaded.
  $startup=[Diagnostics.Stopwatch]::StartNew()
  $readWorker=Start-Pump815 Read $fromCli
  Wait-Reader815 $readWorker
  $writeWorker=Start-Pump815 Write $toCli
  while(!$signal.readerReady -or !$signal.writerReady){
   Assert-Pump815 $readWorker 'output'
   Assert-Pump815 $writeWorker 'input'
   if($startup.ElapsedMilliseconds -gt 4800){throw 'launch/WorkerTimeout'}
   [Threading.Thread]::Sleep(5)
  }
  # This helper is a dedicated ConPTY process. Only the child manager inherits this setting.
  # Normally leave Claude's own TUI preference alone. These are process-local.
  if(!$isCheck -and $Vendor -eq 'claude'){
   if($Cfg.renderer -ceq 'fullscreen'){
    $env:CLAUDE_CODE_DISABLE_ALTERNATE_SCREEN=$null
    $env:CLAUDE_CODE_NO_FLICKER='1'
   }elseif($Cfg.renderer -ceq 'scrollback'){
    $env:CLAUDE_CODE_DISABLE_ALTERNATE_SCREEN='1'
   }
  }
  $child=New-ConsoleProcess813 $lib $pc $file $argv81 $dir
  $fromCli.DisposeLocalCopyOfClientHandle();$toCli.DisposeLocalCopyOfClientHandle()
  $line=$rx.ReadLineAsync()
  $rejected=0
  while($true){
   $script:phase='output'
   $state=$lib::WaitForSingleObject($child,5)
   if($state -eq 0){
    if(!$lib::GetExitCodeProcess($child,[ref]$status)){throw 'output/ProcessStatus'}
    # Give a short-lived --version process a chance to finish its final repaint.
    if($isCheck){$null=$readWorker.task.AsyncWaitHandle.WaitOne(250)}
    break
   }
   if($state -ne 258){throw 'output/Wait'}
   if($signal.readError){throw ('output/'+$signal.readError)}
   if($signal.writeError){throw ('input/'+$signal.writeError)}
   if($readWorker.task.IsCompleted -or $writeWorker.task.IsCompleted){
    # The server can close its pipe just before the process signal.
    if($lib::WaitForSingleObject($child,100) -eq 0){continue}
    Assert-Pump815 $readWorker 'output'
    Assert-Pump815 $writeWorker 'input'
   }
   if($packets.Count -ge 8 -or !$line.IsCompleted){continue}
   $script:phase='protocol'
   $txt=$line.GetAwaiter().GetResult()
   if($null -eq $txt){throw 'channel/EOF'}
   if($txt.Length -gt 70000){throw 'protocol/Size'}
   $msg=ConvertFrom-Json -InputObject $txt
   $target=Get-ConsoleSize813 $msg.cols $msg.rows
   $keys=[Convert]::FromBase64String([string]$msg.keys)
   if($keys.Length -gt 32768){throw 'input/Length'}
   if($target -eq $dim){$rejected=0}
   elseif($target -ne $rejected){
    $hr=$lib::ResizePseudoConsole($pc,$target)
    if($hr -lt 0){$rejected=$target;$tx.WriteLine(('W0x{0:X8}' -f $hr))}
    else{$dim=$target;$rejected=0}
   }
   $script:phase='input'
   if($keys.Length -and !$packets.TryAdd($keys)){throw 'input/QueueFull'}
   $line=$rx.ReadLineAsync()
  }
 }finally{
  $signal.closing=$true
  $packets.CompleteAdding()
  if($pc -ne $z){
   # Windows PowerShell 5.1 runs on .NET Framework. Run shutdown on a worker while
   # continuing to drain the output pipe (required by pre-24H2 Windows builds).
   try{
    $close=$lib.GetMethod('ClosePseudoConsole').CreateDelegate([Action[IntPtr]])
    $wait=$close.BeginInvoke($pc,$null,$null)
    if($wait.AsyncWaitHandle.WaitOne(2100)){$close.EndInvoke($wait)}
    else{$endProblem='output/CloseTimeout'}
    if($readWorker -and !$readWorker.task.AsyncWaitHandle.WaitOne(1000)){
     $endProblem='output/DrainTimeout'
    }
   }finally{
    if($child -ne $z){$null=$lib::CloseHandle($child)}
   }
  }
  Stop-Pump815 $readWorker
  Stop-Pump815 $writeWorker
  if($toCli -and (!$writeWorker -or $writeWorker.task.IsCompleted)){$toCli.Dispose()}
  if($fromCli -and (!$readWorker -or $readWorker.task.IsCompleted)){$fromCli.Dispose()}
  if(!$writeWorker -or $writeWorker.task.IsCompleted){$packets.Dispose()}
 }
 if($endProblem){throw $endProblem}
 if($signal.readError){throw ('output/'+$signal.readError)}
 $tx.WriteLine('X'+$status.ToString([Globalization.CultureInfo]::InvariantCulture))
}
try{
 if($PSVersionTable.PSEdition -ne 'Desktop' -or ![Environment]::Is64BitProcess){throw 'launch/WinPS64'}
 . (Join-Path $PSScriptRoot 'NativeConsole.ps1')
 . (Join-Path $PSScriptRoot 'Workers.ps1')
 $initial=$rx.ReadLine()
 if(!$initial -or $initial.Length -gt 160000){throw 'launch/Configuration'}
 Start-Console813 (ConvertFrom-Json -InputObject $initial)
}catch{
 $label=$_.Exception.Message
 if($label -cnotmatch '^(input|output|protocol|channel|launch|ConPTY)/[a-zA-Z0-9_]{1,48}(/[0-9]{1,12})?$'){
  $label="$phase/$($_.Exception.GetBaseException().GetType().Name)/$($_.InvocationInfo.ScriptLineNumber)"
 }
 try{$tx.WriteLine('E'+[Convert]::ToBase64String($utf.GetBytes($label)))}catch{}
 exit 1
}
