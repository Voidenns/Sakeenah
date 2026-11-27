$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$projectRoot = Split-Path -Parent $PSScriptRoot
$assetDirectory = Join-Path $projectRoot 'App\Assets.xcassets\AppIcon.appiconset'
New-Item -ItemType Directory -Path $assetDirectory -Force | Out-Null
$bitmap = [System.Drawing.Bitmap]::new(1024, 1024, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$gradient = [System.Drawing.Drawing2D.LinearGradientBrush]::new(
    [System.Drawing.Point]::new(0, 0), [System.Drawing.Point]::new(1024, 1024),
    [System.Drawing.ColorTranslator]::FromHtml('#0A3029'), [System.Drawing.ColorTranslator]::FromHtml('#296E59'))
$graphics.FillRectangle($gradient, 0, 0, 1024, 1024)
$gold = [System.Drawing.ColorTranslator]::FromHtml('#D8BD82')
$pen = [System.Drawing.Pen]::new($gold, 18)
$pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$arch = [System.Drawing.Drawing2D.GraphicsPath]::new()
$arch.AddBezier(260, 726, 260, 470, 250, 342, 512, 204)
$arch.AddBezier(512, 204, 774, 342, 764, 470, 764, 726)
$graphics.DrawPath($pen, $arch)
$book = [System.Drawing.Drawing2D.GraphicsPath]::new()
$book.AddBezier(334, 580, 392, 568, 450, 584, 512, 624)
$book.AddBezier(512, 624, 574, 584, 632, 568, 690, 580)
$book.AddLine(690, 580, 690, 731)
$book.AddBezier(690, 731, 626, 719, 570, 738, 512, 777)
$book.AddBezier(512, 777, 454, 738, 398, 719, 334, 731)
$book.CloseFigure()
$graphics.DrawPath($pen, $book)
$graphics.DrawLine($pen, 512, 624, 512, 777)
$moon = [System.Drawing.SolidBrush]::new($gold)
$graphics.FillEllipse($moon, 455, 365, 115, 115)
$cutout = [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml('#174D3E'))
$graphics.FillEllipse($cutout, 489, 345, 105, 105)
$bitmap.Save((Join-Path $assetDirectory 'AppIcon.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$cutout.Dispose(); $moon.Dispose(); $book.Dispose(); $arch.Dispose(); $pen.Dispose(); $gradient.Dispose(); $graphics.Dispose(); $bitmap.Dispose()
Write-Output 'Created opaque 1024px app icon.'
