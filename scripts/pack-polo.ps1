# From the repository root on Windows with Node 24. Rasterize the race bib once.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$bitmap = [Drawing.Bitmap]::new(320,256,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
$graphics = [Drawing.Graphics]::FromImage($bitmap)
$graphics.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
$graphics.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$ivory = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(249,246,236))
$ink = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(27,30,40))
$red = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(174,35,46))
$navy = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(36,54,76))
function Write-BibText($label,$font,$style,$x,$y,$width,$height,$brush) {
    $path = [Drawing.Drawing2D.GraphicsPath]::new()
    $family = [Drawing.FontFamily]::new($font)
    $path.AddString($label,$family,[int]$style,128,[Drawing.PointF]::Empty,[Drawing.StringFormat]::GenericTypographic)
    $b = $path.GetBounds()
    $transform = [Drawing.Drawing2D.Matrix]::new()
    $transform.Translate($x,$y)
    $transform.Scale($width/$b.Width,$height/$b.Height)
    $transform.Translate(-$b.X,-$b.Y)
    $path.Transform($transform)
    $graphics.FillPath($brush,$path)
    $transform.Dispose()
    $family.Dispose()
    $path.Dispose()
}
$graphics.Clear([Drawing.Color]::FromArgb(39,44,55))
Write-BibText 'POLO' 'Georgia' 1 11 7 298 69 $ivory
$graphics.FillRectangle($ivory,0,85,320,171)
foreach($y in 97,103,109,115) { $graphics.FillRectangle($red,23,$y,47,3) }
$graphics.FillRectangle($navy,23,97,21,12)
Write-BibText 'STADIUM' 'Arial Black' 0 83 96 143 22 $ink
$graphics.FillRectangle($red,238,104,59,5)
Write-BibText '1992' 'Impact' 0 25 128 270 100 $ink
Write-BibText 'R A L P H   L A U R E N' 'Arial' 1 70 236 180 13 $ink
$graphics.Dispose()
$rect = [Drawing.Rectangle]::new(0,0,320,256)
$data = $bitmap.LockBits($rect,[Drawing.Imaging.ImageLockMode]::ReadOnly,$bitmap.PixelFormat)
$bgra = [byte[]]::new(320*256*4)
[Runtime.InteropServices.Marshal]::Copy($data.Scan0,$bgra,0,$bgra.Length)
$bitmap.UnlockBits($data)
$bitmap.Dispose()
foreach ($brush in $ivory,$ink,$red,$navy) { $brush.Dispose() }
[Convert]::ToBase64String($bgra) | node -e @"
const fs = require('node:fs')
const pixels = Buffer.from(fs.readFileSync(0,'utf8').trim(), 'base64')
if (pixels.length !== 320*256*4) throw Error('Bad bitmap size')
for (let i=0; i<pixels.length; i+=4) {
    const b=pixels[i]
    pixels[i]=pixels[i+2]
    pixels[i+2]=b
}
const compressed = require('node:zlib').zstdCompressSync(pixels)
fs.writeFileSync('src/client/PoloPixels.txt',compressed.toString('base64'))
"@
if ($LASTEXITCODE) { throw 'Could not pack the jacket texture' }
