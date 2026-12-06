# Pesan chat keluarga (disimpan di data/messages.json)

$script:ChatPath = $null
$script:ChatMax = 200

function Initialize-ChatStore {
    param([string]$DataDir)
    if (-not (Test-Path -LiteralPath $DataDir)) { New-Item -ItemType Directory -Path $DataDir -Force | Out-Null }
    $script:ChatPath = Join-Path $DataDir 'messages.json'
    if (-not (Test-Path -LiteralPath $script:ChatPath)) {
        [System.IO.File]::WriteAllText($script:ChatPath, '{"nextId":1,"messages":[]}', (New-Object System.Text.UTF8Encoding($false)))
    }
}

function Get-ChatData {
    try {
        return (Get-Content -LiteralPath $script:ChatPath -Raw -Encoding UTF8 | ConvertFrom-Json)
    } catch {
        return [pscustomobject]@{ nextId = 1; messages = @() }
    }
}

function Save-ChatData {
    param($Data)
    $json = $Data | ConvertTo-Json -Depth 8
    [System.IO.File]::WriteAllText($script:ChatPath, $json, (New-Object System.Text.UTF8Encoding($false)))
}

function Get-ChatMessages {
    param([int]$After = 0)
    $data = Get-ChatData
    return @($data.messages | Where-Object { $_ -and [int]$_.id -gt $After } | Sort-Object { [int]$_.id })
}

function Add-ChatMessage {
    param([string]$Name, [string]$Text)
    if (-not $Text.Trim()) { throw 'Pesan kosong' }
    if (-not $Name.Trim()) { $Name = 'Anonim' }
    $data = Get-ChatData
    $id = 1
    if ($data.nextId) { $id = [int]$data.nextId }
    $msg = [pscustomobject]@{
        id   = $id
        name = $Name.Trim()
        text = $Text.Trim()
        time = (Get-Date).ToString('HH:mm')
    }
    $list = @($data.messages) + $msg
    if ($list.Count -gt $script:ChatMax) { $list = $list[($list.Count - $script:ChatMax)..($list.Count - 1)] }
    $newData = [pscustomobject]@{ nextId = $id + 1; messages = $list }
    Save-ChatData -Data $newData
    return $msg
}

function Clear-ChatMessages {
    $data = Get-ChatData
    $next = 1
    if ($data.nextId) { $next = [int]$data.nextId }
    Save-ChatData -Data ([pscustomobject]@{ nextId = $next; messages = @() })
}
