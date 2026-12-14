Add-Type -AssemblyName System.Drawing

$items = 1..17
foreach ($i in $items) {
    $isScreen = ($i -ge 6 -and $i -le 15)
    $w = if ($isScreen) { 600 } else { 900 }
    $h = if ($isScreen) { 800 } else { 500 }
    
    $bmp = New-Object System.Drawing.Bitmap($w, $h)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::FromArgb(245, 248, 252))

    $borderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(180, 205, 230), 4)
    $g.DrawRectangle($borderPen, 10, 10, $w - 20, $h - 20)

    $headerBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(40, 80, 140))
    $subBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(90, 110, 130))
    $badgeBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(220, 235, 250))
    $badgeTextBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(30, 70, 120))

    $badgeFont = New-Object System.Drawing.Font('Arial', 14, [System.Drawing.FontStyle]::Bold)
    $titleFont = New-Object System.Drawing.Font('Arial', 16, [System.Drawing.FontStyle]::Bold)
    $subFont = New-Object System.Drawing.Font('Arial', 11, [System.Drawing.FontStyle]::Italic)

    $badgeStr = "$i.png (Placeholder)"
    $g.FillRectangle($badgeBrush, [int]($w/2 - 130), [int]($h/2 - 70), 260, 40)
    $g.DrawRectangle($borderPen, [int]($w/2 - 130), [int]($h/2 - 70), 260, 40)

    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = [System.Drawing.StringAlignment]::Center
    $sf.LineAlignment = [System.Drawing.StringAlignment]::Center

    $g.DrawString($badgeStr, $badgeFont, $badgeTextBrush, [float]($w/2), [float]($h/2 - 50), $sf)
    $g.DrawString("Khet-Khamar Project Report Asset", $titleFont, $headerBrush, [float]($w/2), [float]($h/2 + 5), $sf)
    $g.DrawString("Upload or replace this image with your actual asset.", $subFont, $subBrush, [float]($w/2), [float]($h/2 + 45), $sf)

    $fileName = "$i.png"
    $bmp.Save($fileName, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
    Write-Host "Generated: $fileName"
}

