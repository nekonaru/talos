# English

Hardening from the v0.117.0 audit, plus honest iOS documentation.

## Improvements

- **Single-instance endpoint file is atomic and private.** The file that carries the loopback port and secret token is now written through the same atomic, owner-restricted writer used for settings and cookies, and token comparison is constant-time instead of short-circuiting on the first mismatch.
- **Managed binary downloads are size-capped.** yt-dlp and FFmpeg downloads abort at 512 MB, both from an announced content length and mid-stream, so a hostile or broken response cannot fill the disk.
- **Imported files no longer collide.** Copies brought in from the system picker get a unique name per import, and leftovers older than a week are cleaned at startup.
- **CI secrets reach scripts through env.** Keystore values are no longer interpolated into shell text.
- **macOS release entitlement.** The release build now declares network.server like the debug profile, so warm-start forwarding is not silently blocked by the sandbox.
- **iOS is documented honestly.** The platform badge no longer lists iOS, and the About line, README.id.md, and AGENTS.md say that iOS builds but has no download engine yet.
- **232 tests passing**, analyzer clean and zero em/en dashes, including tests for constant-time comparison and the size guard.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.118.0-windows-x64.zip`. Linux: `Talos-v0.118.0-linux-x64.tar.gz`. macOS: `Talos-v0.118.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Hardening dari audit v0.117.0, plus dokumentasi iOS yang jujur.

## Peningkatan

- **File endpoint single-instance atomik dan privat.** File yang membawa port loopback dan token rahasia kini ditulis lewat penulis atomik berbatas pemilik yang sama dengan pengaturan dan cookies, dan perbandingan token konstan-waktu alih-alih berhenti di ketidakcocokan pertama.
- **Unduhan biner terkelola dibatasi ukurannya.** Unduhan yt-dlp dan FFmpeg dibatalkan di 512 MB, baik dari panjang konten yang diumumkan maupun di tengah stream, sehingga respons jahat atau rusak tidak bisa memenuhi disk.
- **File impor tidak lagi bertabrakan.** Salinan dari pemilih sistem mendapat nama unik per impor, dan sisa yang lebih tua dari seminggu dibersihkan saat startup.
- **Secret CI sampai ke skrip lewat env.** Nilai keystore tidak lagi diinterpolasi ke teks shell.
- **Entitlement rilis macOS.** Build rilis kini mendeklarasikan network.server seperti profil debug, sehingga forwarding warm-start tidak terblokir diam-diam oleh sandbox.
- **iOS didokumentasikan dengan jujur.** Badge platform tidak lagi mencantumkan iOS, dan baris Tentang, README.id.md, serta AGENTS.md menyebut bahwa iOS bisa dibangun tetapi belum punya mesin unduh.
- **232 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test untuk perbandingan konstan-waktu dan batas ukuran.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.118.0-windows-x64.zip`. Linux: `Talos-v0.118.0-linux-x64.tar.gz`. macOS: `Talos-v0.118.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
