# English

Five verified audit findings are fixed: Android playlist downloads no longer lose finished items, desktop warm start actually works, and the backup command filter can no longer be bypassed.

## Bug fixes

- **Android playlists keep finished items.** One failed entry made yt-dlp exit with code 1, and the engine then deleted every item that had already finished. Finished files are now kept, only incomplete stream pairs are removed, and the task log says some playlist items failed.
- **Command templates with `--flag={url}`.** A token such as `--referer={url}` inserted the end-of-options marker, so every later flag was read as a URL. The marker is now added only when the URL itself starts a token (fixed in both the Dart builder and the Python engine).
- **Desktop launch links and single instance.** The launch link was read from `Platform.executableArguments`, which is empty in a Flutter app, so warm-start forwarding never ran. It now reads `main(args)`, runs before the queue is restored, sends a plain focus request when there is no link, and waits for an acknowledgement, so a stale port can no longer swallow a launch. Message bytes are decoded once, so non-ASCII links survive.
- **Embedded captions on Android.** The engine called a media information method that does not exist on FFmpegKit, so no embedded subtitle track was ever listed. It now uses FFprobeKit and reads language and title from stream tags. Still needs a real-device check with an MKV file.

## Security

- **Risky command detection.** The backup filter matched four flag names as substrings. yt-dlp accepts abbreviated options and has other code-running flags (`--use-postprocessor Exec:`, `--netrc-cmd`, `--downloader`, `--alias`, and more). Arguments are now tokenized and matched by option name as a prefix, and harmless values that merely mention a flag are no longer flagged.

## Improvements

- **239 Dart tests and 10 Python tests passing**, analyzer clean and zero em/en dashes. New regression tests cover the marker guard, risky-flag forms, the stale-endpoint acknowledgement, and playlist file keeping.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.126.0-windows-x64.zip`. Linux: `Talos-v0.126.0-linux-x64.tar.gz`. macOS: `Talos-v0.126.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Lima temuan audit yang terverifikasi diperbaiki: unduhan playlist Android tidak lagi kehilangan item selesai, warm start desktop benar-benar berfungsi, dan filter perintah backup tidak bisa dilewati lagi.

## Perbaikan bug

- **Playlist Android mempertahankan item selesai.** Satu entri gagal membuat yt-dlp keluar dengan kode 1, lalu mesin menghapus semua item yang sudah selesai. Kini file selesai dipertahankan, hanya pasangan stream yang tidak lengkap yang dihapus, dan log tugas menyebut sebagian item playlist gagal.
- **Template perintah dengan `--flag={url}`.** Token seperti `--referer={url}` menyisipkan penanda akhir opsi, sehingga semua flag setelahnya dibaca sebagai URL. Penanda kini hanya ditambahkan bila URL itu sendiri membuka token (diperbaiki di builder Dart dan mesin Python).
- **Tautan peluncuran dan instance tunggal di desktop.** Tautan dibaca dari `Platform.executableArguments` yang kosong di app Flutter, sehingga penerusan warm start tidak pernah jalan. Kini dibaca dari `main(args)`, dijalankan sebelum antrean dipulihkan, mengirim permintaan fokus bila tidak ada tautan, dan menunggu konfirmasi, jadi port basi tidak lagi menelan peluncuran. Byte pesan didekode sekali, sehingga tautan non-ASCII utuh.
- **Subtitle tersemat di Android.** Mesin memanggil metode informasi media yang tidak ada di FFmpegKit, jadi tidak ada trek subtitle tersemat yang pernah terdaftar. Kini memakai FFprobeKit dan membaca bahasa serta judul dari tag stream. Masih perlu uji di perangkat dengan file MKV.

## Keamanan

- **Deteksi perintah berisiko.** Filter backup mencocokkan empat nama flag sebagai substring. yt-dlp menerima opsi singkatan dan punya flag lain yang menjalankan kode (`--use-postprocessor Exec:`, `--netrc-cmd`, `--downloader`, `--alias`, dan lainnya). Argumen kini ditokenisasi dan dicocokkan berdasarkan nama opsi sebagai awalan, dan nilai tak berbahaya yang sekadar menyebut flag tidak lagi ditandai.

## Peningkatan

- **239 test Dart dan 10 test Python lulus**, analyzer bersih, dan nol em/en dash. Test regresi baru mencakup penjaga marker, bentuk flag berisiko, konfirmasi endpoint basi, dan penyimpanan file playlist.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.126.0-windows-x64.zip`. Linux: `Talos-v0.126.0-linux-x64.tar.gz`. macOS: `Talos-v0.126.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
