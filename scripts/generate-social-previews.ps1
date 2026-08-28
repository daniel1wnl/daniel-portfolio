param(
    [string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot)
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Drawing

$sourceImagePath = Join-Path $RepositoryRoot 'public\images\portland-hero.jpg'
$logoPath = Join-Path $RepositoryRoot 'public\brand\dgt-logo.png'
$outputDirectory = Join-Path $RepositoryRoot 'public\images'
$canvasWidth = 1200
$canvasHeight = 630
$ferrariRed = [System.Drawing.ColorTranslator]::FromHtml('#FF2800')

function Save-Jpeg {
    param(
        [System.Drawing.Bitmap]$Bitmap,
        [string]$Path,
        [long]$Quality = 90
    )

    $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() |
        Where-Object MimeType -eq 'image/jpeg' |
        Select-Object -First 1
    $parameters = [System.Drawing.Imaging.EncoderParameters]::new(1)
    $parameters.Param[0] = [System.Drawing.Imaging.EncoderParameter]::new(
        [System.Drawing.Imaging.Encoder]::Quality,
        $Quality
    )

    try {
        $Bitmap.Save($Path, $codec, $parameters)
    }
    finally {
        $parameters.Dispose()
    }
}

function New-SocialPreview {
    param(
        [string]$OutputName,
        [string]$Role,
        [string[]]$DescriptionLines
    )

    $canvas = [System.Drawing.Bitmap]::new($canvasWidth, $canvasHeight)
    $canvas.SetResolution(96, 96)
    $graphics = [System.Drawing.Graphics]::FromImage($canvas)
    $background = [System.Drawing.Image]::FromFile($sourceImagePath)
    $logo = [System.Drawing.Image]::FromFile($logoPath)

    $nameFont = [System.Drawing.Font]::new('Segoe UI Semibold', 34, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Point)
    $roleFont = [System.Drawing.Font]::new('Consolas', 15, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Point)
    $descriptionFont = [System.Drawing.Font]::new('Segoe UI', 24, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Point)
    $domainFont = [System.Drawing.Font]::new('Consolas', 14, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Point)

    try {
        $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

        $targetRatio = $canvasWidth / $canvasHeight
        $cropWidth = $background.Width
        $cropHeight = [int]($cropWidth / $targetRatio)
        $cropX = 0
        $cropY = [int](($background.Height - $cropHeight) * 0.38)

        $destination = [System.Drawing.Rectangle]::new(0, 0, $canvasWidth, $canvasHeight)
        $source = [System.Drawing.Rectangle]::new($cropX, $cropY, $cropWidth, $cropHeight)
        $graphics.DrawImage($background, $destination, $source, [System.Drawing.GraphicsUnit]::Pixel)

        $overallTint = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(58, 0, 0, 0))
        $gradient = [System.Drawing.Drawing2D.LinearGradientBrush]::new(
            [System.Drawing.Point]::new(0, 0),
            [System.Drawing.Point]::new($canvasWidth, 0),
            [System.Drawing.Color]::FromArgb(236, 8, 8, 8),
            [System.Drawing.Color]::FromArgb(92, 8, 8, 8)
        )
        $graphics.FillRectangle($overallTint, $destination)
        $graphics.FillRectangle($gradient, $destination)
        $overallTint.Dispose()
        $gradient.Dispose()

        $redAccentBrush = [System.Drawing.SolidBrush]::new($ferrariRed)
        $graphics.FillRectangle($redAccentBrush, 70, 62, 7, 506)
        $redAccentBrush.Dispose()

        $logoColorMatrix = [System.Drawing.Imaging.ColorMatrix]::new()
        $logoColorMatrix.Matrix00 = 0
        $logoColorMatrix.Matrix11 = 0
        $logoColorMatrix.Matrix22 = 0
        $logoColorMatrix.Matrix40 = 1
        $logoColorMatrix.Matrix41 = 1
        $logoColorMatrix.Matrix42 = 1
        $logoAttributes = [System.Drawing.Imaging.ImageAttributes]::new()
        $logoAttributes.SetColorMatrix($logoColorMatrix)
        $logoDestination = [System.Drawing.Rectangle]::new(104, 70, 250, 55)
        $graphics.DrawImage($logo, $logoDestination, 0, 0, $logo.Width, $logo.Height, [System.Drawing.GraphicsUnit]::Pixel, $logoAttributes)
        $logoAttributes.Dispose()

        $whiteBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::White)
        $mutedBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(220, 228, 228, 231))
        $redBrush = [System.Drawing.SolidBrush]::new($ferrariRed)

        $graphics.DrawString('Daniel Gregorio-Torres', $nameFont, $whiteBrush, 102, 174)
        $graphics.DrawString($Role.ToUpperInvariant(), $roleFont, $redBrush, 106, 239)

        $descriptionY = 314
        foreach ($line in $DescriptionLines) {
            $graphics.DrawString($line, $descriptionFont, $whiteBrush, 102, $descriptionY)
            $descriptionY += 47
        }

        $graphics.DrawString('DANIEL.GREGORIOTORRES.COM', $domainFont, $mutedBrush, 106, 529)

        $whiteBrush.Dispose()
        $mutedBrush.Dispose()
        $redBrush.Dispose()

        $outputPath = Join-Path $outputDirectory $OutputName
        Save-Jpeg -Bitmap $canvas -Path $outputPath -Quality 90
        Write-Output $outputPath
    }
    finally {
        $nameFont.Dispose()
        $roleFont.Dispose()
        $descriptionFont.Dispose()
        $domainFont.Dispose()
        $logo.Dispose()
        $background.Dispose()
        $graphics.Dispose()
        $canvas.Dispose()
    }
}

$englishPreview = @{
    OutputName = 'social-preview-en.jpg'
    Role = 'IT Support Specialist & Systems Developer'
    DescriptionLines = @(
        'IT Support meets Systems Development —',
        'practical internal tools, automations,',
        'and web apps built to last.'
    )
}
New-SocialPreview @englishPreview

$spanishPreview = @{
    OutputName = 'social-preview-es.jpg'
    Role = 'Especialista en soporte de TI y desarrollador de sistemas'
    DescriptionLines = @(
        'Soporte de TI y desarrollo de sistemas —',
        'herramientas internas, automatizaciones y',
        'aplicaciones web prácticas, creadas para durar.'
    )
}
New-SocialPreview @spanishPreview
