# LAN Chat

![Platform](https://img.shields.io/badge/platform-Windows-0078D6?logo=windows&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell&logoColor=white)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

Ruang chat keluarga ringan yang berjalan di jaringan lokal (LAN) kamu sendiri. Satu skrip PowerShell menyalakan server HTTP kecil; HP dan PC di Wi-Fi yang sama membuka halaman web lalu chat. Tanpa akun, tanpa cloud, tanpa dependensi.

## Fitur

- Tanpa dependensi - cukup Windows PowerShell 5.1
- UI web ramah HP, tidak perlu memasang aplikasi di klien
- Pesan disimpan sebagai JSON di PC host (200 pesan terakhir dipertahankan)
- Polling bertahap: klien hanya meminta pesan yang lebih baru dari ID terakhir
- Aturan Windows Firewall opsional agar HP bisa terhubung (`-FirewallRule`, jalankan sebagai Administrator)
- Secara default tidak butuh hak admin (`TcpListener`, bukan `http.sys`/URL ACL)

## Kebutuhan

- Windows 10/11 dengan Windows PowerShell 5.1
- HP atau PC di LAN yang sama untuk ikut chat

## Mulai cepat

```powershell
.\Start-Chat.ps1
```

Konsol menampilkan dua alamat:

- `http://<ip-lan>:8762/` untuk HP dan perangkat lain
- `http://localhost:8762/` untuk PC host

Buka alamat LAN di setiap perangkat, pilih nama (disimpan di browser), lalu mulai chat.

### Opsi

| Parameter | Default | Keterangan |
| --- | --- | --- |
| `-Port` | `8762` | Port HTTP yang dipakai |
| `-NoBrowser` | mati | Jangan buka browser otomatis |
| `-FirewallRule` | mati | Tambahkan aturan firewall masuk untuk port ini (butuh Administrator) |

Contoh dengan port lain:

```powershell
.\Start-Chat.ps1 -Port 8763
```

## API

| Metode | Endpoint | Keterangan |
| --- | --- | --- |
| `GET` | `/api/info` | IP LAN, port, hostname, dan versi |
| `GET` | `/api/messages?after=<id>` | Pesan dengan ID lebih besar dari `after` |
| `POST` | `/api/messages` | Kirim `{ "name": "...", "text": "..." }` |
| `DELETE` | `/api/messages` | Hapus seluruh riwayat |

## Data dan privasi

Riwayat chat tersimpan di `data/messages.json` pada PC host. Itu **data runtime**: diabaikan git dan tidak pernah ikut di-commit. `data/messages.example.json` adalah contoh isi kecil yang disimpan di repositori - salin dulu sebelum menjalankan pertama kali jika ingin pesan contoh:

```powershell
Copy-Item data\messages.example.json data\messages.json
```

Tanpa itu, file dibuat kosong secara otomatis.

## Catatan keamanan

LAN Chat memakai HTTP biasa tanpa autentikasi. Siapa pun yang bisa menjangkau port-nya dapat membaca, mengirim, dan menghapus pesan. Gunakan hanya di jaringan rumah yang tepercaya dan jangan pernah membukanya ke internet.

## Struktur proyek

```
lan-chat/
  Start-Chat.ps1          # titik masuk: menyalakan server
  server/
    HttpServer.ps1        # server HTTP minimal di atas TcpListener
    Messages.ps1          # penyimpanan pesan JSON
    Routes.ps1            # routing API dan file statis
  public/
    index.html            # UI chat
    css/style.css
    js/app.js
  data/
    messages.example.json # contoh isi (messages.json runtime diabaikan)
  Test-Chat.ps1           # smoke test yang dipakai CI
```

## Pengujian

```powershell
powershell -ExecutionPolicy Bypass -File .\Test-Chat.ps1
```

Smoke test menyalakan server di port bebas, menguji API dan file statis, lalu mematikannya. Skrip yang sama berjalan di CI pada setiap push.

## Lisensi

MIT - lihat [LICENSE](LICENSE).
