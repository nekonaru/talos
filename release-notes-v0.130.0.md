# English

Queue and import fixes from the v0.129.0 audit: parallel slots fill immediately, retries keep their backoff, scheduled tasks no longer hold the queue, and re-downloading an existing file counts as done.

## Bug fixes

- **Parallel slots fill immediately.** With concurrency 2 or 3, a task added (or resumed) while another was running waited for the next completion. The pump now wakes on new work, so a free slot is used right away.
- **Retry backoff is respected.** A retrying task was marked queued before its delay, so another slot could grab it instantly and defeat the backoff. The task now carries a retry-not-before time that the picker skips.
- **A scheduled task no longer holds the queue.** The picker checked only the first queued task, and a task scheduled for later blocked everything behind it. It now skips tasks that are not ready yet and arms a timer for the earliest one.
- **"Already downloaded" counts as done.** When yt-dlp prints that a file already exists and exits 0, the task used to fail with "no output". The line is now parsed as its output path.
- **Desktop playlists keep finished entries.** A playlist that fails one entry exits 1 on desktop too, and the finished entries were lost. For playlists, files that exist are now kept and saved to history; the raw log keeps the failed entry's error.
- **Android shows the real error.** A non-zero exit reported "yt-dlp exited with code 1" and hid the actual ERROR line. The last ERROR message is now preferred, so the friendly explanation and retry classification work.
- **Imported templates are checked further.** Restore also resets a filename template that would escape the output folder (in settings and in queued requests), and the review dialog now shows the proxy (credentials masked) and the queued output folder before you confirm.

## Improvements

- **259 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including new tests for slot refill, scheduled-task skipping, the already-downloaded line, original Android errors, masked proxies, and template sanitizing.
- **Known limits.** The restore is still applied section by section (a pre-pass would not make writes across stores atomic, so the per-row resilience stays); a dedicated partial-success status with a retry-failed button is planned as a feature.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.130.0-windows-x64.zip`. Linux: `Talos-v0.130.0-linux-x64.tar.gz`. macOS: `Talos-v0.130.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Perbaikan antrean dan impor dari audit v0.129.0: slot paralel langsung terisi, retry mempertahankan jedanya, tugas terjadwal tidak lagi menahan antrean, dan mengunduh ulang file yang sudah ada dihitung selesai.

## Perbaikan bug

- **Slot paralel langsung terisi.** Dengan konkurensi 2 atau 3, tugas yang ditambah (atau dilanjutkan) saat tugas lain berjalan menunggu sampai ada yang selesai. Pump kini terbangun saat ada pekerjaan baru, jadi slot kosong dipakai segera.
- **Jeda retry dihormati.** Tugas yang retry ditandai antre sebelum jedanya, sehingga slot lain bisa mengambilnya seketika dan mengalahkan backoff. Tugas kini membawa waktu retry-not-before yang dilewati picker.
- **Tugas terjadwal tidak lagi menahan antrean.** Picker hanya memeriksa tugas antre pertama, dan tugas yang dijadwalkan untuk nanti memblokir semua di belakangnya. Kini tugas yang belum siap dilewati dan timer dipasang untuk yang paling awal.
- **"Sudah terunduh" dihitung selesai.** Saat yt-dlp mencetak bahwa file sudah ada dan keluar 0, tugas dulu gagal dengan "tanpa output". Baris itu kini diparse sebagai path output-nya.
- **Playlist desktop mempertahankan entri selesai.** Playlist yang gagal di satu entri keluar 1 juga di desktop, dan entri yang selesai hilang. Untuk playlist, file yang ada kini dipertahankan dan disimpan ke riwayat; log mentah tetap memuat error entri yang gagal.
- **Android menampilkan error asli.** Exit non-nol melaporkan "yt-dlp exited with code 1" dan menyembunyikan baris ERROR sebenarnya. Pesan ERROR terakhir kini diutamakan, sehingga penjelasan ramah dan klasifikasi retry bekerja.
- **Template impor diperiksa lebih lanjut.** Restore kini juga mengembalikan template nama file yang akan keluar folder output ke default (di pengaturan dan di request antrean), dan dialog tinjauan menampilkan proxy (kredensial disamarkan) serta folder output antrean sebelum kamu konfirmasi.

## Peningkatan

- **259 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test baru untuk pengisian slot, pelewatan tugas terjadwal, baris already-downloaded, error Android asli, proxy tersamar, dan sanitasi template.
- **Batas yang diketahui.** Restore masih diterapkan per bagian (pre-pass tidak membuat penulisan lintas store atomik, jadi ketahanan per baris dipertahankan); status sebagian-berhasil dengan tombol coba ulang yang gagal direncanakan sebagai fitur.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.130.0-windows-x64.zip`. Linux: `Talos-v0.130.0-linux-x64.tar.gz`. macOS: `Talos-v0.130.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
