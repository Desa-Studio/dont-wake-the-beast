# Draws the trip, economy and progress icons of Don't Wake the Beast!: our own images, made from scratch, white on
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

# ==== The economy icons (R001-T042): the coin counter, the panel buttons and the upgrades.

# A rectangle with rounded corners of radius `r`, as a closed figure of `path`.
function Add-RoundRect($path, [single]$x, [single]$y, [single]$w, [single]$h, [single]$r) {
    $d = 2 * $r
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc(($x + $w - $d), $y, $d, $d, 270, 90)
    $path.AddArc(($x + $w - $d), ($y + $h - $d), $d, $d, 0, 90)
    $path.AddArc($x, ($y + $h - $d), $d, $d, 90, 90)
    $path.CloseFigure()
}

# A five-pointed star centred on cx, cy, as a point list.
function Get-Star([single]$cx, [single]$cy, [single]$outer, [single]$inner) {
    $xy = New-Object System.Collections.Generic.List[single]
    for ($i = 0; $i -lt 10; $i++) {
        $radius = if ($i % 2 -eq 0) { $outer } else { $inner }
        $angle = -[Math]::PI / 2 + $i * [Math]::PI / 5
        $xy.Add($cx + $radius * [Math]::Cos($angle))
        $xy.Add($cy + $radius * [Math]::Sin($angle))
    }
    return , (Get-Points $xy.ToArray())
}

# ---- Coin: a round coin with a rim and a star stamped in it.
$bitmap, $g = New-Canvas
$coin = New-Object System.Drawing.Drawing2D.GraphicsPath
$coin.AddEllipse(24, 24, 208, 208)
Add-Sticker $g $coin
$rim = New-Object System.Drawing.Pen $Outline, 8
$g.DrawEllipse($rim, 52, 52, 152, 152)
$rim.Dispose()
$stamp = New-Object System.Drawing.SolidBrush $Outline
$g.FillPolygon($stamp, (Get-Star 128 132 58 24))
$stamp.Dispose()
Save-Canvas $bitmap $g 'icon-coin.png'

# ---- Paw: a big pad and four toes.
$bitmap, $g = New-Canvas
$paw = New-Object System.Drawing.Drawing2D.GraphicsPath
$paw.AddEllipse(62, 118, 132, 112)
$paw.AddEllipse(22, 92, 52, 64)
$paw.AddEllipse(70, 34, 52, 68)
$paw.AddEllipse(134, 34, 52, 68)
$paw.AddEllipse(182, 92, 52, 64)
$paw.FillMode = 'Winding'
Add-Sticker $g $paw
Save-Canvas $bitmap $g 'icon-paw.png'

# ---- Upgrades: a thick arrow up with a second chevron under it.
$bitmap, $g = New-Canvas
Add-Sticker $g (New-Polygon @(128, 18, 226, 116, 170, 116, 170, 168, 86, 168, 86, 116, 30, 116))
Add-Line $g (Get-Points @(62, 222, 128, 190, 194, 222)) 26
Save-Canvas $bitmap $g 'icon-upgrades.png'

# ---- Feeder: a bowl heaped with food.
$bitmap, $g = New-Canvas
$food = New-Object System.Drawing.Drawing2D.GraphicsPath
$food.AddEllipse(58, 78, 64, 64)
$food.AddEllipse(104, 58, 64, 64)
$food.AddEllipse(140, 88, 60, 60)
$food.AddEllipse(84, 100, 70, 60)
$food.FillMode = 'Winding'
Add-Sticker $g $food
$bowl = New-Object System.Drawing.Drawing2D.GraphicsPath
$bowl.AddArc(24, 60, 208, 170, 0, 180)
$bowl.CloseFigure()
Add-Sticker $g $bowl
$band = New-Object System.Drawing.Pen $Outline, 10
$g.DrawLine($band, 54, 176, 202, 176)
$band.Dispose()
Save-Canvas $bitmap $g 'icon-feeder.png'

# ---- Soft Grip: a padded mitten with a cuff.
$bitmap, $g = New-Canvas
$mitten = New-Object System.Drawing.Drawing2D.GraphicsPath
Add-RoundRect $mitten 74 26 120 162 58
$mitten.AddEllipse(26, 92, 76, 54)
$mitten.FillMode = 'Winding'
Add-Sticker $g $mitten
$cuff = New-Object System.Drawing.Drawing2D.GraphicsPath
Add-RoundRect $cuff 66 176 136 56 14
Add-Sticker $g $cuff
$seam = New-Object System.Drawing.Pen $Outline, 8
$seam.StartCap = 'Round'; $seam.EndCap = 'Round'
$g.DrawLine($seam, 112, 70, 112, 140)
$g.DrawLine($seam, 152, 70, 152, 140)
$seam.Dispose()
Save-Canvas $bitmap $g 'icon-softgrip.png'

# ---- Lock: a padlock with its shackle and a keyhole.
$bitmap, $g = New-Canvas
$shackle = New-Object System.Drawing.Pen $Outline, 52
$g.DrawArc($shackle, 74, 22, 108, 150, 180, 180)
$g.DrawLine($shackle, 74, 96, 74, 120)
$g.DrawLine($shackle, 182, 96, 182, 120)
$shackle.Dispose()
$metal = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 30
$g.DrawArc($metal, 74, 22, 108, 150, 180, 180)
$g.DrawLine($metal, 74, 96, 74, 120)
$g.DrawLine($metal, 182, 96, 182, 120)
$metal.Dispose()
$body = New-Object System.Drawing.Drawing2D.GraphicsPath
Add-RoundRect $body 34 108 188 128 22
Add-Sticker $g $body
$hole = New-Object System.Drawing.SolidBrush $Outline
$g.FillEllipse($hole, 110, 142, 36, 36)
$g.FillPolygon($hole, (Get-Points @(118, 168, 138, 168, 146, 208, 110, 208)))
$hole.Dispose()
Save-Canvas $bitmap $g 'icon-lock.png'

# ---- Check: a round badge with a check mark, for what is done.
$bitmap, $g = New-Canvas
$badge = New-Object System.Drawing.Drawing2D.GraphicsPath
$badge.AddEllipse(20, 20, 216, 216)
Add-Sticker $g $badge
$tick = New-Object System.Drawing.Pen $Outline, 30
$tick.StartCap = 'Round'; $tick.EndCap = 'Round'; $tick.LineJoin = 'Round'
$g.DrawLines($tick, (Get-Points @(70, 134, 112, 176, 188, 88)))
$tick.Dispose()
Save-Canvas $bitmap $g 'icon-check.png'

# ==== The progress icons (R001-T055): the Speed counter, the treadmill, the Energy Drink and the
# rebirth.

# Strokes the arc of the ellipse in x, y, w, h from `start` over `sweep` degrees as a thick white
# line over a dark one.
function Add-Arc($g, [single]$x, [single]$y, [single]$w, [single]$h, [single]$start, [single]$sweep, [single]$width) {
    $dark = New-Object System.Drawing.Pen $Outline, ($width + $OutlineWidth)
    $dark.StartCap = 'Round'; $dark.EndCap = 'Round'
    $g.DrawArc($dark, $x, $y, $w, $h, $start, $sweep)
    $dark.Dispose()
    $light = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), $width
    $light.StartCap = 'Round'; $light.EndCap = 'Round'
    $g.DrawArc($light, $x, $y, $w, $h, $start, $sweep)
    $light.Dispose()
}

# ---- Speed: a speedometer, its needle far to the right.
$bitmap, $g = New-Canvas
$dial = New-Object System.Drawing.Drawing2D.GraphicsPath
$dial.AddPie(20, 72, 216, 216, 180, 180)
Add-Sticker $g $dial
$tick = New-Object System.Drawing.Pen $Outline, 10
$tick.StartCap = 'Round'; $tick.EndCap = 'Round'
foreach ($degrees in @(200, 235, 270, 305, 340)) {
    $angle = $degrees * [Math]::PI / 180
    $g.DrawLine($tick, (128 + 78 * [Math]::Cos($angle)), (180 + 78 * [Math]::Sin($angle)), (128 + 98 * [Math]::Cos($angle)), (180 + 98 * [Math]::Sin($angle)))
}
$tick.Dispose()
$needle = New-Object System.Drawing.Pen $Outline, 16
$needle.StartCap = 'Round'; $needle.EndCap = 'Round'
$g.DrawLine($needle, 128, 180, 196, 116)
$needle.Dispose()
$hub = New-Object System.Drawing.SolidBrush $Outline
$g.FillEllipse($hub, 108, 160, 40, 40)
$hub.Dispose()
Save-Canvas $bitmap $g 'icon-speed.png'

# ---- Treadmill: a belt on the floor with the upright and the handle bar of its console.
$bitmap, $g = New-Canvas
Add-Line $g (Get-Points @(200, 182, 176, 56, 112, 56)) 22
$belt = New-Object System.Drawing.Drawing2D.GraphicsPath
Add-RoundRect $belt 20 170 216 52 26
Add-Sticker $g $belt
$marks = New-Object System.Drawing.Pen $Outline, 8
$marks.StartCap = 'Round'; $marks.EndCap = 'Round'
foreach ($x in @(62, 102, 142, 182)) {
    $g.DrawLine($marks, $x, 184, ($x - 10), 208)
}
$marks.Dispose()
Save-Canvas $bitmap $g 'icon-treadmill.png'

# ---- Energy Drink: a can with a bolt on its side.
$bitmap, $g = New-Canvas
$can = New-Object System.Drawing.Drawing2D.GraphicsPath
Add-RoundRect $can 64 26 128 212 26
Add-Sticker $g $can
$rim = New-Object System.Drawing.Pen $Outline, 8
$g.DrawLine($rim, 72, 62, 184, 62)
$g.DrawLine($rim, 72, 204, 184, 204)
$rim.Dispose()
$bolt = New-Object System.Drawing.SolidBrush $Outline
$g.FillPolygon($bolt, (Get-Points @(142, 76, 98, 144, 126, 144, 110, 192, 160, 120, 132, 120, 150, 76)))
$bolt.Dispose()
Save-Canvas $bitmap $g 'icon-energydrink.png'

# ---- Rebirth: two arrows that chase each other round a circle.
$bitmap, $g = New-Canvas
Add-Arc $g 40 40 176 176 200 120 24
Add-Arc $g 40 40 176 176 20 120 24
Add-Sticker $g (New-Polygon @(200, 66, 236, 132, 162, 120))
Add-Sticker $g (New-Polygon @(56, 190, 20, 124, 94, 136))
Save-Canvas $bitmap $g 'icon-rebirth.png'

# ==== The shop icons (R001-T082): the shop button, the Speed ladder, the passes, the coins and the
# helpers. src/client/UI/Primitives/Glyph draws the same figures until these are uploaded.

# Adds `text` to `path` as heavy letters that fill the box x, y, w, h.
function Add-Letters($path, [string]$text, [single]$x, [single]$y, [single]$w, [single]$h) {
    $letters = New-Object System.Drawing.Drawing2D.GraphicsPath
    $family = New-Object System.Drawing.FontFamily 'Arial Black'
    $letters.AddString($text, $family, 0, 100, (New-Object System.Drawing.PointF(0, 0)), [System.Drawing.StringFormat]::GenericTypographic)
    $box = $letters.GetBounds()
    $fit = New-Object System.Drawing.Drawing2D.Matrix
    $fit.Translate($x, $y)
    $fit.Scale(($w / $box.Width), ($h / $box.Height))
    $fit.Translate(-$box.X, -$box.Y)
    $letters.Transform($fit)
    $path.AddPath($letters, $false)
    $family.Dispose()
}

# A coin of radius `r` around cx, cy, with its rim and a star, or `text` when there is one.
function Add-Coin($g, [single]$cx, [single]$cy, [single]$r, [string]$text) {
    $coin = New-Object System.Drawing.Drawing2D.GraphicsPath
    $coin.AddEllipse(($cx - $r), ($cy - $r), (2 * $r), (2 * $r))
    Add-Sticker $g $coin
    $rim = New-Object System.Drawing.Pen $Outline, ([Math]::Max(5, $r * 0.08))
    $g.DrawEllipse($rim, ($cx - $r * 0.74), ($cy - $r * 0.74), ($r * 1.48), ($r * 1.48))
    $rim.Dispose()
    $ink = New-Object System.Drawing.SolidBrush $Outline
    if ($text) {
        $letters = New-Object System.Drawing.Drawing2D.GraphicsPath
        Add-Letters $letters $text ($cx - $r * 0.5) ($cy - $r * 0.34) $r ($r * 0.68)
        $g.FillPath($ink, $letters)
    } else {
        $g.FillPolygon($ink, (Get-Star $cx ($cy + $r * 0.04) ($r * 0.54) ($r * 0.23)))
    }
    $ink.Dispose()
}

# ---- Shop: a shopping bag with a star.
$bitmap, $g = New-Canvas
Add-Arc $g 84 24 88 110 180 180 20
Add-Sticker $g (New-Polygon @(44, 84, 212, 84, 230, 234, 26, 234))
$star = New-Object System.Drawing.SolidBrush $Outline
$g.FillPolygon($star, (Get-Star 128 164 52 22))
$star.Dispose()
Save-Canvas $bitmap $g 'icon-shop.png'

# ---- The Speed ladder: what each step multiplies by, over an arrow for each step climbed or, past
# the fourth, a star for each one more.
$step = 0
foreach ($factor in @(2, 4, 8, 16, 32, 64, 128, 256)) {
    $step++
    $bitmap, $g = New-Canvas
    $marks = if ($step -gt 4) { $step - 4 } else { $step }
    for ($i = 0; $i -lt $marks; $i++) {
        $left = 128 - $marks * 26 + $i * 52
        if ($step -gt 4) {
            $star = New-Object System.Drawing.Drawing2D.GraphicsPath
            $star.AddPolygon((Get-Star ($left + 26) 200 27 12))
            Add-Sticker $g $star
        }
        else { Add-Line $g (Get-Points @(($left + 10), 172, ($left + 38), 200, ($left + 10), 228)) 16 }
    }
    $number = New-Object System.Drawing.Drawing2D.GraphicsPath
    if ($factor -lt 10) { Add-Letters $number "x$factor" 34 30 188 112 }
    else { Add-Letters $number "x$factor" 16 36 224 104 }
    $number.FillMode = 'Winding'
    Add-Sticker $g $number
    Save-Canvas $bitmap $g "icon-speedx$factor.png"
}

# ---- 2x Coins: a coin behind another one that says it.
$bitmap, $g = New-Canvas
Add-Coin $g 168 90 72 ''
Add-Coin $g 102 154 86 '2x'
Save-Canvas $bitmap $g 'icon-doublecoins.png'

# ---- Auto Collect: a magnet that pulls a coin.
$bitmap, $g = New-Canvas
$magnet = New-Object System.Drawing.Drawing2D.GraphicsPath
$magnet.AddArc(40, 14, 176, 176, 180, 180)
$magnet.AddLine(216, 102, 216, 148)
$magnet.AddLine(162, 148, 162, 102)
$magnet.AddArc(94, 68, 68, 68, 0, -180)
$magnet.AddLine(94, 102, 94, 148)
$magnet.AddLine(40, 148, 40, 102)
$magnet.CloseFigure()
Add-Sticker $g $magnet
$tips = New-Object System.Drawing.SolidBrush $Outline
$g.FillRectangle($tips, 40, 112, 54, 9)
$g.FillRectangle($tips, 162, 112, 54, 9)
$tips.Dispose()
Add-Coin $g 128 196 46 ''
Save-Canvas $bitmap $g 'icon-autocollect.png'

# ---- VIP: a crown.
$bitmap, $g = New-Canvas
$crown = New-Object System.Drawing.Drawing2D.GraphicsPath
$crown.AddPolygon((Get-Points @(26, 78, 82, 126, 128, 46, 174, 126, 230, 78, 206, 188, 50, 188)))
$crown.AddEllipse(8, 54, 42, 42)
$crown.AddEllipse(107, 20, 42, 42)
$crown.AddEllipse(206, 54, 42, 42)
$crown.FillMode = 'Winding'
Add-Sticker $g $crown
$band = New-Object System.Drawing.Drawing2D.GraphicsPath
Add-RoundRect $band 46 192 164 36 10
Add-Sticker $g $band
Save-Canvas $bitmap $g 'icon-vip.png'

# ---- Bag of Coins: a tied sack with a star.
$bitmap, $g = New-Canvas
Add-Sticker $g (New-Polygon @(84, 22, 128, 40, 172, 22, 156, 78, 100, 78))
$sack = New-Object System.Drawing.Drawing2D.GraphicsPath
$sack.AddBezier(100, 78, 10, 130, 0, 234, 74, 236)
$sack.AddLine(74, 236, 182, 236)
$sack.AddBezier(182, 236, 256, 234, 246, 130, 156, 78)
$sack.CloseFigure()
Add-Sticker $g $sack
Add-Line $g (Get-Points @(94, 82, 162, 82)) 14
$star = New-Object System.Drawing.SolidBrush $Outline
$g.FillPolygon($star, (Get-Star 128 166 48 20))
$star.Dispose()
Save-Canvas $bitmap $g 'icon-coinssmall.png'

# ---- Chest of Coins: an open chest full of them.
$bitmap, $g = New-Canvas
$lid = New-Object System.Drawing.Drawing2D.GraphicsPath
Add-RoundRect $lid 34 24 188 66 24
Add-Sticker $g $lid
Add-Coin $g 78 106 32 ''
Add-Coin $g 178 106 32 ''
Add-Coin $g 128 96 38 ''
$chest = New-Object System.Drawing.Drawing2D.GraphicsPath
Add-RoundRect $chest 22 122 212 108 14
Add-Sticker $g $chest
$bands = New-Object System.Drawing.SolidBrush $Outline
$g.FillRectangle($bands, 58, 122, 9, 108)
$g.FillRectangle($bands, 189, 122, 9, 108)
$bands.Dispose()
$clasp = New-Object System.Drawing.Drawing2D.GraphicsPath
Add-RoundRect $clasp 106 112 44 56 10
Add-Sticker $g $clasp
Save-Canvas $bitmap $g 'icon-coinsmedium.png'

# ---- Vault of Coins: the door of a safe with its wheel.
$bitmap, $g = New-Canvas
foreach ($x in @(48, 168)) {
    $foot = New-Object System.Drawing.Drawing2D.GraphicsPath
    Add-RoundRect $foot $x 208 40 34 8
    Add-Sticker $g $foot
}
$safe = New-Object System.Drawing.Drawing2D.GraphicsPath
Add-RoundRect $safe 20 18 216 202 24
Add-Sticker $g $safe
$door = New-Object System.Drawing.Pen $Outline, 9
$g.DrawRectangle($door, 46, 44, 164, 150)
$door.Dispose()
$spokes = New-Object System.Drawing.Pen $Outline, 16
$spokes.StartCap = 'Round'; $spokes.EndCap = 'Round'
foreach ($degrees in @(30, 90, 150)) {
    $angle = $degrees * [Math]::PI / 180
    $dx, $dy = (58 * [Math]::Cos($angle)), (58 * [Math]::Sin($angle))
    $g.DrawLine($spokes, (128 - $dx), (119 - $dy), (128 + $dx), (119 + $dy))
}
$g.DrawEllipse($spokes, 92, 83, 72, 72)
$spokes.Dispose()
Save-Canvas $bitmap $g 'icon-coinslarge.png'

# A round badge with a plus, centred on cx, cy: more of what it is stuck on.
function Add-Plus($g, [single]$cx, [single]$cy, [single]$r) {
    $badge = New-Object System.Drawing.Drawing2D.GraphicsPath
    $badge.AddEllipse(($cx - $r), ($cy - $r), (2 * $r), (2 * $r))
    Add-Sticker $g $badge
    $plus = New-Object System.Drawing.Pen $Outline, ($r * 0.36)
    $plus.StartCap = 'Round'; $plus.EndCap = 'Round'
    $g.DrawLine($plus, ($cx - $r * 0.46), $cy, ($cx + $r * 0.46), $cy)
    $g.DrawLine($plus, $cx, ($cy - $r * 0.46), $cx, ($cy + $r * 0.46))
    $plus.Dispose()
}

# ---- Calm Refill: a note of the lullaby and a plus.
$bitmap, $g = New-Canvas
$note = New-Object System.Drawing.Drawing2D.GraphicsPath
$note.AddEllipse(20, 158, 92, 70)
$note.AddPolygon((Get-Points @(90, 192, 90, 26, 112, 26, 112, 192)))
$note.AddPolygon((Get-Points @(90, 26, 118, 26, 186, 74, 186, 122, 112, 82)))
$note.FillMode = 'Winding'
Add-Sticker $g $note
Add-Plus $g 184 182 52
Save-Canvas $bitmap $g 'icon-calmrefill.png'

# ---- Instant Repair: a wrench.
$bitmap, $g = New-Canvas
$g.TranslateTransform(128, 128)
$g.RotateTransform(45)
$g.TranslateTransform(-128, -128)
$wrench = New-Object System.Drawing.Drawing2D.GraphicsPath
$wrench.AddArc(74, -8, 108, 108, -60, 300)
$wrench.AddLine(101, -4, 108, 46)
$wrench.AddLine(148, 46, 155, -4)
$wrench.CloseFigure()
Add-RoundRect $wrench 104 76 48 184 24
$wrench.FillMode = 'Winding'
Add-Sticker $g $wrench
$hole = New-Object System.Drawing.SolidBrush $Outline
$g.FillEllipse($hole, 118, 222, 20, 20)
$hole.Dispose()
Save-Canvas $bitmap $g 'icon-instantrepair.png'

# ---- Second Chance: a heart with the Z of a beast asleep again.
$bitmap, $g = New-Canvas
$g.TranslateTransform(-8, -8)
Add-Sticker $g $heart
$sleep = New-Object System.Drawing.Pen $Outline, 20
$sleep.StartCap = 'Round'; $sleep.EndCap = 'Round'; $sleep.LineJoin = 'Round'
$g.DrawLines($sleep, (Get-Points @(100, 94, 156, 94, 100, 156, 156, 156)))
$sleep.Dispose()
$g.ResetTransform()
Add-Plus $g 204 204 40
Save-Canvas $bitmap $g 'icon-secondchance.png'
