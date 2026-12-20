# English

CI actions are pinned to exact commits, and the Android engine's Python helpers now have their own tests.

## Improvements

- **Every CI action pinned to a commit SHA.** checkout v5, upload-artifact v7, download-artifact v7, setup-python v6, and subosito/flutter-action v2 now reference immutable commits (the version stays as a comment), so a moved or compromised tag cannot change what CI runs. The SHAs were resolved from the GitHub API before pinning.
- **Python engine unit tests.** The Android engine is Python, and its pure helpers run on desktop Python too. Six new tests cover non-finite float sanitizing (Dart's JSON parser rejects NaN and infinity), the task event buffer lifecycle (init, drain, cancel before init, cleanup), and merge output de-duplication. They run in CI's verify job with no emulator.
- **233 Dart tests and 6 Python tests passing**, analyzer clean and zero em/en dashes.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.121.0-windows-x64.zip`. Linux: `Talos-v0.121.0-linux-x64.tar.gz`. macOS: `Talos-v0.121.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Action CI dipin ke commit persis, dan helper Python mesin Android kini punya test sendiri.

## Peningkatan

- **Setiap action CI dipin ke commit SHA.** checkout v5, upload-artifact v7, download-artifact v7, setup-python v6, dan subosito/flutter-action v2 kini merujuk commit tak berubah (versinya tetap sebagai komentar), sehingga tag yang digeser atau dikompromikan tidak bisa mengubah apa yang dijalankan CI. SHA-nya diambil dari API GitHub sebelum dipin.
- **Unit test mesin Python.** Mesin Android adalah Python, dan helper murninya juga berjalan di Python desktop. Enam test baru mencakup sanitasi float non-finit (parser JSON Dart menolak NaN dan infinity), siklus buffer event tugas (init, drain, cancel sebelum init, cleanup), dan deduplikasi output merge. Test berjalan di job verify CI tanpa emulator.
- **233 test Dart dan 6 test Python lulus**, analyzer bersih, dan nol em/en dash.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.121.0-windows-x64.zip`. Linux: `Talos-v0.121.0-linux-x64.tar.gz`. macOS: `Talos-v0.121.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
