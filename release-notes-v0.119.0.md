# English

The engine version is now pinned and hash-verified, backups cannot quietly plant code-running commands, and saved cookies can be deleted.

## New features

- **Delete saved cookies.** The cookies row in Settings gains a delete button when a file is set. It asks first and names the exact path, then removes the file and clears the setting.

## Improvements

- **Pinned engine with built-in hashes.** Desktop used to follow the rolling yt-dlp "latest" release and trust a checksum file from the same source. It now installs exactly the version Android already bundles (2026.11.23) and verifies it against SHA-256 hashes compiled into the app. Updates arrive with Talos releases; the Settings action repairs a damaged install. The nightly channel and the weekly auto-update toggle are gone with the rolling policy.
- **Backups cannot plant code-running commands.** The import review now lists every custom command template whose arguments contain `--exec`, `--exec-before-download`, `--config-locations`, or `--plugin-dirs`. Those templates are skipped unless you tick "Restore them anyway", and the confirmation says how many were skipped.
- **Proxy credential warning.** Exporting a backup or settings-only JSON warns, before you copy or share it, when your proxy contains credentials, since they travel in plain text.
- **FFmpeg license documented.** The Windows managed FFmpeg from gyan.dev is the GPLv3 essentials build, run as a separate process and never linked into Talos. The README says so and offers installing your own FFmpeg for another license.
- **233 tests passing**, analyzer clean and zero em/en dashes, including risky-template detection and a restore test proving risky templates are skipped by default and restored when allowed.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.119.0-windows-x64.zip`. Linux: `Talos-v0.119.0-linux-x64.tar.gz`. macOS: `Talos-v0.119.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Versi engine kini dipin dan diverifikasi hash, backup tidak bisa lagi diam-diam menanam perintah yang menjalankan kode, dan cookies tersimpan bisa dihapus.

## Fitur baru

- **Hapus cookies tersimpan.** Baris cookies di Pengaturan mendapat tombol hapus saat ada file tersetel. Konfirmasinya menyebut path persis, lalu file dihapus dan pengaturannya dikosongkan.

## Peningkatan

- **Engine dipin dengan hash bawaan.** Desktop sebelumnya mengikuti rilis yt-dlp "latest" yang berputar dan memercayai file checksum dari sumber yang sama. Kini yang dipasang tepat versi yang sudah dibundel Android (2026.11.23) dan diverifikasi terhadap hash SHA-256 yang tertanam di aplikasi. Pembaruan datang bersama rilis Talos; aksi di Pengaturan memperbaiki instalasi yang rusak. Saluran nightly dan toggle update otomatis mingguan ikut dihapus bersama kebijakan berputar itu.
- **Backup tidak bisa menanam perintah yang menjalankan kode.** Tinjauan impor kini mendaftar setiap template perintah kustom yang argumennya berisi `--exec`, `--exec-before-download`, `--config-locations`, atau `--plugin-dirs`. Template itu dilewati kecuali kamu mencentang "Tetap pulihkan", dan konfirmasinya menyebut berapa yang dilewati.
- **Peringatan kredensial proxy.** Ekspor backup atau JSON pengaturan-saja memberi peringatan sebelum kamu salin atau bagikan bila proxy berisi kredensial, karena kredensial itu ikut sebagai teks biasa.
- **Lisensi FFmpeg terdokumentasi.** FFmpeg terkelola di Windows dari gyan.dev adalah build essentials GPLv3, dijalankan sebagai proses terpisah dan tidak pernah di-link ke Talos. README menyebutnya dan menawarkan memasang FFmpeg sendiri untuk lisensi lain.
- **233 test lulus**, analyzer bersih, dan nol em/en dash, termasuk deteksi template berisiko dan test restore yang membuktikan template berisiko dilewati secara default dan dipulihkan saat diizinkan.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.119.0-windows-x64.zip`. Linux: `Talos-v0.119.0-linux-x64.tar.gz`. macOS: `Talos-v0.119.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
