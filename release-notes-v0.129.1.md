# English

Six core-path fixes from the v0.129.0 audit: cookies now load in yt-dlp, FFmpeg is verified and actually used, cleanup can no longer delete your other files, and imported commands are reviewed before they run.

## Bug fixes

- **Saved cookies were rejected by yt-dlp.** The cookie generator wrote `# Talos cookie export` as the first line, and yt-dlp refuses such a file ("does not look like a Netscape format cookies file"), which broke every probe and download after saving cookies. The export now starts with the Netscape magic header, cookie rows are built by a tested pure function (seven tab-separated fields, subdomain cookies keep their leading dot, domains are normalized to hostnames), and an old `talos_cookies.txt` with the wrong header is repaired at startup.
- **Managed FFmpeg verification used the wrong flag.** FFmpeg rejects `--version` (exit code 8); it needs `-version`. On Windows this made every engine setup re-download FFmpeg and then fail with "Managed FFmpeg failed to start". The version flag is now chosen per binary.
- **The resolved FFmpeg was ignored when downloading.** Availability only checked PATH, so a managed FFmpeg (or one set in Settings) was invisible and audio conversion, metadata, clips, SponsorBlock, and subtitle embedding were silently skipped. The manager now resolves FFmpeg through the engine (configured path, then managed copy, then PATH), passes it as `--ffmpeg-location`, and the embedded-subtitle and Diagnostics paths honor it too.
- **Cleanup could delete files Talos does not own.** The temp cleanup in your download folder removed any old `.part`, `.tmp`, `.ytdl` or `.download` file, including a browser's paused download. Talos now keeps a manifest of the temp files it creates, only deletes those in user folders, cleans freely only inside its own support folder, waits until the queue is completely empty, and shows the file list before deleting.
- **Risky command filter could be bypassed.** Dart tokenized templates for the filter but Python re-split them with `shlex`, so `--ex\ec` looked harmless to Dart and ran as `--exec`. Only Dart tokenizes now; the argv list is sent to Python as-is.
- **The blocked-flag list was incomplete.** It now also covers `--update`/`-U`, `--print-to-file`, `--js-runtimes`, `--cookies-from-browser`, `--postprocessor-args`, `--downloader-args`, `--paths`/`-P`/`-o` with an absolute or parent-relative value, and other code-running forms. Imported templates are additionally marked unreviewed: running one shows its full arguments and asks for trust first.

## Improvements

- **253 Dart tests and 17 Python tests passing**, analyzer clean and zero em/en dashes, including tests for the cookie format and repair, the version flag, the FFmpeg location argument, owned-file cleanup, argv pass-through, expanded risky flags, and the trusted flag after restore.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.129.1-windows-x64.zip`. Linux: `Talos-v0.129.1-linux-x64.tar.gz`. macOS: `Talos-v0.129.1-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Enam perbaikan jalur inti dari audit v0.129.0: cookies kini dimuat yt-dlp, FFmpeg diverifikasi dan benar-benar dipakai, pembersihan tidak bisa lagi menghapus file lain milikmu, dan perintah hasil impor ditinjau sebelum dijalankan.

## Perbaikan bug

- **Cookies tersimpan ditolak yt-dlp.** Generator cookie menulis `# Talos cookie export` sebagai baris pertama, dan yt-dlp menolak file seperti itu ("does not look like a Netscape format cookies file"), mematahkan setiap probe dan unduhan setelah cookies disimpan. Ekspor kini diawali header magic Netscape, baris cookie dibangun fungsi murni yang teruji (tujuh kolom dipisah tab, cookie subdomain mempertahankan titik awal, domain dinormalisasi ke hostname), dan `talos_cookies.txt` lama dengan header salah diperbaiki saat startup.
- **Verifikasi FFmpeg terkelola memakai flag yang salah.** FFmpeg menolak `--version` (kode keluar 8); yang benar `-version`. Di Windows ini membuat setiap penyiapan engine mengunduh ulang FFmpeg lalu gagal dengan "Managed FFmpeg failed to start". Flag versi kini dipilih per biner.
- **FFmpeg yang diresolusikan diabaikan saat mengunduh.** Ketersediaan hanya dicek dari PATH, sehingga FFmpeg terkelola (atau yang diatur di Pengaturan) tak terlihat dan konversi audio, metadata, clip, SponsorBlock, serta penyematan subtitle diam-diam dilewati. Manager kini meresolusikan FFmpeg lewat engine (path terkonfigurasi, lalu salinan terkelola, lalu PATH), meneruskannya sebagai `--ffmpeg-location`, dan jalur subtitle tersemat serta Diagnostik ikut menghormatinya.
- **Pembersihan bisa menghapus file yang bukan milik Talos.** Pembersihan file sementara di folder unduhanmu menghapus semua `.part`, `.tmp`, `.ytdl`, dan `.download` lama, termasuk unduhan browser yang dijeda. Talos kini menyimpan manifest file sementara yang ia buat, hanya menghapus itu di folder pengguna, bebas membersihkan hanya di folder support-nya sendiri, menunggu antrean benar-benar kosong, dan menampilkan daftar file sebelum menghapus.
- **Filter perintah berisiko bisa dilewati.** Dart menokenisasi template untuk filter, tetapi Python membelahnya ulang dengan `shlex`, sehingga `--ex\ec` tampak aman di Dart dan berjalan sebagai `--exec`. Kini hanya Dart yang menokenisasi; daftar argv dikirim apa adanya ke Python.
- **Daftar flag yang diblokir tidak lengkap.** Kini mencakup juga `--update`/`-U`, `--print-to-file`, `--js-runtimes`, `--cookies-from-browser`, `--postprocessor-args`, `--downloader-args`, `--paths`/`-P`/`-o` dengan nilai absolut atau relatif-induk, dan bentuk lain yang menjalankan kode. Template hasil impor juga ditandai belum ditinjau: menjalankannya menampilkan argumen lengkap dan meminta kepercayaan dulu.

## Peningkatan

- **253 test Dart dan 17 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test untuk format dan perbaikan cookie, flag versi, argumen lokasi FFmpeg, pembersihan file milik aplikasi, penerusan argv, flag berisiko yang diperluas, dan flag trusted setelah restore.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.129.1-windows-x64.zip`. Linux: `Talos-v0.129.1-linux-x64.tar.gz`. macOS: `Talos-v0.129.1-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
