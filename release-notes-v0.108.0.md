# English

Consistent haptic feedback on primary actions, a session summary in Diagnostics, and screen-reader progress values on task cards.

## New features

- **Haptics on primary actions.** Fetch, quick download, batch queue, and Configure enqueue give a light tap; successful queueing confirms with another tap. Task actions (pause, resume, remove, reorder, run next) tap lightly, while cancel and retry keep the stronger impact. Player play/pause, seek, and next/previous tap as well. All of it follows the existing Haptic feedback setting through one context-aware helper, and a missing scope (bare previews and tests) simply stays silent.
- **Session summary in Diagnostics.** The diagnostics screen now opens with the app version, the finished-download count, and running/queued/paused counts, so a support report starts from facts already on screen.

## Improvements

- **Screen-reader progress.** Task progress bars announce their status label and percent value instead of relying on nearby text alone.
- **215 tests passing**, analyzer clean and zero em/en dashes, including a widget test for the Diagnostics session summary.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.108.0-windows-x64.zip`. Linux: `Talos-v0.108.0-linux-x64.tar.gz`. macOS: `Talos-v0.108.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Umpan balik getar yang konsisten pada aksi utama, ringkasan sesi di Diagnostik, dan nilai progres untuk pembaca layar pada kartu tugas.

## Fitur baru

- **Getar pada aksi utama.** Fetch, unduhan cepat, antrean batch, dan enqueue Configure memberi satu ketukan ringan; antrean yang berhasil dikonfirmasi dengan ketukan lain. Aksi tugas (jeda, lanjutkan, hapus, ubah urutan, jalankan berikutnya) mengetuk ringan, sedangkan batal dan coba lagi tetap memakai dampak yang lebih kuat. Play/jeda, seek, dan berikutnya/sebelumnya di player juga mengetuk. Semuanya mengikuti pengaturan Umpan balik getar yang sudah ada lewat satu helper berbasis konteks, dan scope yang hilang (preview polos dan test) tetap diam.
- **Ringkasan sesi di Diagnostik.** Layar diagnostik kini dibuka dengan versi aplikasi, jumlah unduhan selesai, dan hitungan berjalan/antre/jeda, sehingga laporan dukungan mulai dari fakta yang sudah ada di layar.

## Peningkatan

- **Progres ramah pembaca layar.** Bar progres tugas mengumumkan label status dan nilai persennya, tidak hanya mengandalkan teks di sekitarnya.
- **215 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test widget untuk ringkasan sesi Diagnostik.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.108.0-windows-x64.zip`. Linux: `Talos-v0.108.0-linux-x64.tar.gz`. macOS: `Talos-v0.108.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
