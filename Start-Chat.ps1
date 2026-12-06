param(
    [int]$Port = 8762,
    [switch]$NoBrowser,
    [switch]$FirewallRule
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path

. (Join-Path $Root 'server\HttpServer.ps1')
. (Join-Path $Root 'server\Messages.ps1')
. (Join-Path $Root 'server\Routes.ps1')

Initialize-ChatStore -DataDir (Join-Path $Root 'data')

if ($FirewallRule) {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if ($isAdmin) {
        netsh advfirewall firewall delete rule name="LAN Chat" | Out-Null
        netsh advfirewall firewall add rule name="LAN Chat" dir=in action=allow protocol=TCP localport=$Port | Out-Null
        Write-Host "Aturan firewall ditambahkan untuk port $Port." -ForegroundColor Green
    } else {
        Write-Warning 'Butuh Administrator untuk menambah aturan firewall.'
    }
}

$ip = Get-LanIpAddress
Write-Host ''
Write-Host '  LAN Chat' -ForegroundColor Cyan
Write-Host '  --------' -ForegroundColor Cyan
Write-Host "  HP : http://${ip}:$Port/" -ForegroundColor Yellow
Write-Host "  PC : http://localhost:$Port/" -ForegroundColor Yellow
Write-Host ''
Write-Host '  Tekan Ctrl+C untuk berhenti.' -ForegroundColor DarkGray
Write-Host ''

if (-not $NoBrowser) { Start-Process "http://localhost:$Port/" }

try {
    Start-LanChatServer -Port $Port -Handler {
        param($req, $stream)
        Invoke-ChatRoute -Request $req -Stream $stream -Root $Root -Port $Port
    }
} catch [System.Net.Sockets.SocketException] {
    Write-Host "Tidak bisa memakai port $Port. Coba: .\Start-Chat.ps1 -Port 8763" -ForegroundColor Red
} finally {
    Write-Host 'Server berhenti.' -ForegroundColor DarkGray
}
