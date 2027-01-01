#requires -Version 5.1
[CmdletBinding()]param([Parameter(Mandatory)][ValidateSet('codex','claude','antigravity')][string]$Vendor,[switch]$Probe)
# Dedicated Windows PowerShell STA. All WebView2 calls stay on this UI thread.
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$utf=[Text.UTF8Encoding]::new($false)
$writer=[IO.StreamWriter]::new([Console]::OpenStandardOutput(),$utf,8192,$false)
$writer.AutoFlush=$true
# Windows PowerShell may emit a BOM when it creates a redirected stdin writer.
$reader=[IO.StreamReader]::new([Console]::OpenStandardInput(),$utf,$true,8192,$false)
$uiVendor=if($Vendor -eq 'antigravity'){'claude'}else{$Vendor}
$appName=if($Vendor -eq 'antigravity'){'Antigravity CLI'}elseif($Vendor -eq 'claude'){'Claude Code'}else{'Codex'}
$url='https://pixel-manager813.invalid/index.html' 
if($Vendor -eq 'antigravity'){$url+='?platform=agy'}
$localUi=Join-Path (Split-Path $PSScriptRoot -Parent) "ui\$uiVendor"
$state=@{url=$url;probeCount=0;allow=$true;ready=$false;mini=$false;close=$false;ok=$false;bad='';at=[DateTime]::UtcNow;input=$null;writing=$null;outbox=[Collections.Generic.Queue[string]]::new()}
function Set-ViewError813($Step,$Reason){
 if(!$state.bad){
  $detail=if($Reason -is [Exception]){$Reason.GetBaseException().GetType().Name+'-'+$Reason.GetBaseException().HResult}else{[string]$Reason}
  $state.bad=($Step+'/'+$detail -replace '[^A-Za-z0-9./_-]','')
 }
 $state.close=$true
}
function Set-Mini813([bool]$On){
 if($state.mini -eq $On){return}
 if($On){
  $state.max=($form.WindowState -eq 'Maximized')
  $state.bounds=if($state.max){$form.RestoreBounds}else{$form.Bounds}
  $area=[Windows.Forms.Screen]::FromControl($form).WorkingArea
  $form.WindowState='Normal'
  $form.MinimumSize=[Drawing.Size]::new(365,280)
  $form.MaximizeBox=$false;$form.Size=[Drawing.Size]::new(464,367)
  $form.Location=[Drawing.Point]::new(($area.Right-$form.Width-16),($area.Bottom-$form.Height-16))
  $form.TopMost=$true
 }else{
  $form.TopMost=$false;$form.MaximizeBox=$true
  $form.MinimumSize=[Drawing.Size]::new(880,550)
  $form.Bounds=$state.bounds
  if($state.max){$form.WindowState='Maximized'}
 }
 $state.mini=$On
 if(!$On){$state.focus=$true}
 $wire=if($On){'{"mini":true}'}else{'{"mini":false}'}
 $web.CoreWebView2.PostWebMessageAsJson($wire)
}
# Native right-click paste never reads or serializes the clipboard in PowerShell.
# Resolve a command supplied for this one editable target by WebView2 itself.
function Select-TerminalPaste843($Core,$Event){
 $Event.Handled=$true
 $at=$state.pasteGesture843
 $state.pasteGesture843=$null
 if(!$at -or $state.close -or $state.mini -or !$state.ready -or $Vendor -cne 'codex' -or $Probe){return}
 $age=([DateTime]::UtcNow-$at).TotalMilliseconds
 if($age -lt 0 -or $age -gt 1200 -or $state.url -cne 'https://pixel-manager813.invalid/index.html' -or $Core.Source -cne $state.url){return}
 $target=$Event.ContextMenuTarget
 # Some runtimes report IsRequestedForMainFrame=false even on this single-page
 # editable field. Require an unframed view and both exact URIs on every request.
 if(!$state.unframed844 -or !$target.IsEditable -or $target.PageUri -cne $state.url -or $target.FrameUri -cne $state.url){return}
 foreach($command in $Event.MenuItems){
  if($command.Name -eq 'paste' -and $command.IsEnabled -and $command.Kind.ToString() -eq 'Command'){
   $Event.SelectedCommandId=$command.CommandId
   return
  }
 }
}
function Connect-View813{
 $core=$web.CoreWebView2
 $core.SetVirtualHostNameToFolderMapping('pixel-manager813.invalid',$localUi,[Microsoft.Web.WebView2.Core.CoreWebView2HostResourceAccessKind]::Deny)
 $settings=$core.Settings
 $settings.AreHostObjectsAllowed=$false
 $settings.AreBrowserAcceleratorKeysEnabled=$false
 $settings.AreDevToolsEnabled=$false
 $settings.AreDefaultContextMenusEnabled=$false
 $settings.IsWebMessageEnabled=$true
 $settings.IsStatusBarEnabled=$false
 $settings.IsZoomControlEnabled=$false
 $settings.IsSwipeNavigationEnabled=$false
 $core.add_NewWindowRequested({param($s,$e) $e.Handled=$true})
 $core.add_DownloadStarting({param($s,$e) $e.Cancel=$true})
 if($Vendor -ceq 'codex' -and !$Probe){
  try{
   # No child frames are needed. Permanently disarm this fast path if any is created.
   $core.add_FrameCreated({param($s,$e) $state.unframed844=$false;$state.pasteGesture843=$null})
   $core.add_FrameNavigationStarting({param($s,$e) $e.Cancel=$true;$state.unframed844=$false;$state.pasteGesture843=$null})
   $state.unframed844=$true
   $core.add_ContextMenuRequested({param($s,$e)
    try{Select-TerminalPaste843 $s $e}catch{$e.Handled=$true}
   })
   $settings.AreDefaultContextMenusEnabled=$true
   $state.nativePaste843=$true
  }catch{$settings.AreDefaultContextMenusEnabled=$false}
 }
 $core.add_PermissionRequested({param($s,$e)
  if($Vendor -ceq 'codex' -and $e.PermissionKind.ToString() -eq 'ClipboardRead'){
   try{$e.SavesInProfile=$false}catch{}
  }
  $e.State=[Microsoft.Web.WebView2.Core.CoreWebView2PermissionState]::Deny
  if(($e.Uri -ceq $state.url -or ($Vendor -ne 'antigravity' -and $e.Uri -cin 'https://pixel-manager813.invalid/','https://pixel-manager813.invalid')) -and $web.CoreWebView2.Source -ceq $state.url -and $e.IsUserInitiated -and $e.PermissionKind.ToString() -eq 'ClipboardRead'){
   $e.State=[Microsoft.Web.WebView2.Core.CoreWebView2PermissionState]::Allow
  }
 })
 $core.add_NavigationStarting({param($s,$e)
  if(!$state.allow -or $e.Uri -cne $state.url){$e.Cancel=$true;return}
  $state.allow=$false
 })
 $core.add_NavigationCompleted({param($s,$e)
  if(!$e.IsSuccess -and !$state.ready){Set-ViewError813 'navigate' $e.WebErrorStatus}
 })
 $core.add_ProcessFailed({param($s,$e)
  if($e.ProcessFailedKind.ToString() -in 'BrowserProcessExited','RenderProcessExited'){Set-ViewError813 'process' $e.ProcessFailedKind}
 })
 $core.add_WebMessageReceived({param($s,$e)
  try{
   if($state.close -or $e.Source -cne $state.url -or $web.CoreWebView2.Source -cne $state.url){return}
   $msg=$e.WebMessageAsJson
   if($state.nativePaste843 -and $msg -ceq '"pm843:armPaste"'){
    if($state.ready -and !$state.mini -and $state.url -ceq 'https://pixel-manager813.invalid/index.html'){
     $state.pasteGesture843=[DateTime]::UtcNow
    }
    return
   }
   if($msg -ceq '"pm843:disarmPaste"'){$state.pasteGesture843=$null;return}
   if($Vendor -in 'codex','claude' -and $msg -ceq '"pm845:close"' -and $state.closeRequest845 -and !$Probe){
    $state.close=$true;return
   }
   if($msg -ceq '"pm813:ready"'){
    if($state.nativePaste843 -and $state.url -ceq 'https://pixel-manager813.invalid/index.html'){
     $s.PostWebMessageAsJson('{"nativePaste843":true}')
    }
    $state.ready=$true
    if(!$Probe){$state.focus=$true}
    if($Probe -and $state.displayed){$state.ok=$true;$state.close=$true}
    return
   }
   if($Probe){
    if($msg -ceq '"pm817:displayed"' -and $state.probeCount -eq 4){
     $state.displayed=$true
     if($state.ready){$state.ok=$true;$state.close=$true}
    }elseif($msg -ceq '"pm817:failed"'){Set-ViewError813 'probe' 'Display'}
    elseif($state.probeCount -lt 4 -and $msg.Length -le 4096 -and $msg.StartsWith('{')){
     $sample=ConvertFrom-Json -InputObject $msg
     if($sample.body.op -ceq 'term'){
      $state.probeCount++
      $state.outbox.Enqueue(($msg -replace '[\r\n]',''))
     }
    }
    return
   }
   if($msg -ceq '"pm813:mini"'){$state.next='mini';return}
   if($msg -ceq '"pm813:restore"'){$state.next='restore';return}
   if($msg.Length -gt 180000 -or $state.outbox.Count -ge 96){Set-ViewError813 'view' 'Overflow';return}
   if($msg.StartsWith('{')){$state.outbox.Enqueue(($msg -replace '[\r\n]',''))}
  }catch{Set-ViewError813 'message' $_.Exception}
 })
 $core.Navigate($state.url)
}
function Update-View813{
 if($state.close){$form.Close();return}
 if($Probe -and $state.ready -and !$state.displayed -and ([DateTime]::UtcNow-$state.at).TotalSeconds -gt 34){Set-ViewError813 'probe' 'NoFrame';return}
 if(!$state.ready -and ([DateTime]::UtcNow-$state.at).TotalSeconds -gt 34){Set-ViewError813 'view' 'ReadyTimeout';return}
 if($state.focus -and !$state.mini -and $web.CanFocus){
  $state.focus=$false
  $form.ActiveControl=$web
  $null=$web.Focus()
 }
 if($state.next){
  Set-Mini813 ($state.next -eq 'mini')
  $state.next=$null
 }
 if($state.writing -and $state.writing.IsCompleted){
  $null=$state.writing.GetAwaiter().GetResult();$state.writing=$null
 }
 if(!$state.writing -and $state.outbox.Count){
  $state.writing=$writer.WriteLineAsync($state.outbox.Dequeue())
 }
 for($k=0;$k -lt 12 -and $state.input.IsCompleted;$k++){
  $line=$state.input.GetAwaiter().GetResult()
  if($null -eq $line -or $line -ceq '@close'){$state.close=$true;return}
  $state.input=$reader.ReadLineAsync()
  if($line -ceq '@chat'){
   if($state.mini){Set-Mini813 $false}
   $state.url=$url+$(if($Vendor -eq 'antigravity'){'&mode=chat'}else{'?mode=chat'});$state.ready=$false;$state.at=[DateTime]::UtcNow
   $state.allow=$true;$state.outbox.Clear()
   $web.CoreWebView2.Navigate($state.url)
  }elseif($web.CoreWebView2 -and $web.CoreWebView2.Source -ceq $state.url -and $line.StartsWith('{')){
   $web.CoreWebView2.PostWebMessageAsJson($line)
  }
 }
}
$phase='environment'
try{
 if([Threading.Thread]::CurrentThread.GetApartmentState().ToString() -ne 'STA' -or ![Environment]::Is64BitProcess){throw 'STA64'}
 $folder=Join-Path $PSScriptRoot 'webview'
 $phase='dpi'
 . (Join-Path $PSScriptRoot 'NativeConsole.ps1')
 $display=New-ConsoleApi813 -DisplayOnly
 $priorDpi=$display::SetThreadDpiAwarenessContext([IntPtr](-4))
 $phase='assembly'
 Add-Type -AssemblyName System.Windows.Forms
 Add-Type -AssemblyName System.Drawing
 $null=[Reflection.Assembly]::LoadFrom((Join-Path $folder 'Microsoft.Web.WebView2.Core.dll'))
 $null=[Reflection.Assembly]::LoadFrom((Join-Path $folder 'Microsoft.Web.WebView2.WinForms.dll'))
 $phase='runtime'
 [Microsoft.Web.WebView2.Core.CoreWebView2Environment]::SetLoaderDllFolderPath($folder)
 $runtimeVersion=[Microsoft.Web.WebView2.Core.CoreWebView2Environment]::GetAvailableBrowserVersionString($null)
 $phase='form'
 [Windows.Forms.Application]::EnableVisualStyles()
 $form=[Windows.Forms.Form]::new()
 $form.Text="Pixel Manager 8.4.6   /   $appName"
 $form.StartPosition='CenterScreen'
 $form.MinimumSize=[Drawing.Size]::new(880,550)
 $form.Size=[Drawing.Size]::new(1390,850)
 if(!$Probe){$form.WindowState='Maximized'}else{$form.ShowInTaskbar=$false;$form.Opacity=0.01}
 $form.BackColor=[Drawing.Color]::FromArgb(13,18,27)
 $web=[Microsoft.Web.WebView2.WinForms.WebView2]::new()
 $props=[Microsoft.Web.WebView2.WinForms.CoreWebView2CreationProperties]::new()
 $props.UserDataFolder=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) ('PixelManager81\WebView813'+$(if($Vendor -eq 'claude'){'-Claude'}elseif($Vendor -eq 'antigravity'){'-Antigravity'}else{''}))
 $web.CreationProperties=$props
 $web.TabStop=$true
 $web.Dock='Fill'
 $web.DefaultBackgroundColor=$form.BackColor
 $web.AllowExternalDrop=$false
 $form.Controls.Add($web)
 $timer=[Windows.Forms.Timer]::new();$timer.Interval=15
 $timer.add_Tick({try{Update-View813}catch{Set-ViewError813 'pump' $_.Exception}})
 $web.add_CoreWebView2InitializationCompleted({param($s,$e)
  try{
   if(!$e.IsSuccess){Set-ViewError813 'initialize' $e.InitializationException;return}
   Connect-View813
  }catch{Set-ViewError813 'attach' $_.Exception}
 })
 $form.add_Shown({
  try{
   $state.input=$reader.ReadLineAsync()
   $timer.Start()
   $state.init=$web.EnsureCoreWebView2Async($null)
  }catch{Set-ViewError813 'show' $_.Exception;$timer.Start()}
 })
 $form.add_FormClosing({param($s,$e)
  if($state.close -or $Probe -or $e.CloseReason.ToString() -ne 'UserClosing'){return}
  if($state.mini){$e.Cancel=$true;$state.next='restore';return}
  if($Vendor -in 'codex','claude' -and $state.ready -and !$state.bad){
   try{
    $state.closeRequest845=$true
    $web.CoreWebView2.PostWebMessageAsJson('{"close845":true}')
    $e.Cancel=$true;return
   }catch{}
  }
  # Retain the fail-safe only during startup or renderer failure.
  $answer=[Windows.Forms.MessageBox]::Show($form,"要結束 $appName 與看板嗎？執行中的工作也會停止。",$form.Text,'OKCancel','Question','Button2')
  if($answer.ToString() -ne 'OK'){$e.Cancel=$true;return}
  $state.close=$true
 })
 $phase='events'
 [Windows.Forms.Application]::Run($form)
}catch{Set-ViewError813 $phase $_.Exception}
finally{
 if($timer){$timer.Stop();$timer.Dispose()}
 if($form){$form.Dispose()}
 if($display -and $priorDpi -and $priorDpi -ne [IntPtr]::Zero){$null=$display::SetThreadDpiAwarenessContext($priorDpi)}
}
if($state.bad){[Console]::Error.WriteLine('VIEW813 '+$state.bad);exit 1}
if($Probe){
 if(!$state.ok){exit 2}
 $writer.WriteLine('PM817-READY '+$runtimeVersion)
}
