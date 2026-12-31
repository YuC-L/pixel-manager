#requires -Version 5.1
# Test only the menu-selection rule with inert objects. Never read the user's clipboard.
[CmdletBinding()]param()
$ErrorActionPreference='Stop'
$path=Join-Path (Split-Path -Parent $PSScriptRoot) 'engine/View.ps1'
$tokens=$null;$errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors)
if($errors.Count){throw 'Cannot parse View.ps1'}
$node=$ast.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -ceq 'Select-TerminalPaste843'},$true)
. ([scriptblock]::Create($node.Extent.Text))
$url='https://pixel-manager813.invalid/index.html'
$cases='valid','stale','future','unarmed','child','menuDisabled','nonEditable','wrongCommand','wrongKind','wrongURL','otherFrame','otherPage','chat','minimized','closed','notReady','claude','probe'
foreach($case in $cases){
 $Vendor='codex';$Probe=$false
 $state=@{url=$url;ready=$true;unframed844=$true;pasteGesture843=[DateTime]::UtcNow}
 $core=@{Source=$url}
 $target=@{IsEditable=$true;PageUri=$url;FrameUri=$url;IsRequestedForMainFrame=$false}
 $paste=@{Name='paste';Kind='Command';IsEnabled=$true;CommandId=17}
 $eventArgs=@{Handled=$false;ContextMenuTarget=$target;SelectedCommandId=-1;MenuItems=@(@{Name='copy';Kind='Command';IsEnabled=$true;CommandId=13},$paste)}
 switch($case){
  'stale'{$state.pasteGesture843=[DateTime]::UtcNow.AddSeconds(-2)}
  'future'{$state.pasteGesture843=[DateTime]::UtcNow.AddSeconds(2)}
  'unarmed'{$state.pasteGesture843=$null}
  'child'{$state.unframed844=$false}
  'menuDisabled'{$paste.IsEnabled=$false}
  'nonEditable'{$target.IsEditable=$false}
  'wrongCommand'{$paste.Name='pasteAndMatchStyle'}
  'wrongKind'{$paste.Kind='Submenu'}
  'wrongURL'{$core.Source=$url+'?x'}
  'otherFrame'{$target.FrameUri=$url+'?x'}
  'otherPage'{$target.PageUri=$url+'?x'}
  'chat'{$state.url=$url+'?mode=chat';$core.Source=$target.FrameUri=$target.PageUri=$state.url}
  'minimized'{$state.mini=$true}
  'closed'{$state.close=$true}
  'notReady'{$state.ready=$false}
  'claude'{$Vendor='claude'}
  'probe'{$Probe=$true}
 }
 Select-TerminalPaste843 $core $eventArgs
 $expected=if($case -eq 'valid'){17}else{-1}
 if(!$eventArgs.Handled -or $eventArgs.SelectedCommandId -ne $expected -or $state.pasteGesture843){throw "Menu handling failed for $case"}
 $eventArgs.SelectedCommandId=-1
 Select-TerminalPaste843 $core $eventArgs
 if($eventArgs.SelectedCommandId -ne -1){throw "Gesture reused for $case"}
}
Write-Host "PASS $($cases.Count) menu cases and replay checks"
