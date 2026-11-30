Add-Type -AssemblyName System.Drawing
$poses=[ordered]@{
 duque=@(@(49,182,135),@(4,166,137),@(23,169,170),@(18,178,109),@(19,164,62),@(21,185,120))
 cepeda=@(@(16,100,182),@(52,193,164),@(60,180,129))
 petro=@(@(50,185,132),@(56,181,108),@(5,171,141),@(14,82,204),@(60,172,122),@(63,199,111),@(65,196,118))
 uribe=@(@(2,171,119),@(3,173,126),@(9,156,148),@(10,158,142),@(23,202,120),@(24,189,121),@(50,168,160),@(51,168,154),@(54,110,151),@(56,177,142),@(59,116,155),@(58,164,196),@(53,194,126),@(55,183,122))
 abelardo=@(@(8,148,156),@(51,167,142))
}
foreach($fighter in $poses.Keys){
 $source=[Drawing.Bitmap]::new((Resolve-Path "assets/characters/$fighter/versus_maestro/atlas.png").Path)
 $frames=$poses[$fighter]
 $body=[Drawing.Bitmap]::new(256*$frames.Count,256,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
 $hands=[Drawing.Bitmap]::new($body.Width,256,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
 $columns=[int]($source.Width/256)
 for($i=0;$i -lt $frames.Count;$i++){
  $cell,$gripX,$gripY=$frames[$i]
  $ox=($cell%$columns)*256
  $oy=[int][math]::Floor($cell/$columns)*256
  for($y=0;$y -lt 256;$y++){
   for($x=0;$x -lt 256;$x++){
    $pixel=$source.GetPixel($ox+$x,$oy+$y)
    if($pixel.A -eq 0){continue}
    # Los arcos están fundidos con el fondo de estas celdas. Quitar solo la
    # región exterior a la silueta articulada, con margen junto al puño.
    if($fighter -eq 'cepeda' -and $cell -eq 52 -and (($x -gt 212 -and $y -gt 110) -or ($x -ge 175 -and $y -ge 178) -or ($x -ge 134 -and $y -ge 200) -or ($x -ge 202 -and $y -le 144))){continue}
    if($fighter -eq 'uribe' -and $cell -eq 58 -and $x -gt 178 -and $y -gt 93){continue}
    # Remove effects outside the silhouette, preserving the fist and sleeves.
    $edge = switch ("$fighter/$cell") {
     'duque/18' {188}; 'duque/19' {176}; 'duque/21' {203}
     'cepeda/60' {195}; 'petro/63' {213}; 'petro/65' {210}
     'uribe/53' {205}; 'uribe/55' {195}; default {256}
    }
    if($x -ge $edge -and $y -ge 43 -and $y -le 172){continue}
    $body.SetPixel(256*$i+$x,$y,$pixel)
    if(($x-$gripX)*($x-$gripX)/100.0+($y-$gripY)*($y-$gripY)/121.0 -le 1 -and $pixel.R -gt $pixel.B+23 -and $pixel.R -gt $pixel.G+14){
     $hands.SetPixel(256*$i+$x,$y,$pixel)
    }
   }
  }
 }
 $target=(Resolve-Path "assets/r8_modular/characters/$fighter").Path
 $body.Save((Join-Path $target 'porte_r6_cuerpo.png'))
 $hands.Save((Join-Path $target 'porte_r6_manos.png'))
 $body.Dispose()
 $hands.Dispose()
 $source.Dispose()
}

