# Changelog

All notable changes to LAN Chat are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project uses [Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-06

### Added

- Zero-dependency HTTP server in PowerShell (`TcpListener`, no admin rights needed).
- Phone-friendly chat UI with name storage, polling and a clear-history button.
- JSON message store capped at the last 200 messages.
- Optional Windows Firewall rule setup (`-FirewallRule`).
- Smoke test `Test-Chat.ps1` and GitHub Actions CI workflow.
