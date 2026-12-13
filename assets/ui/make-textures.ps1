# Draws the interface textures of Don't Wake the Beast!: our own images, made from scratch.
# Usage: powershell -File make-textures.ps1 -OutDir <folder>
param([string]$OutDir)

Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force $OutDir | Out-Null

function New-Canvas([int]$w, [int]$h) {
    $bitmap = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bitmap)
    $g.SmoothingMode = 'AntiAlias'
    $g.PixelOffsetMode = 'HighQuality'
    $g.Clear([System.Drawing.Color]::Transparent)
    return $bitmap, $g
}

function Save-Canvas($bitmap, $g, [string]$name) {
    $g.Dispose()
    $bitmap.Save((Join-Path $OutDir $name), [System.Drawing.Imaging.ImageFormat]::Png)
    $bitmap.Dispose()
}

function Get-Color([int]$a, [string]$hex) {
    $c = [System.Drawing.ColorTranslator]::FromHtml($hex)
    return [System.Drawing.Color]::FromArgb($a, $c.R, $c.G, $c.B)
}

# One stud seen from above: a soft disc, lit from the top left, shaded at the bottom right.
function Add-Stud($g, [single]$cx, [single]$cy, [single]$r, [single]$strength) {
    $rect = New-Object System.Drawing.RectangleF(($cx - $r), ($cy - $r), ($r * 2), ($r * 2))
    # The shadow shows only as a crescent beside the stud: the face area is kept out of it.
    $facePath = New-Object System.Drawing.Drawing2D.GraphicsPath
    $facePath.AddEllipse($rect)
    $state = $g.Save()
    $g.SetClip($facePath, [System.Drawing.Drawing2D.CombineMode]::Exclude)
    $shadow = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb([int](80 * $strength), 0, 0, 0))
    $g.FillEllipse($shadow, ($rect.X + $r * 0.14), ($rect.Y + $r * 0.18), $rect.Width, $rect.Height)
    $shadow.Dispose()
    $g.Restore($state)
    $facePath.Dispose()
    $face = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb([int](34 * $strength), 255, 255, 255))
    $g.FillEllipse($face, $rect)
    $face.Dispose()
    $light = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb([int](150 * $strength), 255, 255, 255)), ($r * 0.16)
    $g.DrawArc($light, $rect.X, $rect.Y, $rect.Width, $rect.Height, 180, 110)
    $light.Dispose()
    $dark = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb([int](60 * $strength), 0, 0, 0)), ($r * 0.12)
    $g.DrawArc($dark, $rect.X, $rect.Y, $rect.Width, $rect.Height, 0, 110)
    $dark.Dispose()
}

function Add-StudGrid($g, [int]$w, [int]$h, [int]$cell, [single]$strength, [int]$left = 0, [int]$top = 0) {
    for ($y = $top; $y -lt $h; $y += $cell) {
        for ($x = $left; $x -lt $w; $x += $cell) {
            Add-Stud $g ($x + $cell / 2) ($y + $cell / 2) ($cell * 0.31) $strength
        }
    }
}

function New-RoundedPath([single]$x, [single]$y, [single]$w, [single]$h, [single]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc(($x + $w - $d), $y, $d, $d, 270, 90)
    $path.AddArc(($x + $w - $d), ($y + $h - $d), $d, $d, 0, 90)
    $path.AddArc($x, ($y + $h - $d), $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

# ---- Studs: a tile that repeats, white on transparent, to lay over any colour.
$bitmap, $g = New-Canvas 256 256
Add-StudGrid $g 256 256 64 0.8
Save-Canvas $bitmap $g 'studs.png'

# ---- Shine: two slanted bands of light, white on transparent, stretched over a button face.
$bitmap, $g = New-Canvas 256 128
foreach ($band in @(@(40, 56, 80), @(118, 20, 46))) {
    $x = $band[0]; $width = $band[1]; $alpha = $band[2]
    $points = [System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF(($x + 46), -4)),
        (New-Object System.Drawing.PointF(($x + 46 + $width), -4)),
        (New-Object System.Drawing.PointF(($x + $width), 132)),
        (New-Object System.Drawing.PointF($x, 132))
    )
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.PointF(0, 0)), (New-Object System.Drawing.PointF(0, 128)), ([System.Drawing.Color]::FromArgb($alpha, 255, 255, 255)), ([System.Drawing.Color]::FromArgb([int]($alpha * 0.25), 255, 255, 255))
    $g.FillPolygon($brush, $points)
    $brush.Dispose()
}
Save-Canvas $bitmap $g 'shine.png'

# ---- Header: a strip of bigger studs with a lit top edge, white on transparent, tinted by the window.
$bitmap, $g = New-Canvas 512 128
Add-StudGrid $g 512 128 64 1.0
$top = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.PointF(0, 0)), (New-Object System.Drawing.PointF(0, 44)), ([System.Drawing.Color]::FromArgb(70, 255, 255, 255)), ([System.Drawing.Color]::FromArgb(0, 255, 255, 255))
$g.FillRectangle($top, 0, 0, 512, 44)
$top.Dispose()
$bottom = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.PointF(0, 84)), (New-Object System.Drawing.PointF(0, 128)), ([System.Drawing.Color]::FromArgb(0, 0, 0, 0)), ([System.Drawing.Color]::FromArgb(80, 0, 0, 0))
$g.FillRectangle($bottom, 0, 84, 512, 44)
$bottom.Dispose()
Save-Canvas $bitmap $g 'header.png'

# ---- Focus: the ring a gamepad selection draws, white, sliced at 24 px.
$bitmap, $g = New-Canvas 96 96
$path = New-RoundedPath 6 6 84 84 18
$glow = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(90, 255, 255, 255)), 10
$g.DrawPath($glow, $path); $glow.Dispose()
$ring = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 255, 255, 255)), 5
$g.DrawPath($ring, $path); $ring.Dispose()
$path.Dispose()
Save-Canvas $bitmap $g 'focus.png'

# ---- Sunburst: rays of light from the centre, white on transparent, that turn behind an item.
$bitmap, $g = New-Canvas 512 512
$rays = 12
for ($i = 0; $i -lt $rays; $i++) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddPie(4, 4, 504, 504, ($i * 360 / $rays), (360 / $rays / 2))
    $brush = New-Object System.Drawing.Drawing2D.PathGradientBrush $path
    $brush.CenterPoint = New-Object System.Drawing.PointF(256, 256)
    $brush.CenterColor = [System.Drawing.Color]::FromArgb(235, 255, 255, 255)
    $brush.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 255, 255, 255))
    $g.FillPath($brush, $path)
    $brush.Dispose(); $path.Dispose()
}
Save-Canvas $bitmap $g 'sunburst.png'

# ---- Rarity panels: a studded square in the colour of each rarity, behind an item's icon.
$rarities = [ordered]@{
    common    = @('#ECEEF2', '#C6C8D0', '#A0A3AC', '#282A30')
    uncommon  = @('#B0FF70', '#68E22A', '#3ABE14', '#0E3204')
    rare      = @('#7EDAFF', '#34A6FF', '#1476F0', '#041E46')
    epic      = @('#DE92FF', '#AC48FF', '#801EEC', '#220446')
    legendary = @('#FFEC60', '#FFB61E', '#FA800A', '#462200')
    mythic    = @('#FF7C9A', '#FF2A5C', '#E20A34', '#3C000E')
    divine    = @('#B0FFF0', '#3EE6D4', '#14BCB2', '#002C2C')
    cosmic    = @('#7662B6', '#402C80', '#20144A', '#080414')
}
foreach ($name in $rarities.Keys) {
    $c = $rarities[$name]
    $bitmap, $g = New-Canvas 256 256
    $outer = New-RoundedPath 2 2 252 252 30
    $edge = New-Object System.Drawing.SolidBrush (Get-Color 255 $c[3])
    $g.FillPath($edge, $outer); $edge.Dispose(); $outer.Dispose()
    $inner = New-RoundedPath 12 12 232 232 22
    $face = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.PointF(0, 12)), (New-Object System.Drawing.PointF(0, 244)), (Get-Color 255 $c[0]), (Get-Color 255 $c[2])
    $blend = New-Object System.Drawing.Drawing2D.ColorBlend 3
    $blend.Colors = @((Get-Color 255 $c[0]), (Get-Color 255 $c[1]), (Get-Color 255 $c[2]))
    $blend.Positions = @(0.0, 0.49, 1.0)
    $face.InterpolationColors = $blend
    $g.FillPath($face, $inner); $face.Dispose()
    $g.SetClip($inner)
    Add-StudGrid $g 244 244 58 0.9 12 12
    $gloss = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.PointF(0, 12)), (New-Object System.Drawing.PointF(0, 120)), ([System.Drawing.Color]::FromArgb(90, 255, 255, 255)), ([System.Drawing.Color]::FromArgb(0, 255, 255, 255))
    $g.FillRectangle($gloss, 12, 12, 232, 108); $gloss.Dispose()
    $shade = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.PointF(0, 170)), (New-Object System.Drawing.PointF(0, 246)), ([System.Drawing.Color]::FromArgb(0, 0, 0, 0)), ([System.Drawing.Color]::FromArgb(70, 0, 0, 0))
    $g.FillRectangle($shade, 12, 170, 232, 76); $shade.Dispose()
    $g.ResetClip()
    $line = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(120, 255, 255, 255)), 3
    $g.DrawPath($line, $inner); $line.Dispose(); $inner.Dispose()
    Save-Canvas $bitmap $g ("panel-$name.png")
}

# ---- A contact sheet on a dark and a coloured ground, to judge the set at a glance.
$files = Get-ChildItem $OutDir -Filter *.png | Where-Object { $_.Name -ne 'sheet.png' } | Sort-Object Name
$sheet, $g = New-Canvas 1320 920
$g.Clear((Get-Color 255 '#1B2030'))
$blue = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.PointF(0, 0)), (New-Object System.Drawing.PointF(0, 300)), (Get-Color 255 '#4FB4FD'), (Get-Color 255 '#0C78EF')
$g.FillRectangle($blue, 0, 0, 1320, 300); $blue.Dispose()
$font = New-Object System.Drawing.Font('Segoe UI', 15, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$x = 16; $y = 16
foreach ($file in $files) {
    $image = [System.Drawing.Image]::FromFile($file.FullName)
    $scale = [Math]::Min(1.0, 250.0 / $image.Height)
    $w = [int]($image.Width * $scale); $h = [int]($image.Height * $scale)
    if ($x + $w -gt 1304) { $x = 16; $y += 300 }
    $g.DrawImage($image, $x, $y, $w, $h)
    $g.DrawString($file.BaseName, $font, [System.Drawing.Brushes]::White, $x, ($y + $h + 4))
    $x += $w + 16
    $image.Dispose()
}
$font.Dispose()
Save-Canvas $sheet $g 'sheet.png'
Write-Output ("made {0} textures in {1}" -f $files.Count, $OutDir)
