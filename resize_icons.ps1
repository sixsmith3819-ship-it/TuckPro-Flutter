Add-Type -AssemblyName System.Drawing

$iconPath = "icon.png"
$densities = @{
    'ldpi' = 36
    'mdpi' = 48
    'hdpi' = 72
    'xhdpi' = 96
    'xxhdpi' = 144
    'xxxhdpi' = 192
}

if (-not (Test-Path $iconPath)) {
    Write-Host "Error: $iconPath not found"
    exit 1
}

$original = [System.Drawing.Image]::FromFile((Get-Item $iconPath).FullName)
Write-Host "Original icon size: $($original.Width)x$($original.Height)"

foreach ($density in $densities.Keys) {
    $size = $densities[$density]
    $dir = "android/app/src/main/res/mipmap-$density"
    
    if (-not (Test-Path $dir)) {
        New-Item -Path $dir -ItemType Directory -Force | Out-Null
    }
    
    $resized = New-Object System.Drawing.Bitmap($size, $size)
    $graphics = [System.Drawing.Graphics]::FromImage($resized)
    $graphics.DrawImage($original, 0, 0, $size, $size)
    $graphics.Dispose()
    
    $outputPath = Join-Path $dir "ic_launcher.png"
    $resized.Save($outputPath)
    $resized.Dispose()
    
    Write-Host "✓ Created $density ($size`x$size): $outputPath"
}

$original.Dispose()
Write-Host "Icon resizing complete!"
