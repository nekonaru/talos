# English

The largest screen file is smaller now, and the dense Downloads card is covered by a 2.0 text-scale test.

## Improvements

- **Downloads screen split.** The 2,400-line `downloads_screen.dart` mixed the screen state with five card widgets. The cards (task card, history card, grid card, and their leading builders) now live in a `part` file, which keeps every member private to the same library while making the screen file about 40 percent shorter. No behavior changed; the analyzer and the full suite confirm it.
- **Dense card text-scale test.** A new widget test opens Downloads at 2.0 text scale with a queued task (title, status pill, actions, progress row) and asserts it renders without overflow or exceptions, guarding the densest layout against future regressions.
- **243 tests passing**, analyzer clean and zero em/en dashes.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.128.0-windows-x64.zip`. Linux: `Talos-v0.128.0-linux-x64.tar.gz`. macOS: `Talos-v0.128.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

File layar terbesar kini lebih kecil, dan kartu Downloads yang padat tercakup test skala teks 2.0.

## Peningkatan

- **Layar Downloads dipecah.** `downloads_screen.dart` yang 2.400 baris mencampur state layar dengan lima widget kartu. Kartu-kartunya (kartu tugas, kartu riwayat, kartu grid, dan pembangun leading-nya) kini berada di file `part`, yang menjaga setiap anggota tetap privat pada library yang sama sambil memendekkan file layar sekitar 40 persen. Tidak ada perilaku yang berubah; analyzer dan suite penuh membuktikannya.
- **Test skala teks kartu padat.** Test widget baru membuka Downloads pada skala teks 2.0 dengan tugas antre (judul, pill status, aksi, baris progres) dan memastikan render tanpa overflow atau exception, menjaga layout terpadat dari regresi.
- **243 test lulus**, analyzer bersih, dan nol em/en dash.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.128.0-windows-x64.zip`. Linux: `Talos-v0.128.0-linux-x64.tar.gz`. macOS: `Talos-v0.128.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
