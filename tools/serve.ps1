param([int]$Port = 8080)
# Minimal static file server on a plain TCP socket (no admin rights needed).
$root = Split-Path -Parent $PSScriptRoot
$types = @{ '.html'='text/html; charset=utf-8'; '.js'='text/javascript'; '.json'='application/json'; '.svg'='image/svg+xml'; '.png'='image/png'; '.css'='text/css' }
$srv = New-Object System.Net.Sockets.TcpListener ([System.Net.IPAddress]::Loopback), $Port
$srv.Start()
Write-Output "serving $root on http://127.0.0.1:$Port/"
$enc = [System.Text.Encoding]::ASCII
while ($true) {
  $cl = $srv.AcceptTcpClient()
  try {
    $cl.ReceiveTimeout = 3000
    $s = $cl.GetStream()
    $buf = New-Object byte[] 8192
    $n = $s.Read($buf, 0, $buf.Length)
    if ($n -gt 0) {
      $line = ($enc.GetString($buf, 0, $n) -split "`r?`n")[0]
      $parts = $line -split ' '
      $path = if ($parts.Length -ge 2) { $parts[1] } else { '/' }
      $path = ($path -split '\?')[0]
      $rel = [Uri]::UnescapeDataString($path.TrimStart('/'))
      if ($rel -eq '') { $rel = 'index.html' }
      $f = [System.IO.Path]::GetFullPath((Join-Path $root $rel))
      if ($f.StartsWith($root) -and (Test-Path $f -PathType Leaf)) {
        $b = [System.IO.File]::ReadAllBytes($f)
        $ct = $types[[System.IO.Path]::GetExtension($f).ToLower()]
        if (-not $ct) { $ct = 'application/octet-stream' }
        $h = "HTTP/1.1 200 OK`r`nContent-Type: $ct`r`nContent-Length: $($b.Length)`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
        $hb = $enc.GetBytes($h)
        $s.Write($hb, 0, $hb.Length)
        $s.Write($b, 0, $b.Length)
      } else {
        $hb = $enc.GetBytes("HTTP/1.1 404 Not Found`r`nContent-Length: 0`r`nConnection: close`r`n`r`n")
        $s.Write($hb, 0, $hb.Length)
      }
    }
  } catch { } finally { $cl.Close() }
}
