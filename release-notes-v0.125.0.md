# English

The 7-day activity bars in Insights now grow in with a small stagger the first time you open the tab.

## Improvements

- **Activity bars enter once.** The bars used to appear at full height. They now rise from the baseline with a 40 ms per-bar stagger and the emphasized curve, then stay static. Because the Insights list is lazy and the tab stays mounted, a once-per-screen flag stops the entrance from replaying every time the card is scrolled back into view; later data changes still animate through the existing container.
- **Reduced motion respected.** With animation disabled the bars render at their final height immediately.
- **234 tests passing**, analyzer clean and zero em/en dashes.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.125.0-windows-x64.zip`. Linux: `Talos-v0.125.0-linux-x64.tar.gz`. macOS: `Talos-v0.125.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Bar aktivitas 7 hari di Wawasan kini tumbuh dengan stagger kecil saat tab pertama kali dibuka.

## Peningkatan

- **Bar aktivitas masuk sekali.** Bar sebelumnya langsung tampil penuh. Kini naik dari garis dasar dengan jeda 40 ms per bar dan kurva emphasized, lalu diam. Karena daftar Wawasan lazy dan tab tetap ter-mount, flag sekali-per-layar mencegah entrance diputar ulang setiap kali kartu kembali ke viewport; perubahan data berikutnya tetap dianimasikan oleh container yang sudah ada.
- **Kurangi motion dihormati.** Saat animasi dimatikan, bar langsung tampil di tinggi akhirnya.
- **234 test lulus**, analyzer bersih, dan nol em/en dash.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.125.0-windows-x64.zip`. Linux: `Talos-v0.125.0-linux-x64.tar.gz`. macOS: `Talos-v0.125.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
