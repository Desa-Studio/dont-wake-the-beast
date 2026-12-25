# frames.ps1 <video> <out folder> <times file> [width] : saves the frame of each second in the file as t<n>.png, n from 0 in the order of the file, with
# what Windows brings to read video. It prints the length and the size of the video first.
param([string]$Video, [string]$Out, [string]$TimesFile, [int]$Width = 0)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
[void][Windows.Media.Editing.MediaClip, Windows.Media, ContentType = WindowsRuntime]
[void][Windows.Media.Editing.MediaComposition, Windows.Media, ContentType = WindowsRuntime]
[void][Windows.Graphics.Imaging.ImageStream, Windows.Graphics, ContentType = WindowsRuntime]
$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$asStream = [System.IO.WindowsRuntimeStreamExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsStream' -and $_.GetParameters().Count -eq 1 } | Select-Object -First 1
function Wait-Op($op, $type) { $task = $asTask.MakeGenericMethod($type).Invoke($null, @($op)); if (-not $task.Wait(30000)) { throw 'too slow' }; $task.Result }
$file = Wait-Op ([Windows.Storage.StorageFile]::GetFileFromPathAsync($Video)) ([Windows.Storage.StorageFile])
$clip = Wait-Op ([Windows.Media.Editing.MediaClip]::CreateFromFileAsync($file)) ([Windows.Media.Editing.MediaClip])
$whole = New-Object Windows.Media.Editing.MediaComposition
[void][System.Collections.Generic.ICollection[Windows.Media.Editing.MediaClip]].GetMethod('Add').Invoke($whole.Clips, @($clip))
$v = $clip.GetVideoEncodingProperties()
"$($clip.OriginalDuration.TotalSeconds.ToString([Globalization.CultureInfo]::InvariantCulture)) $($v.Width) $($v.Height) $($v.FrameRate.Numerator) $($v.FrameRate.Denominator) $($v.Bitrate) $($v.Subtype)"
if ($Width -eq 0) { $Width = $v.Width }
$high = [int]($Width * $v.Height / $v.Width)
New-Item -ItemType Directory -Force $Out | Out-Null
$n = 0
foreach ($line in [IO.File]::ReadAllLines($TimesFile)) {
  $at = [TimeSpan]::FromSeconds([double]::Parse($line, [Globalization.CultureInfo]::InvariantCulture))
  $shot = Wait-Op ($whole.GetThumbnailAsync($at, $Width, $high, [Windows.Media.Editing.VideoFramePrecision]::NearestFrame)) ([Windows.Graphics.Imaging.ImageStream])
  $from = $asStream.Invoke($null, @($shot)); $to = [IO.File]::Create((Join-Path $Out "t$n.png"))
  $from.CopyTo($to); $to.Close(); $shot.Dispose(); $n++
}
