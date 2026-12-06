# LAN Chat self-test
# Usage: powershell -ExecutionPolicy Bypass -File .\Test-Chat.ps1

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$script:Pass = 0
$script:Fail = 0
$script:ServerFiles = @()

function Test-Item {
    param([string]$Name, [scriptblock]$Body)
    try {
        & $Body
        Write-Host "  PASS  $Name" -ForegroundColor Green
        $script:Pass++
    } catch {
        Write-Host "  FAIL  $Name" -ForegroundColor Red
        Write-Host "        $($_.Exception.Message)" -ForegroundColor DarkRed
        $script:Fail++
    }
}

function Get-FreePort {
    $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    try { return ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port } finally { $listener.Stop() }
}

function Start-TestServer {
    param([int]$Port)
    $launcher = Join-Path $Root 'Start-Chat.ps1'
    $argLine = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -Port {1} -NoBrowser' -f $launcher, $Port
    $outFile = Join-Path $env:TEMP ('lanchat_selftest_' + [guid]::NewGuid().ToString('N') + '.out')
    $errFile = $outFile -replace '\.out$', '.err'
    $script:ServerFiles += $outFile, $errFile
    $proc = Start-Process powershell -ArgumentList $argLine -PassThru -WindowStyle Hidden -RedirectStandardOutput $outFile -RedirectStandardError $errFile
    return @{ Proc = $proc; Out = $outFile; Err = $errFile }
}

function Wait-TestServer {
    param([int]$Port, $Server)
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 500
        if ($Server.Proc.HasExited) { throw "Test server exited too early (exit code $($Server.Proc.ExitCode))" }
        $client = [System.Net.Sockets.TcpClient]::new()
        try {
            $async = $client.ConnectAsync('127.0.0.1', $Port)
            if ($async.Wait(1000) -and $client.Connected) { return }
        } catch { } finally { $client.Dispose() }
    }
    $diag = ''
    if (Test-Path $Server.Out) { $diag += "`n" + (Get-Content $Server.Out -Raw) }
    if (Test-Path $Server.Err) { $diag += "`n" + (Get-Content $Server.Err -Raw) }
    throw "Server not ready on port $Port$diag"
}

function Stop-TestServer {
    param($Server)
    if ($Server -and $Server.Proc -and -not $Server.Proc.HasExited) {
        Stop-Process -Id $Server.Proc.Id -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 300
    }
}

Write-Host ''
Write-Host '  LAN Chat - Self Test' -ForegroundColor Cyan
Write-Host '  --------------------' -ForegroundColor Cyan
Write-Host ''

$Port = Get-FreePort
$Base = "http://127.0.0.1:$Port"
$server = $null
$script:LastId = 0
$dataFile = Join-Path $Root 'data\messages.json'
$hadData = Test-Path -LiteralPath $dataFile
$backup = $null
if ($hadData) { $backup = Get-Content -LiteralPath $dataFile -Raw -Encoding UTF8 }

try {
    $server = Start-TestServer -Port $Port
    Wait-TestServer -Port $Port -Server $server

    Test-Item 'info endpoint responds' {
        $info = Invoke-RestMethod "$Base/api/info"
        if (-not $info.port) { throw 'missing port field' }
        if ([int]$info.port -ne $Port) { throw "unexpected port $($info.port)" }
        if (-not $info.ip) { throw 'missing ip field' }
        if (-not $info.hostname) { throw 'missing hostname field' }
    }

    Test-Item 'UI and static assets are served' {
        $html = (Invoke-WebRequest "$Base/" -UseBasicParsing).Content
        if ($html -notmatch 'LAN Chat') { throw 'index.html invalid' }
        $css = (Invoke-WebRequest "$Base/css/style.css" -UseBasicParsing).Content
        if ($css -notmatch '\.msg') { throw 'style.css invalid' }
        $js = (Invoke-WebRequest "$Base/js/app.js" -UseBasicParsing).Content
        if ($js -notmatch 'api/messages') { throw 'app.js invalid' }
    }

    Test-Item 'message list is readable' {
        $r = Invoke-RestMethod "$Base/api/messages"
        if (-not $r.ok) { throw 'ok is false' }
        if ($null -eq $r.messages) { throw 'messages field missing' }
    }

    Test-Item 'post a message and read it back' {
        $r = Invoke-RestMethod "$Base/api/messages" -Method Post -Body (@{ name = 'Tes'; text = 'Halo dari smoke test' } | ConvertTo-Json) -ContentType 'application/json'
        if (-not $r.ok) { throw 'post failed' }
        $id = [int]$r.message.id
        if ($id -le 0) { throw 'invalid message id' }
        $script:LastId = $id
        $all = Invoke-RestMethod "$Base/api/messages?after=0"
        $found = @($all.messages | Where-Object { [int]$_.id -eq $id })
        if ($found.Count -ne 1) { throw 'posted message not found in list' }
        if ($found[0].text -ne 'Halo dari smoke test') { throw 'message text mismatch' }
        if ($found[0].name -ne 'Tes') { throw 'message name mismatch' }
    }

    Test-Item 'incremental polling with after' {
        $r = Invoke-RestMethod "$Base/api/messages?after=$script:LastId"
        $old = @($r.messages | Where-Object { [int]$_.id -le $script:LastId })
        if ($old.Count -gt 0) { throw 'after filter returned old messages' }
    }

    Test-Item 'empty message is rejected (400)' {
        try {
            Invoke-RestMethod "$Base/api/messages" -Method Post -Body (@{ name = 'Tes'; text = '   ' } | ConvertTo-Json) -ContentType 'application/json' | Out-Null
            throw 'empty message should have been rejected'
        } catch {
            $resp = $_.Exception.Response
            if ($resp -and [int]$resp.StatusCode -eq 400) { return }
            throw
        }
    }

    Test-Item 'clear all messages' {
        $r = Invoke-RestMethod "$Base/api/messages" -Method Delete
        if (-not $r.ok) { throw 'delete failed' }
        $all = Invoke-RestMethod "$Base/api/messages"
        if (@($all.messages).Count -ne 0) { throw 'messages were not cleared' }
    }

    Test-Item '404 for a missing file' {
        try {
            Invoke-WebRequest "$Base/tidak-ada.xyz" -UseBasicParsing | Out-Null
            throw 'missing file should return 404'
        } catch {
            $resp = $_.Exception.Response
            if ($resp -and [int]$resp.StatusCode -eq 404) { return }
            throw
        }
    }
} finally {
    Stop-TestServer $server
    if ($hadData) {
        [System.IO.File]::WriteAllText($dataFile, $backup, (New-Object System.Text.UTF8Encoding($false)))
    } elseif (Test-Path -LiteralPath $dataFile) {
        Remove-Item -LiteralPath $dataFile -Force -ErrorAction SilentlyContinue
    }
    foreach ($f in $script:ServerFiles) { Remove-Item $f -Force -ErrorAction SilentlyContinue }
    Write-Host ''
    Write-Host "  Result: $script:Pass passed, $script:Fail failed" -ForegroundColor $(if ($script:Fail -eq 0) { 'Green' } else { 'Red' })
    Write-Host ''
}

if ($script:Fail -gt 0) { exit 1 }
