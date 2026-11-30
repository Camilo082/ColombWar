Add-Type -AssemblyName System.Drawing

function Clear-Trama($bitmap, $originX, $originY, $cell) {
 $gap = $cell -in 4,21,23,28
 $smoke = $cell -in 24,25,26,27
 $yStart = if($gap){176}else{207}
 $left = if($smoke){106}else{58}
 $removed=0
 for($y=$yStart;$y -lt 235;$y++){
  for($x=$left;$x -lt 183;$x++){
   $pixel=$bitmap.GetPixel($originX+$x,$originY+$y)
   if($pixel.A -eq 0){continue}
   $min=[math]::Min($pixel.R,[math]::Min($pixel.G,$pixel.B))
   $max=[math]::Max($pixel.R,[math]::Max($pixel.G,$pixel.B))
   if($min -ge 143 -and $max-$min -le 22){
    $bitmap.SetPixel($originX+$x,$originY+$y,[Drawing.Color]::Transparent)
    $removed++
   }
  }
 }
 return $removed
}

$base=(Resolve-Path assets/r8_modular/characters/uribe).Path
$composed=[Drawing.Bitmap]::new((Resolve-Path assets/characters/uribe/hibrido_r7/atlas.png).Path)
$cols=[int]($composed.Width/256)
foreach($cell in 0..37){
 $n=Clear-Trama $composed (($cell%$cols)*256) ([int][math]::Floor($cell/$cols)*256) $cell
 if($cell -in 4,20,21,22,23,28,29){"Celda ${cell}: $n"}
}
$composed.Save((Join-Path $base 'r7_sin_trama.png'))
$composed.Dispose()

$data=Get-Content assets/r8_modular/manifest.json -Raw | ConvertFrom-Json -AsHashtable
$frames=$data.characters.uribe.frames
foreach($pair in @(@('body','cuerpo_sin_trama'),@('pistola_r7_cuerpo','pistola_sin_trama'))){
 $body=[Drawing.Bitmap]::new((Join-Path $base ($pair[0]+'.png')))
 foreach($key in $frames.Keys){
  $frame=$frames[$key]
  if($frame.source -ne 'R7'){continue}
  $fromPistol=$frame.Contains('body_atlas')
  if($fromPistol -ne ($pair[0] -eq 'pistola_r7_cuerpo')){continue}
  $null=Clear-Trama $body $frame.region[0] $frame.region[1] $frame.source_cell
 }
 $body.Save((Join-Path $base ($pair[1]+'.png')))
 $body.Dispose()
}
