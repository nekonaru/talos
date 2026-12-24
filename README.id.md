<div align="center">
  <img src="assets/talos-mark.svg" alt="Talos logo" width="120" />
  <h1>Talos: Pengunduh Video dan Audio</h1>
  <p><b>Unduh video dan audio dari internet, dengan playlist, subtitle,<br/>
  metadata tertanam, dan sebuah nama yang layak dijaga.</b></p>

  <a href="https://github.com/nekonaru/talos/releases"><img src="https://img.shields.io/github/v/release/nekonaru/talos?style=flat-square&color=blue" alt="Release" /></a>
  <a href="https://github.com/nekonaru/talos/actions/workflows/ci.yml"><img src="https://github.com/nekonaru/talos/actions/workflows/ci.yml/badge.svg" alt="CI" /></a>
  <img src="https://img.shields.io/badge/Flutter-3.47-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20Desktop-3DDC84?style=flat-square&logo=android&logoColor=white" alt="Platform" />
  <img src="https://img.shields.io/badge/License-MIT-green?style=flat-square" alt="License" />
  <img src="https://img.shields.io/badge/Status-Active-brightgreen?style=flat-square" alt="Status" />
</div>

<br />

[English](README.md) | **Bahasa Indonesia**

> [!NOTE]
> Di Android, file selesai disalin ke folder publik Downloads/Talos secara bawaan, atau ke folder yang kamu pilih di Pengaturan. Di desktop, file masuk ke folder unduhanmu secara bawaan.

---

## Daftar Isi

- [Tentang](#tentang)
- [Fitur](#fitur)
- [Kebutuhan](#kebutuhan)
- [Instalasi](#instalasi)
- [Penggunaan](#penggunaan)
- [Bahasa Tampilan](#bahasa-tampilan)
- [Sumber Data](#sumber-data)
- [Struktur Proyek](#struktur-proyek)
- [Pengembangan](#pengembangan)
- [Pengujian](#pengujian)
- [Continuous Integration](#continuous-integration)
- [Tanya Jawab](#tanya-jawab)
- [Penulis](#penulis)
- [Penyangkalan](#penyangkalan)
- [Lisensi](#lisensi)

---

## Tentang

**Talos** adalah pengunduh video dan audio gratis dan sumber terbuka untuk Android, Windows, macOS dan Linux. (iOS belum didukung: aplikasinya bisa dibangun tetapi mesin unduhnya belum tersedia di sana.) Tunjukkan link dari situs yang didukung, pilih format, dan Talos mengambil serta menyimpan file-nya secara lokal. Mesin pengunduhnya adalah yt-dlp, berjalan in-process di Android lewat Chaquopy dan sebagai binary terkelola atau bawaan sistem di desktop.

> _"Sentinel perunggu untuk video dan lagu yang ingin kamu simpan."_

---

## Fitur

### Unduhan

| Fitur | Deskripsi |
|---------|-------------|
| **Video dan audio** | Unduh dari ribuan situs yang didukung yt-dlp, sebagai video atau audio |
| **Pemilihan format** | Video sampai 2160p, atau audio sebagai MP3, M4A, Opus, FLAC, atau format asli |
| **Kontrol lanjutan per unduhan** | Timpa kecepatan, proxy, dan header HTTP untuk satu unduhan |
| **Tampilan progres** | Persen, kecepatan, ETA, dan posisi playlist, dengan batal dan coba lagi; bar bergerak halus antar tick progres dan pill status cross-fade saat tugas berganti status |
| **Detail tugas** | Salin URL tugas dan lihat log di tahap apa pun, termasuk saat masih berjalan |
| **Antrean berurutan** | Satu unduhan pada satu waktu secara bawaan, agar situs tidak dihajar request paralel |
| **Unduhan paralel (desktop, opt-in)** | Jalankan 2 atau 3 unduhan sekaligus dari Pengaturan; tiap tugas punya sesi, watchdog mandek, dan jalur batal/jeda sendiri. Android selalu satu per satu karena engine tertanamnya memserialkan unduhan |
| **Retry dan mandek** | Backoff retry linier atau eksponensial, plus pengawas untuk unduhan yang berhenti berprogres |
| **Aturan folder** | Arahkan unduhan ke folder otomatis berdasarkan domain situs |
| **Jendela unduhan** | Batasi unduhan baru pada rentang jam tertentu, termasuk rentang lintas malam |
| **Antrean bertahan** | Unduhan tertunda tetap ada setelah aplikasi ditutup dan lanjut dengan pengaturan aslinya |
| **Batal dan coba lagi** | Batalkan tugas mana pun, coba lagi yang gagal atau dibatalkan dengan opsi sama |
| **Jeda dan bersihkan antrean** | Jeda unduhan baru tanpa menghentikan yang berjalan, atau batalkan semua yang masih tertunda |
| **Jeda per tugas** | Jeda atau lanjutkan satu tugas mana pun; file parsialnya tetap di disk sehingga lanjut dapat diteruskan, dan tugas yang dijeda tetap ada setelah aplikasi ditutup |
| **Prioritas antrean** | Pindahkan tugas menunggu ke atas atau bawah, atau kirim satu ke berikutnya dengan Jalankan berikutnya, tanpa mengacak unduhan yang berjalan |
| **Impor URL massal** | Tempel daftar tautan di Unduhan dan antrekan semuanya; satu tautan buruk tidak pernah menghalangi sisanya |
| **Sisa waktu** | Tab Aktif menampilkan estimasi ETA engine yang berjalan, dan ikon Unduhan membawa badge jumlah pekerjaan aktif langsung |
| **Alasan menunggu** | Tab Aktif menjelaskan mengapa unduhan tertunda menunggu, misalnya WiFi, baterai, atau jendela unduhan |
| **Budget coba ulang otomatis** | Kegagalan sementara diulang dengan backoff yang diatur; kegagalan stabil (izin ditolak, disk penuh, URL tidak didukung) tidak dapat retry otomatis karena akan gagal dengan cara yang sama |

### Playlist

| Fitur | Deskripsi |
|---------|-------------|
| **Dukungan playlist penuh** | Ambil link playlist, lihat semua entri beserta durasinya, pilih semua atau sebagian |
| **Progres per item** | Lihat item playlist mana yang sedang diunduh dan berapa yang tersisa |
| **Filter playlist** | Pilih entri otomatis berdasarkan rentang durasi dan teks judul |

### Pemutar

| Fitur | Deskripsi |
| ------------------- | ------------------- |
| **Player bawaan** | Memutar video dan audio selesai di dalam aplikasi, melanjutkan dari posisi terakhir, dan menampilkan bagian yang sudah ter-buffer pada seek bar |
| **Antrean putar** | Transport berikutnya dan sebelumnya (plus tombol N dan P di desktop), maju otomatis dengan kartu hitung mundur up-next, dan sheet antrean putar untuk melompat ke item mana pun |
| **Gesture** | Ketuk dua kali sisi untuk seek 10 detik dengan badge singkat di layar, tengah untuk putar atau jeda; seret vertikal di paruh kanan mengubah volume dengan label di layar; seret horizontal menggeser dengan pratinjau waktu |
| **Caption tertutup** | Sidecar .srt/.vtt (termasuk varian stem.lang) dan stream subtitle tertanam di dalam file media keduanya ditawarkan di menu CC; track tertanam diekstrak saat dipilih. Pilihan diingat per file. Path lokal saja |
| **Kontrol auto-hide** | Kontrol memudar dan menetap setelah 3 detik saat memutar dan bar sistem tersembunyi (immersive); ketuk untuk memunculkannya lagi dengan sedikit naik |
| **Timer tidur dan ulangi A-B** | Jeda setelah 5 sampai 60 menit, atau ulangi bagian yang ditandai sampai dihapus |
| **Fullscreen** | Tombol fullscreen mengunci landscape dengan bar immersive di mobile dan memulihkan semuanya saat keluar |
| **Kecepatan diingat** | Kecepatan putar dibawa antar track dalam antrean |  

### Output File

| Fitur | Deskripsi |
|---------|-------------|
| **Penyematan metadata** | Sematkan judul, artis, sampul album dan metadata lain ke file audio dan video |
| **Thumbnail audio** | Sematkan sampul ke file audio (desktop dengan FFmpeg) |
| **Penyematan subtitle** | Sematkan subtitle ke file video, dengan bahasa yang bisa dipilih |
| **Template nama file** | Atur nama output dengan output template yt-dlp |

### Jaringan dan Filter

| Fitur | Deskripsi |
|---------|-------------|
| **Dukungan proxy** | Lewatkan unduhan lewat proxy HTTP atau SOCKS |
| **Hanya WiFi** | Di Android, antrean unduhan dijeda sampai koneksi WiFi aktif tersedia |
| **Hemat baterai** | Di Android, tahan unduhan baru saat baterai rendah dan perangkat tidak diisi |
| **Hanya saat mengisi** | Di Android, tunggu perangkat dicolok sebelum memulai unduhan tertunda |
| **Bagikan banyak tautan** | Bagikan beberapa URL dari aplikasi lain dan tangani sebagai satu batch |
| **Bantuan offline** | FAQ bawaan untuk pertanyaan umum tentang penyimpanan, penantian, cookie, dan cadangan |
| **Batas kecepatan** | Batasi kecepatan unduh, misal 5M atau 512K |
| **Fragment konkuren** | Percepat unduhan terfragmentasi dengan fragment paralel |
| **aria2c** | Gunakan aria2c sebagai external downloader di desktop bila terpasang |
| **SponsorBlock** | Hapus segmen sponsor, self-promo dan lainnya dari video per kategori |
| **File cookies** | Unduh dari situs yang butuh login dengan file cookies.txt, juga dipakai saat probe agar tautan berlogin bisa diperiksa; di Android, pilih dengan pemilih file sistem dan Talos menyalinnya ke penyimpanan aplikasi |
| **Pemilih bahasa subtitle** | Bila sumber menawarkan subtitle, Configure menampilkan bahasa aslinya dari probe alih-alih menebak dari pengaturan globalmu |
| **Folder per jenis** | Unduhan video dan audio masing-masing dapat punya folder bawaan sendiri di Pengaturan, terpisah dari folder unduhan utama |
| **Header kustom** | Kirim header HTTP tambahan, satu per baris, untuk situs yang membutuhkan Referer tertentu |

### Android

| Fitur | Deskripsi |
|---------|-------------|
| **Mesin tertanam** | yt-dlp berjalan in-process lewat Chaquopy, tanpa tool eksternal |
| **Foreground service** | Unduhan tetap berjalan saat aplikasi di latar belakang |
| **Share ke Talos** | Share link dari aplikasi mana pun langsung ke Talos |
| **Folder unduhan** | File selesai disalin ke Downloads/Talos publik secara bawaan, atau ke folder yang kamu pilih di Pengaturan (SAF); penyimpanan privat aplikasi hanya cadangan |

### Desktop

| Fitur | Deskripsi |
|---------|-------------|
| **Mesin terkelola** | yt-dlp diunduh sekali ke dalam aplikasi dan diperbarui otomatis |
| **Mesin sistem** | Atau gunakan yt-dlp dari PATH bila sudah terpasang |
| **Deteksi FFmpeg** | Otomatis menemukan FFmpeg di PATH, atau atur path kustom |
| **Engine diperbarui bersama aplikasi** | Versi engine ikut setiap rilis Talos; aksi di Pengaturan hanya memperbaiki instalasi yang rusak |
| **Minimalkan ke tray (opt-in)** | Tutup jendela ke ikon tray alih-alih keluar; menu tray membuka aplikasi, menjeda atau melanjutkan antrean, dan benar-benar keluar. Default mati |
| **Drag and drop** | Jatuhkan file teks berisi tautan (atau tautan) ke jendela untuk mengantrekan URL-nya |
| **Tautan warm-start** | Meluncurkan Talos lagi dengan tautan saat aplikasi sudah berjalan meneruskan tautan ke jendela yang berjalan dan memfokuskannya, alih-alih membuka jendela kedua |
| **Entri desktop Linux** | `packaging/talos.desktop` disertakan di repo untuk instalasi manual dari tarball |

### Tampilan dan Bahasa

| Fitur | Deskripsi |
|---------|-------------|
| **Desain gelap hangat** | Tema gelap hangat dengan aksen perunggu, plus mode terang dan mengikuti sistem |
| **Token desain bersama** | Spacing, radius, warna status semantik, dan animasi yang mengikuti reduced motion |
| **Penyiapan cepat** | Daftar kecil yang bisa ditutup untuk izin, kesiapan engine, dan unduhan pertama |
| **Folder penyimpanan** | Wawasan mengelompokkan unduhan selesai per folder beserta jumlah dan ukuran |
| **Jaga penyimpanan** | Tahan unduhan baru saat ruang kosong di bawah ambang pilihan |
| **Chip status** | Beranda menampilkan WiFi, pengisian daya, dan baterai rendah di Android |
| **Kepadatan adaptif** | Pilih kartu ringkas atau nyaman, dengan getar opsional pada aksi utama |
| **Warna aksen** | Lima warna aksen: bronze, laurel, aegean, oxblood, marble |
| **Antarmuka dwibahasa** | English (bawaan) dan Bahasa Indonesia, dapat diganti di dalam aplikasi di Pengaturan atau dari bahasa sistem |
| **Kurangi motion** | Sakelar dalam aplikasi yang mematikan animasi walau sistem mengizinkannya, dihormati daftar, player, skeleton, dan intro; animasi masuk daftar juga hanya bermain sekali per item |
| **Tema AMOLED** | Latar hitam pekat di mode gelap untuk layar OLED |

### Lainnya

| Fitur | Deskripsi |
|---------|-------------|
| **Perintah kustom** | Jalankan yt-dlp dengan template argumen buatanmu sendiri, kelola di dalam aplikasi |
| **Riwayat** | Unduhan selesai dengan pencarian, urutan, filter jenis dan periode, favorit, koleksi, dan hapus banyak, dengan path file, ukuran, dan tanggal |
| **Retensi riwayat** | Opsional menghapus baris riwayat lama saat aplikasi dibuka tanpa menghapus file di penyimpanan |
| **Bersih file sementara** | Hapus sisa unduhan parsial dan file tmp agar penyimpanan tetap ringan |
| **Lisensi runtime** | Daftar eksplisit lisensi engine dan komponen native yang dipakai Talos |
| **Cadangkan dan pulihkan** | Ekspor pengaturan, riwayat, tautan tersimpan, preset, perintah, dan antrean tertunda sebagai JSON portabel, lalu pulihkan di perangkat yang sama atau yang baru, setelah dialog tinjauan menampilkan tanggal ekspor dan hitungan bagian |
| **Ekspor CSV** | Ekspor riwayat unduhan selesai sebagai file CSV yang ramah spreadsheet |
| **Aksi file** | Ubah nama atau pindahkan file selesai, dan kelola file subtitle dari riwayat |
| **Geser hapus** | Geser entri selesai (atau item terbaru di Beranda) untuk menghapus baris riwayatnya, dengan Urungkan |
| **Detail playlist** | Lihat entri playlist dalam bottom sheet berisi nomor, judul, dan durasi |
| **Pintasan aplikasi** | Tahan ikon Android untuk Cari tautan, Unduhan, dan Jeda antrean |
| **Pencarian terpadu** | Cari tautan tersimpan dan unduhan terbaru dari Beranda (riwayat cocok dengan judul, URL, dan uploader), dengan status tanpa hasil |
| **Grafik kecepatan** | Sparkline kecepatan langsung pada kartu tugas yang berjalan |
| **Diagnostik** | Status engine dan antrean hanya-baca, ringkasan sesi berisi versi aplikasi dan hitungan antrean yang tersalin sebagai teks biasa untuk laporan dukungan, plus penampil log crash dengan salin dan bersihkan |
| **Kesalahan bahasa sederhana** | Kegagalan engine umum (HTTP 403/404/410/429, tautan tidak didukung, format hilang, masalah jaringan, mandek) dijelaskan di aplikasi dalam bahasamu, baik pada error probe maupun kartu tugas |
| **Impor riwayat CSV** | Pulihkan baris riwayat dari CSV yang pernah diekspor |
| **Ukuran teks** | Pilih skala teks minimum terpisah dari pengaturan sistem |
| **Ekspor M3U** | Ekspor entri playlist terpilih sebagai file M3U |
| **Ekspor HTML** | Bagikan daftar selesai sebagai halaman HTML mandiri |
| **Ubah nama massal** | Ubah nama beberapa file selesai dengan pola indeks |
| **Bagikan banyak** | Bagikan beberapa file selesai sekaligus dari mode pilih |
| **Cari duplikat** | Hapus baris riwayat duplikat yang lebih lama tanpa menghapus file |
| **Ubah tautan tersimpan** | Salin, ubah, atau buka tautan tersimpan langsung dari daftar |
| **Tag tautan tersimpan** | Tambahkan tag pada tautan tersimpan dan filter daftar berdasarkan tag |
| **Mulai terjadwal** | Atur tanggal dan jam untuk satu unduhan dimulai |
| **Impor/ekspor antrean** | Salin atau pulihkan antrean tertunda sebagai JSON terpisah |
| **Simpan semua tautan** | Tambahkan semua URL yang terdeteksi dari teks tempelan sekaligus |
| **Preset otomatis per situs** | Preset yang disimpan dengan pola situs (misalnya youtube.com) menerapkan dirinya sendiri saat kamu mengonfigurasi tautan dari situs itu, termasuk subdomain |
| **Mode privat** | Lewati riwayat sama sekali bila diinginkan |
| **Tumpukan tautan** | Tumpuk tautan satu per satu sebagai chip bernomor di Beranda, lalu unduh semuanya lewat antrean |
| **Sheet progres batch** | Fetch All menampilkan sheet status langsung per tautan (menunggu, probing, antre, gagal) |
| **Unduh cepat** | Tekan lama Fetch untuk langsung probe dan antre dengan pengaturan bawaan, melewati Configure |
| **Command palette** | Ctrl/Cmd+K mencari tindakan global: lompat tab, jeda antrean, retry semua, diagnostics |
| **Koleksi** | Kelompokkan item selesai ke koleksi bernama, filter berdasarkan koleksi, dan tetapkan massal dari mode pilih |
| **Tampilan grid** | Toggle daftar/grid tab Selesai, diingat antar peluncuran |
| **Ekstra Wawasan** | Heatmap aktivitas 30 hari, perbandingan aktivitas minggu ke minggu, streak unduhan, gauge penyimpanan, dan pemeriksaan file hilang |
| **Hapus otomatis file lama** | Opsional menghapus file dan baris lewat 30, 90, atau 365 hari (default mati) |
| **Cadangan otomatis** | Opsional menyimpan backup JSON lengkap ke folder unduhanmu sekali seminggu |
| **Situs teratas** | Wawasan menampilkan situs unduhan terbanyakmu beserta jumlah dan ukurannya |
| **Ekspor pengaturan saja** | Salin atau bagikan hanya pengaturanmu sebagai JSON portabel, tanpa riwayat atau tautan |
| **Urutkan tautan tersimpan** | Pindahkan tautan tersimpan ke atas atau bawah; urutan bertahan setelah aplikasi ditutup |
| **Urungkan penghapusan** | Menghapus baris riwayat, tautan tersimpan, atau preset menawarkan Urungkan selama beberapa detik |
| **Tinjau izin** | Lihat status izin notifikasi dan penyimpanan serta buka pengaturan sistem dari aplikasi |
| **Deep link dan open-with** | Tautan yang dibuka dengan Talos masuk ke kolom ambil, termasuk tautan `talos://download?url=...`; Talos muncul di pemilih open-with tanpa menggantikan browser bawaanmu |
| **Widget home screen** | Widget antrean menampilkan unduhan yang berjalan, progresnya, dan jumlah antrean; ketuk untuk membuka aplikasi |
| **Picture-in-picture** | Menekan Home saat video diputar di player bawaan mengecilkan player ke jendela PiP melayang, dan player punya tombol PiP eksplisit di Android |
| **Ikon themed** | Ikon themed Android 13+ memakai siluet monokrom turunan mark Talos (topeng alpha), diwarnai palet wallpaper kamu |
| **Kontrol media session** | Saat player bawaan terbuka, kontrol transport lockscreen dan notifikasi (putar, jeda, berikutnya, sebelumnya, seek) mengendalikan pemutaran |

---

## Kebutuhan

| Dependensi | Versi Minimum | Catatan |
|------------|-----------------|-------|
| **Flutter** | 3.47 (Dart 3.13) | Diperlukan hanya untuk build dari source |
| **JDK** | 17 | Diperlukan hanya untuk build dari source |
| **Android SDK** | API 24 | Diperlukan hanya untuk build dari source |
| **Perangkat atau emulator Android** | Android 7.0 (API 24) | Diperlukan untuk menjalankan di Android |
| **FFmpeg** | Build terbaru | Desktop saja, diperlukan untuk penyematan metadata, thumbnail dan subtitle |
| **aria2c** | Build terbaru | Desktop saja, external downloader opsional |

> [!TIP]
> Kalau kamu hanya ingin memakai aplikasinya, kamu tidak perlu Flutter, JDK atau Android SDK. Unduh APK dari halaman [Releases](https://github.com/nekonaru/talos/releases) saja.

### Belum pernah pakai terminal? Mulai dari sini

<details>
<summary><b>Cara membuka terminal di Windows</b></summary>

1. Tekan tombol **Windows**, ketik `PowerShell`, lalu tekan **Enter**
2. Jendela biru terbuka. Di situlah kamu mengetik perintah
3. Setiap perintah `flutter ...` atau `git ...` di panduan ini diketik di jendela itu, diikuti **Enter**

</details>

---

## Instalasi

### Opsi A: Unduh rilis siap pakai (paling mudah)

1. Buka halaman [Releases](https://github.com/nekonaru/talos/releases)
2. Unduh file untuk platformmu:
   - Android: `app-release.apk` (universal, untuk perangkat Android 64-bit)
   - Windows: `Talos-v0.135.0-windows-x64.zip`
   - Linux: `Talos-v0.135.0-linux-x64.tar.gz`
   - macOS: `Talos-v0.135.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka)
3. Khusus Android: buka APK, izinkan instalasi dari sumber tidak dikenal bila ditanya, berikan izin notifikasi

> [!NOTE]
> Mesin Android membundel Python 3.14 runtime, yang membutuhkan perangkat Android 64-bit ARM64 dan Android 7.0 atau lebih baru. Build macOS tidak ditandatangani: klik kanan aplikasinya dan pilih Open pertama kali, atau izinkan di System Settings > Privacy & Security.

> [!IMPORTANT]
> Izin notifikasi diperlukan untuk foreground download service di Android 13 ke atas. Tanpa itu, unduhan tetap berjalan tapi sistem menyembunyikan notifikasi unduhan.

#### Jika Android berkata "paket tampaknya tidak valid"

Setiap APK rilis dibangun oleh CI, ditandatangani dengan kunci Talos, diverifikasi dengan `apksigner`, dan diterbitkan dengan checksum SHA-256. Jika instalasi gagal di ponsel, hampir selalu salah satu dari ini penyebabnya:

1. **File salah.** Satu-satunya aset Android di rilis Talos adalah `app-release.apk` (sekitar 69 MB). APK lama atau bernama lain di folder Download bukan dari proyek ini.
2. **Download tidak lengkap.** Unduh ulang dengan koneksi stabil. Bandingkan SHA-256 file di ponsel dengan checksum di catatan rilis jika installer terus menolak.
3. **Perangkat 32-bit.** Talos membutuhkan perangkat 64-bit ARM64. Cek Pengaturan > Tentang ponsel; jika prosesornya 32-bit, APK tidak bisa dipasang.
4. **Aplikasi lama bentrok.** Jika ada build Talos dari sumber lain yang terpasang, hapus dulu, lalu pasang APK resmi. Build dengan kunci tanda tangan berbeda tidak bisa dijadikan pembaruan.

Talos tidak ada di Play Store, jadi Play Protect mungkin memberi peringatan sumber tidak dikenal. Ini wajar untuk instalasi APK langsung.

### Opsi B: Build dari source (untuk pengembangan / membaca atau mengubah kode)

#### 1. Ambil kode proyek

<details>
<summary><b>Saya punya Git</b></summary>

```bash
git clone https://github.com/nekonaru/talos.git
cd talos
```

</details>

<details>
<summary><b>Saya tidak punya Git</b></summary>

1. Buka halaman repositori di GitHub
2. Klik tombol hijau **`Code`**, pilih **`Download ZIP`**
3. Ekstrak ZIP ke folder pilihanmu
4. Di terminal, masuk ke folder hasil ekstrak, misalnya:

```bash
cd Downloads/talos-main
```

</details>

#### 2. Pasang dependensi dan verifikasi

```bash
flutter pub get
flutter gen-l10n
flutter analyze
```

> [!IMPORTANT]
> `flutter analyze` harus melaporkan **No issues found**.

#### 3. Build

```bash
# Android
flutter build apk --release

# Windows
flutter build windows --release

# Linux
flutter build linux --release

# macOS
flutter build macos --release
```

---

## Penggunaan

### Peluncuran pertama

1. Buka aplikasi. Tab Beranda meminta sebuah link
2. Tempel link video atau playlist dan tekan **Ambil**
3. Di layar konfigurasi, pilih video atau audio, pilih kualitas, lalu tekan **Unduh**
4. Pantau progres di tab **Unduhan**

> [!NOTE]
> Talos mengunduh file. Ia tidak melakukan streaming. Penggunaan yang sah adalah tanggung jawabmu.

### Pemakaian sehari-hari

- Pantau progres di tab **Unduhan**, batalkan atau coba lagi tugas di sana
- Tumpuk tautan satu per satu di Beranda (atau tekan lama **Ambil** untuk antrean instan), lalu tekan **Ambil semua**
- Tekan **Ctrl+K** di desktop untuk berpindah tab dan tindakan antrean tanpa mouse
- Jelajahi unduhan selesai di tab **Unduhan**, bagian Selesai
- Buka file lewat menu konteks: **Buka**, **Lihat di folder**, **Bagikan**, **Hapus dari daftar**, atau **Hapus file**
- Kelola unduhan dan opsi di **Pengaturan**
- Jalankan perintah yt-dlp buatanmu dari **Pengaturan > Perintah kustom**

---

## Bahasa Tampilan

Antarmuka aplikasi tersedia dalam **English** (bawaan) dan **Bahasa Indonesia**.

1. Buka **Pengaturan**
2. Gulir ke bagian tampilan
3. Pilih **Sistem**, **English**, atau **Bahasa Indonesia**; pilihan langsung diterapkan, terpisah dari bahasa sistem

---

## Sumber Data

Talos hanya online untuk mengambil media yang kamu minta dan untuk mengirim request anonim bila kamu mengaturnya. Sumber yang dipakai:

| Tujuan | Sumber |
|---------|--------|
| Dukungan situs dan format | Situs yang didukung yt-dlp |
| Segmen SponsorBlock | SponsorBlock API, bila kamu mengaktifkannya di Pengaturan |
| Metadata dan thumbnail | Situs yang sedang kamu unduh |
| Cookies | File cookies.txt milikmu sendiri, bila diatur |
| Pemeriksaan pembaruan aplikasi | GitHub Releases API proyek ini, hanya saat kamu mengetuk Cek pembaruan di Pengaturan |
| Pembaruan engine terkelola | Rilis GitHub yt-dlp, dan build FFmpeg gyan.dev berversi yang di-pin di Windows (SHA-256-nya ada di dalam Talos), hanya saat kamu memperbaiki atau memperbarui engine di Pengaturan. FFmpeg terkelola adalah build essentials GPLv3, dijalankan sebagai proses terpisah (tidak pernah di-link ke Talos); pasang FFmpeg sendiri bila kamu menginginkan lisensi lain |

> [!NOTE]
> Talos tidak mengunggah unduhan atau data kamu ke mana pun. Unduhan berjalan langsung dari situs sumber ke perangkatmu.

---

## Struktur Proyek

```
talos/
├── lib/
│   ├── main.dart                 # titik masuk, membuat download manager
│   ├── app.dart                  # MaterialApp, tema, lokal
│   ├── app_scope.dart            # InheritedNotifier untuk state bersama
│   ├── core/                     # engine, store, antrean, layanan
│   │   ├── engine/               # interface engine, desktop dan Android (Chaquopy)
│   │   ├── download_manager.dart # antrean berurutan dengan batal/coba lagi
│   │   ├── settings_store.dart   # pengaturan disimpan sebagai JSON
│   │   ├── history_store.dart    # catatan unduhan selesai
│   │   ├── command_template_store.dart
│   │   └── theme.dart            # palet, warna aksen, tipografi
│   ├── screens/                  # home, configure, downloads, player, insights, settings, commands, diagnostics, about, intro
│   ├── widgets/                  # kartu bersama, pill, thumbnail, empty state
├── l10n/                     # app_en.arb (English), app_id.arb (Bahasa Indonesia)
│   └── gen/                      # lokalisasi hasil generate (jangan diedit manual)
├── android/                      # build Android (Chaquopy, foreground service)
├── ios/, windows/, macos/, linux/# platform lain (Windows butuh Visual Studio)
├── assets/                       # master logo dan font
├── packaging/                    # entri desktop Linux
├── test/                         # unit dan widget test
├── l10n.yaml                     # konfigurasi lokalisasi
├── BRAND.md                      # panduan merek
├── LICENSE                       # MIT License
├── README.md                     # dokumentasi (English)
└── README.id.md                  # dokumentasi (Bahasa Indonesia)
```

---

## Pengembangan

### Menambah string baru yang terlihat pengguna

1. Tambahkan key ke `lib/l10n/app_en.arb` (English) dan `lib/l10n/app_id.arb` (Bahasa Indonesia)
2. Jalankan `flutter gen-l10n`
3. Pakai lewat `AppLocalizations.of(context)!.namaKey`

> [!WARNING]
> File di dalam `lib/gen/` adalah hasil generate. Jangan diedit manual. Ubah file `.arb` lalu jalankan `flutter gen-l10n`.

### Menambah layar baru

1. Buat layarnya di `lib/screens/`
2. Tambahkan ke `lib/screens/shell.dart` bila masuk navigasi
3. Tambahkan string yang diperlukan ke kedua file `.arb` dan jalankan `flutter gen-l10n`

---

## Pengujian

Verifikasi sebelum setiap push, semuanya harus bersih:

```bash
flutter gen-l10n
flutter analyze
flutter test
```

| Pemeriksaan | Syarat |
|-------|-------------|
| `flutter gen-l10n` | Harus berjalan tanpa error |
| `flutter analyze` | Harus melaporkan **No issues found** (nol error, nol warning) |
| `flutter test` | Harus lolos seluruh suite (unit dan widget test) |
| `python -m unittest discover -s python_tests` | Harus lolos; menguji helper murni mesin Python Android di Python desktop |

Lint ditegakkan lewat `analysis_options.yaml` (flutter_lints). Action CI
dipin ke commit SHA (tag tetap sebagai komentar), bukan tag versi yang
mengambang.

---

## Continuous Integration

| Workflow | Fungsi |
|----------|---------|
| `ci.yml` | Analyze, test dengan coverage (diunggah sebagai artifact) dan build di setiap push dan pull request; pada tag versi, juga mengemas dan menerbitkan GitHub Release (APK, Windows, Linux, macOS) dari `release-notes-vX.Y.Z.md` di root repo |

---

## Tanya Jawab

<details>
<summary><b>Unduhan macet di 0%?</b></summary>

Coba kualitas yang lebih kecil atau lebih umum dulu. Beberapa situs membatasi atau memblokir request tanpa cookies. Aktifkan file cookies.txt di Pengaturan bila situsnya butuh login.

</details>

<details>
<summary><b>Buka tidak melakukan apa-apa dengan filenya?</b></summary>

File selesai disalin ke folder publik Downloads/Talos secara bawaan di Android (atau folder yang kamu pilih di Pengaturan), jadi file manager mana pun dapat membukanya langsung. Pakai **Bagikan** untuk menyerahkan file ke aplikasi lain.

</details>

<details>
<summary><b>Gabungan video dan audio atau subtitle tidak berfungsi?</b></summary>

Android membundel FFmpegKit, jadi stream terpisah bergabung tanpa penyiapan. Di desktop, pasang FFmpeg atau atur path-nya di Pengaturan (Windows juga dapat mengunduh salinan terkelola).

</details>

<details>
<summary><b>Bagaimana cara mengganti bahasa?</b></summary>

Buka Pengaturan > Tampilan dan pilih Sistem, English, atau Bahasa Indonesia. Pilihan dalam aplikasi langsung diterapkan dan menang atas bahasa sistem.

</details>

<details>
<summary><b>Kenapa APK-nya besar?</b></summary>

APK Android membundel Python runtime dan yt-dlp, ongkos jujur dari mesin yang bekerja tanpa tool eksternal.

</details>

---

## Penulis

<div align="center">

| [![Nicolas Dwi Dharma](https://github.com/nekonaru.png?size=100)](https://github.com/nekonaru) |
|:---:|
| **Nicolas Dwi Dharma** |
| [github.com/nekonaru](https://github.com/nekonaru) |

</div>

---

## Penyangkalan

Talos adalah proyek sumber terbuka independen dan tidak berafiliasi dengan yt-dlp, FFmpeg, Chaquopy, SponsorBlock, atau situs mana pun tempat kamu mengunduh. Kamu bertanggung jawab mematuhi syarat penggunaan situs yang kamu pakai dan hukum yang berlaku untukmu. Talos tidak menghosting, mengindeks atau mendistribusikan konten apa pun.

---

## Lisensi

Didistribusikan di bawah **MIT License**. Lihat [`LICENSE`](LICENSE) untuk informasi lebih lanjut.
