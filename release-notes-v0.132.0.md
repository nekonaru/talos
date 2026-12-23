# English

Phase 4 of the audit, first slice: logs and copied diagnostics mask credentials, and releases publish asset checksums.

## Improvements

- **Secrets are masked in logs.** Task logs (view and copy), the crash log (both when written and when shown or copied in Diagnostics) pass through one filter that hides Authorization and Cookie header values, user:password in URLs (for example a proxy), and token-style query parameters (token, access_token, auth, key, sig, signature, password). Ordinary text, including the word cookies, is untouched.
- **Release checksums.** The tag release job appends a SHA-256 block for every published asset to the release body, so asset integrity can be checked without trusting the transfer.
- **265 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including tests for the redaction rules.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.132.0-windows-x64.zip`. Linux: `Talos-v0.132.0-linux-x64.tar.gz`. macOS: `Talos-v0.132.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Fase 4 audit, bagian pertama: log dan diagnostik yang disalin menyamarkan kredensial, dan rilis menerbitkan checksum aset.

## Peningkatan

- **Rahasia disamarkan di log.** Log tugas (tampil dan salin), crash log (saat ditulis maupun saat ditampilkan atau disalin di Diagnostik) melewati satu filter yang menyembunyikan nilai header Authorization dan Cookie, user:password di URL (misalnya proxy), dan parameter kueri bergaya token (token, access_token, auth, key, sig, signature, password). Teks biasa, termasuk kata cookies, tidak berubah.
- **Checksum rilis.** Job rilis pada tag menambahkan blok SHA-256 untuk setiap aset yang diterbitkan ke body rilis, sehingga integritas aset bisa dicek tanpa memercayai transfernya.
- **265 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test untuk aturan redaksi.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.132.0-windows-x64.zip`. Linux: `Talos-v0.132.0-linux-x64.tar.gz`. macOS: `Talos-v0.132.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
