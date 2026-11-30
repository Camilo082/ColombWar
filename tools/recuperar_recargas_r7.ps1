Add-Type -AssemblyName System.Drawing
$poses=@(
 @('cepeda',32,146,149,157,143,174),
 @('abelardo',31,153,137,154,130,170)
)
foreach($pose in $poses){
 $name,$cell,$gripX,$gripY,$gunLeft,$gunBottom,$handEnd=$pose
 $source=[Drawing.Bitmap]::new((Resolve-Path "assets/characters/$name/hibrido_r7/atlas.png").Path)
 $cols=[int]($source.Width/256)
 $ox=($cell%$cols)*256;$oy=[int][math]::Floor($cell/$cols)*256
 $body=[Drawing.Bitmap]::new(256,256,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
 $hands=[Drawing.Bitmap]::new(256,256,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
 for($y=0;$y -lt 256;$y++){
  for($x=0;$x -lt 256;$x++){
   $pixel=$source.GetPixel($ox+$x,$oy+$y)
   if($pixel.A -eq 0){continue}
   if(($x -ge $gunLeft -and $y -ge 105 -and $y -lt $gunBottom) -or ($x -ge $handEnd -and $y -ge 104 -and $y -lt 150)){continue}
   $body.SetPixel($x,$y,$pixel)
   if($x -ge ($gripX-14) -and $x -lt $handEnd -and $y -ge ($gripY-7) -and $y -le ($gripY+12) -and $pixel.R -gt $pixel.B+20 -and $pixel.R -gt $pixel.G+12){
     $hands.SetPixel($x,$y,$pixel)
   }
  }
 }
 $target=(Resolve-Path "assets/r8_modular/characters/$name").Path
 $body.Save((Join-Path $target 'pistola_recarga_r7_cuerpo.png'))
 $hands.Save((Join-Path $target 'pistola_recarga_r7_manos.png'))
 $body.Dispose();$hands.Dispose();$source.Dispose()
}
