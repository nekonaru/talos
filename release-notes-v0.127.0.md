# English

Probing now uses your cookies and headers, imported queues cannot smuggle an escaping output name, and a scheduled workflow keeps the yt-dlp pin current through reviewed PRs.

## New features

- **Scheduled yt-dlp pin update.** A weekly workflow (also runnable by hand) reads the latest yt-dlp release, rewrites the desktop pin (version plus per-asset SHA-256) and the Chaquopy pin together with `tool/update_ytdlp_pin.py`, and opens a pull request. CI on that PR stays the gate, so the engine stays fresh without giving up the verified pin.

## Improvements

- **Probe uses your transport settings.** Fetching, bulk fetching, probing from the link stack, and Download again now pass cookies, user agent, custom headers, proxy, and the IPv4 preference to the probe, exactly like the download would. Login-gated sites can finally be inspected. On Android the values go through the Kotlin bridge into the yt-dlp Python API (`cookiefile`, `user_agent`, `http_headers`, `source_address`).
- **Imported queue output names are validated.** A backup can no longer plant a queue item whose custom output filename is absolute or contains `..`, which would write outside the chosen folder. The rest of the item still restores; only the unsafe name is dropped.
- **Debug logging for silent failures.** Single-instance setup/forwarding errors and update-check failures print their reason in debug builds instead of vanishing into an empty catch.
- **242 Dart tests and 15 Python tests passing**, analyzer clean and zero em/en dashes, including probe transport args and output-name sanitizing.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.127.0-windows-x64.zip`. Linux: `Talos-v0.127.0-linux-x64.tar.gz`. macOS: `Talos-v0.127.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Probe kini memakai cookies dan header-mu, antrean hasil impor tidak bisa menyelundupkan nama output yang keluar folder, dan workflow terjadwal menjaga pin yt-dlp tetap segar lewat PR yang ditinjau.

## Fitur baru

- **Pembaruan pin yt-dlp terjadwal.** Workflow mingguan (bisa juga dijalankan manual) membaca rilis yt-dlp terbaru, menulis ulang pin desktop (versi plus SHA-256 per aset) dan pin Chaquopy sekaligus dengan `tool/update_ytdlp_pin.py`, lalu membuka pull request. CI pada PR itu tetap menjadi penjaga, jadi engine tetap segar tanpa melepas pin terverifikasi.

## Peningkatan

- **Probe memakai pengaturan transport-mu.** Fetch, fetch massal, probe dari tumpukan tautan, dan Unduh lagi kini meneruskan cookies, user agent, header kustom, proxy, dan preferensi IPv4 ke probe, persis seperti unduhannya. Situs yang butuh login akhirnya bisa diperiksa. Di Android nilai itu lewat bridge Kotlin ke API Python yt-dlp (`cookiefile`, `user_agent`, `http_headers`, `source_address`).
- **Nama output antrean impor divalidasi.** Backup tidak bisa lagi menanam item antrean dengan nama output kustom yang absolut atau berisi `..`, yang akan menulis di luar folder pilihan. Sisa item tetap dipulihkan; hanya nama yang tidak aman yang dibuang.
- **Log debug untuk kegagalan senyap.** Error penyiapan/penerusan single-instance dan kegagalan cek pembaruan mencetak alasannya di build debug alih-alih hilang di catch kosong.
- **242 test Dart dan 15 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk argumen transport probe dan sanitasi nama output.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.127.0-windows-x64.zip`. Linux: `Talos-v0.127.0-linux-x64.tar.gz`. macOS: `Talos-v0.127.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
