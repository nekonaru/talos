# English

Smoother lists and motion that respects your settings everywhere: entrances play once per item, the player fade honors reduce-motion, and the intro follows the in-app switch.

## Improvements

- **List entrances play once.** Finished downloads (list and grid) reused the entrance animation every time an item scrolled back into view, because lazy lists recycle their children. They now use the same first-appearance guard as the task list: fade and rise on first display only, then render instantly. Home recent cards gain the same entrance, so all three lists settle in consistently.
- **Player controls respect reduce-motion.** The controls fade ignored the setting and always animated over 150 ms. It now drops to zero duration when motion is off and uses the emphasized curve otherwise, matching tab transitions.
- **Intro follows the in-app switch.** The intro read only the system animation flag. It now checks the in-app reduce-motion override first (negated correctly: the override is an enabled flag), so the switch the user set in Settings is honored from the very first frame.
- **Skeleton pulse stops cleanly.** Turning motion off while a skeleton pulses left the ticker running behind a static box. The controller now stops (deferred past the build phase, where mutating it would be unsafe).
- **224 tests passing**, analyzer clean and zero em/en dashes, including widget tests for the stagger instant-render path and the intro override fast path.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.113.0-windows-x64.zip`. Linux: `Talos-v0.113.0-linux-x64.tar.gz`. macOS: `Talos-v0.113.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Daftar yang lebih halus dan gerak yang menghormati pengaturanmu di mana-mana: animasi masuk hanya bermain sekali per item, fade player menghormati kurangi motion, dan intro mengikuti sakelar dalam aplikasi.

## Peningkatan

- **Animasi masuk daftar bermain sekali.** Unduhan selesai (daftar dan grid) memakai ulang animasi masuk setiap kali item kembali masuk layar, karena daftar lazy mendaur ulang child-nya. Kini memakai guard penampilan pertama yang sama dengan daftar tugas: memudar dan naik hanya saat pertama tampil, lalu langsung render. Kartu recent di Home mendapat animasi masuk yang sama, sehingga ketiga daftar menetap secara konsisten.
- **Kontrol player menghormati kurangi motion.** Fade kontrol sebelumnya mengabaikan pengaturan dan selalu menganimasikan selama 150 ms. Kini durasinya nol saat motion mati dan memakai kurva emphasized sebaliknya, sama seperti transisi tab.
- **Intro mengikuti sakelar dalam aplikasi.** Intro sebelumnya hanya membaca flag animasi sistem. Kini memeriksa override kurangi motion dalam aplikasi lebih dulu (dinegasikan dengan benar: override adalah flag enabled), sehingga sakelar yang diatur pengguna di Pengaturan dihormati sejak frame pertama.
- **Pulse skeleton berhenti dengan bersih.** Mematikan motion saat skeleton berdenyut membuat ticker tetap berjalan di belakang box statis. Controller kini berhenti (ditunda melewati fase build, saat mengubahnya tidak aman).
- **224 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test widget untuk jalur render instan stagger dan jalur cepat override intro.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.113.0-windows-x64.zip`. Linux: `Talos-v0.113.0-linux-x64.tar.gz`. macOS: `Talos-v0.113.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
