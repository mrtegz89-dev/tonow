Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
$dir = Join-Path $root "icons"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
function New-Icon([int]$size, [string]$name, [double]$pad) {
  $bmp = New-Object System.Drawing.Bitmap $size, $size
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.TextRenderingHint = 'AntiAliasGridFit'
  $g.Clear([System.Drawing.ColorTranslator]::FromHtml('#171d26'))
  $inner = $size * (1 - 2 * $pad)
  $off = $size * $pad
  $r = [int]($inner * 0.22)
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = $r * 2
  $path.AddArc($off, $off, $d, $d, 180, 90)
  $path.AddArc($off + $inner - $d, $off, $d, $d, 270, 90)
  $path.AddArc($off + $inner - $d, $off + $inner - $d, $d, $d, 0, 90)
  $path.AddArc($off, $off + $inner - $d, $d, $d, 90, 90)
  $path.CloseFigure()
  $g.FillPath((New-Object System.Drawing.SolidBrush ([System.Drawing.ColorTranslator]::FromHtml('#4aa3ff'))), $path)
  $font = New-Object System.Drawing.Font 'Segoe UI', ([single]($inner * 0.36)), ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
  $sf = New-Object System.Drawing.StringFormat
  $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
  $rect = New-Object System.Drawing.RectangleF $off, $off, $inner, $inner
  $g.DrawString('TN', $font, (New-Object System.Drawing.SolidBrush ([System.Drawing.ColorTranslator]::FromHtml('#04121f'))), $rect, $sf)
  $out = Join-Path $dir $name
  $bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
  Write-Output ("wrote " + $out)
}
New-Icon 192 'icon-192.png' 0.08
New-Icon 512 'icon-512.png' 0.08
New-Icon 180 'icon-180.png' 0.08
New-Icon 512 'icon-maskable-512.png' 0.22
