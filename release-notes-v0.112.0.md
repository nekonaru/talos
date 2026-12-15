# English

CI actions move off deprecated Node 20 runtimes, and the engine-setup bar announces its percent to screen readers.

## Improvements

- **Actions on Node 24.** checkout v4 to v5, upload-artifact and download-artifact v4 to v5, and setup-python v5 to v6. Each major was checked against its release notes first: all four only move the runtime to Node 24 for our usage, and the one documented download-artifact breaking change affects single-artifact downloads by ID, which the release job does not use (it downloads all artifacts by path). Permissions stay least-privilege: the main workflow remains read-only, and only the tag-gated release job can write.
- **Engine-setup progress semantics.** The Home engine banner progress bar now exposes its percent value while the download phase runs, matching task cards, the storage gauge, and the share bars.
- **221 tests passing**, analyzer clean and zero em/en dashes. An IconButton-wide audit also confirmed every icon button in the screens carries a tooltip.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.112.0-windows-x64.zip`. Linux: `Talos-v0.112.0-linux-x64.tar.gz`. macOS: `Talos-v0.112.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Actions CI berpindah dari runtime Node 20 yang deprecated, dan bar penyiapan engine mengumumkan persennya ke pembaca layar.

## Peningkatan

- **Actions di Node 24.** checkout v4 ke v5, upload-artifact dan download-artifact v4 ke v5, dan setup-python v5 ke v6. Setiap major diperiksa release notes-nya lebih dulu: keempatnya hanya memindahkan runtime ke Node 24 untuk pemakaian kami, dan satu breaking change download-artifact yang terdokumentasi hanya berdampak pada unduhan tunggal by-ID, yang tidak dipakai job release (job itu mengunduh semua artifact berdasarkan path). Izin tetap paling minimal: workflow utama tetap read-only, dan hanya job release yang ter-gate tag yang boleh menulis.
- **Semantics progres penyiapan engine.** Bar progres banner engine di Home kini mengekspos nilai persennya saat fase unduhan berjalan, sama seperti kartu tugas, gauge penyimpanan, dan bar share.
- **221 test lulus**, analyzer bersih, dan nol em/en dash. Audit menyeluruh IconButton juga memastikan setiap tombol ikon di layar membawa tooltip.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.112.0-windows-x64.zip`. Linux: `Talos-v0.112.0-linux-x64.tar.gz`. macOS: `Talos-v0.112.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
