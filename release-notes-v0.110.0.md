# English

Engine failures now read the same everywhere: task cards explain common errors in your language instead of showing raw engine text.

## Improvements

- **Task cards speak plain language.** Failed tasks previously showed the raw engine message (in English) for most failures; only three stable codes were localized. The shared error patterns now also run for task cards, and the tap-to-copy error text stays the full raw message only when no pattern matches.
- **New explained failures.** HTTP 429 rate limits, unsupported links, missing formats, network and DNS failures, HTTP 410 gone links, removed videos, and watchdog stalls each get a short localized explanation with the next step. Probe and fetch snackbars use the same mapper, so wording is identical in both places.
- **Share bars announce percent.** The Insights video/audio share bars expose their percent as a semantics value, completing progress-bar coverage.
- **219 tests passing**, analyzer clean and zero em/en dashes, including mapping tests for every new pattern and a widget test that a failed card still renders unrecognized errors unchanged. A settings-field audit also confirmed backup JSON covers all 72 settings fields in both directions.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.110.0-windows-x64.zip`. Linux: `Talos-v0.110.0-linux-x64.tar.gz`. macOS: `Talos-v0.110.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Kegagalan engine kini terbaca sama di mana-mana: kartu tugas menjelaskan error umum dalam bahasamu alih-alih teks engine mentah.

## Peningkatan

- **Kartu tugas berbahasa sederhana.** Tugas gagal sebelumnya menampilkan pesan engine mentah (dalam bahasa Inggris) untuk sebagian besar kegagalan; hanya tiga kode stabil yang terlokalisasi. Pola error bersama kini juga berjalan untuk kartu tugas, dan teks error salin-saat-ketuk hanya tetap mentah penuh bila tidak ada pola yang cocok.
- **Kegagalan baru yang dijelaskan.** Batas laju HTTP 429, tautan tidak didukung, format hilang, kegagalan jaringan dan DNS, tautan HTTP 410 yang hilang, video yang dihapus, dan kemacetan watchdog masing-masing mendapat penjelasan lokal singkat beserta langkah berikutnya. Snackbar probe dan fetch memakai pemeta yang sama, sehingga redaksinya identik di kedua tempat.
- **Bar share mengumumkan persen.** Bar share video/audio di Wawasan mengekspos persennya sebagai nilai semantics, melengkapi cakupan bar progres.
- **219 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test pemetaan untuk setiap pola baru dan test widget bahwa kartu gagal tetap menampilkan error tak dikenal apa adanya. Audit field settings juga memastikan JSON backup mencakup semua 72 field settings di kedua arah.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.110.0-windows-x64.zip`. Linux: `Talos-v0.110.0-linux-x64.tar.gz`. macOS: `Talos-v0.110.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
