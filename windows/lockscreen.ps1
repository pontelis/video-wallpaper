# Windows PowerShell 5.1 projects WinRT through System.Runtime.WindowsRuntime.
# Media paths arrive as data, never as part of the PowerShell source.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile,Windows.Storage,ContentType=WindowsRuntime]
$null = [Windows.Media.Editing.MediaClip,Windows.Media.Editing,ContentType=WindowsRuntime]
$null = [Windows.Media.Editing.MediaComposition,Windows.Media.Editing,ContentType=WindowsRuntime]
$null = [Windows.Graphics.Imaging.ImageStream,Windows.Graphics.Imaging,ContentType=WindowsRuntime]
$null = [Windows.System.UserProfile.LockScreen,Windows.System.UserProfile,ContentType=WindowsRuntime]
$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.IsGenericMethod -and
    $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
} | Select-Object -First 1

function Wait-VwResult($operation, [type] $type) {
    $task = $asTask.MakeGenericMethod($type).Invoke($null, @($operation))
    $task.GetAwaiter().GetResult()
}

$file = Wait-VwResult ([Windows.Storage.StorageFile]::GetFileFromPathAsync($env:VW_MEDIA)) ([Windows.Storage.StorageFile])
$clip = Wait-VwResult ([Windows.Media.Editing.MediaClip]::CreateFromFileAsync($file)) ([Windows.Media.Editing.MediaClip])
$composition = [Windows.Media.Editing.MediaComposition]::new()
# IVector<T> is exposed to Windows PowerShell as an opaque COM object.
$clipsType = [System.Collections.Generic.ICollection[Windows.Media.Editing.MediaClip]]
$clipsType.GetMethod('Add').Invoke($composition.Clips, @($clip))
$time = [TimeSpan]::FromMilliseconds([Math]::Min(500.0, $clip.OriginalDuration.TotalMilliseconds / 2))
$operation = $composition.GetThumbnailAsync($time, 0, 0, [Windows.Media.Editing.VideoFramePrecision]::NearestFrame)
$image = Wait-VwResult $operation ([Windows.Graphics.Imaging.ImageStream])
try {
    if ($image.Size -eq 0) { throw 'Empty frame' }
    $image.Seek(0)
    if ($env:VW_PREVIEW_ONLY -ne '1') {
        $action = [Windows.System.UserProfile.LockScreen]::SetImageStreamAsync($image)
        [System.WindowsRuntimeSystemExtensions]::AsTask($action).GetAwaiter().GetResult()
    }
} finally {
    ([System.IDisposable]$image).Dispose()
}
