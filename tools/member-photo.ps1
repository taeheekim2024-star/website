# Cuts a member photo to the 4:5 portrait the People page shows and saves it as a JPEG without metadata.
#   powershell -ExecutionPolicy Bypass -File tools\member-photo.ps1 -Src <photo> -Out dist\assets\people\<name>.jpg -X <left> -Y <top> -Width <crop width>
# The crop is Width x (Width * 1.25) pixels of the source, starting at X, Y. To make people look alike in size, cut every photo
# the same way: the top edge a little above the hair (about 3% of the crop height) and the bottom edge below the chin
# (about 13%), centred on the face. The source is read through Windows' own image codecs, so JPEG, PNG and WebP all work.
param(
  [Parameter(Mandatory)][string]$Src,
  [Parameter(Mandatory)][string]$Out,
  [Parameter(Mandatory)][int]$X,
  [Parameter(Mandatory)][int]$Y,
  [Parameter(Mandatory)][int]$Width,
  [int]$OutWidth = 800,
  [int]$Quality = 90
)
Add-Type -AssemblyName PresentationCore, WindowsBase
$Src = (Resolve-Path $Src).Path
$Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)
$dec = [System.Windows.Media.Imaging.BitmapDecoder]::Create((New-Object System.Uri($Src)), 'PreservePixelFormat', 'OnLoad')
$img = New-Object System.Windows.Media.Imaging.FormatConvertedBitmap($dec.Frames[0], [System.Windows.Media.PixelFormats]::Bgr24, $null, 0)
$Height = [int][math]::Round($Width * 1.25)
if ($X -lt 0 -or $Y -lt 0 -or $X + $Width -gt $img.PixelWidth -or $Y + $Height -gt $img.PixelHeight) {
  throw "The crop $Width x $Height at $X,$Y does not fit the $($img.PixelWidth) x $($img.PixelHeight) photo."
}
$crop = New-Object System.Windows.Media.Imaging.CroppedBitmap($img, (New-Object System.Windows.Int32Rect($X, $Y, $Width, $Height)))
$s = $OutWidth / $Width
$scaled = New-Object System.Windows.Media.Imaging.TransformedBitmap($crop, (New-Object System.Windows.Media.ScaleTransform($s, $s)))
$enc = New-Object System.Windows.Media.Imaging.JpegBitmapEncoder
$enc.QualityLevel = $Quality
$enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($scaled))
$fs = [System.IO.File]::Create($Out)
try { $enc.Save($fs) } finally { $fs.Close() }
"{0}: {1} x {2} px, {3:N0} bytes (crop {4} x {5} at {6},{7} of {8} x {9})" -f (Split-Path $Out -Leaf), $scaled.PixelWidth, $scaled.PixelHeight, (Get-Item $Out).Length, $Width, $Height, $X, $Y, $img.PixelWidth, $img.PixelHeight
