# English

Backup exports hide secrets by default now: the proxy password and custom headers are redacted unless you tick a box.

## Improvements

- **Secrets redacted from shared backups.** The Export backup and Export settings dialogs now show the JSON with the proxy password masked and custom headers removed (in the settings and in every queued request), because those payloads are usually pasted or shared. A checkbox, off by default, shows the full payload with secrets when you need a complete copy. The weekly automatic backup on your own device still includes everything, so nothing silently loses data.
- **267 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including a test that redacts settings and queue requests while keeping non-secret fields restorable.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.134.0-windows-x64.zip`. Linux: `Talos-v0.134.0-linux-x64.tar.gz`. macOS: `Talos-v0.134.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Ekspor backup kini menyembunyikan rahasia secara default: password proxy dan header kustom dihapus kecuali kamu mencentang kotaknya.

## Peningkatan

- **Rahasia dihapus dari backup yang dibagikan.** Dialog Ekspor backup dan Ekspor pengaturan kini menampilkan JSON dengan password proxy disamarkan dan header kustom dihapus (di pengaturan dan di setiap request antrean), karena payload itu biasanya ditempel atau dibagikan. Kotak centang, mati secara default, menampilkan payload lengkap berisi rahasia saat kamu butuh salinan utuh. Backup otomatis mingguan di perangkatmu sendiri tetap memuat semuanya, jadi tidak ada data yang hilang diam-diam.
- **267 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test yang meredaksi pengaturan dan request antrean sambil menjaga field non-rahasia tetap bisa dipulihkan.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.134.0-windows-x64.zip`. Linux: `Talos-v0.134.0-linux-x64.tar.gz`. macOS: `Talos-v0.134.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
