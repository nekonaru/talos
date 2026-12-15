# English

Embedded subtitle tracks join sidecars in the caption menu: the player now lists streams inside the media file and extracts the chosen one on demand.

## New features

- **Embedded tracks listed.** When a finished file is opened, the engine probes its subtitle streams (ffprobe on desktop, FFmpegKit MediaInformation on Android) and the CC menu gains an embedded section next to sidecar tracks.
- **Extract on pick.** Choosing an embedded track extracts just that stream to a cache sidecar and reloads playback at the same position, so the existing overlay, language default, and per-file memory all apply unchanged. Local paths only; content URIs skip probing.

## Improvements

- **214 tests passing**, analyzer clean and zero em/en dashes, including pure-parser tests for both ffprobe JSON and the Android track list.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.107.0-windows-x64.zip`. Linux: `Talos-v0.107.0-linux-x64.tar.gz`. macOS: `Talos-v0.107.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Track subtitle tertanam bergabung dengan sidecar di menu caption: player kini menampilkan stream di dalam file media dan mengekstrak yang dipilih saat diminta.

## Fitur baru

- **Track tertanam terdaftar.** Saat file selesai dibuka, engine mem-probe stream subtitlenya (ffprobe di desktop, MediaInformation FFmpegKit di Android) dan menu CC mendapat bagian tertanam di samping track sidecar.
- **Ekstrak saat dipilih.** Memilih track tertanam mengekstrak stream itu saja ke sidecar cache dan memuat ulang pemutaran di posisi yang sama, sehingga overlay, bahasa bawaan, dan ingatan per file yang sudah ada tetap berlaku. Path lokal saja; content URI melewati probing.

## Peningkatan

- **214 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test parser murni untuk JSON ffprobe dan daftar track Android.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.107.0-windows-x64.zip`. Linux: `Talos-v0.107.0-linux-x64.tar.gz`. macOS: `Talos-v0.107.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
