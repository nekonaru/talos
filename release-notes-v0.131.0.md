# English

Phase 3 of the audit: file naming is byte-safe, sidecar subtitles stop becoming history rows, and renames can no longer move files.

## Bug fixes

- **Long titles are capped by bytes, not characters.** A title cap of 120 characters can still exceed the 255-byte file-name limit with Japanese or Chinese text. The cap now applies both limits and never splits a character.
- **Percent signs in titles are escaped.** A title such as "100% live" was inserted into the yt-dlp output template raw, where `%` starts a field. The auto-generated template escapes it.
- **Parallel downloads with the same title get distinct names.** The uniqueness check only looked at disk, so two tasks enqueued together could both claim "Title". Claimed base names are now reserved in memory as well.
- **Subtitle sidecars are attachments, not history rows.** A `.srt`/`.vtt` written next to a video (not embedded, or with Keep subtitles on) could be saved as its own finished entry. Sidecars that belong to another saved output are now dropped from the rows; the file stays on disk with the video.
- **Sidecar matching is exact.** `Video.mp4` used to list `Video 2.srt` as its subtitle, which made delete dangerous. Only files with the same stem and a dot (optionally a language) match now.
- **Rename stays inside the folder.** A new name containing `/`, `\`, or equal to `..` is refused instead of moving the file elsewhere.
- **UTF-8 output on every platform.** Downloads and probes pass `--encoding utf-8`, and process output is decoded leniently, so a Windows console code page cannot mangle a non-ASCII title.

## Improvements

- **264 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including new tests for the byte cap, template escaping, name reservation, sidecar grouping and matching, and the rename guard.
- **Recorded and skipped after verification.** Item 13 (retry folder) contradicts an intentional existing behavior with its own test, item 10 (`--ignore-config`) would change behavior for users who rely on a global yt-dlp config, and items 4, 11, 12, 14 need a device or cannot be reproduced statically.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.131.0-windows-x64.zip`. Linux: `Talos-v0.131.0-linux-x64.tar.gz`. macOS: `Talos-v0.131.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Fase 3 audit: penamaan file aman per byte, subtitle sidecar berhenti menjadi baris riwayat sendiri, dan rename tidak bisa lagi memindah file.

## Perbaikan bug

- **Judul panjang dibatasi per byte, bukan karakter.** Batas 120 karakter masih bisa melewati limit nama file 255 byte dengan teks Jepang atau Cina. Batas kini menerapkan keduanya dan tidak pernah memotong karakter.
- **Persen di judul di-escape.** Judul seperti "100% live" dimasukkan mentah ke template output yt-dlp, tempat `%` memulai field. Template otomatis kini meng-escape-nya.
- **Unduhan paralel berjudul sama mendapat nama berbeda.** Pengecekan keunikan hanya melihat disk, sehingga dua tugas yang masuk bersamaan bisa sama-sama mengklaim "Title". Nama dasar yang diklaim kini juga direservasi di memori.
- **Sidecar subtitle adalah lampiran, bukan baris riwayat.** `.srt`/`.vtt` di samping video (tidak di-embed, atau saat Simpan subtitle aktif) bisa tersimpan sebagai entri selesai sendiri. Sidecar milik output lain kini dibuang dari baris; filenya tetap di disk bersama video.
- **Pencocokan sidecar kini tepat.** `Video.mp4` dulu menampilkan `Video 2.srt` sebagai subtitlenya, berbahaya saat menghapus. Kini hanya file dengan stem sama dan titik (opsional bahasa) yang cocok.
- **Rename tetap di dalam folder.** Nama baru yang berisi `/`, `\`, atau sama dengan `..` ditolak alih-alih memindah file.
- **Output UTF-8 di semua platform.** Unduhan dan probe memakai `--encoding utf-8`, dan output proses didekode secara lenient, sehingga code page konsol Windows tidak merusak judul non-ASCII.

## Peningkatan

- **264 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test baru untuk batas byte, escape template, reservasi nama, pengelompokan dan pencocokan sidecar, serta penjaga rename.
- **Dicatat dan dilewati setelah verifikasi.** Item 13 (folder retry) bertentangan dengan perilaku sengaja yang punya test sendiri, item 10 (`--ignore-config`) akan mengubah perilaku pengguna yang mengandalkan config global yt-dlp, dan item 4, 11, 12, 14 butuh perangkat atau tidak bisa direproduksi secara statis.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.131.0-windows-x64.zip`. Linux: `Talos-v0.131.0-linux-x64.tar.gz`. macOS: `Talos-v0.131.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
