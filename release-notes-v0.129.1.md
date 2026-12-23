# English

Three core-path fixes: saved cookies now load in yt-dlp, managed FFmpeg is verified with the right flag, and downloads actually use the FFmpeg the app resolved.

## Bug fixes

- **Saved cookies were rejected by yt-dlp.** The cookie generator wrote `# Talos cookie export` as the first line, and yt-dlp refuses such a file ("does not look like a Netscape format cookies file"), which broke every probe and download after saving cookies. The export now starts with the Netscape magic header, cookie rows are built by a tested pure function (seven tab-separated fields, subdomain cookies keep their leading dot, domains are normalized to hostnames), and an old `talos_cookies.txt` with the wrong header is repaired at startup.
- **Managed FFmpeg verification used the wrong flag.** FFmpeg rejects `--version` (exit code 8); it needs `-version`. On Windows this made every engine setup re-download FFmpeg and then fail with "Managed FFmpeg failed to start". The version flag is now chosen per binary (ffmpeg and ffprobe use `-version`).
- **The resolved FFmpeg was ignored when downloading.** Availability only checked PATH, so a managed FFmpeg (or one set in Settings) was invisible: audio conversion, metadata, clips, SponsorBlock, and subtitle embedding were silently skipped. The download manager now asks the engine to resolve FFmpeg (configured path, then managed copy, then PATH), passes the result as `--ffmpeg-location`, and the embedded-subtitle and Diagnostics paths honor the configured binary too.

## Improvements

- **249 Dart tests and 15 Python tests passing**, analyzer clean and zero em/en dashes, including tests for the cookie file format and repair, the version flag choice, the FFmpeg location argument, and managed-copy preference.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.129.1-windows-x64.zip`. Linux: `Talos-v0.129.1-linux-x64.tar.gz`. macOS: `Talos-v0.129.1-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Tiga perbaikan jalur inti: cookies tersimpan kini bisa dimuat yt-dlp, FFmpeg terkelola diverifikasi dengan flag yang benar, dan unduhan benar-benar memakai FFmpeg yang diresolusikan aplikasi.

## Perbaikan bug

- **Cookies tersimpan ditolak yt-dlp.** Generator cookie menulis `# Talos cookie export` sebagai baris pertama, dan yt-dlp menolak file seperti itu ("does not look like a Netscape format cookies file"), mematahkan setiap probe dan unduhan setelah cookies disimpan. Ekspor kini diawali header magic Netscape, baris cookie dibangun fungsi murni yang teruji (tujuh kolom dipisah tab, cookie subdomain mempertahankan titik awal, domain dinormalisasi ke hostname), dan `talos_cookies.txt` lama dengan header salah diperbaiki saat startup.
- **Verifikasi FFmpeg terkelola memakai flag yang salah.** FFmpeg menolak `--version` (kode keluar 8); yang benar `-version`. Di Windows ini membuat setiap penyiapan engine mengunduh ulang FFmpeg lalu gagal dengan "Managed FFmpeg failed to start". Flag versi kini dipilih per biner (ffmpeg dan ffprobe memakai `-version`).
- **FFmpeg yang diresolusikan diabaikan saat mengunduh.** Ketersediaan hanya dicek dari PATH, sehingga FFmpeg terkelola (atau yang diatur di Pengaturan) tak terlihat: konversi audio, metadata, clip, SponsorBlock, dan penyematan subtitle diam-diam dilewati. Manager kini meminta engine meresolusikan FFmpeg (path terkonfigurasi, lalu salinan terkelola, lalu PATH), meneruskan hasilnya sebagai `--ffmpeg-location`, dan jalur subtitle tersemat serta Diagnostik juga menghormati biner yang dikonfigurasi.

## Peningkatan

- **249 test Dart dan 15 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test format dan perbaikan file cookie, pemilihan flag versi, argumen lokasi FFmpeg, dan preferensi salinan terkelola.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.129.1-windows-x64.zip`. Linux: `Talos-v0.129.1-linux-x64.tar.gz`. macOS: `Talos-v0.129.1-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
