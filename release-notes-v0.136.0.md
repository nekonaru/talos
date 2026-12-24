# English

On desktop, your proxy password and custom header tokens no longer appear in the yt-dlp process command line.

## Improvements

- **Secrets travel by config file on desktop.** The proxy URL (which can contain a password) and custom headers (which can carry tokens) were previously passed as command-line arguments to the yt-dlp process, where any other local process on Windows, macOS, or Linux can read them from the process list. Desktop probe and download runs now write those values to a short-lived file in the app's private folder, pass it with --config-locations, and delete the file when the run ends, so the secrets never enter the command line. This was verified against the pinned yt-dlp binary: a config pointing at a dead proxy produced the matching proxy connection error. Android runs the engine in-process, so its command line never exposed these values and is unchanged. No behavior changes otherwise: the same proxy and headers are used, just through the file.
- **271 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including tests that secrets leave argv entirely when the config path is used, and that the config content is quoted so a crafted value cannot inject extra options.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.136.0-windows-x64.zip`. Linux: `Talos-v0.136.0-linux-x64.tar.gz`. macOS: `Talos-v0.136.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Di desktop, password proxy dan token header kustom kini tidak lagi muncul di command line proses yt-dlp.

## Peningkatan

- **Rahasia dikirim lewat file config di desktop.** URL proxy (yang bisa berisi password) dan header kustom (yang bisa membawa token) sebelumnya dikirim sebagai argumen command line ke proses yt-dlp, tempat proses lokal lain di Windows, macOS, atau Linux bisa membacanya dari daftar proses. Probe dan unduhan desktop kini menulis nilai itu ke file sementara di folder privat aplikasi, meneruskannya dengan --config-locations, dan menghapus file itu saat run selesai, sehingga rahasia tidak pernah masuk ke command line. Ini terverifikasi terhadap binary yt-dlp yang di-pin: config yang menunjuk ke proxy mati menghasilkan error koneksi proxy yang cocok. Android menjalankan engine di dalam proses, jadi command line-nya tidak pernah mengekspos nilai ini dan tidak berubah. Tidak ada perubahan perilaku lain: proxy dan header yang sama dipakai, hanya lewat file.
- **271 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test bahwa rahasia meninggalkan argv sepenuhnya saat path config dipakai, dan isi config di-quote sehingga nilai rekayasa tidak bisa menyisipkan opsi tambahan.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.136.0-windows-x64.zip`. Linux: `Talos-v0.136.0-linux-x64.tar.gz`. macOS: `Talos-v0.136.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
