# cut.ps1 <job.json> : puts the clips of the job one after the other with its pictures over them, and writes an MP4. cut.py writes the job.
param([string]$Job)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
[void][Windows.Media.Editing.MediaComposition, Windows.Media, ContentType = WindowsRuntime]
[void][Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media, ContentType = WindowsRuntime]
$ways = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
$plain = ($ways | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$long = ($ways | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperationWithProgress`2' })[0]
function Wait-Op($op, $type) { $task = $plain.MakeGenericMethod($type).Invoke($null, @($op)); if (-not $task.Wait(30000)) { throw 'too slow' }; $task.Result }
function Get-File($path) { Wait-Op ([Windows.Storage.StorageFile]::GetFileFromPathAsync($path)) ([Windows.Storage.StorageFile]) }
function Add-To($list, $type, $item) { [void]([System.Collections.Generic.ICollection``1].MakeGenericType($type)).GetMethod('Add').Invoke($list, [object[]]@($item.PSObject.BaseObject)) }
$Clip = [Windows.Media.Editing.MediaClip]; $Over = [Windows.Media.Editing.MediaOverlay]
$plan = [IO.File]::ReadAllText($Job) | ConvertFrom-Json
function Get-Span($frames) { [TimeSpan]::FromTicks([long][Math]::Round($frames * 10000000 / $plan.fps)) }
$whole = New-Object Windows.Media.Editing.MediaComposition
$fill = New-Object Windows.Media.Editing.MediaOverlayLayer
$at = 0
foreach ($c in $plan.clips) {
  $made = Wait-Op ($Clip::CreateFromFileAsync((Get-File $c.file))) $Clip
  $first = [TimeSpan]::FromSeconds($c.from)
  # The length is what is left up to the next cut, so that the ticks of a frame do not add up.
  $length = (Get-Span ($at + $c.frames)) - (Get-Span $at)
  $made.TrimTimeFromStart = $first
  $made.TrimTimeFromEnd = $made.OriginalDuration - $first - $length
  $made.Volume = 0
  Add-To $whole.Clips $Clip $made
  # The same take over itself, filling the frame: a clip alone leaves black what it lacks, and cropping it fails (0xC00DA7FC).
  $big = New-Object Windows.Media.Editing.MediaOverlay ($made.Clone())
  $big.Position = New-Object Windows.Foundation.Rect $c.cover[0], $c.cover[1], $c.cover[2], $c.cover[3]
  $big.Delay = Get-Span $at
  Add-To $fill.Overlays $Over $big
  $at += $c.frames
}
$layer = New-Object Windows.Media.Editing.MediaOverlayLayer
$screen = New-Object Windows.Foundation.Rect 0, 0, $plan.width, $plan.height
foreach ($o in $plan.overlays) {
  $length = (Get-Span ($o.from + $o.frames)) - (Get-Span $o.from)
  $over1 = New-Object Windows.Media.Editing.MediaOverlay (Wait-Op ($Clip::CreateFromImageFileAsync((Get-File $o.file), $length)) $Clip)
  $over1.Position = $screen; $over1.Delay = Get-Span $o.from
  Add-To $layer.Overlays $Over $over1
}
Add-To $whole.OverlayLayers ([Windows.Media.Editing.MediaOverlayLayer]) $fill
Add-To $whole.OverlayLayers ([Windows.Media.Editing.MediaOverlayLayer]) $layer
$kind = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp4([Windows.Media.MediaProperties.VideoEncodingQuality]::HD1080p)
$kind.Video.Width = $plan.width; $kind.Video.Height = $plan.height; $kind.Video.Bitrate = $plan.bitrate
$kind.Video.FrameRate.Numerator = $plan.fps; $kind.Video.FrameRate.Denominator = 1
$folder = Wait-Op ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync((Split-Path $plan.out))) ([Windows.Storage.StorageFolder])
$out = Wait-Op ($folder.CreateFileAsync((Split-Path $plan.out -Leaf), [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])
$task = $long.MakeGenericMethod([Windows.Media.Transcoding.TranscodeFailureReason], [double]).Invoke($null, @($whole.RenderToFileAsync($out, [Windows.Media.Editing.MediaTrimmingPreference]::Precise, $kind)))
if (-not $task.Wait(600000)) { throw 'the render did not end' }
if ("$($task.Result)" -ne 'None') { throw "the render failed: $($task.Result)" }
"rendered $($plan.out)"
