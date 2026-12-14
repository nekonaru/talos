# English

Release pipeline fix and documentation guard: the automated release job no longer sweeps up stray repo files, and the READMEs are locked in parity by a test.

## Improvements

- **Release job fix.** The first automated run uploaded four correct assets but also swept an extra file (`app-icon.svg`) because its packaging glob matched the repo's own `assets/` folder, then failed on a directory entry. Packaging now uses a dedicated `release-assets/` folder and uploads regular files only. The stray asset was removed from the v0.105.0 release, which now carries exactly the four intended assets.
- **README cleanup.** Eleven literal `\n` artifacts left by earlier table patches are now real table rows in both READMEs.
- **Parity guard test.** A new test fails if the English and Indonesian READMEs drift in heading or feature-row counts, if a literal escape reappears, or if the asset filenames stop matching the current version.
- **212 tests passing**, analyzer clean and zero em/en dashes. No app behavior changes in this wave.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.106.0-windows-x64.zip`. Linux: `Talos-v0.106.0-linux-x64.tar.gz`. macOS: `Talos-v0.106.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Perbaikan pipeline rilis dan penjaga dokumentasi: job rilis otomatis tidak lagi menyapu file repo lain, dan README dikunci paritasnya oleh test.

## Peningkatan

- **Perbaikan job rilis.** Run otomatis pertama mengunggah empat aset yang benar tetapi juga menyapu satu file ekstra (`app-icon.svg`) karena glob packaging-nya menangkap folder `assets/` milik repo sendiri, lalu gagal pada entri direktori. Packaging kini memakai folder khusus `release-assets/` dan hanya mengunggah file biasa. Aset ekstra itu dihapus dari rilis v0.105.0, yang kini berisi tepat empat aset yang dimaksudkan.
- **Bersih README.** Sebelas artefak literal `\n` sisa patch tabel sebelumnya kini menjadi baris tabel sungguhan di kedua README.
- **Test penjaga paritas.** Test baru gagal bila README Inggris dan Indonesia bergeser jumlah heading atau baris fiturnya, bila escape literal muncul lagi, atau bila nama file aset berhenti cocok dengan versi berjalan.
- **212 test lulus**, analyzer bersih, dan nol em/en dash. Tidak ada perubahan perilaku aplikasi di wave ini.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.106.0-windows-x64.zip`. Linux: `Talos-v0.106.0-linux-x64.tar.gz`. macOS: `Talos-v0.106.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
