# English

Backup import now shows a review step: export date, section counts, and a settings-only warning appear before anything is replaced.

## New features

- **Review before restore.** Pasting a backup used to replace data on the first confirm. Import is now two steps: paste, then a review dialog with the export date and per-section counts (history, saved links, presets, commands, queue), or an explicit settings-only notice when the payload carries no data sections. Cancelling the review leaves everything untouched.

## Improvements

- **Invalid pastes fail early.** The same review step parses the header first, so malformed JSON, a wrong format tag, or a backup from a newer Talos version shows the invalid-backup message before any restore attempt.
- **221 tests passing**, analyzer clean and zero em/en dashes, including unit tests for the payload preview parser and a widget test that walks the full paste, preview, and cancel flow.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.111.0-windows-x64.zip`. Linux: `Talos-v0.111.0-linux-x64.tar.gz`. macOS: `Talos-v0.111.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Impor backup kini menampilkan langkah tinjauan: tanggal ekspor, hitungan bagian, dan peringatan khusus-pengaturan muncul sebelum apa pun diganti.

## Fitur baru

- **Tinjau sebelum pulihkan.** Menempel backup sebelumnya langsung mengganti data pada konfirmasi pertama. Impor kini dua langkah: tempel, lalu dialog tinjauan berisi tanggal ekspor dan hitungan per bagian (riwayat, tautan tersimpan, preset, perintah, antrean), atau pemberitahuan khusus-pengaturan yang eksplisit bila payload tidak membawa bagian data. Membatalkan tinjauan membiarkan semuanya utuh.

## Peningkatan

- **Tempelan tidak valid gagal lebih awal.** Langkah tinjauan yang sama mem-parse header lebih dulu, sehingga JSON rusak, tag format salah, atau backup dari Talos versi lebih baru menampilkan pesan backup tidak valid sebelum upaya pemulihan apa pun.
- **221 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test unit untuk parser pratinjau payload dan test widget yang menjalankan alur penuh tempel, pratinjau, dan batal.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.111.0-windows-x64.zip`. Linux: `Talos-v0.111.0-linux-x64.tar.gz`. macOS: `Talos-v0.111.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
