#requires -Version 5.1
# x64 kernel32 interop. These are declarative method signatures only.
# Run-only metadata. No source compiler, raw instructions, assembly file or external native adapter.
function New-ConsoleApi813([switch]$DisplayOnly) {
 $name=[Reflection.AssemblyName]::new('PixelManager.ConsoleSignatures')
 if($PSVersionTable.PSEdition -eq 'Desktop'){
  $assembly=[AppDomain]::CurrentDomain.DefineDynamicAssembly($name,[Reflection.Emit.AssemblyBuilderAccess]::Run)
 }else{
  $assembly=[Reflection.Emit.AssemblyBuilder]::DefineDynamicAssembly($name,[Reflection.Emit.AssemblyBuilderAccess]::Run)
 }
 $module=$assembly.DefineDynamicModule('ConsoleSignatures')
 $builder=$module.DefineType('PixelManager.ConsoleApi',[Reflection.TypeAttributes]'Public, Abstract, Sealed')
 $attr=[Runtime.InteropServices.DllImportAttribute]
 $ctor=$attr.GetConstructor([type[]]@([string]))
 $fields=[Reflection.FieldInfo[]]@($attr.GetField('SetLastError'),$attr.GetField('ExactSpelling'),$attr.GetField('CharSet'),$attr.GetField('PreserveSig'))
 $values=[object[]]@($true,$true,[Runtime.InteropServices.CharSet]::Unicode,$true)
 $pinvoke=[Reflection.Emit.CustomAttributeBuilder]::new($ctor,[object[]]@('kernel32.dll'),$fields,$values)
 $methods=[Reflection.MethodAttributes]'Public, Static, PinvokeImpl, HideBySig'
 $h=[IntPtr];$hr=$h.MakeByRefType();$u=[uint32];$ur=$u.MakeByRefType()
 # COORD is two little-endian shorts passed by value, four bytes in the x64 ABI.
 $spec=@(
  @('CreatePseudoConsole',[int],@($u,$h,$h,$u,$hr)),
  @('ResizePseudoConsole',[int],@($h,$u)),
  @('ClosePseudoConsole',[void],@($h)),
  @('InitializeProcThreadAttributeList',[int],@($h,$u,$u,$hr)),
  @('UpdateProcThreadAttribute',[int],@($h,$u,$h,$h,$h,$h,$h)),
  @('DeleteProcThreadAttributeList',[void],@($h)),
  @('CreateProcessW',[int],@([string],[Text.StringBuilder],$h,$h,[int],$u,$h,[string],$h,$h)),
  @('WaitForSingleObject',$u,@($h,$u)),
  @('GetExitCodeProcess',[int],@($h,$ur)),
  @('CloseHandle',[int],@($h))
 )
 if($DisplayOnly){
  $spec=,@('SetThreadDpiAwarenessContext',$h,@($h))
  $pinvoke=[Reflection.Emit.CustomAttributeBuilder]::new($ctor,[object[]]@('user32.dll'),$fields,$values)
 }
 foreach($s in $spec){
  $fn=$builder.DefineMethod($s[0],$methods,$s[1],[type[]]$s[2])
  $fn.SetCustomAttribute($pinvoke)
  $fn.SetImplementationFlags([Reflection.MethodImplAttributes]::PreserveSig)
 }
 return $builder.CreateType()
}
function Get-ConsoleSize813($Cols,$Rows){
 $c=[int]$Cols;$r=[int]$Rows
 if($c -lt 15 -or $c -gt 600 -or $r -lt 4 -or $r -gt 260){throw 'invalid size'}
 [uint32]($c+65536*$r)
}
function New-ConsoleProcess813($Lib,$Pc,[string]$File,[string[]]$Params,[string]$Path){
 # Win64 STARTUPINFOEXW is 112 bytes (lpAttributeList at 104); PROCESS_INFORMATION is 24.
 $m=[Runtime.InteropServices.Marshal];$z=[IntPtr]::Zero;$n=$z;$attrs=$z;$buf=$z;$initialized=$false
 $cmd=(@(@($File)+@($Params)|ForEach-Object {Format-Arg81 $_}) -join ' ')
 if($cmd.Length -gt 32766 -or $cmd.Contains([char]0)){throw 'launch/CommandLength'}
 $line=[Text.StringBuilder]::new($cmd,32768)
 try{
  $null=$Lib::InitializeProcThreadAttributeList($z,1,0,[ref]$n)
  if($n.ToInt64() -lt 1 -or $n.ToInt64() -gt 1048576){throw 'launch/AttributeSize'}
  $attrs=$m::AllocHGlobal($n)
  if(!$Lib::InitializeProcThreadAttributeList($attrs,1,0,[ref]$n)){throw ('launch/AttributeList/'+$m::GetLastWin32Error())}
  $initialized=$true
  if(!$Lib::UpdateProcThreadAttribute($attrs,0,[IntPtr]0x20016,$Pc,[IntPtr]8,$z,$z)){throw ('launch/ConsoleAttribute/'+$m::GetLastWin32Error())}
  $buf=$m::AllocHGlobal(136)
  $m::Copy([byte[]]::new(136),0,$buf,136)
  $m::WriteInt32($buf,112)
  # This launcher is itself connected to redirected standard streams. A
  # pseudoconsole child must not receive duplicates of those protocol pipes.
  # x64 STARTUPINFOW.dwFlags is at 60. STARTF_USESTDHANDLES with the zeroed
  # hStdInput/Output/Error (80,88,96) lets ConPTY supply all three handles.
  # See microsoft/terminal issue 11276. bInheritHandles stays FALSE.
  $m::WriteInt32($buf,60,0x00000100)
  $m::WriteIntPtr($buf,104,$attrs)
  $pi=[IntPtr]::Add($buf,112)
  if(!$Lib::CreateProcessW($File,$line,$z,$z,0,0x80000,$z,$Path,$buf,$pi)){throw ('launch/CreateProcess/'+$m::GetLastWin32Error())}
  $null=$Lib::CloseHandle($m::ReadIntPtr($pi,8))
  $m::ReadIntPtr($pi,0)
 }finally{
  if($initialized){$Lib::DeleteProcThreadAttributeList($attrs)}
  if($attrs -ne $z){$m::FreeHGlobal($attrs)}
  if($buf -ne $z){$m::FreeHGlobal($buf)}
 }
}
