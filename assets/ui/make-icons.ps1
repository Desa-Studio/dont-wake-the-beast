# Draws the trip icons of Don't Wake the Beast!: our own images, made from scratch, white on
# transparent at 256 px with a dark outline so they read over any colour.
# Usage: powershell -File make-icons.ps1 -OutDir <folder>
param([string]$OutDir)

Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force $OutDir | Out-Null

$Size = 256
# The outline: the dark of the interface's text outlines (Palette StrokeDark).
$Outline = [System.Drawing.ColorTranslator]::FromHtml('#0C141A')
$OutlineWidth = 18

function New-Canvas {
    $bitmap = New-Object System.Drawing.Bitmap $Size, $Size, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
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

# Fills `path` in white over a dark outline, with a soft light band across its top half.
function Add-Sticker($g, $path) {
    $pen = New-Object System.Drawing.Pen $Outline, $OutlineWidth
    $pen.LineJoin = 'Round'
    $g.DrawPath($pen, $path)
    $pen.Dispose()
    $white = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::White)
    $g.FillPath($white, $path)
    $white.Dispose()
    # A faint shade on the lower half gives the white some depth.
    $state = $g.Save()
    $g.SetClip($path)
    $shade = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(40, 110, 140, 165))
    $g.FillRectangle($shade, 0, ($Size * 0.58), $Size, $Size)
    $shade.Dispose()
    $g.Restore($state)
}

# Strokes the open figure `points` as a thick white line over a dark one.
function Add-Line($g, [System.Drawing.PointF[]]$points, [single]$width) {
    $dark = New-Object System.Drawing.Pen $Outline, ($width + $OutlineWidth)
    $dark.LineJoin = 'Round'; $dark.StartCap = 'Round'; $dark.EndCap = 'Round'
    $g.DrawLines($dark, $points)
    $dark.Dispose()
    $light = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), $width
    $light.LineJoin = 'Round'; $light.StartCap = 'Round'; $light.EndCap = 'Round'
    $g.DrawLines($light, $points)
    $light.Dispose()
}

function Get-Points([single[]]$xy) {
    $points = New-Object System.Collections.Generic.List[System.Drawing.PointF]
    for ($i = 0; $i -lt $xy.Length; $i += 2) {
        $points.Add((New-Object System.Drawing.PointF($xy[$i], $xy[$i + 1])))
    }
    return , $points.ToArray()
}

function New-Polygon([single[]]$xy) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddPolygon((Get-Points $xy))
    return $path
}

# A letter Z as a thick line, `s` px wide, with its top left corner at x, y.
function Add-Z($g, [single]$x, [single]$y, [single]$s, [single]$width) {
    Add-Line $g (Get-Points @($x, $y, ($x + $s), $y, $x, ($y + $s), ($x + $s), ($y + $s))) $width
}

# ---- Sleep: a crescent moon with two Zs. The moon is a full disc with a bite cleared out of it,
# and the edge of the bite gets the outline where it crosses the moon.
$bitmap, $g = New-Canvas
$moon = New-Object System.Drawing.Drawing2D.GraphicsPath
$moon.AddEllipse(26, 58, 160, 160)
Add-Sticker $g $moon
$clear = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::Transparent)
$g.CompositingMode = 'SourceCopy'
$g.FillEllipse($clear, 78, 30, 150, 150)
$g.CompositingMode = 'SourceOver'
$clear.Dispose()
$state = $g.Save()
$g.SetClip($moon)
$edge = New-Object System.Drawing.Pen $Outline, ($OutlineWidth / 2)
$g.DrawEllipse($edge, 78 + $OutlineWidth / 4, 30 + $OutlineWidth / 4, 150 - $OutlineWidth / 2, 150 - $OutlineWidth / 2)
$edge.Dispose()
$g.Restore($state)
Add-Z $g 168 42 44 16
Add-Z $g 206 120 30 12
Save-Canvas $bitmap $g 'icon-sleep.png'

# ---- Sprint: a lightning bolt with speed lines behind it.
$bitmap, $g = New-Canvas
Add-Line $g (Get-Points @(22, 92, 70, 92)) 16
Add-Line $g (Get-Points @(14, 140, 66, 140)) 16
Add-Line $g (Get-Points @(30, 188, 72, 188)) 16
Add-Sticker $g (New-Polygon @(150, 18, 84, 136, 132, 136, 104, 238, 214, 102, 158, 102, 196, 18))
Save-Canvas $bitmap $g 'icon-sprint.png'

# ---- Calm: two joined notes of a lullaby.
$bitmap, $g = New-Canvas
$notes = New-Object System.Drawing.Drawing2D.GraphicsPath
$notes.AddEllipse(30, 168, 70, 54)
$notes.AddEllipse(150, 144, 70, 54)
$notes.AddPolygon((Get-Points @(84, 192, 84, 62, 100, 62, 100, 192)))
$notes.AddPolygon((Get-Points @(204, 168, 204, 38, 220, 38, 220, 168)))
$notes.AddPolygon((Get-Points @(84, 62, 220, 38, 220, 78, 84, 102)))
$notes.FillMode = 'Winding'
Add-Sticker $g $notes
Save-Canvas $bitmap $g 'icon-calm.png'

# ---- Reach: a big check mark.
$bitmap, $g = New-Canvas
Add-Line $g (Get-Points @(42, 136, 102, 196, 214, 66)) 40
Save-Canvas $bitmap $g 'icon-reach.png'

# ---- Tight: an hourglass with sand running out.
$bitmap, $g = New-Canvas
$glass = New-Polygon @(56, 30, 200, 30, 200, 52, 140, 128, 200, 204, 200, 226, 56, 226, 56, 204, 116, 128, 56, 52)
Add-Sticker $g $glass
$sand = New-Object System.Drawing.SolidBrush $Outline
$g.FillPolygon($sand, (Get-Points @(96, 66, 160, 66, 128, 108)))
$g.FillPolygon($sand, (Get-Points @(128, 170, 170, 210, 86, 210)))
$sand.Dispose()
Save-Canvas $bitmap $g 'icon-tight.png'

# ---- Heavy: a weight with a ring handle.
$bitmap, $g = New-Canvas
$weight = New-Object System.Drawing.Drawing2D.GraphicsPath
$weight.AddPolygon((Get-Points @(70, 96, 186, 96, 228, 226, 28, 226)))
$weight.AddEllipse(88, 22, 80, 80)
$weight.FillMode = 'Winding'
Add-Sticker $g $weight
$hole = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::Transparent)
$g.CompositingMode = 'SourceCopy'
$g.FillEllipse($hole, 112, 46, 32, 32)
$g.CompositingMode = 'SourceOver'
$hole.Dispose()
$ring = New-Object System.Drawing.Pen $Outline, 8
$g.DrawEllipse($ring, 112, 46, 32, 32)
$ring.Dispose()
Save-Canvas $bitmap $g 'icon-heavy.png'

# ---- Help: a heart with a plus.
$bitmap, $g = New-Canvas
$heart = New-Object System.Drawing.Drawing2D.GraphicsPath
$heart.AddBezier(128, 226, 20, 150, 10, 70, 70, 46)
$heart.AddBezier(70, 46, 104, 34, 124, 54, 128, 78)
$heart.AddBezier(128, 78, 132, 54, 152, 34, 186, 46)
$heart.AddBezier(186, 46, 246, 70, 236, 150, 128, 226)
$heart.CloseFigure()
Add-Sticker $g $heart
$plus = New-Object System.Drawing.Pen $Outline, 22
$plus.StartCap = 'Round'; $plus.EndCap = 'Round'
$g.DrawLine($plus, 128, 98, 128, 170)
$g.DrawLine($plus, 92, 134, 164, 134)
$plus.Dispose()
Save-Canvas $bitmap $g 'icon-help.png'
