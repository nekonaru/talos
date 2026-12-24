# English

The managed Windows FFmpeg download is now pinned to a specific build with its checksum inside the app.

## Improvements

- **FFmpeg download pinned and verified in-app.** Windows users who let Talos fetch a managed FFmpeg copy previously got a rolling "latest" build from gyan.dev, checked against a checksum file served by the same host as the binary. Talos now downloads one named build (ffmpeg 9.0.2 essentials) and verifies it against the SHA-256 compiled into the app, taken from that build's published checksum and confirmed against a full local download, so tampering at download time fails closed. FFmpeg updates arrive with Talos releases from now on, just like the yt-dlp engine pin. An existing working managed copy is untouched, and you can still install your own FFmpeg and point Settings at it.
- **268 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including a test that the FFmpeg URL names the pinned version and stays on gyan.dev over HTTPS.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.135.0-windows-x64.zip`. Linux: `Talos-v0.135.0-linux-x64.tar.gz`. macOS: `Talos-v0.135.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Unduhan FFmpeg terkelola di Windows kini di-pin ke satu build tertentu dengan checksum di dalam aplikasi.

## Peningkatan

- **Unduhan FFmpeg di-pin dan diverifikasi di dalam aplikasi.** Pengguna Windows yang membiarkan Talos mengambil salinan FFmpeg terkelola sebelumnya menerima build "terbaru" yang bergulir dari gyan.dev, diperiksa terhadap file checksum dari host yang sama dengan binary-nya. Talos kini mengunduh satu build bernama (ffmpeg 9.0.2 essentials) dan memverifikasinya terhadap SHA-256 yang ada di dalam aplikasi, diambil dari checksum terbitan build itu dan dikonfirmasi lewat unduhan lokal penuh, sehingga manipulasi saat unduhan gagal dengan aman. Update FFmpeg kini datang lewat rilis Talos, sama seperti pin engine yt-dlp. Salinan terkelola yang sudah berfungsi tidak diubah, dan kamu tetap bisa memasang FFmpeg sendiri dan menunjukkannya di Pengaturan.
- **268 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test bahwa URL FFmpeg menyebut versi yang di-pin dan tetap di gyan.dev lewat HTTPS.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.135.0-windows-x64.zip`. Linux: `Talos-v0.135.0-linux-x64.tar.gz`. macOS: `Talos-v0.135.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
