# English

On Android, the file-sharing provider now exposes only finished downloads instead of your whole private app folder.

## Improvements

- **FileProvider narrowed to download outputs.** Talos exposes files to other apps (open with, share sheet) through an Android FileProvider, and its configuration previously granted both the entire internal files folder and the entire cache folder. That internal root also holds your settings, history, and the copied cookies file, so a bug or a future feature handing an arbitrary path to the provider could have leaked them. The provider now exposes only the Talos downloads subfolder inside internal storage, and keeps the public Download/Talos entry for legacy installs. Cache files (extracted caption sidecars) are consumed inside Talos only and are no longer exposed at all. Open and share of finished downloads work as before; SAF and MediaStore downloads were already content URIs and are untouched. A test guards the XML so a root-wide path cannot creep back.
- **272 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.137.0-windows-x64.zip`. Linux: `Talos-v0.137.0-linux-x64.tar.gz`. macOS: `Talos-v0.137.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Di Android, provider berbagi file kini hanya mengekspos unduhan selesai, bukan seluruh folder privat aplikasi.

## Peningkatan

- **FileProvider dipersempit ke output unduhan.** Talos mengekspos file ke aplikasi lain (buka dengan, lembar bagikan) lewat FileProvider Android, dan konfigurasinya sebelumnya memberikan seluruh folder internal dan seluruh folder cache. Root internal itu juga menampung pengaturan, riwayat, dan file cookies hasil salinan, jadi bug atau fitur masa depan yang menyerahkan path sembarang ke provider bisa membocorkannya. Provider kini hanya mengekspos subfolder unduhan Talos di penyimpanan internal, dan tetap menyimpan entri Download/Talos publik untuk instalasi lama. File cache (sidecar caption hasil ekstrak) dikonsumsi di dalam Talos saja dan tidak lagi diekspos sama sekali. Buka dan bagikan unduhan selesai berfungsi seperti sebelumnya; unduhan SAF dan MediaStore sejak awal berupa URI konten dan tidak berubah. Sebuah test menjaga XML ini agar path selebar root tidak kembali masuk.
- **272 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.137.0-windows-x64.zip`. Linux: `Talos-v0.137.0-linux-x64.tar.gz`. macOS: `Talos-v0.137.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
