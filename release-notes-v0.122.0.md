# English

The download list moves more smoothly: status pills cross-fade their icon and tint, and progress bars glide between ticks.

## Improvements

- **Animated status pill.** When a task changes state (queued to running, running to failed, and so on) the pill's icon cross-fades and scales into place and its tint eases to the new status color, instead of snapping. The final state is always set directly; the animation only softens the change, so a rapid double change never leaves a stale label.
- **Gliding progress bar.** Progress arrives in roughly ten ticks per second, so the bar used to step. It now eases linearly to each new value, which reads as continuous movement. Screen readers still hear the exact target percent, not an in-between value.
- **Reduced motion respected.** Both transitions collapse to an instant swap when the in-app switch or the system setting disables animation.
- **234 tests passing**, analyzer clean and zero em/en dashes, including a widget test that swaps the pill icon and checks the zero-duration path under reduced motion.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.122.0-windows-x64.zip`. Linux: `Talos-v0.122.0-linux-x64.tar.gz`. macOS: `Talos-v0.122.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Daftar unduhan bergerak lebih halus: pill status cross-fade ikon dan warnanya, dan bar progres meluncur antar tick.

## Peningkatan

- **Pill status beranimasi.** Saat tugas berganti status (antre ke berjalan, berjalan ke gagal, dan seterusnya) ikon pill cross-fade dan membesar ke tempatnya serta warnanya bergeser halus ke warna status baru, alih-alih berganti mendadak. State final selalu diset langsung; animasi hanya memperhalus perubahan, jadi dua perubahan cepat tidak pernah menyisakan label lama.
- **Bar progres meluncur.** Progres datang sekitar sepuluh tick per detik, sehingga bar sebelumnya melompat-lompat. Kini nilainya dianimasikan linear ke nilai baru, yang terbaca sebagai gerakan kontinu. Pembaca layar tetap mendengar persen target yang tepat, bukan nilai antara.
- **Kurangi motion dihormati.** Kedua transisi langsung berganti instan saat sakelar dalam aplikasi atau pengaturan sistem mematikan animasi.
- **234 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test widget yang menukar ikon pill dan memeriksa jalur durasi nol saat kurangi motion.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.122.0-windows-x64.zip`. Linux: `Talos-v0.122.0-linux-x64.tar.gz`. macOS: `Talos-v0.122.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
