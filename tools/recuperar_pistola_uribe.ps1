Add-Type -AssemblyName System.Drawing
$inputPath=(Resolve-Path 'assets/characters/uribe/hibrido_r7/atlas.png').Path
$source=[Drawing.Bitmap]::new($inputPath)
$body=[Drawing.Bitmap]::new(512,256,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
$hands=[Drawing.Bitmap]::new(512,256,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
$columns=[int]($source.Width/256)
foreach($i in 0..1){
 $cell=28+2*$i
 $ox=($cell%$columns)*256
 $oy=[int][math]::Floor($cell/$columns)*256
 for($y=0;$y -lt 256;$y++){
  for($x=0;$x -lt 256;$x++){
   $pixel=$source.GetPixel($ox+$x,$oy+$y)
   if($pixel.A -eq 0){continue}
   $gunTop=if($i -eq 0){114}else{113}
   if(($x -ge 153 -and $y -ge 92 -and $y -le $gunTop) -or ($x -ge 172 -and $y -ge 96 -and $y -le 127)){continue}
   $min=[math]::Min($pixel.R,[math]::Min($pixel.G,$pixel.B))
   $max=[math]::Max($pixel.R,[math]::Max($pixel.G,$pixel.B))
   if($i -eq 0 -and $y -ge 178 -and $y -le 226 -and $x -ge 96 -and $x -le 150 -and $min -ge 156 -and ($max-$min) -le 21){continue}
   $body.SetPixel(256*$i+$x,$y,$pixel)
   if($x -ge 145 -and $x -le 175 -and $y -ge 112 -and $y -le 146 -and $pixel.R -gt $pixel.B+20 -and $pixel.R -gt $pixel.G+12){
    $hands.SetPixel(256*$i+$x,$y,$pixel)
   }
  }
 }
}
$target=(Resolve-Path 'assets/r8_modular/characters/uribe').Path
$body.Save((Join-Path $target 'pistola_r7_cuerpo.png'))
$hands.Save((Join-Path $target 'pistola_r7_manos.png'))
$body.Dispose()
$hands.Dispose()
$source.Dispose()
