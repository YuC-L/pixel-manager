# Pixel Manager. Dedicated cell art plus pre-encoded, data-only Sixel bodies.
# No script, ANSI sequence, file name or argument is read from a scene asset.
function Get-Strip81([string]$Hex,[int]$Width,[int]$Tall=0){
 if(!$Tall){$Tall=[int]($Width/2)}
 if($Width -notin 40,48,56,60,64,72,80 -or $Tall -notin 20,24,28,40 -or $Hex.Length -ne ($Width*$Tall*6) -or $Hex -notmatch '^[0-9a-f]+$'){throw '動畫畫格不完整。'}
 $esc=[char]27
 $buf=[Text.StringBuilder]::new()
 for($y=0;$y -lt $Tall;$y+=2){
  $a=$y*$Width*6;$b0=$a+$Width*6
  for($x=0;$x -lt $Width;$x++){
   $fore=[Convert]::ToInt32($Hex.Substring($a,6),16)
   $back=[Convert]::ToInt32($Hex.Substring($b0,6),16)
   [void]$buf.Append(('{0}[38;2;{1};{2};{3};48;2;{4};{5};{6}m▀' -f $esc,($fore -shr 16),(($fore -shr 8) -band 255),($fore -band 255),($back -shr 16),(($back -shr 8) -band 255),($back -band 255)))
   $a+=6;$b0+=6
  }
  [void]$buf.Append("$esc[0m`r`n")
 }
 $buf.ToString()
}
function Get-Image81([string]$Mode,[int]$Width,[string]$Stage,[int]$Idx){
 $scenes=@('idle','dispatch','work','ask','review','return','pass','conflict')
 $sceneIndex=[array]::IndexOf($scenes,$Stage)
 if($Mode -notin 'plush','toon','pixel' -or $Width -notin 40,56,80 -or $Idx -lt 0 -or $Idx -gt 5 -or $sceneIndex -lt 0){throw '無效的畫格。'}
 $ident="hd-$Mode$Width"
 if($hdId -ne $ident){
  $lines=[IO.File]::ReadAllLines((Join-Path $PSScriptRoot "$ident.txt"),[Text.Encoding]::ASCII)
  if($lines.Length -ne 48){throw '缺少 HD 畫格。'}
  $script:hdData=$lines;$script:hdId=$ident;$script:validHD=@{}
 }
 $i=$sceneIndex*6+$Idx
 $body=$hdData[$i]
 if(!$validHD.ContainsKey($i)){
  $height=6*[int][math]::Floor($Width*5/6)
  $prefix='"1;1;'+($Width*10)+';'+$height+'#'
  if(!$body.StartsWith($prefix) -or $body.Length -gt 950000 -or $body -cmatch '[^!"#$0-9;\x3f-\x7e-]'){throw 'HD 畫格格式錯誤。'}
  $validHD[$i]=$true
 }
 $body
}
function Show-Strip81($Snapshot,[int]$Number){
 $script:stripHeight=0
 if(!$Host.UI.SupportsVirtualTerminal -or $artMode -eq 'off'){return}
 $w=0
 $retro=($artMode -eq 'retro')
 $choices=if($retro){40,48,56,60,64,72,80}else{40,56,80}
 foreach($n in $choices){
  $lines=if($retro){12}else{[int]($n/4)}
  if([Console]::WindowWidth -gt $n -and [Console]::WindowHeight -ge (14+$lines)){
   $w=$n;$script:stripHeight=$lines
  }
 }
 $script:stripWidth=$w
 if(!$w){return}
 $cue=$Snapshot.cue
 $which='idle'
 if($Snapshot.managerState -eq 'working'){$which='dispatch'}
 if($Snapshot.work){$which='work'}
 if($Snapshot.qa){$which='review'}
 if($cue -and ((Get-Time81)-[long]$cue.at) -lt 3800 -and $cue.stage -in 'dispatch','return','pass','review','work','ask'){$which=$cue.stage}
 if($Snapshot.ask){$which='ask'}
 if($Snapshot.collisions.Count){$which='conflict'}
 $Number=if($retro){$Number%12}else{$Number%6}
 $esc=[char]27
 $col=1+[int][math]::Floor(([Console]::WindowWidth-$w)/2)
 if($hdEnabled -and !$retro){
  try{
   $body=Get-Image81 $artMode $w $which $Number
   $next=[int]($w/4)+1
   [Console]::Write("$esc[1;$($col)H")
   [Console]::Write(([string]$esc+'P0;0;0q'+$body+$esc+'\'+$esc+"[$($next);1H"))
   return
  }catch{$script:hdEnabled=$false;$script:hdProblem=$true}
 }
 if($artId -ne "$artMode$w"){
  $script:stripPixels=Get-Json81 (Join-Path $PSScriptRoot "$artMode$w.json")
  $script:cacheFrames=@{};$script:artId="$artMode$w"
 }
 $tag="$which-$number"
 if(!$cacheFrames.ContainsKey($tag)){$cacheFrames[$tag]=Get-Strip81 $stripPixels.$which[$Number] $w ($stripHeight*2)}
 $pad=' '*($col-1)
 $frameText=$cacheFrames[$tag]
 if($pad){$frameText=$pad+$frameText.Replace("`r`n","`r`n$pad").TrimEnd(' ')}
 [Console]::Write($frameText)
}

