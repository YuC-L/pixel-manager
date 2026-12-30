#requires -Version 5.1
# Local runspace worker. Each synchronous pipe has one owner. Data is never
# evaluated as a command. A frame is an arbitrary chunk of the VT byte stream.
[CmdletBinding()]
param(
 [Parameter(Mandatory)][ValidateSet('Read','Write')][string]$Direction,
 [Parameter(Mandatory)][System.IO.Stream]$Pipe,
 [Parameter(Mandatory)][System.IO.TextWriter]$Channel,
 [Parameter(Mandatory)]$Queue,
 [Parameter(Mandatory)]$Signal
)
$ErrorActionPreference='Stop'
try{
 if($Direction -eq 'Read'){
  $buffer=[byte[]]::new(16384)
  $Signal.readerReady=$true
  while(($n=$Pipe.Read($buffer,0,$buffer.Length)) -gt 0){
   $Channel.WriteLine('O'+[Convert]::ToBase64String($buffer,0,$n))
  }
 }else{
  $Signal.writerReady=$true
  foreach($data in $Queue.GetConsumingEnumerable()){
   $Pipe.Write($data,0,$data.Length)
   $Channel.WriteLine('I')
  }
 }
}catch{
 if(!$Signal.closing){
  $name=$_.Exception.GetBaseException().GetType().Name
  if($Direction -eq 'Read'){$Signal.readError=$name}else{$Signal.writeError=$name}
 }
}
