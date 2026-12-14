# English

Release automation: pushing a version tag now assembles and publishes the GitHub Release from CI, including the macOS build for the first time.

## New features

- **Automated releases.** Tagging `vX.Y.Z` runs a dedicated release job that packages the signed APK, the Windows zip, the Linux tar (executable bits preserved on the Ubuntu runner), and the macOS zip, then creates the release and uploads all four assets with retries. The verify/build workflow stays read-only; only this job can write.
- **macOS asset.** `Talos-vX.Y.Z-macos.zip` is now published. It is unsigned by design: macOS Gatekeeper will ask you to allow it on first launch. No signing or notarization is claimed.

## Improvements

- **210 tests passing**, analyzer clean and zero em/en dashes. No app behavior changes in this wave.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-vX.Y.Z-windows-x64.zip`. Linux: `Talos-vX.Y.Z-linux-x64.tar.gz`. macOS: `Talos-vX.Y.Z-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Otomatisasi rilis: push tag versi kini merakit dan menerbitkan GitHub Release dari CI, termasuk build macOS untuk pertama kalinya.

## Fitur baru

- **Rilis otomatis.** Tagging `vX.Y.Z` menjalankan job rilis khusus yang mengemas APK bertanda tangan, zip Windows, tar Linux (bit executable terjaga di runner Ubuntu), dan zip macOS, lalu membuat rilis dan mengunggah keempat aset dengan retry. Workflow verify/build tetap read-only; hanya job ini yang dapat menulis.
- **Aset macOS.** `Talos-vX.Y.Z-macos.zip` kini diterbitkan. Tidak ditandatangani secara sengaja: Gatekeeper macOS akan meminta izin saat peluncuran pertama. Tidak ada klaim signing atau notarization.

## Peningkatan

- **210 test lulus**, analyzer bersih, dan nol em/en dash. Tidak ada perubahan perilaku aplikasi di wave ini.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-vX.Y.Z-windows-x64.zip`. Linux: `Talos-vX.Y.Z-linux-x64.tar.gz`. macOS: `Talos-vX.Y.Z-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
