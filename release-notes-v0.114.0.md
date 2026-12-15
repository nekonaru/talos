# English

Bottom sheets join the shared radius scale, a dead design token is removed, and the last CI action moves to a supported runtime.

## Improvements

- **Sheet radius from tokens.** Bottom sheets were the one surface still using the platform default corner radius (28). They now use the shared sheet token (top corners at 20, matching dialogs), so sheets, dialogs, and cards follow one radius scale.
- **Dead elevation token removed.** The hand-rolled shadow scale had no callers: surfaces are flat (outlined cards, tonal containers) and Material elevation handles the little shadow there is. Removing it keeps the token file to values the app actually uses.
- **download-artifact v7.** The release job was the last step still flagged for a deprecated Node 20 runtime. v7 was checked against its release notes first: it only defaults to Node 24 (v6 still defaulted to Node 20, and v8 changes download behavior for direct uploads, which this pipeline does not use). Uploads stay on v5 and permissions are unchanged.
- **225 tests passing**, analyzer clean and zero em/en dashes, including a theme test that pins sheet and dialog radii to the tokens.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.114.0-windows-x64.zip`. Linux: `Talos-v0.114.0-linux-x64.tar.gz`. macOS: `Talos-v0.114.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Bottom sheet bergabung ke skala radius bersama, token desain mati dihapus, dan action CI terakhir berpindah ke runtime yang didukung.

## Peningkatan

- **Radius sheet dari token.** Bottom sheet adalah satu-satunya permukaan yang masih memakai radius sudut default platform (28). Kini memakai token sheet bersama (sudut atas 20, sama dengan dialog), sehingga sheet, dialog, dan kartu mengikuti satu skala radius.
- **Token elevation mati dihapus.** Skala shadow buatan tangan tidak punya pemanggil: permukaan datar (kartu beroutline, container tonal) dan elevation Material menangani shadow yang ada. Menghapusnya menjaga file token hanya berisi nilai yang benar-benar dipakai aplikasi.
- **download-artifact v7.** Job release adalah langkah terakhir yang masih ditandai runtime Node 20 deprecated. v7 diperiksa release notes-nya lebih dulu: hanya menjadikan Node 24 sebagai default (v6 masih default Node 20, dan v8 mengubah perilaku unduhan untuk direct upload yang tidak dipakai pipeline ini). Upload tetap di v5 dan izin tidak berubah.
- **225 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test theme yang mengunci radius sheet dan dialog ke token.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.114.0-windows-x64.zip`. Linux: `Talos-v0.114.0-linux-x64.tar.gz`. macOS: `Talos-v0.114.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
