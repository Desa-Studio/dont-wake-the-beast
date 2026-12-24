# small.ps1 <in.mp4> <out.mp4> <width> <height> <bitrate> : a light copy of a video, to be seen on a phone.
param([string]$From, [string]$To, [int]$Width, [int]$Height, [int]$Bitrate)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
[void][Windows.Media.Transcoding.MediaTranscoder, Windows.Media, ContentType = WindowsRuntime]
[void][Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media, ContentType = WindowsRuntime]
$ways = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
$plain = ($ways | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$long = ($ways | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncActionWithProgress`1' })[0]
function Wait-Op($op, $type) { $task = $plain.MakeGenericMethod($type).Invoke($null, @($op)); if (-not $task.Wait(30000)) { throw 'too slow' }; $task.Result }
$File = [Windows.Storage.StorageFile]
$source = Wait-Op ($File::GetFileFromPathAsync($From)) $File
$folder = Wait-Op ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync((Split-Path $To))) ([Windows.Storage.StorageFolder])
$out = Wait-Op ($folder.CreateFileAsync((Split-Path $To -Leaf), [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) $File
$kind = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp4([Windows.Media.MediaProperties.VideoEncodingQuality]::HD720p)
$kind.Video.Width = $Width; $kind.Video.Height = $Height; $kind.Video.Bitrate = $Bitrate
$kind.Video.FrameRate.Numerator = 60; $kind.Video.FrameRate.Denominator = 1
$ready = Wait-Op ((New-Object Windows.Media.Transcoding.MediaTranscoder).PrepareFileTranscodeAsync($source, $out, $kind)) ([Windows.Media.Transcoding.PrepareTranscodeResult])
if (-not $ready.CanTranscode) { throw "it cannot be copied: $($ready.FailureReason)" }
if (-not $long.MakeGenericMethod([double]).Invoke($null, @($ready.TranscodeAsync())).Wait(300000)) { throw 'the copy did not end' }
