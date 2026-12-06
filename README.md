# LAN Chat

![Platform](https://img.shields.io/badge/platform-Windows-0078D6?logo=windows&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell&logoColor=white)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

A lightweight family chat room that runs on your own LAN. One PowerShell script starts a tiny HTTP server; phones and PCs on the same Wi-Fi open a web page and chat. No accounts, no cloud, no dependencies.

## Features

- Zero dependencies - Windows PowerShell 5.1 is enough
- Phone-friendly web UI, nothing to install on the client
- Messages stored as JSON on the host PC (the last 200 are kept)
- Incremental polling: the client only asks for messages newer than the last ID it saw
- Optional Windows Firewall rule so phones can connect (`-FirewallRule`, run as Administrator)
- No admin rights required by default (`TcpListener` instead of `http.sys`/URL ACL)

## Requirements

- Windows 10/11 with Windows PowerShell 5.1
- A phone or PC on the same LAN to chat with

## Quick start

```powershell
.\Start-Chat.ps1
```

The console prints two addresses:

- `http://<lan-ip>:8762/` for phones and other devices
- `http://localhost:8762/` for the host PC

Open the LAN address on every device, pick a name (stored in the browser) and start chatting.

### Options

| Parameter | Default | Description |
| --- | --- | --- |
| `-Port` | `8762` | HTTP port to listen on |
| `-NoBrowser` | off | Do not open the browser automatically |
| `-FirewallRule` | off | Add an inbound firewall rule for the port (needs Administrator) |

Example on a different port:

```powershell
.\Start-Chat.ps1 -Port 8763
```

## API

| Method | Endpoint | Description |
| --- | --- | --- |
| `GET` | `/api/info` | LAN IP, port, hostname and version |
| `GET` | `/api/messages?after=<id>` | Messages with an ID greater than `after` |
| `POST` | `/api/messages` | Send `{ "name": "...", "text": "..." }` |
| `DELETE` | `/api/messages` | Clear the history |

## Data and privacy

The chat history lives in `data/messages.json` on the host PC. It is **runtime data**: it is ignored by git and is never committed. `data/messages.example.json` is a small demo seed kept in the repository - copy it over before the first run if you want sample messages:

```powershell
Copy-Item data\messages.example.json data\messages.json
```

Without it, the file is created empty automatically.

## Security notes

LAN Chat speaks plain HTTP and has no authentication. Anyone who can reach the port can read, post and clear messages. Use it only on a trusted home network and never expose it to the internet.

## Project structure

```
lan-chat/
  Start-Chat.ps1          # entry point: starts the server
  server/
    HttpServer.ps1        # minimal HTTP server on TcpListener
    Messages.ps1          # JSON message store
    Routes.ps1            # API and static file routing
  public/
    index.html            # chat UI
    css/style.css
    js/app.js
  data/
    messages.example.json # demo seed (runtime messages.json is ignored)
  Test-Chat.ps1           # smoke test used by CI
```

## Testing

```powershell
powershell -ExecutionPolicy Bypass -File .\Test-Chat.ps1
```

The smoke test starts the server on a free port, exercises the API and the static files, then stops it. The same script runs in CI on every push.

## License

MIT - see [LICENSE](LICENSE).
