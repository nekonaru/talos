# English

The player screen file is smaller too: its standalone widgets now live in a part file.

## Improvements

- **Player screen split.** After the Downloads split, `player_screen.dart` (2,087 lines) was the next largest. The four standalone widgets at its end (audio view, artwork, error pane, and the full controls widget with its state, about 735 lines) now live in `part 'player_widgets.dart'`, keeping every member private to the same library. The screen file is down to about 1,350 lines with no behavior change.
- **243 tests passing**, analyzer clean and zero em/en dashes.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.129.0-windows-x64.zip`. Linux: `Talos-v0.129.0-linux-x64.tar.gz`. macOS: `Talos-v0.129.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

File layar player juga lebih kecil: widget mandirinya kini di file part.

## Peningkatan

- **Layar player dipecah.** Setelah pemecahan Downloads, `player_screen.dart` (2.087 baris) menjadi yang terbesar berikutnya. Empat widget mandiri di akhirnya (tampilan audio, artwork, panel error, dan widget kontrol lengkap beserta state-nya, sekitar 735 baris) kini berada di `part 'player_widgets.dart'`, menjaga setiap anggota tetap privat pada library yang sama. File layar turun ke sekitar 1.350 baris tanpa perubahan perilaku.
- **243 test lulus**, analyzer bersih, dan nol em/en dash.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.129.0-windows-x64.zip`. Linux: `Talos-v0.129.0-linux-x64.tar.gz`. macOS: `Talos-v0.129.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
