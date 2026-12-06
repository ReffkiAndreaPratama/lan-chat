# LAN Chat Rumah

Chat sederhana antar semua perangkat di Wi-Fi rumah (HP, laptop, tablet) - tanpa internet,
tanpa akun. Server kecil di PC menyimpan pesan; semua orang membuka halaman yang sama.

## Jalankan

```powershell
.\Start-Chat.bat
# atau: powershell -ExecutionPolicy Bypass -File .\Start-Chat.ps1
```

Buka `http://IP-PC:8762/` dari semua perangkat. Nama disimpan di perangkat masing-masing.

## Fitur

- Pesan realtime-ish (polling 1,5 detik), bubble sendiri di kanan
- Nama per pengguna, tombol hapus semua pesan
- Maksimal 200 pesan terakhir tersimpan (`data/messages.json`)

## API

| Endpoint | Method | Keterangan |
| --- | --- | --- |
| `/api/messages?after=<id>` | GET | pesan baru setelah id |
| `/api/messages` | POST | `{name, text}` |
| `/api/messages` | DELETE | hapus semua |

Contoh kirim pesan dari ESP32/script:
`Invoke-RestMethod http://IP-PC:8762/api/messages -Method Post -Body '{"name":"ESP","text":"halo"}' -ContentType application/json`

## Sudah diuji

API: kirim 2 pesan (Ayah/Ibu), filter `after=1` mengembalikan 1, teks kosong ditolak 400.
UI di browser: pesan orang lain di kiri, pesan sendiri (`mine`) di kanan, poll berjalan,
kirim dari UI muncul.
