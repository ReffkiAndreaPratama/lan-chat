# Routing HTTP LAN chat

function Get-LanIpAddress {
    try {
        $route = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
            Sort-Object RouteMetric | Select-Object -First 1
        if ($route) {
            $addr = Get-NetIPAddress -InterfaceIndex $route.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue |
                Select-Object -First 1
            if ($addr -and $addr.IPAddress) { return $addr.IPAddress }
        }
    } catch { }
    return '127.0.0.1'
}

function Get-JsonBody {
    param($Request)
    $text = Read-BodyText -Request $Request
    if (-not $text.Trim()) { return $null }
    return ($text | ConvertFrom-Json)
}

function Invoke-ChatRoute {
    param($Request, $Stream, [string]$Root, [int]$Port)

    $method = $Request.Method
    $path = $Request.Path

    try {
        if ($path -eq '/api/info') {
            Send-JsonResponse -Stream $Stream -Data @{ ip = Get-LanIpAddress; port = $Port; hostname = $env:COMPUTERNAME; version = '1.0.0' }
            return
        }

        if ($path -eq '/api/messages') {
            if ($method -eq 'GET') {
                $after = 0
                if ($Request.Query.ContainsKey('after')) { [void][int]::TryParse([string]$Request.Query['after'], [ref]$after) }
                Send-JsonResponse -Stream $Stream -Data @{ ok = $true; messages = @(Get-ChatMessages -After $after) }
                return
            }
            if ($method -eq 'POST') {
                $payload = Get-JsonBody -Request $Request
                try {
                    $msg = Add-ChatMessage -Name ([string]$payload.name) -Text ([string]$payload.text)
                    Send-JsonResponse -Stream $Stream -Data @{ ok = $true; message = $msg }
                } catch {
                    Send-JsonResponse -Stream $Stream -StatusCode 400 -Data @{ ok = $false; message = $_.Exception.Message }
                }
                return
            }
            if ($method -eq 'DELETE') {
                Clear-ChatMessages
                Send-JsonResponse -Stream $Stream -Data @{ ok = $true }
                return
            }
            Send-JsonResponse -Stream $Stream -StatusCode 405 -Data @{ ok = $false; message = 'Method tidak didukung' }
            return
        }

        # ---------- static ----------
        if ($path -eq '/') { $path = '/index.html' }
        if ($path -match '\.\.') {
            Send-JsonResponse -Stream $Stream -StatusCode 400 -Data @{ ok = $false; message = 'Path tidak valid' }
            return
        }
        $relative = $path.TrimStart('/') -replace '/', [System.IO.Path]::DirectorySeparatorChar
        $full = Join-Path (Join-Path $Root 'public') $relative
        if (Test-Path -LiteralPath $full -PathType Leaf) {
            $ext = [System.IO.Path]::GetExtension($full).ToLowerInvariant()
            $mime = 'application/octet-stream'
            if ($script:MimeTypes.ContainsKey($ext)) { $mime = $script:MimeTypes[$ext] }
            $bytes = [System.IO.File]::ReadAllBytes($full)
            Send-HttpResponse -Stream $Stream -StatusCode 200 -ContentType $mime -Body $bytes
            return
        }

        Send-HttpResponse -Stream $Stream -StatusCode 404 -ContentType 'text/plain; charset=utf-8' -Body ([System.Text.Encoding]::UTF8.GetBytes('Not found'))
    } catch {
        try { Send-JsonResponse -Stream $Stream -StatusCode 500 -Data @{ ok = $false; message = $_.Exception.Message } } catch { }
    }
}
