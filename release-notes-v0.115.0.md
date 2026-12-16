# English

The player seek bar now shows how much of the file is buffered ahead of the playhead.

## New features

- **Buffered indicator.** The seek bar gains a lighter secondary track showing the buffered portion, computed from the furthest buffered range the player reports. For local finished files this usually covers the whole file, which renders as a full lighter track behind the playhead. Unknown durations and empty buffer reports safely show no buffered portion.

## Improvements

- **228 tests passing**, analyzer clean and zero em/en dashes, including unit tests for the buffered fraction (empty ranges, unknown duration, furthest end, clamping past the end).

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.115.0-windows-x64.zip`. Linux: `Talos-v0.115.0-linux-x64.tar.gz`. macOS: `Talos-v0.115.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Seek bar player kini menampilkan seberapa banyak file yang sudah ter-buffer di depan playhead.

## Fitur baru

- **Indikator buffered.** Seek bar mendapat track sekunder yang lebih terang menampilkan bagian yang sudah ter-buffer, dihitung dari rentang buffered terjauh yang dilaporkan player. Untuk file selesai lokal ini biasanya mencakup seluruh file, yang tampil sebagai track terang penuh di belakang playhead. Durasi tak dikenal dan laporan buffer kosong aman menampilkan tidak ada bagian ter-buffer.

## Peningkatan

- **228 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test unit untuk fraksi buffered (rentang kosong, durasi tak dikenal, ujung terjauh, clamp melewati ujung).

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.115.0-windows-x64.zip`. Linux: `Talos-v0.115.0-linux-x64.tar.gz`. macOS: `Talos-v0.115.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
