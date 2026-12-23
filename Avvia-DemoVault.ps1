$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot 'web'
$types = @{
    'index.html' = 'text/html; charset=utf-8'
    'style.css' = 'text/css; charset=utf-8'
    'app.js' = 'text/javascript; charset=utf-8'
    'sw.js' = 'text/javascript; charset=utf-8'
    'manifest.json' = 'application/manifest+json'
    'icon.png' = 'image/png'
}
$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, 8765)
$listener.Start()
Write-Host 'Demo Vault - apri Safari sullo stesso Wi-Fi:'
[System.Net.Dns]::GetHostAddresses([System.Net.Dns]::GetHostName()) |
    Where-Object { $_.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork -and $_.ToString() -notlike '127.*' -and $_.ToString() -notlike '169.254.*' } |
    ForEach-Object { Write-Host ("  http://{0}:8765/" -f $_.ToString()) }
Write-Host 'Premi Ctrl+C per chiudere. Consenti accesso solo alla rete privata se richiesto.'
try {
    while ($true) {
        $client = $listener.AcceptTcpClient()
        try {
            $client.ReceiveTimeout = 2000
            $stream = $client.GetStream()
            $reader = [System.IO.StreamReader]::new($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
            $line = $reader.ReadLine()
            if (-not $line) { continue }
            do { $headerLine = $reader.ReadLine() } while ($null -ne $headerLine -and $headerLine.Length -gt 0)
            $parts = $line.Split(' ')
            $name = ($parts[1].Split('?')[0]).TrimStart('/')
            if (-not $name) { $name = 'index.html' }
            if ($parts[0] -eq 'GET' -and $types.ContainsKey($name)) {
                $bytes = [System.IO.File]::ReadAllBytes((Join-Path $root $name))
                $status = '200 OK'
                $type = $types[$name]
            } else {
                $bytes = [System.Text.Encoding]::UTF8.GetBytes('Not found')
                $status = '404 Not Found'
                $type = 'text/plain'
            }
            $head = "HTTP/1.1 $status`r`nContent-Type: $type`r`nContent-Length: $($bytes.Length)`r`nConnection: close`r`n`r`n"
            $headBytes = [System.Text.Encoding]::ASCII.GetBytes($head)
            $stream.Write($headBytes, 0, $headBytes.Length)
            $stream.Write($bytes, 0, $bytes.Length)
        } catch { } finally { $client.Close() }
    }
} finally { $listener.Stop() }
