# Changelog

Semua perubahan penting pada proyek ini didokumentasikan di file ini.

Format mengikuti [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Versi terbaru ada di atas.

## v0.137.0

Di Android, provider berbagi file kini hanya mengekspos unduhan selesai, bukan seluruh folder privat aplikasi.

### Peningkatan

- **FileProvider dipersempit ke output unduhan.** Talos mengekspos file ke aplikasi lain (buka dengan, lembar bagikan) lewat FileProvider Android, dan konfigurasinya sebelumnya memberikan seluruh folder internal dan seluruh folder cache. Root internal itu juga menampung pengaturan, riwayat, dan file cookies hasil salinan, jadi bug atau fitur masa depan yang menyerahkan path sembarang ke provider bisa membocorkannya. Provider kini hanya mengekspos subfolder unduhan Talos di penyimpanan internal, dan tetap menyimpan entri Download/Talos publik untuk instalasi lama. File cache (sidecar caption hasil ekstrak) dikonsumsi di dalam Talos saja dan tidak lagi diekspos sama sekali. Buka dan bagikan unduhan selesai berfungsi seperti sebelumnya; unduhan SAF dan MediaStore sejak awal berupa URI konten dan tidak berubah. Sebuah test menjaga XML ini agar path selebar root tidak kembali masuk.
- **272 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.137.0-windows-x64.zip`. Linux: `Talos-v0.137.0-linux-x64.tar.gz`. macOS: `Talos-v0.137.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.136.0

Di desktop, password proxy dan token header kustom kini tidak lagi muncul di command line proses yt-dlp.

### Peningkatan

- **Rahasia dikirim lewat file config di desktop.** URL proxy (yang bisa berisi password) dan header kustom (yang bisa membawa token) sebelumnya dikirim sebagai argumen command line ke proses yt-dlp, tempat proses lokal lain di Windows, macOS, atau Linux bisa membacanya dari daftar proses. Probe dan unduhan desktop kini menulis nilai itu ke file sementara di folder privat aplikasi, meneruskannya dengan --config-locations, dan menghapus file itu saat run selesai, sehingga rahasia tidak pernah masuk ke command line. Ini terverifikasi terhadap binary yt-dlp yang di-pin: config yang menunjuk ke proxy mati menghasilkan error koneksi proxy yang cocok. Android menjalankan engine di dalam proses, jadi command line-nya tidak pernah mengekspos nilai ini dan tidak berubah. Tidak ada perubahan perilaku lain: proxy dan header yang sama dipakai, hanya lewat file.
- **271 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test bahwa rahasia meninggalkan argv sepenuhnya saat path config dipakai, dan isi config di-quote sehingga nilai rekayasa tidak bisa menyisipkan opsi tambahan.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.136.0-windows-x64.zip`. Linux: `Talos-v0.136.0-linux-x64.tar.gz`. macOS: `Talos-v0.136.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.135.0

Unduhan FFmpeg terkelola di Windows kini di-pin ke satu build tertentu dengan checksum di dalam aplikasi.

### Peningkatan

- **Unduhan FFmpeg di-pin dan diverifikasi di dalam aplikasi.** Pengguna Windows yang membiarkan Talos mengambil salinan FFmpeg terkelola sebelumnya menerima build "terbaru" yang bergulir dari gyan.dev, diperiksa terhadap file checksum dari host yang sama dengan binary-nya. Talos kini mengunduh satu build bernama (ffmpeg 9.0.2 essentials) dan memverifikasinya terhadap SHA-256 yang ada di dalam aplikasi, diambil dari checksum terbitan build itu dan dikonfirmasi lewat unduhan lokal penuh, sehingga manipulasi saat unduhan gagal dengan aman. Update FFmpeg kini datang lewat rilis Talos, sama seperti pin engine yt-dlp. Salinan terkelola yang sudah berfungsi tidak diubah, dan kamu tetap bisa memasang FFmpeg sendiri dan menunjukkannya di Pengaturan.
- **268 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test bahwa URL FFmpeg menyebut versi yang di-pin dan tetap di gyan.dev lewat HTTPS.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.135.0-windows-x64.zip`. Linux: `Talos-v0.135.0-linux-x64.tar.gz`. macOS: `Talos-v0.135.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.134.0

Ekspor backup kini menyembunyikan rahasia secara default: password proxy dan header kustom dihapus kecuali kamu mencentang kotaknya.

### Peningkatan

- **Rahasia dihapus dari backup yang dibagikan.** Dialog Ekspor backup dan Ekspor pengaturan kini menampilkan JSON dengan password proxy disamarkan dan header kustom dihapus (di pengaturan dan di setiap request antrean), karena payload itu biasanya ditempel atau dibagikan. Kotak centang, mati secara default, menampilkan payload lengkap berisi rahasia saat kamu butuh salinan utuh. Backup otomatis mingguan di perangkatmu sendiri tetap memuat semuanya, jadi tidak ada data yang hilang diam-diam.
- **267 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test yang meredaksi pengaturan dan request antrean sambil menjaga field non-rahasia tetap bisa dipulihkan.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.134.0-windows-x64.zip`. Linux: `Talos-v0.134.0-linux-x64.tar.gz`. macOS: `Talos-v0.134.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.133.0

Baris cookies kini menampilkan isi file tersimpan: domain, jumlah cookie, dan kapan terakhir berubah.

### Peningkatan

- **Detail file cookies.** Di bawah path cookies, Pengaturan kini menampilkan domain di file (tiga pertama, lalu jumlah sisanya), berapa banyak cookie, dan tanggal terakhir file diubah. Dibaca dari file Netscape dengan parser teruji yang melewati komentar dan baris rusak, jadi kamu bisa tahu sekilas apakah file masih relevan sebelum unduhan gagal di halaman login.
- **266 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk parser ringkasan cookies.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.133.0-windows-x64.zip`. Linux: `Talos-v0.133.0-linux-x64.tar.gz`. macOS: `Talos-v0.133.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.132.0

Fase 4 audit, bagian pertama: log dan diagnostik yang disalin menyamarkan kredensial, dan rilis menerbitkan checksum aset.

### Peningkatan

- **Rahasia disamarkan di log.** Log tugas (tampil dan salin), crash log (saat ditulis maupun saat ditampilkan atau disalin di Diagnostik) melewati satu filter yang menyembunyikan nilai header Authorization dan Cookie, user:password di URL (misalnya proxy), dan parameter kueri bergaya token (token, access_token, auth, key, sig, signature, password). Teks biasa, termasuk kata cookies, tidak berubah.
- **Checksum rilis.** Job rilis pada tag menambahkan blok SHA-256 untuk setiap aset yang diterbitkan ke body rilis, sehingga integritas aset bisa dicek tanpa memercayai transfernya.
- **265 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test untuk aturan redaksi.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.132.0-windows-x64.zip`. Linux: `Talos-v0.132.0-linux-x64.tar.gz`. macOS: `Talos-v0.132.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.131.0

Fase 3 audit: penamaan file aman per byte, subtitle sidecar berhenti menjadi baris riwayat sendiri, dan rename tidak bisa lagi memindah file.

### Perbaikan bug

- **Judul panjang dibatasi per byte, bukan karakter.** Batas 120 karakter masih bisa melewati limit nama file 255 byte dengan teks Jepang atau Cina. Batas kini menerapkan keduanya dan tidak pernah memotong karakter.
- **Persen di judul di-escape.** Judul seperti "100% live" dimasukkan mentah ke template output yt-dlp, tempat `%` memulai field. Template otomatis kini meng-escape-nya.
- **Unduhan paralel berjudul sama mendapat nama berbeda.** Pengecekan keunikan hanya melihat disk, sehingga dua tugas yang masuk bersamaan bisa sama-sama mengklaim "Title". Nama dasar yang diklaim kini juga direservasi di memori.
- **Sidecar subtitle adalah lampiran, bukan baris riwayat.** `.srt`/`.vtt` di samping video (tidak di-embed, atau saat Simpan subtitle aktif) bisa tersimpan sebagai entri selesai sendiri. Sidecar milik output lain kini dibuang dari baris; filenya tetap di disk bersama video.
- **Pencocokan sidecar kini tepat.** `Video.mp4` dulu menampilkan `Video 2.srt` sebagai subtitlenya, berbahaya saat menghapus. Kini hanya file dengan stem sama dan titik (opsional bahasa) yang cocok.
- **Rename tetap di dalam folder.** Nama baru yang berisi `/`, `\`, atau sama dengan `..` ditolak alih-alih memindah file.
- **Output UTF-8 di semua platform.** Unduhan dan probe memakai `--encoding utf-8`, dan output proses didekode secara lenient, sehingga code page konsol Windows tidak merusak judul non-ASCII.

### Peningkatan

- **264 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test baru untuk batas byte, escape template, reservasi nama, pengelompokan dan pencocokan sidecar, serta penjaga rename.
- **Dicatat dan dilewati setelah verifikasi.** Item 13 (folder retry) bertentangan dengan perilaku sengaja yang punya test sendiri, item 10 (`--ignore-config`) akan mengubah perilaku pengguna yang mengandalkan config global yt-dlp, dan item 4, 11, 12, 14 butuh perangkat atau tidak bisa direproduksi secara statis.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.131.0-windows-x64.zip`. Linux: `Talos-v0.131.0-linux-x64.tar.gz`. macOS: `Talos-v0.131.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.130.0

Perbaikan antrean dan impor dari audit v0.129.0: slot paralel langsung terisi, retry mempertahankan jedanya, tugas terjadwal tidak lagi menahan antrean, dan mengunduh ulang file yang sudah ada dihitung selesai.

### Perbaikan bug

- **Slot paralel langsung terisi.** Dengan konkurensi 2 atau 3, tugas yang ditambah (atau dilanjutkan) saat tugas lain berjalan menunggu sampai ada yang selesai. Pump kini terbangun saat ada pekerjaan baru, jadi slot kosong dipakai segera.
- **Jeda retry dihormati.** Tugas yang retry ditandai antre sebelum jedanya, sehingga slot lain bisa mengambilnya seketika dan mengalahkan backoff. Tugas kini membawa waktu retry-not-before yang dilewati picker.
- **Tugas terjadwal tidak lagi menahan antrean.** Picker hanya memeriksa tugas antre pertama, dan tugas yang dijadwalkan untuk nanti memblokir semua di belakangnya. Kini tugas yang belum siap dilewati dan timer dipasang untuk yang paling awal.
- **"Sudah terunduh" dihitung selesai.** Saat yt-dlp mencetak bahwa file sudah ada dan keluar 0, tugas dulu gagal dengan "tanpa output". Baris itu kini diparse sebagai path output-nya.
- **Playlist desktop mempertahankan entri selesai.** Playlist yang gagal di satu entri keluar 1 juga di desktop, dan entri yang selesai hilang. Untuk playlist, file yang ada kini dipertahankan dan disimpan ke riwayat; log mentah tetap memuat error entri yang gagal.
- **Android menampilkan error asli.** Exit non-nol melaporkan "yt-dlp exited with code 1" dan menyembunyikan baris ERROR sebenarnya. Pesan ERROR terakhir kini diutamakan, sehingga penjelasan ramah dan klasifikasi retry bekerja.
- **Template impor diperiksa lebih lanjut.** Restore kini juga mengembalikan template nama file yang akan keluar folder output ke default (di pengaturan dan di request antrean), dan dialog tinjauan menampilkan proxy (kredensial disamarkan) serta folder output antrean sebelum kamu konfirmasi.

### Peningkatan

- **259 test Dart dan 18 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test baru untuk pengisian slot, pelewatan tugas terjadwal, baris already-downloaded, error Android asli, proxy tersamar, dan sanitasi template.
- **Batas yang diketahui.** Restore masih diterapkan per bagian (pre-pass tidak membuat penulisan lintas store atomik, jadi ketahanan per baris dipertahankan); status sebagian-berhasil dengan tombol coba ulang yang gagal direncanakan sebagai fitur.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.130.0-windows-x64.zip`. Linux: `Talos-v0.130.0-linux-x64.tar.gz`. macOS: `Talos-v0.130.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.129.1

Enam perbaikan jalur inti dari audit v0.129.0: cookies kini dimuat yt-dlp, FFmpeg diverifikasi dan benar-benar dipakai, pembersihan tidak bisa lagi menghapus file lain milikmu, dan perintah hasil impor ditinjau sebelum dijalankan.

### Perbaikan bug

- **Cookies tersimpan ditolak yt-dlp.** Generator cookie menulis `# Talos cookie export` sebagai baris pertama, dan yt-dlp menolak file seperti itu ("does not look like a Netscape format cookies file"), mematahkan setiap probe dan unduhan setelah cookies disimpan. Ekspor kini diawali header magic Netscape, baris cookie dibangun fungsi murni yang teruji (tujuh kolom dipisah tab, cookie subdomain mempertahankan titik awal, domain dinormalisasi ke hostname), dan `talos_cookies.txt` lama dengan header salah diperbaiki saat startup.
- **Verifikasi FFmpeg terkelola memakai flag yang salah.** FFmpeg menolak `--version` (kode keluar 8); yang benar `-version`. Di Windows ini membuat setiap penyiapan engine mengunduh ulang FFmpeg lalu gagal dengan "Managed FFmpeg failed to start". Flag versi kini dipilih per biner.
- **FFmpeg yang diresolusikan diabaikan saat mengunduh.** Ketersediaan hanya dicek dari PATH, sehingga FFmpeg terkelola (atau yang diatur di Pengaturan) tak terlihat dan konversi audio, metadata, clip, SponsorBlock, serta penyematan subtitle diam-diam dilewati. Manager kini meresolusikan FFmpeg lewat engine (path terkonfigurasi, lalu salinan terkelola, lalu PATH), meneruskannya sebagai `--ffmpeg-location`, dan jalur subtitle tersemat serta Diagnostik ikut menghormatinya.
- **Pembersihan bisa menghapus file yang bukan milik Talos.** Pembersihan file sementara di folder unduhanmu menghapus semua `.part`, `.tmp`, `.ytdl`, dan `.download` lama, termasuk unduhan browser yang dijeda. Talos kini menyimpan manifest file sementara yang ia buat, hanya menghapus itu di folder pengguna, bebas membersihkan hanya di folder support-nya sendiri, menunggu antrean benar-benar kosong, dan menampilkan daftar file sebelum menghapus.
- **Filter perintah berisiko bisa dilewati.** Dart menokenisasi template untuk filter, tetapi Python membelahnya ulang dengan `shlex`, sehingga `--ex\ec` tampak aman di Dart dan berjalan sebagai `--exec`. Kini hanya Dart yang menokenisasi; daftar argv dikirim apa adanya ke Python.
- **Daftar flag yang diblokir tidak lengkap.** Kini mencakup juga `--update`/`-U`, `--print-to-file`, `--js-runtimes`, `--cookies-from-browser`, `--postprocessor-args`, `--downloader-args`, `--paths`/`-P`/`-o` dengan nilai absolut atau relatif-induk, dan bentuk lain yang menjalankan kode. Template hasil impor juga ditandai belum ditinjau: menjalankannya menampilkan argumen lengkap dan meminta kepercayaan dulu.

### Peningkatan

- **253 test Dart dan 17 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk test untuk format dan perbaikan cookie, flag versi, argumen lokasi FFmpeg, pembersihan file milik aplikasi, penerusan argv, flag berisiko yang diperluas, dan flag trusted setelah restore.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.129.1-windows-x64.zip`. Linux: `Talos-v0.129.1-linux-x64.tar.gz`. macOS: `Talos-v0.129.1-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.129.0

File layar player juga lebih kecil: widget mandirinya kini di file part.

### Peningkatan

- **Layar player dipecah.** Setelah pemecahan Downloads, `player_screen.dart` (2.087 baris) menjadi yang terbesar berikutnya. Empat widget mandiri di akhirnya (tampilan audio, artwork, panel error, dan widget kontrol lengkap beserta state-nya, sekitar 735 baris) kini berada di `part 'player_widgets.dart'`, menjaga setiap anggota tetap privat pada library yang sama. File layar turun ke sekitar 1.350 baris tanpa perubahan perilaku.
- **243 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.129.0-windows-x64.zip`. Linux: `Talos-v0.129.0-linux-x64.tar.gz`. macOS: `Talos-v0.129.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.128.0

File layar terbesar kini lebih kecil, dan kartu Downloads yang padat tercakup test skala teks 2.0.

### Peningkatan

- **Layar Downloads dipecah.** `downloads_screen.dart` yang 2.400 baris mencampur state layar dengan lima widget kartu. Kartu-kartunya (kartu tugas, kartu riwayat, kartu grid, dan pembangun leading-nya) kini berada di file `part`, yang menjaga setiap anggota tetap privat pada library yang sama sambil memendekkan file layar sekitar 40 persen. Tidak ada perilaku yang berubah; analyzer dan suite penuh membuktikannya.
- **Test skala teks kartu padat.** Test widget baru membuka Downloads pada skala teks 2.0 dengan tugas antre (judul, pill status, aksi, baris progres) dan memastikan render tanpa overflow atau exception, menjaga layout terpadat dari regresi.
- **243 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.128.0-windows-x64.zip`. Linux: `Talos-v0.128.0-linux-x64.tar.gz`. macOS: `Talos-v0.128.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.127.0

Probe kini memakai cookies dan header-mu, antrean hasil impor tidak bisa menyelundupkan nama output yang keluar folder, dan workflow terjadwal menjaga pin yt-dlp tetap segar lewat PR yang ditinjau.

### Fitur baru

- **Pembaruan pin yt-dlp terjadwal.** Workflow mingguan (bisa juga dijalankan manual) membaca rilis yt-dlp terbaru, menulis ulang pin desktop (versi plus SHA-256 per aset) dan pin Chaquopy sekaligus dengan `tool/update_ytdlp_pin.py`, lalu membuka pull request. CI pada PR itu tetap menjadi penjaga, jadi engine tetap segar tanpa melepas pin terverifikasi.

### Peningkatan

- **Probe memakai pengaturan transport-mu.** Fetch, fetch massal, probe dari tumpukan tautan, dan Unduh lagi kini meneruskan cookies, user agent, header kustom, proxy, dan preferensi IPv4 ke probe, persis seperti unduhannya. Situs yang butuh login akhirnya bisa diperiksa. Di Android nilai itu lewat bridge Kotlin ke API Python yt-dlp (`cookiefile`, `user_agent`, `http_headers`, `source_address`).
- **Nama output antrean impor divalidasi.** Backup tidak bisa lagi menanam item antrean dengan nama output kustom yang absolut atau berisi `..`, yang akan menulis di luar folder pilihan. Sisa item tetap dipulihkan; hanya nama yang tidak aman yang dibuang.
- **Log debug untuk kegagalan senyap.** Error penyiapan/penerusan single-instance dan kegagalan cek pembaruan mencetak alasannya di build debug alih-alih hilang di catch kosong.
- **242 test Dart dan 15 test Python lulus**, analyzer bersih, dan nol em/en dash, termasuk argumen transport probe dan sanitasi nama output.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.127.0-windows-x64.zip`. Linux: `Talos-v0.127.0-linux-x64.tar.gz`. macOS: `Talos-v0.127.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.126.0

Lima temuan audit yang terverifikasi diperbaiki: unduhan playlist Android tidak lagi kehilangan item selesai, warm start desktop benar-benar berfungsi, dan filter perintah backup tidak bisa dilewati lagi.

### Perbaikan bug

- **Playlist Android mempertahankan item selesai.** Satu entri gagal membuat yt-dlp keluar dengan kode 1, lalu mesin menghapus semua item yang sudah selesai. Kini file selesai dipertahankan, hanya pasangan stream yang tidak lengkap yang dihapus, dan log tugas menyebut sebagian item playlist gagal.
- **Template perintah dengan `--flag={url}`.** Token seperti `--referer={url}` menyisipkan penanda akhir opsi, sehingga semua flag setelahnya dibaca sebagai URL. Penanda kini hanya ditambahkan bila URL itu sendiri membuka token (diperbaiki di builder Dart dan mesin Python).
- **Tautan peluncuran dan instance tunggal di desktop.** Tautan dibaca dari `Platform.executableArguments` yang kosong di app Flutter, sehingga penerusan warm start tidak pernah jalan. Kini dibaca dari `main(args)`, dijalankan sebelum antrean dipulihkan, mengirim permintaan fokus bila tidak ada tautan, dan menunggu konfirmasi, jadi port basi tidak lagi menelan peluncuran. Byte pesan didekode sekali, sehingga tautan non-ASCII utuh.
- **Subtitle tersemat di Android.** Mesin memanggil metode informasi media yang tidak ada di FFmpegKit, jadi tidak ada trek subtitle tersemat yang pernah terdaftar. Kini memakai FFprobeKit dan membaca bahasa serta judul dari tag stream. Masih perlu uji di perangkat dengan file MKV.

### Keamanan

- **Deteksi perintah berisiko.** Filter backup mencocokkan empat nama flag sebagai substring. yt-dlp menerima opsi singkatan dan punya flag lain yang menjalankan kode (`--use-postprocessor Exec:`, `--netrc-cmd`, `--downloader`, `--alias`, dan lainnya). Argumen kini ditokenisasi dan dicocokkan berdasarkan nama opsi sebagai awalan, dan nilai tak berbahaya yang sekadar menyebut flag tidak lagi ditandai.

### Peningkatan

- **239 test Dart dan 10 test Python lulus**, analyzer bersih, dan nol em/en dash. Test regresi baru mencakup penjaga marker, bentuk flag berisiko, konfirmasi endpoint basi, dan penyimpanan file playlist.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.126.0-windows-x64.zip`. Linux: `Talos-v0.126.0-linux-x64.tar.gz`. macOS: `Talos-v0.126.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.125.0

Bar aktivitas 7 hari di Wawasan kini tumbuh dengan stagger kecil saat tab pertama kali dibuka.

### Peningkatan

- **Bar aktivitas masuk sekali.** Bar sebelumnya langsung tampil penuh. Kini naik dari garis dasar dengan jeda 40 ms per bar dan kurva emphasized, lalu diam. Karena daftar Wawasan lazy dan tab tetap ter-mount, flag sekali-per-layar mencegah entrance diputar ulang setiap kali kartu kembali ke viewport; perubahan data berikutnya tetap dianimasikan oleh container yang sudah ada.
- **Kurangi motion dihormati.** Saat animasi dimatikan, bar langsung tampil di tinggi akhirnya.
- **234 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.125.0-windows-x64.zip`. Linux: `Talos-v0.125.0-linux-x64.tar.gz`. macOS: `Talos-v0.125.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.124.0

Seek ketuk-dua kali kini menunjukkan hasilnya: badge singkat dengan ikon skip muncul di atas video lalu hilang sendiri.

### Peningkatan

- **Umpan balik seek yang terlihat.** Ketuk dua kali di sepertiga kiri atau kanan video melewati 10 detik tanpa konfirmasi di layar. Badge bulat dengan ikon replay-10 atau forward-10 kini memudar dan membesar masuk, bertahan sebentar, lalu memudar keluar, sehingga gestur terbaca walau perubahan posisinya halus. Ketukan cepat memulai ulang badge alih-alih memotongnya, dan badge di-key per arah, jadi mengetuk sisi lain menukarnya dengan bersih.
- **Kurangi motion dihormati.** Transisi badge menciut menjadi tampil dan hilang instan saat animasi dimatikan.
- **234 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.124.0-windows-x64.zip`. Linux: `Talos-v0.124.0-linux-x64.tar.gz`. macOS: `Talos-v0.124.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.123.0

Overlay player bergerak dengan maksud: kontrol naik ke tempatnya dan kartu hitung mundur up-next meluncur masuk alih-alih muncul mendadak.

### Peningkatan

- **Kontrol naik saat muncul.** Kontrol transport kini bergeser naik beberapa piksel sambil memudar masuk, sehingga terasa menempel di tepi bawah alih-alih muncul di tempat. Saat disembunyikan, gerakannya terbalik. Fade dan geser memakai kurva emphasized yang sama dengan transisi tab, dan kurangi motion menciutkan keduanya menjadi perubahan instan.
- **Kartu up-next beranimasi.** Kartu hitung mundur yang menawarkan item antrean berikutnya sebelumnya muncul dan hilang mendadak. Kini memudar dan naik saat masuk, meluncur pergi saat ditutup, dan di-key per entri, sehingga saat antrean berganti kartu lama pergi sebelum kartu baru datang.
- **234 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.123.0-windows-x64.zip`. Linux: `Talos-v0.123.0-linux-x64.tar.gz`. macOS: `Talos-v0.123.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.122.0

Daftar unduhan bergerak lebih halus: pill status cross-fade ikon dan warnanya, dan bar progres meluncur antar tick.

### Peningkatan

- **Pill status beranimasi.** Saat tugas berganti status (antre ke berjalan, berjalan ke gagal, dan seterusnya) ikon pill cross-fade dan membesar ke tempatnya serta warnanya bergeser halus ke warna status baru, alih-alih berganti mendadak. State final selalu diset langsung; animasi hanya memperhalus perubahan, jadi dua perubahan cepat tidak pernah menyisakan label lama.
- **Bar progres meluncur.** Progres datang sekitar sepuluh tick per detik, sehingga bar sebelumnya melompat-lompat. Kini nilainya dianimasikan linear ke nilai baru, yang terbaca sebagai gerakan kontinu. Pembaca layar tetap mendengar persen target yang tepat, bukan nilai antara.
- **Kurangi motion dihormati.** Kedua transisi langsung berganti instan saat sakelar dalam aplikasi atau pengaturan sistem mematikan animasi.
- **234 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test widget yang menukar ikon pill dan memeriksa jalur durasi nol saat kurangi motion.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.122.0-windows-x64.zip`. Linux: `Talos-v0.122.0-linux-x64.tar.gz`. macOS: `Talos-v0.122.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.121.0

Action CI dipin ke commit persis, dan helper Python mesin Android kini punya test sendiri.

### Peningkatan

- **Setiap action CI dipin ke commit SHA.** checkout v5, upload-artifact v7, download-artifact v7, setup-python v6, dan subosito/flutter-action v2 kini merujuk commit tak berubah (versinya tetap sebagai komentar), sehingga tag yang digeser atau dikompromikan tidak bisa mengubah apa yang dijalankan CI. SHA-nya diambil dari API GitHub sebelum dipin.
- **Unit test mesin Python.** Mesin Android adalah Python, dan helper murninya juga berjalan di Python desktop. Enam test baru mencakup sanitasi float non-finit (parser JSON Dart menolak NaN dan infinity), siklus buffer event tugas (init, drain, cancel sebelum init, cleanup), dan deduplikasi output merge. Test berjalan di job verify CI tanpa emulator.
- **233 test Dart dan 6 test Python lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.121.0-windows-x64.zip`. Linux: `Talos-v0.121.0-linux-x64.tar.gz`. macOS: `Talos-v0.121.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.120.0

File test 4.000 baris dipecah menurut tujuan, dan CI kini mengukur coverage test Dart.

### Peningkatan

- **Test dipecah menurut tujuan.** `test/app_test.dart` sudah tumbuh melewati 4.000 baris dan mencampur alur widget dengan logika murni. Kini ada tiga file: `test/support/talos_test_support.dart` (fake bersama, helper pembangun, dan setup per test), `test/app_test.dart` (27 alur widget, 780 baris), dan `test/unit_test.dart` (133 test logika murni). Tidak ada test yang diubah, ditambah, atau hilang: suite tetap melaporkan 233 test lulus yang sama.
- **Coverage diukur di CI.** Job verify menjalankan `flutter test --coverage`, mencetak ringkasan coverage baris, dan mengunggah `coverage/lcov.info` sebagai artifact `talos-coverage`, sehingga coverage bisa dilacak antar rilis alih-alih ditebak.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.120.0-windows-x64.zip`. Linux: `Talos-v0.120.0-linux-x64.tar.gz`. macOS: `Talos-v0.120.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.119.0

Versi engine kini dipin dan diverifikasi hash, backup tidak bisa lagi diam-diam menanam perintah yang menjalankan kode, dan cookies tersimpan bisa dihapus.

### Fitur baru

- **Hapus cookies tersimpan.** Baris cookies di Pengaturan mendapat tombol hapus saat ada file tersetel. Konfirmasinya menyebut path persis, lalu file dihapus dan pengaturannya dikosongkan.

### Peningkatan

- **Engine dipin dengan hash bawaan.** Desktop sebelumnya mengikuti rilis yt-dlp "latest" yang berputar dan memercayai file checksum dari sumber yang sama. Kini yang dipasang tepat versi yang sudah dibundel Android (2026.11.23) dan diverifikasi terhadap hash SHA-256 yang tertanam di aplikasi. Pembaruan datang bersama rilis Talos; aksi di Pengaturan memperbaiki instalasi yang rusak. Saluran nightly dan toggle update otomatis mingguan ikut dihapus bersama kebijakan berputar itu.
- **Backup tidak bisa menanam perintah yang menjalankan kode.** Tinjauan impor kini mendaftar setiap template perintah kustom yang argumennya berisi `--exec`, `--exec-before-download`, `--config-locations`, atau `--plugin-dirs`. Template itu dilewati kecuali kamu mencentang "Tetap pulihkan", dan konfirmasinya menyebut berapa yang dilewati.
- **Peringatan kredensial proxy.** Ekspor backup atau JSON pengaturan-saja memberi peringatan sebelum kamu salin atau bagikan bila proxy berisi kredensial, karena kredensial itu ikut sebagai teks biasa.
- **Lisensi FFmpeg terdokumentasi.** FFmpeg terkelola di Windows dari gyan.dev adalah build essentials GPLv3, dijalankan sebagai proses terpisah dan tidak pernah di-link ke Talos. README menyebutnya dan menawarkan memasang FFmpeg sendiri untuk lisensi lain.
- **233 test lulus**, analyzer bersih, dan nol em/en dash, termasuk deteksi template berisiko dan test restore yang membuktikan template berisiko dilewati secara default dan dipulihkan saat diizinkan.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.119.0-windows-x64.zip`. Linux: `Talos-v0.119.0-linux-x64.tar.gz`. macOS: `Talos-v0.119.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.118.0

Hardening dari audit v0.117.0, plus dokumentasi iOS yang jujur.

### Peningkatan

- **File endpoint single-instance atomik dan privat.** File yang membawa port loopback dan token rahasia kini ditulis lewat penulis atomik berbatas pemilik yang sama dengan pengaturan dan cookies, dan perbandingan token konstan-waktu alih-alih berhenti di ketidakcocokan pertama.
- **Unduhan biner terkelola dibatasi ukurannya.** Unduhan yt-dlp dan FFmpeg dibatalkan di 512 MB, baik dari panjang konten yang diumumkan maupun di tengah stream, sehingga respons jahat atau rusak tidak bisa memenuhi disk.
- **File impor tidak lagi bertabrakan.** Salinan dari pemilih sistem mendapat nama unik per impor, dan sisa yang lebih tua dari seminggu dibersihkan saat startup.
- **Secret CI sampai ke skrip lewat env.** Nilai keystore tidak lagi diinterpolasi ke teks shell.
- **Entitlement rilis macOS.** Build rilis kini mendeklarasikan network.server seperti profil debug, sehingga forwarding warm-start tidak terblokir diam-diam oleh sandbox.
- **iOS didokumentasikan dengan jujur.** Badge platform tidak lagi mencantumkan iOS, dan baris Tentang, README.id.md, serta AGENTS.md menyebut bahwa iOS bisa dibangun tetapi belum punya mesin unduh.
- **232 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test untuk perbandingan konstan-waktu dan batas ukuran.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.118.0-windows-x64.zip`. Linux: `Talos-v0.118.0-linux-x64.tar.gz`. macOS: `Talos-v0.118.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.117.0

Pencarian Beranda kini mencocokkan lebih banyak hal dan memberi tahu bila tidak ada yang cocok.

### Peningkatan

- **Pencocokan sama dengan tab Selesai.** Pencarian terpadu Beranda kini memeriksa judul, URL, dan uploader entri riwayat (sebelumnya hanya judul), sehingga mencari nama situs atau channel menemukan unduhan yang tepat. Tautan tersimpan tetap cocok lewat teks atau tag.
- **Status tanpa hasil.** Pencarian tanpa hasil sebelumnya hanya menampilkan judul "Hasil pencarian" kosong. Kini muncul baris tanpa hasil yang redup, sehingga pencarian kosong terbaca sebagai kosong, bukan rusak.
- **230 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test widget yang mengetik kueri tanpa kecocokan dan mengharapkan status tanpa hasil.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.117.0-windows-x64.zip`. Linux: `Talos-v0.117.0-linux-x64.tar.gz`. macOS: `Talos-v0.117.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.116.0

Wawasan kini memberi tahu apakah minggu ini lebih ramai dari minggu lalu, dan action CI terakhir berpindah dari runtime yang deprecated.

### Fitur baru

- **Aktivitas minggu ke minggu.** Di bawah bar 7 hari, Wawasan membandingkan tujuh hari terakhir dengan tujuh hari sebelumnya: baris tren naik dengan selisihnya bila unduhanmu lebih banyak, tren turun bila lebih sedikit, dan garis datar bila sama. Baris ini tersembunyi selama kedua minggu kosong, dan riwayat pendek di-clamp alih-alih gagal.

### Peningkatan

- **upload-artifact v7.** Langkah CI terakhir yang masih ditandai runtime Node 20 deprecated. v6 hanya memindahkan runtime ke Node 24, dan v7 menambah mode direct-upload opt-in (archive: false) yang tidak dipakai pipeline ini, plus migrasi ESM yang menurut release notes transparan bagi pemanggil. download-artifact tetap v7, izin tidak berubah.
- **229 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test unit untuk jendela mingguan (seri 30 hari penuh, seri pendek, kosong).

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.116.0-windows-x64.zip`. Linux: `Talos-v0.116.0-linux-x64.tar.gz`. macOS: `Talos-v0.116.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.115.0

Seek bar player kini menampilkan seberapa banyak file yang sudah ter-buffer di depan playhead.

### Fitur baru

- **Indikator buffered.** Seek bar mendapat track sekunder yang lebih terang menampilkan bagian yang sudah ter-buffer, dihitung dari rentang buffered terjauh yang dilaporkan player. Untuk file selesai lokal ini biasanya mencakup seluruh file, yang tampil sebagai track terang penuh di belakang playhead. Durasi tak dikenal dan laporan buffer kosong aman menampilkan tidak ada bagian ter-buffer.

### Peningkatan

- **228 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test unit untuk fraksi buffered (rentang kosong, durasi tak dikenal, ujung terjauh, clamp melewati ujung).

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.115.0-windows-x64.zip`. Linux: `Talos-v0.115.0-linux-x64.tar.gz`. macOS: `Talos-v0.115.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.114.0

Bottom sheet bergabung ke skala radius bersama, token desain mati dihapus, dan action CI terakhir berpindah ke runtime yang didukung.

### Peningkatan

- **Radius sheet dari token.** Bottom sheet adalah satu-satunya permukaan yang masih memakai radius sudut default platform (28). Kini memakai token sheet bersama (sudut atas 20, sama dengan dialog), sehingga sheet, dialog, dan kartu mengikuti satu skala radius.
- **Token elevation mati dihapus.** Skala shadow buatan tangan tidak punya pemanggil: permukaan datar (kartu beroutline, container tonal) dan elevation Material menangani shadow yang ada. Menghapusnya menjaga file token hanya berisi nilai yang benar-benar dipakai aplikasi.
- **download-artifact v7.** Job release adalah langkah terakhir yang masih ditandai runtime Node 20 deprecated. v7 diperiksa release notes-nya lebih dulu: hanya menjadikan Node 24 sebagai default (v6 masih default Node 20, dan v8 mengubah perilaku unduhan untuk direct upload yang tidak dipakai pipeline ini). Upload tetap di v5 dan izin tidak berubah.
- **225 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test theme yang mengunci radius sheet dan dialog ke token.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.114.0-windows-x64.zip`. Linux: `Talos-v0.114.0-linux-x64.tar.gz`. macOS: `Talos-v0.114.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.113.0

Daftar yang lebih halus dan gerak yang menghormati pengaturanmu di mana-mana: animasi masuk hanya bermain sekali per item, fade player menghormati kurangi motion, dan intro mengikuti sakelar dalam aplikasi.

### Peningkatan

- **Animasi masuk daftar bermain sekali.** Unduhan selesai (daftar dan grid) memakai ulang animasi masuk setiap kali item kembali masuk layar, karena daftar lazy mendaur ulang child-nya. Kini memakai guard penampilan pertama yang sama dengan daftar tugas: memudar dan naik hanya saat pertama tampil, lalu langsung render. Kartu recent di Home mendapat animasi masuk yang sama, sehingga ketiga daftar menetap secara konsisten.
- **Kontrol player menghormati kurangi motion.** Fade kontrol sebelumnya mengabaikan pengaturan dan selalu menganimasikan selama 150 ms. Kini durasinya nol saat motion mati dan memakai kurva emphasized sebaliknya, sama seperti transisi tab.
- **Intro mengikuti sakelar dalam aplikasi.** Intro sebelumnya hanya membaca flag animasi sistem. Kini memeriksa override kurangi motion dalam aplikasi lebih dulu (dinegasikan dengan benar: override adalah flag enabled), sehingga sakelar yang diatur pengguna di Pengaturan dihormati sejak frame pertama.
- **Pulse skeleton berhenti dengan bersih.** Mematikan motion saat skeleton berdenyut membuat ticker tetap berjalan di belakang box statis. Controller kini berhenti (ditunda melewati fase build, saat mengubahnya tidak aman).
- **224 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test widget untuk jalur render instan stagger dan jalur cepat override intro.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.113.0-windows-x64.zip`. Linux: `Talos-v0.113.0-linux-x64.tar.gz`. macOS: `Talos-v0.113.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.112.0

Actions CI berpindah dari runtime Node 20 yang deprecated, dan bar penyiapan engine mengumumkan persennya ke pembaca layar.

### Peningkatan

- **Actions di Node 24.** checkout v4 ke v5, upload-artifact dan download-artifact v4 ke v5, dan setup-python v5 ke v6. Setiap major diperiksa release notes-nya lebih dulu: keempatnya hanya memindahkan runtime ke Node 24 untuk pemakaian kami, dan satu breaking change download-artifact yang terdokumentasi hanya berdampak pada unduhan tunggal by-ID, yang tidak dipakai job release (job itu mengunduh semua artifact berdasarkan path). Izin tetap paling minimal: workflow utama tetap read-only, dan hanya job release yang ter-gate tag yang boleh menulis.
- **Semantics progres penyiapan engine.** Bar progres banner engine di Home kini mengekspos nilai persennya saat fase unduhan berjalan, sama seperti kartu tugas, gauge penyimpanan, dan bar share.
- **221 test lulus**, analyzer bersih, dan nol em/en dash. Audit menyeluruh IconButton juga memastikan setiap tombol ikon di layar membawa tooltip.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.112.0-windows-x64.zip`. Linux: `Talos-v0.112.0-linux-x64.tar.gz`. macOS: `Talos-v0.112.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.111.0

Impor backup kini menampilkan langkah tinjauan: tanggal ekspor, hitungan bagian, dan peringatan khusus-pengaturan muncul sebelum apa pun diganti.

### Fitur baru

- **Tinjau sebelum pulihkan.** Menempel backup sebelumnya langsung mengganti data pada konfirmasi pertama. Impor kini dua langkah: tempel, lalu dialog tinjauan berisi tanggal ekspor dan hitungan per bagian (riwayat, tautan tersimpan, preset, perintah, antrean), atau pemberitahuan khusus-pengaturan yang eksplisit bila payload tidak membawa bagian data. Membatalkan tinjauan membiarkan semuanya utuh.

### Peningkatan

- **Tempelan tidak valid gagal lebih awal.** Langkah tinjauan yang sama mem-parse header lebih dulu, sehingga JSON rusak, tag format salah, atau backup dari Talos versi lebih baru menampilkan pesan backup tidak valid sebelum upaya pemulihan apa pun.
- **221 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test unit untuk parser pratinjau payload dan test widget yang menjalankan alur penuh tempel, pratinjau, dan batal.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.111.0-windows-x64.zip`. Linux: `Talos-v0.111.0-linux-x64.tar.gz`. macOS: `Talos-v0.111.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.110.0

Kegagalan engine kini terbaca sama di mana-mana: kartu tugas menjelaskan error umum dalam bahasamu alih-alih teks engine mentah.

### Peningkatan

- **Kartu tugas berbahasa sederhana.** Tugas gagal sebelumnya menampilkan pesan engine mentah (dalam bahasa Inggris) untuk sebagian besar kegagalan; hanya tiga kode stabil yang terlokalisasi. Pola error bersama kini juga berjalan untuk kartu tugas, dan teks error salin-saat-ketuk hanya tetap mentah penuh bila tidak ada pola yang cocok.
- **Kegagalan baru yang dijelaskan.** Batas laju HTTP 429, tautan tidak didukung, format hilang, kegagalan jaringan dan DNS, tautan HTTP 410 yang hilang, video yang dihapus, dan kemacetan watchdog masing-masing mendapat penjelasan lokal singkat beserta langkah berikutnya. Snackbar probe dan fetch memakai pemeta yang sama, sehingga redaksinya identik di kedua tempat.
- **Bar share mengumumkan persen.** Bar share video/audio di Wawasan mengekspos persennya sebagai nilai semantics, melengkapi cakupan bar progres.
- **219 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test pemetaan untuk setiap pola baru dan test widget bahwa kartu gagal tetap menampilkan error tak dikenal apa adanya. Audit field settings juga memastikan JSON backup mencakup semua 72 field settings di kedua arah.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.110.0-windows-x64.zip`. Linux: `Talos-v0.110.0-linux-x64.tar.gz`. macOS: `Talos-v0.110.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.109.0

Heatmap aktivitas kini berbicara dalam kalimat, Diagnostik tersalin sebagai ringkasan siap dukungan, dan gauge penyimpanan mengumumkan persennya.

### Fitur baru

- **Salin ringkasan diagnostik.** Diagnostik mendapat tombol Salin ringkasan yang menaruh versi dan build aplikasi, status dan versi engine, path FFmpeg, jumlah selesai, hitungan antrean, dan toggle jeda/Wi-Fi di clipboard sebagai baris `Label: nilai` terlokalisasi, siap ditempel ke laporan dukungan.
- **Heatmap dalam kalimat.** Heatmap aktivitas 30 hari kini mengumumkan kalimat lengkap ke pembaca layar (total unduhan, hari aktif, dan hari tersibuk beserta tanggalnya) alih-alih daftar angka harian polos. Bulan yang seluruhnya nol mengumumkan tidak ada unduhan.

### Peningkatan

- **Persen gauge penyimpanan.** Bar gauge penyimpanan mengekspos persen terpakainya sebagai nilai semantics, sama seperti bar progres tugas.
- **217 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test unit untuk ringkasan aktivitas dan teks ringkasan diagnostik persis seperti yang tersalin.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.109.0-windows-x64.zip`. Linux: `Talos-v0.109.0-linux-x64.tar.gz`. macOS: `Talos-v0.109.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.108.0

Umpan balik getar yang konsisten pada aksi utama, ringkasan sesi di Diagnostik, dan nilai progres untuk pembaca layar pada kartu tugas.

### Fitur baru

- **Getar pada aksi utama.** Fetch, unduhan cepat, antrean batch, dan enqueue Configure memberi satu ketukan ringan; antrean yang berhasil dikonfirmasi dengan ketukan lain. Aksi tugas (jeda, lanjutkan, hapus, ubah urutan, jalankan berikutnya) mengetuk ringan, sedangkan batal dan coba lagi tetap memakai dampak yang lebih kuat. Play/jeda, seek, dan berikutnya/sebelumnya di player juga mengetuk. Semuanya mengikuti pengaturan Umpan balik getar yang sudah ada lewat satu helper berbasis konteks, dan scope yang hilang (preview polos dan test) tetap diam.
- **Ringkasan sesi di Diagnostik.** Layar diagnostik kini dibuka dengan versi aplikasi, jumlah unduhan selesai, dan hitungan berjalan/antre/jeda, sehingga laporan dukungan mulai dari fakta yang sudah ada di layar.

### Peningkatan

- **Progres ramah pembaca layar.** Bar progres tugas mengumumkan label status dan nilai persennya, tidak hanya mengandalkan teks di sekitarnya.
- **215 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test widget untuk ringkasan sesi Diagnostik.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.108.0-windows-x64.zip`. Linux: `Talos-v0.108.0-linux-x64.tar.gz`. macOS: `Talos-v0.108.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.107.0

Track subtitle tertanam bergabung dengan sidecar di menu caption: player kini menampilkan stream di dalam file media dan mengekstrak yang dipilih saat diminta.

### Fitur baru

- **Track tertanam terdaftar.** Saat file selesai dibuka, engine mem-probe stream subtitlenya (ffprobe di desktop, MediaInformation FFmpegKit di Android) dan menu CC mendapat bagian tertanam di samping track sidecar.
- **Ekstrak saat dipilih.** Memilih track tertanam mengekstrak stream itu saja ke sidecar cache dan memuat ulang pemutaran di posisi yang sama, sehingga overlay, bahasa bawaan, dan ingatan per file yang sudah ada tetap berlaku. Path lokal saja; content URI melewati probing.

### Peningkatan

- **214 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test parser murni untuk JSON ffprobe dan daftar track Android.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.107.0-windows-x64.zip`. Linux: `Talos-v0.107.0-linux-x64.tar.gz`. macOS: `Talos-v0.107.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.106.0

Perbaikan pipeline rilis dan penjaga dokumentasi: job rilis otomatis tidak lagi menyapu file repo lain, dan README dikunci paritasnya oleh test.

### Peningkatan

- **Perbaikan job rilis.** Run otomatis pertama mengunggah empat aset yang benar tetapi juga menyapu satu file ekstra (`app-icon.svg`) karena glob packaging-nya menangkap folder `assets/` milik repo sendiri, lalu gagal pada entri direktori. Packaging kini memakai folder khusus `release-assets/` dan hanya mengunggah file biasa. Aset ekstra itu dihapus dari rilis v0.105.0, yang kini berisi tepat empat aset yang dimaksudkan.
- **Bersih README.** Sebelas artefak literal `\n` sisa patch tabel sebelumnya kini menjadi baris tabel sungguhan di kedua README.
- **Test penjaga paritas.** Test baru gagal bila README Inggris dan Indonesia bergeser jumlah heading atau baris fiturnya, bila escape literal muncul lagi, atau bila nama file aset berhenti cocok dengan versi berjalan.
- **212 test lulus**, analyzer bersih, dan nol em/en dash. Tidak ada perubahan perilaku aplikasi di wave ini.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.106.0-windows-x64.zip`. Linux: `Talos-v0.106.0-linux-x64.tar.gz`. macOS: `Talos-v0.106.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.105.0

Otomatisasi rilis: push tag versi kini merakit dan menerbitkan GitHub Release dari CI, termasuk build macOS untuk pertama kalinya.

### Fitur baru

- **Rilis otomatis.** Tagging `vX.Y.Z` menjalankan job rilis khusus yang mengemas APK bertanda tangan, zip Windows, tar Linux (bit executable terjaga di runner Ubuntu), dan zip macOS, lalu membuat rilis dan mengunggah keempat aset dengan retry. Workflow verify/build tetap read-only; hanya job ini yang dapat menulis.
- **Aset macOS.** `Talos-v0.105.0-macos.zip` kini diterbitkan. Tidak ditandatangani secara sengaja: Gatekeeper macOS akan meminta izin saat peluncuran pertama. Tidak ada klaim signing atau notarization.

### Peningkatan

- **211 test lulus**, analyzer bersih, dan nol em/en dash. Tidak ada perubahan perilaku aplikasi di wave ini.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.105.0-windows-x64.zip`. Linux: `Talos-v0.105.0-linux-x64.tar.gz`. macOS: `Talos-v0.105.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.

## v0.104.0

Pemilih track caption: banyak sidecar subtitle per file, diingat per entri, bawaan dari bahasa subtitle globalmu.

### Fitur baru

- **Penemuan track.** Sidecar di samping file media kini dikumpulkan (stem polos plus varian stem.lang untuk .srt dan .vtt), diurutkan dengan track tanpa label lebih dulu.
- **Menu track.** Dengan lebih dari satu track, tombol CC menjadi menu berisi tiap track berdasarkan bahasa (atau nama file), dengan centang pada yang aktif. Satu track tetap toggle sederhana.
- **Pilihan diingat.** Track yang kamu pilih diingat untuk file selesai itu selama sesi. File baru memakai bahasa subtitle globalmu bila track yang cocok ada, jika tidak track polos.
- **Batasan jujur.** Path lokal saja (content URI tidak punya direktori sibling yang dapat dibaca), dan stream subtitle tertanam tetap tidak bisa dipilih karena API platform tidak menyediakan pemilih track.

### Peningkatan

- **210 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.104.0-windows-x64.zip`. Linux: `Talos-v0.104.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.103.0

Deep link warm-start di desktop: meluncurkan Talos lagi dengan tautan meneruskannya ke jendela yang berjalan alih-alih membuka jendela kedua.

### Fitur baru

- **Penerusan tautan single-instance.** Peluncuran desktop pertama mengikat server loopback-only dengan token acak yang diterbitkan ke file endpoint kecil. Peluncuran kedua dengan argumen tautan meneruskan tautan ke instance yang berjalan (token diperiksa, pesan rusak atau asing diabaikan), memfokuskan jendelanya, lalu keluar. File endpoint basi dan endpoint mati menurun aman menjadi instance utama baru.
- **Tautan warm sampai ke Beranda.** Tautan yang diteruskan tiba lewat jalur tervalidasi yang sama seperti intent Android dan argumen cold-start, mengisi kolom Beranda untuk diambil eksplisit pengguna. Tidak ada yang terunduh otomatis.

### Peningkatan

- **208 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test penerusan socket nyata dengan pemeriksaan penolakan token palsu.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.103.0-windows-x64.zip`. Linux: `Talos-v0.103.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build from source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.102.0

Pemilih file, pilihan bahasa subtitle, dan folder bawaan per jenis.

### Fitur baru

- **Pemilih file cookies (Android).** Baris cookies di Pengaturan mendapat tombol folder: pilih cookies.txt kamu dengan pemilih dokumen sistem dan Talos menyalinnya ke penyimpanan aplikasi (engine tidak dapat membaca URI konten), lalu menyimpan path lokalnya.
- **Pemilih bahasa subtitle.** Probe kini membawa bahasa subtitle yang benar-benar ditawarkan sumber. Saat penyematan aktif dan daftarnya tidak kosong, Configure menampilkan dropdown bahasa-bahasa itu (bawaan dari pengaturan globalmu bila ada) alih-alih selalu memakai tebakan global.
- **Folder per jenis didokumentasikan dan dikunci test.** Folder bawaan terpisah untuk video dan audio sudah diterapkan di builder request; test baru mengunci independensinya dan round-trip pengaturannya.

### Peningkatan

- **205 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.102.0-windows-x64.zip`. Linux: `Talos-v0.102.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.101.0

Kontrol media session di Android: transport lockscreen dan notifikasi untuk player bawaan, digerakkan MediaSession framework tanpa dependency baru.

### Fitur baru

- **Kontrol lockscreen.** Saat player terbuka di Android, media session sistem menerbitkan judul, posisi, durasi, dan status putar ke lockscreen, panel notifikasi, dan tombol headset. Putar, jeda, berikutnya, sebelumnya, dan seek dari luar aplikasi semuanya menggerakkan player yang sama, termasuk aturan antrean dan ulangi A-B.
- **Notifikasi media.** Notifikasi media ringkas dengan aksi sebelumnya, putar/jeda, dan berikutnya mencerminkan sesi selagi player terbuka dan dihapus saat ditutup. Push progres dibatasi: pada perubahan transisi dan tiap 5 detik.

### Peningkatan

- **203 test lulus**, analyzer bersih, dan nol em/en dash.
- **Status jujur.** Kode sesi terkompilasi di CI (termasuk job Android), tetapi perilaku lockscreen masih perlu pemeriksaan perangkat nyata sebelum disebut terverifikasi penuh.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.101.0-windows-x64.zip`. Linux: `Talos-v0.101.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.100.0

Penyempurnaan player dan Configure: overlay caption tertutup dari sidecar subtitle, gesture scrub horizontal, dan penerapan otomatis preset per situs. Plus test quiet hours yang dikeraskan timing-nya karena flake di bawah beban suite penuh.

### Fitur baru

- **Caption tertutup.** Sidecar .srt atau .vtt sebatang nama di samping file media kini dimuat sebagai track caption. Tombol CC hanya muncul saat caption benar-benar diputar, dan baris berjalan tampil sebagai overlay. (video_player hanya mendekode caption dari file caption eksplisit, tidak pernah dari stream media itu sendiri, jadi sidecar adalah sumbernya.)
- **Scrub horizontal.** Menyeret horizontal di video menggeser dengan pratinjau waktu langsung dan seek saat dilepas; membatalkan seretan tidak mengubah posisi.
- **Preset otomatis per situs.** Preset dapat membawa pola situs opsional (misalnya youtube.com, termasuk subdomain). Mengonfigurasi tautan dari situs yang cocok menerapkan preset itu otomatis dan memilihnya di dropdown preset.

### Peningkatan

- **202 test lulus**, analyzer bersih, dan nol em/en dash. Test gerbang quiet hours kini polling mengikuti stage-nya alih-alih satu delay tetap.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.100.0-windows-x64.zip`. Linux: `Talos-v0.100.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.99.0

Penyempurnaan detail Android dan pustaka: ikon launcher themed, rincian situs teratas, ekspor pengaturan saja, urutan tautan tersimpan yang bertahan setelah restart, dan tombol PiP eksplisit.

### Fitur baru

- **Ikon themed (Android 13+).** Ikon launcher adaptif kini punya lapisan monokrom: siluet putih yang dihasilkan dari kanal alpha mark Talos, sehingga sistem mewarnainya dengan palet wallpaper kamu.
- **Situs teratas.** Wawasan menampilkan situs unduhan terbanyakmu berdasarkan total ukuran beserta jumlahnya, di samping koleksi dan folder.
- **Ekspor pengaturan saja.** Pengaturan > Cadangan kini menawarkan ekspor hanya pengaturanmu sebagai JSON portabel (jalur pulihkan sama seperti backup penuh), tanpa riwayat atau tautan.
- **Urutkan tautan tersimpan.** Tautan tersimpan dapat dipindahkan ke atas atau bawah dari menunya. Perpindahan menukar tanggal bersama posisi dan tautan baru mendapat timestamp yang benar-benar meningkat, jadi urutan kini bertahan setelah aplikasi ditutup alih-alih terurut ulang hilang.
- **Tombol PiP.** Player mendapat tombol picture-in-picture eksplisit di Android, selain masuk PiP saat Home ditekan.

### Peningkatan

- **198 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.99.0-windows-x64.zip`. Linux: `Talos-v0.99.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.98.0

Lanjutan penyempurnaan: pencarian bagian Pengaturan, kartu tugas dapat diketuk dengan dialog detail, tautan argumen peluncuran desktop, dan centang kecepatan.

### Fitur baru

- **Pencarian Pengaturan.** Kolom cari di atas chip quick-jump menyaringnya berdasarkan nama bagian, dan baris chip kini menyertakan Unduhan, Format, dan Tentang di samping Engine, Jaringan, Tampilan, dan Cadangan.
- **Dialog detail tugas.** Mengetuk kartu tugas membuka ringkasan (status, persen, kecepatan, ETA, path output, error) dengan aksi Log, Jeda/Lanjutkan, dan Coba lagi yang sama seperti menu kartu.
- **Tautan argumen peluncuran desktop.** Meluncurkan binary desktop dengan argumen tautan (`talos https://...` atau URL `talos://download?url=...`, seperti yang diserahkan entri desktop Linux) mengisi kolom Beranda saat cold start.
- **Centang kecepatan.** Menu kecepatan player kini menandai kecepatan yang aktif.

### Peningkatan

- **195 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.98.0-windows-x64.zip`. Linux: `Talos-v0.98.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.97.0

Unduhan paralel (opt-in, desktop), bar unduh lengket di Configure, dan pintasan Lihat semua di recent Home.

### Fitur baru

- **Unduhan paralel.** Desktop kini dapat menjalankan 2 atau 3 unduhan sekaligus (Pengaturan > Unduhan paralel, bawaan 1). Pump dirombak dari sesi bersama tunggal ke sesi per tugas, watchdog mandek, dan sinyal reset per jalan, jadi batal, jeda, dan retry tetap per tugas dalam paralelisme. Android sengaja tetap berurutan karena engine tertanamnya memserialkan unduhan secara internal.
- **Bar Configure lengket.** Tombol Unduh kini berada di bar bawah dengan ringkasan langsung (mode dan kualitas atau format audio), selalu terlihat saat menggulir opsi.
- **Lihat semua di Home.** Header unduhan terbaru mendapat tombol Lihat semua yang melompat ke tab Unduhan.

### Peningkatan

- **193 test lulus**, analyzer bersih, dan nol em/en dash. Test concurrency membuktikan dua tugas berjalan bersamaan dan membatalkan satu tidak mengganggu yang lain.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.97.0-windows-x64.zip`. Linux: `Talos-v0.97.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.96.0

Audit dokumentasi: README dan README.id.md diperbarui ke v0.81 sampai v0.95, plus koreksi SECURITY.md dan BRAND.md. Tidak ada perubahan perilaku aplikasi.

### Peningkatan

- **Klaim usang diperbaiki.** File selesai Android masuk ke Downloads/Talos publik secara bawaan (bukan penyimpanan pribadi), Android membundel FFmpegKit untuk penggabungan (bukan single-file saja), bahasa dapat diganti di dalam aplikasi, dan ukuran APK sekitar 69 MB.
- **Fitur yang hilang didokumentasikan.** Player bawaan beserta antrean, gesture, timer tidur, ulangi A-B, fullscreen dan PiP; jeda per tugas, prioritas antrean, dan impor URL massal; koleksi, tampilan grid, filter periode, heatmap, streak, gauge penyimpanan, pemeriksaan file hilang, dan hapus otomatis; deep link, widget home screen, tray dengan minimalkan ke tray, drag-and-drop, entri desktop Linux; tumpukan tautan, sheet progres batch, unduh cepat, command palette, penampil log crash, cadangan otomatis, dan urungkan penghapusan.
- **Sumber data dilengkapi.** Pemeriksaan pembaruan (GitHub Releases API) dan unduhan engine terkelola (rilis yt-dlp, checksum FFmpeg gyan.dev) kini terdaftar.
- **Struktur proyek disegarkan** untuk layar, widget, dan folder packaging saat ini.
- **SECURITY.md** kini mencantumkan lini versi yang benar-benar didukung (0.96.x) alih-alih 0.1.x.
- **BRAND.md** kini konsisten internal (24 px di kedua tempat).
- **192 test lulus**, analyzer bersih, dan nol em/en dash. README Inggris dan Indonesia terverifikasi paritas (heading dan baris fitur sama).

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.96.0-windows-x64.zip`. Linux: `Talos-v0.96.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.95.0

Wave penyempurnaan: command palette Ctrl/Cmd+K, fullscreen player, dan swipe hapus di recent Home.

### Fitur baru

- **Command palette.** Ctrl+K (atau Cmd+K di macOS) membuka daftar tindakan yang dapat dicari: lompat ke tab mana pun, buka Diagnostics, jeda atau lanjutkan antrean, atau retry semua task gagal dan dibatalkan. Mengetik menyaring daftar; Enter menjalankan command yang disorot.
- **Fullscreen player.** Tombol fullscreen di kontrol player mengunci landscape dengan bar immersive di mobile dan memulihkan semuanya saat keluar atau dispose.
- **Geser hapus recent.** Unduhan terbaru di Home dapat digeser ke kiri untuk menghapus baris riwayatnya, dengan Undo seperti biasa. File tetap di disk.

### Peningkatan

- **192 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.95.0-windows-x64.zip`. Linux: `Talos-v0.95.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.94.0

Tindak lanjut aksesibilitas: heading seksi untuk screen reader, focus ring berwarna aksen, dan test skala teks 2.0 untuk Configure dan player.

### Peningkatan

- **Semantics heading.** Label seksi kini diumumkan sebagai heading, jadi pengguna screen reader dapat melompat antar seksi alih-alih membaca setiap baris.
- **Focus ring.** Fokus keyboard di desktop kini memakai token fokus berwarna aksen alih-alih bawaan platform.
- **Test audit diperluas.** Configure dan layar galat player dipompa pada skala teks 2.0 tanpa exception, bergabung dengan cakupan shell dan grid. Tidak ditemukan overflow di kedua layar.
- **190 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.94.0-windows-x64.zip`. Linux: `Talos-v0.94.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.93.0

Library dan insights: heatmap aktivitas 30 hari, gauge penyimpanan, ukuran per koleksi, dan penetapan koleksi massal.

### Fitur baru

- **Heatmap 30 hari.** Aktivitas Insights kini menyertakan grid sebulan di mana setiap kotak adalah satu hari, diarsir sesuai kesibukannya, dengan tanggal dan hitungannya saat ditekan lama.
- **Gauge penyimpanan.** Bila platform melaporkan ruang bebas (Android), Insights menampilkan seberapa besar pustakamu memakai perangkat di samping jumlah bebasnya.
- **Rincian koleksi.** Insights menampilkan tiap koleksi dengan jumlah item dan total ukurannya, terbesar dulu.
- **Koleksi massal.** Mode pilih Finished mendapat aksi Tambahkan ke koleksi yang menetapkan satu koleksi ke semua item terpilih dalam satu kali tulis, memakai dialog pemilih yang sama dengan edit satuan.

### Peningkatan

- **187 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.93.0-windows-x64.zip`. Linux: `Talos-v0.93.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.92.0

Polish motion dan player: angka tabular, kartu hitung mundur up-next, sheet antrean putar, pop badge, dan kecepatan putar yang diingat.

### Fitur baru

- **Hitung mundur up-next.** Saat track selesai dan antrean punya item berikutnya, kartu menawarkannya dengan hitung mundur 5 detik. Lompat sekarang, tutup untuk tetap di sini, atau biarkan kedaluwarsa berpindah. Ulangi A-B tetap menang atas penyelesaian.
- **Sheet antrean putar.** Tombol queue-music di player membuka seluruh antrean dengan item sekarang ditandai; ketuk baris mana pun untuk melompat ke sana.

### Peningkatan

- **Angka tabular.** Gaya teks kecil dan label waktu player kini memakai angka tabular, jadi persen, kecepatan, ETA, dan timestamp berhenti bergeser setiap tick.
- **Pop badge.** Badge Downloads membesar singkat setiap hitungan aktif berubah (dilewati saat reduce motion).
- **Kecepatan diingat.** Kecepatan putar diterapkan ulang otomatis saat track berganti.
- **184 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.92.0-windows-x64.zip`. Linux: `Talos-v0.92.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.91.0

Alur app: sheet progres batch langsung, unduh cepat dengan tekan lama, badge antrean, saran clipboard pintar, dan thumbnail asli di item terbaru.

### Fitur baru

- **Sheet progres batch.** Fetch All kini menampilkan satu baris per tautan dengan status langsung (menunggu, probing, antre, gagal) alih-alih spinner senyap dan hitungan akhir. Sheet tidak dapat ditutup di tengah jalan dan tertutup saat batch selesai.
- **Unduh cepat.** Tekan lama tombol Fetch untuk langsung probe dan antre dengan pengaturan video bawaanmu, melewati Configure. Baris petunjuk di bawah tombol mengiklankannya saat ada tautan.
- **Aksi Lihat.** Snackbar konfirmasi antre (termasuk dari Configure) menawarkan Lihat, yang langsung berpindah ke tab Downloads.
- **Badge antrean.** Ikon tab Downloads membawa hitungan langsung pekerjaan aktif (berjalan, mengantre, dijeda), maksimal 99+, di navigation bar dan rail layout lebar.
- **Saran clipboard pintar.** Tautan yang ditemukan di clipboard saat aplikasi dibuka kini muncul sebagai chip saran yang dapat ditutup ("N tautan di clipboard - ketuk untuk memakai") alih-alih mengisi kolom diam-diam.
- **Thumbnail asli di item terbaru.** Unduhan terbaru di Home menampilkan artworknya lewat widget HistoryThumbnail bersama, tetap dengan hero ke player.

### Peningkatan

- **182 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.91.0-windows-x64.zip`. Linux: `Talos-v0.91.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.90.0

Wave perbaikan bug dari audit penuh: dua belas cacat terkonfirmasi diperbaiki, masing-masing dengan test regresi.

### Perbaikan bug

- **Tabrakan tag hero.** Home dan Downloads menampilkan entri yang sama dengan tag hero yang sama di dalam satu IndexedStack, yang dapat melempar "multiple heroes share the same tag" saat membuka player. Tag kini sadar sumber.
- **Cancel tidak berfungsi untuk task yang di-pause.** Tombol Cancel tampil tetapi manager mengabaikan task paused. Cancel kini berfungsi, dan task paused tidak lagi ditawari Retry (yang diam-diam memulai ulang).
- **Item player rusak mengganjal antrean.** File yang gagal dibuka kini menampilkan tombol Sebelumnya dan Berikutnya di layar galat alih-alih menghentikan seluruh antrean.
- **Pause terlambat dapat menduplikasi file selesai.** Jeda setelah engine selesai tetapi sebelum penyimpanan tidak lagi membuang unduhan yang sudah selesai; lanjut tidak lagi mengunduh ulang sebagai Title(1).
- **Label volume macet.** Seretan vertikal yang dibatalkan kini membersihkan overlay volume.
- **Tanggal 1970.** Baris riwayat tanpa tanggal tidak lagi tampil sebagai 01.01.1970.
- **Estimasi ETA basi.** Estimasi sisa waktu kini hanya menghitung task yang berjalan, dan lanjut/retry membersihkan ETA lama.
- **Chip salah terhapus.** Chip tumpukan terhapus berdasarkan nilai, bukan indeks yang ditangkap.
- **CSV kehilangan koleksi.** Ekspor dan impor CSV riwayat kini membawa kolom koleksi, toleran terhadap file lama tanpanya.
- **Timeout yang tidak benar-benar timeout.** Panggilan probe/versi desktop meningkat dari terminate ke kill paksa setelah masa tenggang.
- **Tumpukan backup otomatis.** Backup otomatis desktop hanya menyimpan empat file bertanggal terbaru.
- **Import replace menyisakan task paused.** Ganti antrean kini mengganti task paused bersama yang mengantre.
- **181 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.90.0-windows-x64.zip`. Linux: `Talos-v0.90.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.89.0

Tumpukan tautan di Home: tempel tautan satu per satu ke tumpukan yang terlihat, lalu unduh semuanya lewat antrean.

### Fitur baru

- **Tumpuk tautan satu per satu.** Ketik atau tempel tautan, ketuk tombol tambah-tautan, dan tautan menjadi chip bernomor di atas kolom. Kolom bersih untuk tautan berikutnya. Menempel beberapa baris menumpuk semua tautan sekaligus, URL diekstrak dari teks sekitarnya, dan duplikat dilaporkan alih-alih ditumpuk dua kali.
- **Hapus atau bersihkan.** Hapus satu chip, atau bersihkan seluruh daftar. Baris jumlah selalu menunjukkan berapa tautan yang siap.
- **Unduh semua dari tumpukan.** Fetch mengantrekan tautan yang ditumpuk (plus yang masih ada di kolom) lewat alur batch normal: probe tiap tautan, lalu unduh satu per satu sesuai urutan antrean. Membatalkan dialog mode menjaga tumpukan tetap utuh.
- **Simpan tumpukan.** Tombol bookmark menyimpan semua tautan yang ditumpuk ke Saved links bila tumpukan tidak kosong.

### Peningkatan

- **177 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.89.0-windows-x64.zip`. Linux: `Talos-v0.89.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.88.0

Audit aksesibilitas dan UX: warna status yang lolos WCAG AA di mode gelap, target seret 48dp, toggle pilihan berlabel, dan test regresi untuk kontras, skala teks 2.0, dan reduce motion.

### Peningkatan

- **Kontras status mode gelap diperbaiki.** Warna status hanya terukur 3,0 sampai 4,1 di permukaan gelap. Kini ada varian mode gelap yang lebih terang, dan warna warning sedikit digelapkan untuk permukaan terang. Setiap pasangan palet, aksen, dan status dihitung ulang dalam suite test agar tidak regresi diam-diam.
- **Toggle pilihan mengumumkan statusnya.** Lingkaran pilihan kini menjadi tombol toggle berlabel untuk screen reader, dengan target penuh 48dp.
- **Pegangan seret menjadi 48dp** sesuai panduan target sentuh platform.
- **Favorit grid tetap terbaca** di thumbnail apa pun berkat cakram gelap di belakang ikon.
- **Test audit ditambahkan.** Shell dipompa melalui setiap tab pada skala teks 2.0 tanpa exception overflow, dan pengaturan reduce motion diverifikasi mencapai pohon widget.
- **174 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.88.0-windows-x64.zip`. Linux: `Talos-v0.88.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.87.0

Integrasi desktop: tray opt-in dengan minimalkan ke tray, impor URL drag-and-drop, dan entri desktop Linux.

### Fitur baru

- **Minimalkan ke tray (opt-in, default mati).** Di desktop, menutup jendela dapat menyembunyikan Talos ke ikon tray alih-alih keluar, jadi unduhan tetap berjalan. Klik ikon tray untuk memunculkan lagi jendelanya. Menu tray membuka aplikasi, menjeda atau melanjutkan antrean, dan keluar sungguhan.
- **Drag and drop.** Jatuhkan file teks berisi tautan (atau tautan) ke jendela desktop dan Talos mengantrekan URL yang ditemukan dengan pengaturan globalmu, seperti impor massal.
- **Entri desktop Linux.** Pohon source kini menyertakan `packaging/talos.desktop` untuk instalasi manual dari tarball.

### Peningkatan

- **171 test lulus**, analyzer bersih, dan nol em/en dash.
- **Status jujur.** Perilaku tray bergantung pada lingkungan desktop (beberapa setup Linux tidak punya tray sama sekali, dalam hal itu Talos menutup seperti biasa). Tray dan drag-and-drop dikompilasi oleh CI di semua platform desktop tetapi masih perlu pemeriksaan sesi desktop nyata.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.87.0-windows-x64.zip`. Linux: `Talos-v0.87.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.86.0

Integrasi Android lanjutan: widget antrean home screen dan picture-in-picture untuk player.

### Fitur baru

- **Widget home screen.** Pasang widget Talos untuk melihat unduhan yang berjalan beserta progresnya, jumlah antrean, atau status jeda. Ketuk untuk membuka aplikasi. Update dibatasi frekuensinya agar tidak mengganggu engine unduhan.
- **Picture-in-picture.** Saat video terbuka di player bawaan, menekan Home mengecilkan player ke jendela melayang yang tetap memutar. Memakai rasio aspek video, dibatasi ke rentang sistem.

### Peningkatan

- **171 test lulus**, analyzer bersih, dan nol em/en dash.
- **Status jujur.** Widget dan PiP dikompilasi oleh CI tetapi masih perlu pemeriksaan perangkat nyata sebelum disebut terverifikasi penuh. Kontrol notifikasi media session dan ikon launcher bertema sengaja tidak ada di rilis ini: yang pertama butuh keputusan plugin media, yang kedua butuh aset logo monokrom yang belum ada.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.86.0-windows-x64.zip`. Linux: `Talos-v0.86.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.85.0

Integrasi sistem: bahasa in-app, reduce motion, palet AMOLED, deep link dan open-with Android, viewer log crash, dan backup otomatis mingguan yang opsional.

### Fitur baru

- **Bahasa in-app.** Pilih English atau Bahasa Indonesia di dalam aplikasi, terpisah dari bahasa sistem.
- **Reduce motion.** Sakelar yang mematikan animasi Talos walau sistem mengizinkannya, di atas pengaturan sistem yang sudah ada.
- **Tema AMOLED.** Latar hitam pekat di mode gelap untuk layar OLED.
- **Deep link di Android.** Tautan yang dibuka dengan Talos masuk ke kolom fetch, termasuk tautan `talos://download?url=...`. Talos muncul di pemilih open-with sistem dan tidak pernah menggantikan browser defaultmu.
- **Viewer log crash.** Diagnostics kini menampilkan log crash yang tercatat dengan aksi salin dan bersihkan.
- **Backup otomatis mingguan.** Secara opsional simpan backup JSON lengkap ke folder downloadmu sekali seminggu.

### Peningkatan

- **170 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.85.0-windows-x64.zip`. Linux: `Talos-v0.85.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.84.0

Library dan insights: koleksi untuk item selesai, filter periode, tampilan grid, pemeriksaan file hilang, streak unduhan, dan hapus otomatis file lama yang opsional.

### Fitur baru

- **Koleksi.** Tetapkan item selesai ke koleksi bernama (misalnya Musik atau Workshop) dari menu item, dengan chip saran untuk nama yang sudah ada. Filter tab Finished berdasarkan koleksi.
- **Filter periode.** Tampilkan hanya 7 atau 30 hari terakhir di tab Finished, digabung dengan pencarian, jenis, dan filter favorit.
- **Tampilan grid.** Beralih Finished antara daftar dan grid. Pilihan diingat. Kartu grid tetap memiliki hero ke player.
- **Pemeriksaan file hilang.** Insights dapat memindai item selesai yang filenya sudah tidak ada di disk dan menghapus baris usang tersebut saja.
- **Streak unduhan.** Insights menampilkan berapa hari berturut-turut kamu mengunduh, berakhir hari ini atau kemarin.
- **Hapus otomatis file lama.** Secara opsional hapus file beserta barisnya setelah melewati 30, 90, atau 365 hari. Default mati; pengaturan menunjukkan berapa file yang akan dihapus sekarang dan langsung diterapkan.

### Peningkatan

- **168 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.84.0-windows-x64.zip`. Linux: `Talos-v0.84.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.83.0

Antrean pintar: jeda dan lanjut per task, prioritas antrean, impor URL massal, estimasi sisa waktu, dan budget retry per jenis error.

### Fitur baru

- **Jeda dan lanjut per task.** Jeda unduhan yang berjalan atau mengantre tanpa membatalkannya. File sebagian tetap di disk, jadi lanjut meneruskan unduhan alih-alih memulai dari nol. Task yang dijeda bertahan setelah app restart dan tetap dijeda sampai kamu melanjutkannya.
- **Prioritas antrean.** Pindahkan task yang menunggu ke atas atau bawah, atau kirim ke berikutnya dengan **Jalankan berikutnya**, dari menu task. Unduhan yang berjalan tidak pernah diacak urutannya.
- **Impor URL.** Tempel daftar tautan di layar Downloads (satu per baris, komentar boleh) dan Talos mem-probe lalu mengantrekan tiap tautan dengan pengaturan globalmu. Satu tautan buruk tidak pernah menghalangi sisanya.
- **Sisa waktu.** Tab aktif menampilkan estimasi ETA engine saat unduhan berjalan.

### Peningkatan

- **Budget retry per jenis error.** Kegagalan stabil (izin ditolak, disk penuh, URL tidak didukung) tidak lagi membakar retry otomatis yang akan gagal dengan cara yang sama. Kegagalan jaringan dan timeout tetap memakai budget yang dikonfigurasi.
- **Perbaikan batch fetch.** Unduhan batch kini membawa custom header juga, lewat builder request settings yang sama dengan impor massal.
- **163 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.83.0-windows-x64.zip`. Linux: `Talos-v0.83.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.82.0

Player pro: antrean putar dengan auto-advance, gesture sentuh, kontrol auto-hide, timer tidur, dan ulangi A-B.

### Fitur baru

- **Antrean putar.** Membuka item selesai kini mengantrekan daftar tempat kamu membukanya. Tombol berikutnya dan sebelumnya (dan tombol N dan P di desktop) berpindah di dalamnya, Sebelumnya memulai ulang track bila kamu sudah lebih dari 3 detik, dan pemutaran maju sendiri saat track berakhir.
- **Gesture sentuh.** Ketuk dua kali sisi kiri atau kanan video untuk seek 10 detik, ketuk dua kali tengah untuk putar atau jeda, dan seret vertikal di paruh kanan untuk mengubah volume, dengan label di layar.
- **Kontrol auto-hide.** Saat memutar, kontrol memudar setelah 3 detik dan bar sistem tersembunyi (mode immersive). Ketuk untuk memunculkannya lagi. Jeda selalu menampilkannya lagi.
- **Timer tidur.** Jeda pemutaran setelah 5 sampai 60 menit dari menu timer. Berpindah track membatalkannya.
- **Ulangi A-B.** Tandai bagian dengan tombol A dan B dan bagian itu berulang sampai kamu menghapusnya. Loop ini menang atas antrean, jadi bagian yang diulang tidak pernah lompat ke track berikutnya.

### Peningkatan

- **Keyboard.** N dan P kini berpindah dalam antrean, di samping tombol spasi dan panah yang sudah ada.
- **Resume per track.** Berpindah track menyimpan posisi track keluar dan memulihkan posisi track masuk, seperti sebelumnya.
- **157 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.82.0-windows-x64.zip`. Linux: `Talos-v0.82.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.81.0

Fondasi desain dan motion: skala tipografi bersama, transisi tab searah, hero ke player, skeleton loading, empty state berilustrasi, dan undo untuk penghapusan.

### Fitur baru

- **Undo penghapusan.** Menghapus entri selesai, tautan tersimpan, atau preset kini menawarkan Urungkan selama beberapa detik. File itu sendiri tetap di disk bila hanya barisnya yang dihapus.
- **Hero ke player.** Mengetuk unduhan selesai menerbangkan thumbnailnya ke artwork atau area video player.

### Peningkatan

- **Design token v2.** Satu skala tipografi (display sampai label), breakpoint bersama, dan token radius kini menggerakkan tema, jadi layar tidak lagi mengarang ukuran sendiri.
- **Transisi tab.** Berpindah tab bergeser selangkah ke arah perjalanan dengan fade, dan menghormati reduce motion.
- **Transisi halaman.** Route yang dibuka memakai transisi fade-forwards Material 3 di semua platform.
- **Skeleton loading.** Saat tautan di-probe, kartu placeholder memperlihatkan bentuk hasilnya alih-alih spinner polos.
- **Empty state berilustrasi.** Layar kosong kini menampilkan ikon di dalam badge accent berlapis.
- **Entrance daftar.** Entri selesai masuk bertahap dengan lembut pada tampilan pertama.
- **152 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.81.0-windows-x64.zip`. Linux: `Talos-v0.81.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.80.0

Kebersihan proyek: lebih sedikit izin Android, state jendela Linux yang setia, dan packaging yang menjaga file executable tetap executable.

### Peningkatan

- **Lebih sedikit izin.** Talos tidak lagi meminta akses baca media yang tidak dipakai; hanya notifikasi (Android 13+) dan akses tulis legacy (Android 7-9) yang tersisa.
- **State jendela Linux.** Ukuran dan state maximized diingat, dan ukuran normal kembali saat unmaximize.
- **Artifact Linux dan macOS.** CI mengemas bundle Linux sebagai tar dan app macOS sebagai zip, jadi executable bit dan struktur bundle bertahan.
- **CI Windows.** Langkah build gagal pada command mana pun, bukan hanya yang terakhir.
- **Guard signing.** Secret keystore yang hilang gagal lebih awal dengan pesan jelas.
- **Lisensi font.** Teks SIL OFL untuk Inter dan Marcellus kini muncul di halaman lisensi.
- **Resource.** Resource duplikat yang mati dihapus, ikon launcher bulat dipakai, dan keystore diabaikan di mana pun.
- **149 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.80.0-windows-x64.zip`. Linux: `Talos-v0.80.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.79.0

Robustness engine dan command: pembatalan dihormati, command panjang menyimpan outputnya, dan state latar belakang dibersihkan.

### Peningkatan

- **Cancel saat menunggu lock.** Unduhan yang dibatalkan saat menunggu lock engine langsung berhenti alih-alih dimulai.
- **Cancel per command.** Membatalkan satu command kustom tidak bisa menghentikan command baru yang dimulai sesudahnya.
- **Command panjang.** Command kustom dibatasi 30 menit alih-alih 2, dan outputnya dipecah jadi baris nyata sehingga log tetap terbatas dan terbaca.
- **Gesture back.** Keluar dari dialog command dengan back kini menghentikan command Android juga.
- **Shutdown bersih.** Manager yang sudah di-dispose tidak lagi memulai unduhan baru, dan command yang dibatalkan melupakan prosesnya.

### Perbaikan bug

- **Baris log terakhir.** Kedua buffer output di-flush meski command berakhir dengan SystemExit.
- **Encoding probe.** Nilai yang tidak bisa di-encode kini melaporkan error yang jelas alih-alih kegagalan generik.

149 test lulus, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.79.0-windows-x64.zip`. Linux: `Talos-v0.79.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.78.0

Perbaikan keamanan data dari audit keempat: file yang tersimpan tidak lagi hilang saat sebagian gagal, unduhan yang dibatalkan membersihkan diri, dan unduhan yang dilanjutkan mempertahankan file parsialnya.

### Peningkatan

- **Resume benar-benar melanjutkan.** File `.part` yang tersisa tidak lagi dianggap tabrakan nama, jadi unduhan hasil restore atau retry melanjutkan alih-alih mulai dari nol.
- **Cleanup lebih aman.** File lokal asli dihapus hanya setelah semua output tersimpan, jadi kegagalan berikutnya tidak bisa menghancurkan satu-satunya salinan.
- **Impor antrean.** Penggantian antrean tetap disimpan meski daftar yang diimpor kosong.

### Perbaikan bug

- **Audio yang dibatalkan.** Unduhan audio yang dibatalkan kini menghapus file sisanya.
- **Merge gagal.** Merge yang gagal menghapus output parsial dan file sumbernya.
- **Cancel merge.** Merge yang dihentikan lewat cancel dari notifikasi dianggap cancel, bukan error, dan tidak lagi membuang merge sukses sebelumnya.
- **Pengelompokan merge.** Nama file biasa seperti `Track.final.mp4` tidak lagi disangka bagian stream lalu dihapus.
- **Cancel saat post-processing.** Tidak ada lagi baris history yang ditulis setelah cancel.
- **149 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.78.0-windows-x64.zip`. Linux: `Talos-v0.78.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.77.0

Command kustom kini bisa dibatalkan di Android dan memakai folder kerja yang dikonfigurasi.

### Peningkatan

- **Batalkan command kustom.** Tombol Cancel menghentikan command yang berjalan di Android, bukan hanya menyembunyikan outputnya, dan engine meminta yt-dlp berhenti pada baris berikutnya.
- **Folder kerja.** Folder yang dikonfigurasi dipakai sebagai working directory di Android juga, jadi path output relatif mendarat di tempat yang diharapkan.
- **148 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.77.0-windows-x64.zip`. Linux: `Talos-v0.77.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.76.0

Perburuan regresi atas enam rilis terakhir, dengan edge case yang ditemukan sudah diperbaiki, plus resume playback.

### Peningkatan

- **Resume playback.** Player melanjutkan dari posisi terakhir dan melupakan posisi saat mendekati akhir.
- **Impor antrean mengganti.** Mengimpor atau me-restore antrean mengganti item yang menunggu, sesuai isi dialog, dan tidak pernah menyentuh unduhan yang berjalan.

### Perbaikan bug

- **Salinan yatim.** Simpan yang gagal tidak lagi meninggalkan file yang sudah tersalin di Downloads atau folder pilihan.
- **Cancel saat cek gate.** Task yang dibatalkan saat WiFi atau baterai dicek tidak lagi tetap mulai, dan pause saat pengecekan menahannya.
- **Output basi.** Hanya path yang sudah tidak ada yang dibuang, dan hanya jika ada output nyata yang bertahan.
- **Race reset.** Reset tidak lagi bisa diisi ulang oleh baris history yang ditulis di antara dua await.
- **Watchdog stall.** Menghapus item antrean tidak lagi mematikan watchdog unduhan yang berjalan.
- **Retry basi.** Retry pada task yang sudah berjalan lagi ditolak, jadi tidak mengunduh dua kali.
- **Cleanup cancel.** Unduhan audio, merge yang gagal, dan merge parsial kini membersihkan sisanya.
- **Versi antrean.** File antrean tanpa versi numerik dibaca alih-alih dikarantina.
- **Pemulihan.** History rusak dan settings dengan bentuk salah disisihkan alih-alih ditimpa.
- **CSV.** Kutip di dalam sel tanpa kutip tidak lagi menggeser kolom.
- **Duplikat.** Fallback judul kini menghormati jenis media seperti key URL.
- **Controller dialog.** Dialog edit dan clip tidak lagi membuang controller saat animasi keluar.
- **Guard command.** Penanda akhir opsi yang sudah ada tidak pernah digandakan.
- **148 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.76.0-windows-x64.zip`. Linux: `Talos-v0.76.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.75.0

Polesan desktop dan mobile: kontrol keyboard di player, ukuran jendela Linux yang diingat, lock engine yang lebih aman, dan pemilih format yang lebih kuat.

### Peningkatan

- **Keyboard desktop.** Space memutar atau menjeda di player dan tombol panah seek 10 detik.
- **Ingat jendela Linux.** Jendela dibuka lagi dengan ukuran terakhirnya.
- **Lock engine terbatas.** Command yang macet tidak lagi bisa memblokir antrean selamanya: unduhan berhenti dengan pesan jelas, dan command kustom menolak menunggu di belakang unduhan yang berjalan.
- **Pemilih format lebih kuat.** Situs yang hanya menyediakan stream gabungan kini punya baris yang bisa dipilih di mode manual.
- **Saved link.** Home menampilkan pratinjau singkat dengan Tampilkan semua alih-alih membangun semua kartu.
- **Dialog command.** Save dinonaktifkan sampai kedua kolom terisi.
- **Kecepatan player.** Menu kecepatan menawarkan 0.5x sampai 2x.
- **143 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.75.0-windows-x64.zip`. Linux: `Talos-v0.75.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.74.0

Polesan akhir engine native: merge dilacak per unduhan, output probe terisolasi penuh, dan progres fragment tidak bisa race lagi.

### Peningkatan

- **Pelacakan merge per task.** Membatalkan satu unduhan tidak lagi menghentikan merge FFmpeg task lain, dan cancel diarahkan ke sesi yang benar.
- **Output probe terisolasi.** Probe tidak lagi menulis ke log unduhan yang berjalan, bahkan lewat stream internal yt-dlp.
- **Baris log thread-safe.** Worker fragment yang menulis progres bersamaan tidak bisa kehilangan atau mencampur baris.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.74.0-windows-x64.zip`. Linux: `Talos-v0.74.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.73.0

Pass pembersihan terakhir: lompat cepat menjangkau semua bagian pengaturan, posisi jendela tetap benar setelah ditutup saat minimized, dan file antrean dari versi lebih baru tidak pernah ditimpa.

### Peningkatan

- **Lompat cepat.** Semua bagian pengaturan ter-mount, jadi chip menjangkau Jaringan, Tampilan, dan Cadangan juga.
- **Posisi jendela.** Menutup aplikasi Windows saat minimized tidak lagi membukanya kembali dalam keadaan minimized.

### Perbaikan bug

- **File antrean lebih baru.** Antrean yang ditulis versi Talos lebih baru disisihkan sebagai `queue.json.newer` alih-alih ditimpa.
- **Pemilih folder.** Picker yang tidak pernah mengembalikan hasil dilepas setelah lima menit alih-alih membuat UI menunggu selamanya.
- **140 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.73.0-windows-x64.zip`. Linux: `Talos-v0.73.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.72.0

Pass penguatan test suite: jalur paling berisiko kini tercakup dan beberapa test yang bisa lulus tanpa membuktikan apa pun diperketat.

### Peningkatan

- **Coverage lifecycle antrean.** Test baru mengimpor antrean ke manager yang berjalan, memastikan id duplikat diabaikan, dan memeriksa bahwa task hasil restore benar-benar mulai.
- **Round trip CSV.** Hasil ekspor diimpor kembali dan setiap field dibandingkan.
- **Field backup.** Copy request dan round trip JSON kini memeriksa urutan playlist, proxy, tinggi, SponsorBlock, remux, dan lainnya.
- **Assertion nyata.** Test private mode kini membuktikan task selesai, test broken stream membuktikan antrean terus jalan, dan test kegagalan atomic write memeriksa pembersihan file sementara.
- **Parity dua bahasa.** Test metadata placeholder kini memeriksa kedua file bahasa.
- **Cleanup deterministik.** Test retry memulihkan override statisnya lewat tearDown.
- **140 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.72.0-windows-x64.zip`. Linux: `Talos-v0.72.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.71.0

Pengerasan native Android: satu instance activity, kontrol responsif, penyimpanan lebih aman, dan pembatalan yang bersih.

### Peningkatan

- **Kontrol responsif.** Status, setup, dan cancel berjalan di pool kecil sendiri, jadi probe panjang tidak bisa memblokirnya.
- **Penyimpanan.** Memilih ulang folder melepas grant lama, grant read-only dibersihkan dengan benar, dan penghapusan berjalan di luar main thread.
- **Buka dan bagikan.** Path file biasa kini lewat FileProvider.
- **Gate ruang kosong.** Pengecekan ruang mengukur folder tempat file benar-benar akan disimpan.
- **Pembatalan.** Unduhan yang dibatalkan membersihkan file sisanya, dan di Linux serta macOS proses ffmpeg anaknya ikut dihentikan.
- **Parsing kokoh.** JSON probe tidak pernah berisi NaN atau infinity, dan URL berawalan strip di command kustom diletakkan setelah penanda akhir opsi.

### Perbaikan bug

- **Instance engine kedua.** Shortcut, share, dan tile Quick Settings memakai ulang activity yang berjalan alih-alih membuat engine dan isolate kedua.
- **Pemilihan folder bersamaan.** Permintaan pilih kedua ditolak saat picker masih terbuka, jadi hasilnya tidak salah future.
- **Grant folder tersimpan.** Memilih folder baru tidak lagi membocorkan grant sebelumnya sampai Android menolak grant baru.
- **138 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.71.0-windows-x64.zip`. Linux: `Talos-v0.71.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.70.0

Pass audit ketiga dengan perbaikan di dialog, antrean, berbagi, dan startup.

### Peningkatan

- **Impor antrean.** Item antrean hasil impor dan restore kini masuk ke antrean yang berjalan dan mulai diunduh, bukan hanya ditulis ke disk.
- **Ekspor antrean live.** Ekspor membaca antrean manager, bukan file terakhir.
- **Keamanan cleanup.** Pembersihan file sementara menunggu antrean kosong, dan sapuan startup berjalan setelah antrean dipulihkan.
- **Filter tag.** Filter yang tag-nya sudah hilang tidak lagi menyembunyikan semua saved link.
- **Dialog batch.** Dua ketukan cepat tidak lagi membuka dialog batch dua kali.
- **Retensi history.** Mengubah pengaturan retensi langsung memangkas, bukan saat launch berikutnya.

### Perbaikan bug

- **Dialog What's new.** Kini tampil dari bawah MaterialApp alih-alih melempar error setiap launch, dan versi ditandai setelah dialog benar-benar muncul.
- **Output merge.** File di luar grup merge (entry yang sudah muxed, subtitle) tidak lagi dibuang saat grup lain berhasil di-merge.
- **Ekor log.** Baris terakhir parsial dan diagnostik stderr tidak lagi hilang.
- **Berbagi massal.** Content URI yang dipilih dibagikan lewat sheet sistem alih-alih dilewati.
- **Pemilih format.** Beralih antara Video dan Audio membersihkan selector yang dipilih untuk mode lain.
- **Clip range.** Menghapus hanya satu batas kini benar-benar berlaku.
- **Baris swipe.** Ikonnya sesuai dengan aksinya: hapus dari daftar, file tetap ada.
- **Rename.** Ekstensi diambil dari nama file, bukan folder induk yang mengandung titik.
- **Revisi history.** Rename atau move file menyegarkan tampilan cache seperti rincian folder.
- **Deteksi URL.** Tanda baca di akhir dibuang.
- **Layout intro.** Intro bisa digulir di layar pendek dan text scale besar.
- **Dialog log.** Baris terbaru yang tampil, bukan yang terlama.
- **138 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.70.0-windows-x64.zip`. Linux: `Talos-v0.70.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.69.0

Mengambil link dan mengantrekan banyak unduhan kini bisa saat ada unduhan berjalan, dan skip di player tidak lagi memutar ulang video dari awal.

### Peningkatan

- **Probe saat mengunduh.** Di Android, membaca detail link tidak lagi menunggu unduhan yang berjalan, jadi link lain bisa ditempel dan diantrekan kapan saja.
- **Buka eksternal.** Header player selalu menawarkan membuka file di player sistem.
- **Audio landscape.** Player audio bisa digulir alih-alih meluber saat kontrol menyisakan sedikit tinggi.
- **137 test lulus**, analyzer bersih, dan nol em/en dash.

### Perbaikan bug

- **Player mengulang.** Skip pada file yang durasinya terlambat atau nol dulu kembali ke awal; tombol skip kini memakai posisi sebenarnya.
- **Slider mati.** Bar seek dinonaktifkan sampai durasi diketahui, jadi tidak lagi memantul balik seolah rusak.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.69.0-windows-x64.zip`. Linux: `Talos-v0.69.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.68.0

Aksi notifikasi yang mengikuti status antrean, plus integrasi sistem Android untuk gesture back dan bahasa per aplikasi.

### Peningkatan

- **Aksi notifikasi dinamis.** Notifikasi yang berjalan menampilkan Jeda, atau Lanjutkan saat antrean dijeda.
- **Predictive back.** Android 14+ menampilkan pratinjau back sistem alih-alih pop biasa.
- **Bahasa per aplikasi.** Inggris dan Indonesia muncul di pemilih bahasa aplikasi Android 13+.
- **134 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.68.0-windows-x64.zip`. Linux: `Talos-v0.68.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.67.0

Integrasi native Android: tile Quick Settings, merge yang bisa dibatalkan, dan unduhan yang ter-scan.

### Peningkatan

- **Tile Quick Settings.** Tambahkan tile Talos ke panel sistem untuk menjeda atau melanjutkan antrean tanpa membuka aplikasi.
- **Merge bisa dibatalkan.** Membatalkan saat merge FFmpeg kini benar-benar menghentikan FFmpeg dan membuang output parsialnya, bukan menyelesaikan merge dulu.
- **Terlihat di galeri.** File yang disimpan di Android 7-9 di-scan, jadi galeri dan aplikasi file langsung melihatnya.
- **134 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.67.0-windows-x64.zip`. Linux: `Talos-v0.67.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.66.0

Wave polish untuk penanganan jendela Windows, aksesibilitas, dan pipeline log Android.

### Peningkatan

- **Ingat jendela.** Windows membuka lagi di posisi dan ukuran terakhir, termasuk maximized, dan mengabaikan posisi yang tidak terlihat di monitor mana pun.
- **Ukuran minimum.** Jendela desktop tidak bisa diperkecil sampai layout rusak.
- **Format aksesibel.** Baris video dan audio mengumumkan pilihan sebagai grup radio, dan ukuran tak dikenal dilokalkan.
- **Diagnostics lebih jelas.** Pengaturan menampilkan Aktif atau Nonaktif alih-alih Granted atau Denied, dan jumlah tugas diperbarui langsung.
- **Log engine.** Buffer baris Android dipecah pada carriage return dan dibatasi, jadi output progres tidak bisa menumbuhkan memori tanpa batas.
- **134 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.66.0-windows-x64.zip`. Linux: `Talos-v0.66.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.65.0

Pass audit kedua untuk bridge Android, runner desktop, dan layar yang tersisa.

### Peningkatan

- **Salinan di latar belakang.** Menyimpan unduhan selesai ke Downloads atau folder pilihan tidak lagi berjalan di main thread Android, jadi UI tidak bisa membeku pada file multi-GB.
- **Berbagi file.** Path file biasa diekspos lewat FileProvider, jadi buka dan bagikan berfungsi di Android 7-9 dan di mode privat.
- **Startup.** Folder tersimpan divalidasi di latar belakang, bukan sebelum frame pertama.
- **Jendela.** Jendela desktop berjudul Talos, dan macOS mengingat ukuran serta posisinya.
- **Saved link.** Tiap saved link kini punya satu menu untuk salin, edit, buka, dan hapus.
- **Log command.** Dialog output menyimpan 500 baris terakhir, memperbarui maksimal 10 kali per detik, dan menampilkan Cancel hanya saat benar-benar bisa menghentikan command.
- **Crash log.** Error tak tertangkap ditulis ke crash log lokal untuk diagnosis.

### Perbaikan bug

- **Pemilih format.** Menutup sheet format tidak lagi mereset pilihan ke Auto.
- **Cookie generator.** Membukanya di debug build tidak lagi crash, dan navigasi tidak lagi menimpa kolom URL saat mengetik.
- **Player.** Play di akhir memulai ulang dari awal, slider seek membacakan waktu, dan buka eksternal menangani error.
- **Preset.** Preset hasil restore dengan nilai tak dikenal jatuh ke pilihan valid alih-alih membuat dropdown crash.
- **Diagnostics.** Retry membersihkan status dan pesan error lama.
- **134 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.65.0-windows-x64.zip`. Linux: `Talos-v0.65.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.64.0

Pass audit mendalam: penyimpanan lebih aman, antrean yang pulih dari gangguan engine, dan rebuild yang jauh lebih sedikit.

### Peningkatan

- **Simpan atomik.** Penulisan store diserialkan per file dan selalu rename ke target, jadi crash tidak bisa memotong settings, history, atau antrean.
- **Pemulihan antrean.** Event stream engine yang rusak, reset, atau outcome yang hilang tidak lagi mengunci antrean unduhan.
- **Rebuild lebih sedikit.** Tick progres kini hanya membangun ulang layar Unduhan, mengetik di kolom URL hanya membangun ulang kolomnya, dan animasi masuk kartu tugas berjalan sekali.
- **Pohon proses.** Membatalkan unduhan di Windows juga menghentikan ffmpeg anaknya.
- **Perbaikan layout.** Aksi kartu tugas ada di satu menu, toolbar playlist membungkus, dan status pill memendek alih-alih meluber.
- **Restore backup.** Path folder dari perangkat lain dibuang kecuali ada di sini, dan versi non-numerik ditolak.

### Perbaikan bug

- **Impor CSV.** Newline dalam kutipan, file tanpa header, kolom berurutan lain, dan ekspor enam kolom kini terimpor benar, dan tiap baris mendapat id unik.
- **Kontrol tab.** Pencarian dan filter tab Selesai muncul pada pergantian pertama, bukan setelah tick progres berikutnya.
- **Bagian pengaturan.** Lompat cepat memakai anchor per layar, jadi halaman pengaturan yang dibuka tidak lagi menggandakan global key.
- **Perbaikan kecil.** Repaint sparkline, throttle notifikasi, perbandingan versi update, parsing durasi playlist, dan pemetaan kolom di lebih banyak tempat.
- **132 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.64.0-windows-x64.zip`. Linux: `Talos-v0.64.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.63.0

Pintasan aplikasi Android kini berfungsi, dan antrean memeriksa ulang gate-nya saat aplikasi kembali aktif.

### Peningkatan

- **Pintasan berfungsi.** Pintasan launcher untuk cari, unduhan, dan jeda kini sesuai namanya: fokus ke kolom URL, buka Unduhan, atau tahan antrean.
- **Pemeriksaan saat resume.** Kembali ke aplikasi mengevaluasi ulang gate WiFi, baterai, penyimpanan, dan jadwal agar unduhan yang menunggu bisa segera mulai.
- **115 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.63.0-windows-x64.zip`. Linux: `Talos-v0.63.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.62.0

Aksi notifikasi, pintasan keyboard untuk tab, dan pembaruan progres yang lebih tenang.

### Peningkatan

- **Tombol notifikasi.** Notifikasi Android yang berjalan kini punya aksi Jeda yang menghentikan unduhan baru mulai.
- **Ketukan notifikasi.** Mengetuk notifikasi membuka tab Unduhan.
- **Pintasan tab.** Ctrl atau Cmd dengan 1 sampai 4 berpindah tab di desktop.
- **Pembaruan terbatas.** Teks notifikasi foreground diperbarui paling banyak sekali setiap 500 ms.
- **115 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.62.0-windows-x64.zip`. Linux: `Talos-v0.62.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.61.0

Penyempurnaan animasi dan feedback pada navigasi, pengaturan, dan insight.

### Peningkatan

- **Haptic bersama.** Navigasi, aksi tugas, dan sakelar pengaturan kini memakai satu helper feedback yang mengikuti pengaturan.
- **Pratinjau haptic.** Sakelar haptic memberi satu ketukan konfirmasi saat diaktifkan.
- **Kurangi gerak.** Lompat cepat pengaturan dan bilah insight kini mengikuti pengaturan sistem untuk mengurangi animasi.
- **115 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.61.0-windows-x64.zip`. Linux: `Talos-v0.61.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.60.0

Pass optimasi untuk layar unduhan yang sudah ada.

### Peningkatan

- **Isolasi repaint.** Kartu tugas dan sparkline kecepatan langsung dibungkus RepaintBoundary.
- **Stabilitas thumbnail.** Gambar jaringan memakai gapless playback saat gambar baru dimuat.
- **115 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.60.0-windows-x64.zip`. Linux: `Talos-v0.60.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.59.0

Update UI/UX untuk alur layar pengaturan yang sudah ada.

### Fitur baru

- **Lompat cepat.** Pengaturan kini punya pintasan bagian untuk engine, jaringan, tampilan, dan cadangan, membuka layar yang sama dengan posisi gulir di bagian terpilih.

### Peningkatan

- **Scroll controller.** Pengaturan kini memiliki dan membuang controller sendiri untuk navigasi bagian yang deterministik.
- **115 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.59.0-windows-x64.zip`. Linux: `Talos-v0.59.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.58.0

Update fondasi desain untuk layar dan komponen yang sudah ada.

### Peningkatan

- **Token desain.** Menambahkan token elevasi, opasitas, dan fokus di samping spacing, radius, serta warna status yang sudah ada.
- **Aksesibilitas.** Chip status Beranda dan chip tag tautan tersimpan kini punya label Semantics eksplisit.
- **Isolasi repaint.** Sparkline kecepatan langsung dibungkus RepaintBoundary agar pembaruan progres cepat tidak menggambar ulang widget lain.

### Verifikasi

- Analyzer bersih, seluruh tes lulus, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.58.0-windows-x64.zip`. Linux: `Talos-v0.58.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.57.0

Pass konsistensi data untuk fitur yang sudah ada.

### Peningkatan

- **Ringkasan cadangan.** Sebelum menyalin cadangan, dialog menampilkan jumlah baris riwayat, tautan, preset, perintah, dan antrean yang disertakan.
- **Pratinjau retensi.** Pengaturan retensi riwayat menampilkan jumlah baris yang akan dihapus untuk periode terpilih.
- **115 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.57.0-windows-x64.zip`. Linux: `Talos-v0.57.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.56.0

Pass performa dan konsistensi data untuk fitur yang sudah ada.

### Peningkatan

- **Debounce pencarian.** Pencarian terpadu di Beranda menunggu 150 ms sebelum menyaring, mengurangi rebuild saat mengetik.
- **Filter log.** Dialog log tugas bisa menyaring baris tanpa keluar dari dialog.
- **Pilihan duplikat.** Pembersihan duplikat bisa menyimpan entri terbaru atau terlama dalam satu grup.
- **BOM CSV.** Impor riwayat CSV tahan terhadap byte order mark di awal file.
- **115 test lulus**, termasuk cakupan pilihan duplikat dan BOM.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.56.0-windows-x64.zip`. Linux: `Talos-v0.56.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.55.0

Pass keandalan native untuk fitur yang sudah ada. Tidak ada fitur baru.

### Peningkatan

- **Notifikasi foreground.** Notifikasi unduhan kini menampilkan judul, persentase, dan kecepatan, diperbarui secara terbatasi bersama progres.
- **Pemulihan engine.** Setup Android mencoba sekali lagi jika inisialisasi Python gagal sesaat.
- **113 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.55.0-windows-x64.zip`. Linux: `Talos-v0.55.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.54.0

Update power-user yang menambahkan format ekspor dan operasi file massal.

### Fitur baru

- **Ekspor M3U.** Entri playlist terpilih bisa dibagikan sebagai playlist M3U sederhana.
- **Ekspor riwayat HTML.** Daftar selesai bisa dibagikan sebagai halaman HTML mandiri yang sudah di-escape.
- **Ubah nama massal.** Mode pilih bisa mengubah nama beberapa file selesai dengan token indeks.

### Verifikasi

- **113 test lulus**, termasuk cakupan ekspor M3U dan HTML.

### Ditunda

- Jalur paralel, pengaturan per situs, kebijakan lewati yang ada, command palette, dan shortcut keyboard membutuhkan integrasi engine atau desktop yang lebih dalam.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.54.0-windows-x64.zip`. Linux: `Talos-v0.54.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.53.0

Pass keandalan untuk fitur yang sudah ada. Tidak ada fitur baru.

### Peningkatan

- **Alasan menunggu gabungan.** Tab Aktif menampilkan semua alasan gate aktif sekaligus, bukan hanya yang pertama.
- **Jitter retry.** Coba ulang otomatis menambah jeda acak kecil agar tugas tidak retry bersamaan.
- **Skema antrean.** Antrean tersimpan kini punya versi, sementara file lama berformat list tetap bisa dibaca.
- **Pratinjau aturan folder.** Configure menampilkan aturan folder yang cocok dengan URL sebelum mengunduh.
- **Aksi pasca-unduhan aman.** Kegagalan buka atau bagikan tidak menggagalkan unduhan yang sudah selesai.

### Verifikasi

- **111 test lulus**, termasuk migrasi antrean lama.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.53.0-windows-x64.zip`. Linux: `Talos-v0.53.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.52.0

Update polish besar yang menambahkan pencarian, diagnostik, impor CSV, dan grafik kecepatan langsung.

### Fitur baru

- **Pencarian terpadu.** Beranda bisa mencari tautan tersimpan berdasarkan teks atau tag dan riwayat terbaru berdasarkan judul.
- **Grafik kecepatan.** Kartu tugas yang berjalan menampilkan sparkline kecil dari kecepatan terbaru.
- **Diagnostik.** Layar hanya-baca menampilkan status engine, versi, path FFmpeg, dan status gate antrean.
- **Impor riwayat CSV.** Tempel CSV yang pernah diekspor untuk menambah baris riwayat kembali.
- **Ukuran teks.** Pilih skala teks minimum 100, 110, 125, atau 150 persen.

### Peningkatan

- **110 test lulus**, termasuk parsing impor CSV.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.52.0-windows-x64.zip`. Linux: `Talos-v0.52.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.51.0

Update integrasi native kecil yang menambahkan pintasan aplikasi Android.

### Fitur baru

- **Pintasan aplikasi.** Menahan ikon aplikasi menawarkan Cari tautan, Unduhan, dan Jeda antrean. Label tersedia dalam English dan Bahasa Indonesia.

### Catatan

- Kontrol di notifikasi, tray desktop, drag and drop, widget, dan kunci biometrik tetap ditunda karena memerlukan isolasi service atau engine yang lebih dalam.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.51.0-windows-x64.zip`. Linux: `Talos-v0.51.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.50.0

Update besar yang memberi pustaka selesai kontrol langsung atas file dan entri.

### Fitur baru

- **Aksi file.** Ubah nama atau pindahkan file selesai dari menunya. Baris riwayat mengikuti path baru.
- **Penampil subtitle.** Daftar dan hapus file subtitle pendamping di dekat unduhan selesai.
- **Geser hapus.** Geser entri selesai ke kiri untuk menghapus baris riwayatnya.
- **Detail playlist.** Lihat semua entri playlist dalam bottom sheet berisi nomor, judul, dan durasi.
- **Sheet format.** Pemilih format kini membuka bottom sheet di semua platform.

### Peningkatan

- **109 test lulus**, termasuk ubah nama, pindah file, dan penemuan subtitle.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.50.0-windows-x64.zip`. Linux: `Talos-v0.50.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.49.0

Rilis optimasi terfokus. Tidak ada fitur baru, hanya kelancaran native dan pembersihan.

### Peningkatan

- **Rebuild Wawasan.** Pengelompokan folder di-cache berdasarkan revisi riwayat, sehingga tick progres tidak mengelompokkan ulang pustaka.
- **Input Beranda.** Deteksi URL dijalankan sekali per build, bukan beberapa kali dalam kartu input yang sama.
- **Thumbnail.** Gambar jaringan didekode pada 2x ukuran tampilan dengan filter rendah, mengurangi memori.
- **Persistensi antrean.** Perubahan status cepat digabung menjadi satu tulisan atomik, bukan banyak tulisan filesystem.

### Verifikasi

- **108 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.49.0-windows-x64.zip`. Linux: `Talos-v0.49.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.48.0

Update besar yang menyelesaikan peta jalan dengan penjadwalan per tugas dan pemindahan antrean terpisah.

### Fitur baru

- **Mulai terjadwal.** Opsi lanjutan menerima tanggal dan jam. Antrean menahan tugas sampai saat itu, lalu memulainya otomatis.
- **Impor/ekspor antrean.** Antrean tertunda bisa disalin atau dipulihkan sebagai JSON terpisah dari Pengaturan, di luar cadangan penuh.

### Peningkatan

- **108 test lulus**, termasuk persistensi dan gate jadwal.
- **Alasan menunggu jelas.** Tugas terjadwal menampilkan penjelasan khusus di tab Aktif.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.48.0-windows-x64.zip`. Linux: `Talos-v0.48.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.47.0

Update besar yang menambahkan tag pada tautan tersimpan dan filter berdasarkan tag.

### Fitur baru

- **Tag tautan tersimpan.** Dialog ubah kini menerima tag. Tag tampil di baris tersimpan dan filter chip menampilkan satu grup saja.

### Peningkatan

- **107 test lulus**, termasuk cakupan persistensi tag.
- **Kompatibel mundur.** Baris lama tanpa tag tetap berfungsi dan ditampilkan tanpa label tag.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.47.0-windows-x64.zip`. Linux: `Talos-v0.47.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.46.0

Update besar yang menambahkan perlindungan penyimpanan dan kepadatan antarmuka adaptif.

### Fitur baru

- **Jaga penyimpanan.** Di Android, unduhan baru menunggu saat ruang kosong di bawah 500 MB, 1 GB, atau 5 GB, lalu lanjut otomatis.
- **Chip status.** Beranda menampilkan WiFi atau seluler, pengisian daya, dan baterai rendah di Android.
- **Kartu ringkas.** Pilih kartu tugas dan riwayat ringkas atau nyaman.
- **Umpan balik getar.** Getar ringan opsional saat batal dan coba ulang, aktif secara default.

### Peningkatan

- **106 test lulus**, termasuk regresi gate ruang kosong.

### Ditunda

- Jalur paralel, kontrol di notifikasi, dan app shortcuts masih memerlukan kerja engine dan service yang lebih dalam.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.46.0-windows-x64.zip`. Linux: `Talos-v0.46.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.45.0

Update besar yang menyelesaikan peta jalan desain dengan onboarding dan wawasan penyimpanan.

### Fitur baru

- **Penyiapan cepat.** Beranda menampilkan daftar kecil yang bisa ditutup untuk izin, kesiapan engine, dan unduhan pertama.
- **Folder penyimpanan.** Wawasan mengelompokkan unduhan selesai berdasarkan folder induk beserta jumlah dan total ukuran.

### Peningkatan

- **105 test lulus**, termasuk cakupan pengelompokan folder.
- **Path lintas platform.** Pengelompokan folder menangani separator garis miring dan terbalik.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.45.0-windows-x64.zip`. Linux: `Talos-v0.45.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.44.0

Update besar yang merancang ulang pengalaman Unduhan dengan komponen dan gerak bersama.

### Fitur baru

- **Status pill.** Kartu tugas kini menampilkan label status jelas dengan ikon dan warna untuk mengantre, mengunduh, selesai, gagal, dan dibatalkan.
- **Empty state bersama.** Tab Aktif dan Selesai memakai komponen empty state yang sama dan dapat diakses, dengan satu aksi lanjutan.
- **Masuk bertahap.** Kartu tugas muncul dengan fade dan naik singkat secara bertahap, otomatis dimatikan saat reduced motion aktif.

### Peningkatan

- **104 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.44.0-windows-x64.zip`. Linux: `Talos-v0.44.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.43.0

Update besar yang meletakkan fondasi desain untuk gelombang antarmuka berikutnya.

### Fitur baru

- **Token desain.** Spacing, radius, dan warna status semantik bersama menggantikan nilai yang dibuat spontan.
- **Konstanta gerak.** Satu keluarga easing, tiga durasi, dan helper reduced motion membuat gerak konsisten.
- **Komponen bersama.** Status pill, wait reason banner, progress ring, dan empty state kini menjadi widget bersama.
- **Status menunggu lebih jelas.** Tab Aktif kini menjelaskan penantian karena hanya saat mengisi daya dengan banner komponen yang sama seperti gate lainnya.

### Peningkatan

- **104 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.43.0-windows-x64.zip`. Linux: `Talos-v0.43.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.42.0

Update besar yang menyelesaikan peta jalan otomatisasi dengan kontrol pengisian daya, berbagi banyak tautan, dan bantuan offline.

### Fitur baru

- **Hanya saat mengisi.** Di Android, unduhan tertunda bisa menunggu sampai perangkat dicolok. Hasil bridge yang tidak diketahui tetap mengizinkan antrean, bukan memblokirnya.
- **Bagikan banyak tautan.** Membagikan beberapa URL dari aplikasi lain kini meneruskan semuanya ke Beranda, sehingga alur batch yang sudah ada bisa menanganinya.
- **Bantuan offline.** Tentang kini menautkan FAQ bawaan tentang penyimpanan, alasan menunggu, cookie, membuka file, cadangan, dan masalah engine.

### Peningkatan

- **104 test lulus**, termasuk regresi gate pengisian daya.

### Catatan

- Jalur unduhan paralel dan kontrol di notifikasi tetap ditunda karena membutuhkan isolasi engine yang lebih dalam. Kunci biometrik juga ditunda karena menambah dependency dan izin baru.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.42.0-windows-x64.zip`. Linux: `Talos-v0.42.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.41.0

Update besar yang menambahkan berbagi massal dan pembersihan duplikat pada pustaka selesai.

### Fitur baru

- **Bagikan banyak.** Mode pilih di tab Selesai kini bisa membagikan beberapa file sekaligus lewat share sheet sistem.
- **Cari duplikat.** Wawasan bisa menghapus baris lama yang memiliki URL atau judul sama, menyisakan baris terbaru dan seluruh file di penyimpanan.

### Peningkatan

- **103 test lulus**, termasuk cakupan deteksi duplikat.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.41.0-windows-x64.zip`. Linux: `Talos-v0.41.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.40.0

Update besar yang menambahkan kontrol lanjutan per unduhan, otomatisasi keandalan, dan aturan alur file.

### Fitur baru

- **Opsi lanjutan.** Kecepatan, proxy, dan header HTTP bisa ditimpa untuk satu unduhan tanpa mengubah pengaturan global.
- **Urutan playlist.** Playlist bisa dijalankan sesuai urutan asli, terbalik, atau acak.
- **Aturan folder.** Aturan domain ke folder mengarahkan unduhan otomatis, termasuk pencocokan subdomain.
- **Backoff retry.** Pilih jeda linier atau eksponensial yang dibatasi untuk coba ulang otomatis.
- **Pengawas mandek.** Opsional coba ulang unduhan yang berhenti melaporkan progres selama beberapa menit.
- **Aksi setelah unduhan.** Opsional buka, bagikan, atau tambahkan file ke favorit setelah unduhan satu file berhasil.
- **Bersih saat start.** Opsional hapus file sementara lama saat aplikasi dibuka.
- **Yang baru.** Setelah update, dialog menautkan ke catatan rilis.

### Peningkatan

- **102 test lulus**, termasuk pencocokan aturan folder.
- **Timer gate** dibatalkan saat antrean tertunda dikosongkan atau cadangan dipulihkan.

### Ditunda ke gelombang berikutnya

- Jalur unduhan paralel dan kontrol di notifikasi membutuhkan isolasi engine yang lebih dalam dan akan dirilis setelah versi ini.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.40.0-windows-x64.zip`. Linux: `Talos-v0.40.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.39.0

Update besar yang membuat pengingat izin akurat dan menyelesaikan audit terfokus.

### Fitur baru

- **Status izin langsung.** Pengingat di Beranda kini hilang segera setelah semua izin yang dibutuhkan diberikan, termasuk saat pengguna kembali dari pengaturan sistem.

### Perbaikan bug

- **Izin gambar.** Menolak hanya akses gambar media tidak lagi membuat pengingat penyimpanan tetap muncul, karena unduhan membutuhkan akses video atau audio, bukan gambar sampul.
- **Timer antrean.** Mengosongkan antrean tertunda kini membatalkan timer WiFi, baterai, dan jendela unduhan yang tersisa.
- **Pulihkan cadangan.** Memulihkan pengaturan kini langsung memeriksa ulang antrean, sehingga gate yang hilang tidak membuat unduhan menunggu.

### Peningkatan

- **101 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.39.0-windows-x64.zip`. Linux: `Talos-v0.39.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.38.0

Update besar yang menambahkan pengingat izin di beranda.

### Fitur baru

- **Pengingat izin.** Jika akses notifikasi atau penyimpanan ditolak, Beranda menampilkan kartu pengingat dengan pintasan langsung ke pengaturan aplikasi sistem, alih-alih gagal diam-diam kemudian.

### Peningkatan

- **101 test lulus**, termasuk perilaku bridge izin yang tidak aktif di luar Android.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.38.0-windows-x64.zip`. Linux: `Talos-v0.38.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.37.0

Update besar yang menyempurnakan izin saat pertama kali dibuka dan menambahkan tinjauan izin di dalam aplikasi.

### Fitur baru

- **Akses penyimpanan saat awal.** Izin penyimpanan dan media kini diminta dalam dialog startup yang sama dengan notifikasi, memakai izin yang tepat untuk tiap level Android: akses media terperinci di API 33+, akses baca di API 29 sampai 32, serta baca dan tulis di API 24 sampai 28.
- **Tinjau izin.** Pengaturan kini menampilkan status izin notifikasi dan penyimpanan, dengan pintasan ke pengaturan aplikasi di sistem.

### Peningkatan

- **100 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.37.0-windows-x64.zip`. Linux: `Talos-v0.37.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.36.0

Update besar yang menambahkan simpan banyak tautan dan implementasi coba ulang yang lebih aman.

### Fitur baru

- **Simpan semua tautan.** Saat teks tempelan berisi beberapa URL, aksi Simpan semua menyimpan semua tautan yang terdeteksi sekaligus, melewati duplikat dan baris kosong.

### Peningkatan

- **Coba ulang lebih aman.** Retry kini menyalin request yang tersimpan alih-alih membangunnya satu per satu, sehingga opsi baru tidak pernah terhilang.
- **100 test lulus**, termasuk tautan tersimpan massal dan pelestarian field saat retry.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.36.0-windows-x64.zip`. Linux: `Talos-v0.36.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.35.0

Update besar yang meningkatkan akses ke detail unduhan aktif.

### Fitur baru

- **Salin URL tugas.** Setiap tugas aktif atau gagal kini punya aksi Salin URL, sehingga tautan bisa dipakai ulang tanpa membuka entri riwayat.
- **Log tugas langsung.** Penampil log tersedia di semua tahap, termasuk saat unduhan masih berjalan, bukan hanya setelah gagal.

### Peningkatan

- **98 test lulus**, analyzer bersih, dan nol em/en dash.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.35.0-windows-x64.zip`. Linux: `Talos-v0.35.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.34.0

Update besar yang memperbaiki anomali gate antrean dari audit terfokus, plus alasan menunggu yang terlihat di tab Aktif.

### Fitur baru

- **Alasan menunggu.** Tab Aktif kini menampilkan mengapa unduhan tertunda menunggu, dengan pesan terlokalisasi untuk antrean dijeda, WiFi, baterai rendah, dan jendela unduhan.

### Perbaikan bug

- **Jam jendela sama.** Jam mulai dan berakhir yang sama kini berarti tanpa pembatasan waktu, bukan memblokir antrean selamanya.
- **Probe gate tidak tersedia.** Saat bridge WiFi atau baterai tidak menghasilkan hasil, antrean tetap berjalan alih-alih menunggu tanpa batas.

### Peningkatan

- **98 test lulus**, termasuk cakupan fallback gate dan jam yang sama.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.34.0-windows-x64.zip`. Linux: `Talos-v0.34.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.33.0

Update besar yang menambahkan pembatas baterai rendah native untuk antrean unduhan.

### Fitur baru

- **Hemat baterai.** Di Android, unduhan baru menunggu saat baterai di bawah ambang pilihan (5, 10, 20, atau 30 persen) dan perangkat tidak sedang diisi. Tugas lanjut otomatis setelah kondisi membaik.

### Peningkatan

- **97 test lulus**, termasuk regresi gating baterai rendah dengan probe yang bisa disuntik.
- **Tanpa izin tambahan.** Status baterai dibaca dari broadcast sistem sticky, sehingga tidak ada prompt runtime baru.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.33.0-windows-x64.zip`. Linux: `Talos-v0.33.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.32.0

Update besar yang menambahkan pembersihan file sementara agar penyimpanan lokal tetap ringan.

### Fitur baru

- **Bersih file sementara.** Aksi di Pengaturan menghapus file `.tmp`, `.part`, `.ytdl`, dan `.download` lama dari data aplikasi serta folder output. File yang lebih baru dari satu jam dan unduhan selesai tetap disimpan.

### Peningkatan

- **96 test lulus**, termasuk perilaku pembersihan untuk file lama, baru, dan file yang tidak terkait.
- **Konfirmasi eksplisit.** Aksi pembersihan menjelaskan jenis file yang dihapus sebelum dijalankan.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.32.0-windows-x64.zip`. Linux: `Talos-v0.32.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.31.0

Update besar yang menambahkan jendela unduhan yang bisa diatur untuk antrean.

### Fitur baru

- **Jendela unduhan.** Unduhan yang antre bisa dibatasi pada jam mulai dan berakhir tertentu. Rentang lintas malam seperti 22 sampai 6 didukung. Tugas menunggu di antrean dan lanjut otomatis saat jendela terbuka.

### Peningkatan

- **95 test lulus**, termasuk kasus jendela normal, lintas malam, dan jam sama.
- **Lanjut langsung.** Mematikan jendela atau mengubah batasnya langsung menjalankan pengecekan antrean.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.31.0-windows-x64.zip`. Linux: `Talos-v0.31.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.30.0

Update besar yang menambahkan filter playlist berdasarkan durasi dan judul.

### Fitur baru

- **Filter playlist.** Configure kini punya dialog filter yang memilih entri playlist otomatis berdasarkan durasi minimal, durasi maksimal, dan teks judul. Filter tanpa hasil membiarkan pilihan saat ini dan menampilkan pesan.

### Peningkatan

- **93 test lulus**, termasuk cakupan filter durasi dan judul.
- **Durasi tidak diketahui.** Entri tanpa durasi dikecualikan saat batas durasi diatur, agar filter tidak menerima panjang yang tidak terverifikasi.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.30.0-windows-x64.zip`. Linux: `Talos-v0.30.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.29.0

Update besar yang menambahkan pengelolaan tautan tersimpan, plus penyempurnaan ekspor data.

### Fitur baru

- **Ubah tautan tersimpan.** Setiap tautan tersimpan kini punya aksi Salin dan Ubah. Mengubah tautan mempertahankan id dan tanggal asli, sehingga urutan daftar dan referensi riwayat tetap utuh.

### Peningkatan

- **92 test lulus**, termasuk uji persistensi perubahan tautan tersimpan.
- **Umpan balik.** Menyalin atau mengubah tautan tersimpan menampilkan konfirmasi snackbar terlokalisasi.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.29.0-windows-x64.zip`. Linux: `Talos-v0.29.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.28.0

Update besar yang menambahkan ekspor riwayat CSV dan perbaikan pembatalan native saat penggabungan FFmpeg.

### Fitur baru

- **Ekspor CSV.** Riwayat selesai bisa disalin atau dibagikan sebagai CSV berisi judul, URL, jenis, path, ukuran, tanggal, dan status favorit. Kolom yang mengandung koma, tanda kutip, atau baris baru di-escape dengan benar.

### Perbaikan bug

- **Batal saat gabung.** Bridge Android kini membatalkan sesi FFmpegKit aktif, sehingga tombol Batal saat penggabungan stream menghentikan proses, bukan hanya menandai flag yang tidak bisa dilihat oleh panggilan yang sedang memblokir.

### Peningkatan

- **91 test lulus**, termasuk cakupan escape CSV.
- **Bagikan ekspor.** Teks CSV riwayat bisa dibagikan lewat share sheet sistem, seperti cadangan.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.28.0-windows-x64.zip`. Linux: `Talos-v0.28.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.27.0

Update besar yang menambahkan kontrol antrean eksplisit dan cakupan pemilihan aset engine desktop.

### Fitur baru

- **Jeda dan lanjutkan antrean.** Unduhan baru bisa ditahan tanpa menghentikan tugas yang sedang berjalan. State jeda bertahan setelah restart, dan melanjutkan langsung menjalankan antrean.
- **Hapus unduhan tertunda.** Aksi dengan konfirmasi membatalkan semua tugas yang belum dimulai, tanpa menyentuh unduhan aktif.

### Peningkatan

- **90 test lulus**, termasuk cakupan jeda/lanjut dan pemilihan aset desktop.
- **Ikon berbeda.** Bersihkan yang selesai dan hapus yang tertunda kini memakai ikon berbeda agar tidak membingungkan.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.27.0-windows-x64.zip`. Linux: `Talos-v0.27.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.26.0

Update besar yang menambahkan header HTTP kustom, plus perbaikan urutan stream penggabungan native.

### Fitur baru

- **Header kustom.** Pengaturan menerima header `Nama: nilai` satu per baris. Setiap baris diteruskan ke yt-dlp lewat `--add-headers`, sehingga situs yang membutuhkan Referer tertentu bekerja tanpa file cookies.

### Perbaikan bug

- **Urutan stream gabungan.** Penggabung Android kini menaruh bagian yang lebih besar terlebih dahulu, sehingga FFmpeg memilih stream video saat yt-dlp mencantumkan audio lebih dulu.

### Peningkatan

- **88 test lulus**, termasuk uji argumen header kustom.
- **Header tersimpan.** Header kustom ikut tersimpan di pengaturan dan terbawa pada unduhan yang antre maupun yang dipulihkan.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.26.0-windows-x64.zip`. Linux: `Talos-v0.26.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.25.0

Update besar yang menambahkan pembatas unduhan WiFi-only di Android dengan pemeriksaan konektivitas native.

### Fitur baru

- **Hanya WiFi.** Saat diaktifkan di Android, unduhan yang antre dijeda dan lanjut otomatis ketika koneksi WiFi aktif terdeteksi. Tugas mempertahankan posisi dan pengaturannya saat menunggu. Mematikan pengaturan langsung menjalankan kembali antrean.

### Perbaikan bug

- **Izin jaringan.** ACCESS_NETWORK_STATE kini dideklarasikan eksplisit sebagai izin normal untuk pemeriksaan konektivitas. Tidak ada prompt runtime baru.

### Peningkatan

- **87 test lulus**, termasuk regresi gating WiFi dengan probe yang bisa disuntik.
- **Umpan antrean.** Tugas yang menunggu menampilkan tahap khusus alih-alih terlihat macet.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.25.0-windows-x64.zip`. Linux: `Talos-v0.25.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.24.0

Update besar yang menambahkan daftar lisensi runtime dan retensi riwayat otomatis, plus perbaikan memori engine dan penyelarasan versi.

### Fitur baru

- **Lisensi runtime.** Tentang kini menautkan daftar eksplisit lisensi yt-dlp, Chaquopy, FFmpegKit, binary engine desktop, FFmpeg terkelola, dan paket Dart.
- **Retensi riwayat.** Baris riwayat lama bisa dihapus otomatis saat aplikasi dibuka setelah 7, 30, atau 90 hari. File di penyimpanan tidak pernah dihapus oleh pengaturan ini.

### Perbaikan bug

- **Memori ekstraksi FFmpeg.** Binary FFmpeg Windows terkelola ditulis langsung ke disk alih-alih didekompresi penuh di memori.
- **Selisih versi engine.** Pin yt-dlp Android kini sama dengan versi terkelola desktop.
- **Label penulis.** Layar Tentang memakai label GitHub terlokalisasi alih-alih teks Inggris tetap.

### Peningkatan

- **86 test lulus**, termasuk cakupan retensi riwayat.
- **Transparansi lisensi.** Pertanyaan terbuka tentang komponen GPL dan LGPL kini didokumentasikan di dalam aplikasi.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.24.0-windows-x64.zip`. Linux: `Talos-v0.24.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.23.0

Update besar yang menambahkan antrean bertahan, plus perbaikan kecil dari audit mendalam yang berkelanjutan.

### Fitur baru

- **Antrean bertahan.** Unduhan tertunda disimpan secara atomik dan dilanjutkan setelah aplikasi dimulai ulang dengan request dan jumlah coba ulang yang utuh. Tugas yang terhenti saat berjalan kembali ke antrean alih-alih hilang.
- **Antrean dalam cadangan.** Cadangan portabel kini mencakup antrean tertunda di samping pengaturan, riwayat, tautan tersimpan, preset, dan perintah.

### Perbaikan bug

- **Hari terlokalisasi.** Label aktivitas Wawasan mengikuti bahasa aktif alih-alih inisial Inggris yang ditulis tetap.
- **Tooltip favorit.** Tombol bintang kini mengatakan Tambahkan ke favorit atau Hapus dari favorit, bukan label umum.

### Peningkatan

- **85 test lulus**, termasuk cakupan serialisasi request lengkap dan pemulihan antrean.
- **Dependensi intl eksplisit.** Formatter tanggal kini mendeklarasikan paket yang dipakainya.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.23.0-windows-x64.zip`. Linux: `Talos-v0.23.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.22.0

Update besar yang menambahkan coba ulang otomatis, plus audit mendalam putaran kedua pada navigasi, pesan error, startup native, dan performa UI.

### Fitur baru

- **Coba ulang otomatis.** Unduhan yang gagal bisa diulang otomatis hingga tiga kali dengan jeda singkat. Error izin penyimpanan dan pembatalan tidak pernah diulang.

### Perbaikan bug

- **Pemilih format.** Membuka kembali pemilih format tidak lagi menghapus selector kustom tersimpan seperti `bv*[height<=720]+ba`.
- **Error terlokalisasi.** Pengaturan, Unduhan, dan Beranda sekarang memakai satu resolver yang sama, sehingga error engine diterjemahkan alih-alih menampilkan teks Inggris di UI Indonesia.
- **Template perintah.** Gagal memuat menampilkan tombol coba lagi, bukan spinner tanpa akhir.
- **Bersihkan selesai.** Konfirmasi kini menjelaskan bahwa hanya daftar yang dihapus dan file di penyimpanan tetap ada.
- **Pembersihan Wawasan.** Pembersihan sebagian melaporkan berapa file yang gagal dihapus alih-alih mengklaim sukses penuh.
- **Pembuat cookie.** Tombol Tutup yang jelas keluar dari layar tanpa menelusuri seluruh riwayat WebView.
- **Rebuild tab.** Berpindah tab tidak lagi membangun ulang daftar pada notifikasi TabController yang duplikat.
- **Teks hardcoded.** Nama kanal engine dan label penulis GitHub kini terlokalisasi.
- **aria2c.** Mengaktifkan aria2 tanpa binary yang terpasang menghasilkan pesan jelas alih-alih menggagalkan setiap unduhan tanpa sebab.
- **Startup Python.** Lock di level proses mencegah dua Flutter engine memulai Python Chaquopy bersamaan.
- **FileProvider.** Berbagi penyimpanan eksternal dibatasi pada direktori Download/Talos milik aplikasi.
- **Memori Gradle.** Heap daemon diturunkan untuk mengurangi kegagalan out-of-memory native pada build Chaquopy.
- **Simbol.** Build rilis ter-obfuscate kini mengunggah file simbol bersama artifact APK.

### Peningkatan

- **Resolusi nama file async.** Pemindaian direktori tidak lagi memblokir UI isolate saat unduhan antre.
- **83 test lulus**, termasuk uji coba ulang kegagalan sementara.
- **Kode mati dihapus.** Field Activity yang tidak dipakai tidak lagi menyimpan referensi Activity.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.22.0-windows-x64.zip`. Linux: `Talos-v0.22.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.21.0

Update besar yang menambahkan cadangan dan pemulihan portabel, plus perbaikan audit mendalam untuk pembatalan, penyimpanan Android, penggabungan playlist, dan bootstrap engine.

### Fitur baru

- **Cadangkan dan pulihkan.** Pengaturan, riwayat, tautan tersimpan, preset, dan template perintah bisa diekspor sebagai JSON portabel lalu dipulihkan di perangkat yang sama atau yang baru. File yang sudah diunduh tidak diubah.

### Perbaikan bug

- **Batal saat pasca-proses.** Pembatalan yang datang setelah engine selesai tidak lagi menulis baris riwayat atau meninggalkan salinan file.
- **Hasil playlist.** Penggabungan playlist Android kini melaporkan semua hasil, sehingga semua entri tersimpan dan masuk riwayat, bukan hanya yang terakhir.
- **Gabungan gagal.** Kegagalan gabungan FFmpeg dilaporkan sebagai error, bukan menyimpan stream parsial sebagai file selesai.
- **JSON probe.** Diagnostik yt-dlp di stderr tidak lagi merusak payload JSON dari probe Android.
- **Hapus MediaStore.** File yang disimpan lewat MediaStore kini dihapus dengan ContentResolver, sehingga aksi hapus berjalan di API 29 ke atas.
- **Gagal hapus.** File yang gagal dihapus mempertahankan baris riwayatnya dan menampilkan pesan, bukan meninggalkan file tanpa jejak.
- **Gagal status engine.** Configure menampilkan aksi coba lagi alih-alih membiarkan tombol Unduh mati tanpa penjelasan.
- **Path Windows.** Perintah kustom mempertahankan backslash pada path seperti `C:\Users\me\cookies.txt`.
- **Injeksi opsi URL.** Penanda akhir opsi kini mendahului URL, sehingga tautan tersimpan yang diawali tanda dash tidak bisa menyuntikkan flag yt-dlp.
- **Bootstrap engine desktop.** Linux memilih build glibc atau musl yang mandiri, dan armv7 mengekstrak binary dari aset zip. Setup FFmpeg mewajibkan ffmpeg.exe dan ffprobe.exe.
- **Antrean macet.** Kegagalan start proses atau dekode stream selalu menyelesaikan outcome sesi, sehingga antrean berurutan tidak bisa menggantung.
- **Nama file unik.** Setelah banyak tabrakan, Talos memakai akhiran waktu alih-alih jatuh kembali ke nama yang sudah terpakai.
- **MIME.** File `.3gp`, `.3g2`, dan `.mov` kini diindeks dengan tipe MediaStore yang benar.
- **Putus folder.** Menghapus folder SAF kini melepaskan izin URI yang tersimpan.
- **Tanda tangan rilis.** Build rilis gagal jelas saat kunci tanda tangan tidak ada, alih-alih diam-diam memakai kunci debug.
- **Lokalisasi.** UI Bahasa Indonesia kini memakai tagline terjemahan di Beranda, Intro, dan Tentang.
- **Umpan balik Fetch.** Teks tanpa URL valid kini menampilkan petunjuk lokal alih-alih tidak melakukan apa pun.

### Peningkatan

- **82 test lulus**, termasuk uji cadangan pulih pergi-balik dan regresi command builder.
- **Gerbang CI.** Job build kini menunggu job verify sehingga artifact tidak dibuat dari kode yang gagal.
- **Deteksi engine.** Engine terkelola dikenali dari path aslinya, bukan dari substring path, sehingga instalasi sistem dilaporkan benar.
- **Timeout proses.** Proses versi dan probe dihentikan saat timeout, alih-alih dibiarkan berjalan.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.21.0-windows-x64.zip`. Linux: `Talos-v0.21.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24), Windows 10, atau Linux dengan GTK3 terbaru.

## v0.20.0

Update besar yang menambahkan aksi unduh ulang untuk entri selesai, plus perbaikan folder Android, penggabungan playlist, dan unduhan massal tautan tersimpan dari audit mendalam baru.

### Fitur baru

- **Unduh lagi.** Setiap entri selesai sekarang punya aksi "Unduh lagi" di menunya. Aksi ini mem-probe URL tersimpan dan membuka Configure dengan info media terbaru agar pengaturan bisa diubah sebelum mengunduh ulang.

### Perbaikan bug

- **Folder per-jenis Android.** Folder video atau audio yang dipilih pengguna kini menjadi acuan di API 29+; file tidak lagi dipindahkan diam-diam ke Downloads/Talos dan folder pilihan dikosongkan.
- **Playlist Android.** Bagian video/audio kini dikelompokkan per nama dasar dan digabung per entri, sehingga playlist tidak lagi selesai dengan satu fragmen rusak dan stream lain tercecer.
- **Unduh semua tautan tersimpan.** Semua URL kini diratakan lewat detektor yang sama dengan kolom input, sehingga tautan multi-URL tetap lengkap dan satu tautan tersimpan berhasil diunduh alih-alih tidak melakukan apa pun.
- **Deteksi sukses Android.** Baris `ERROR:` sesaat tidak lagi menandai unduhan sukses sebagai gagal; status native yang menjadi acuan.
- **Parsing baris error.** Error yt-dlp berprefiks `[site] ERROR:` kini terdeteksi, tanpa salah mencocokkan kata lain.
- **Memori setup FFmpeg.** Arsip essentials didekode sebagai stream, bukan dibuffer penuh di memori.
- **Helper nama file.** Loop keunikan dibatasi dan pemindaian direktori lebih ringan.
- **MIME MediaStore.** File `.m4a` kini diindeks sebagai `audio/mp4`, bukan video.
- **Salinan SAF.** Dokumen kosong tidak lagi ditinggalkan saat salinan gagal.
- **Lokalisasi.** Metadata `@appTitle` ditambahkan ke ARB Bahasa Indonesia.

### Peningkatan

- **78 test lulus**, dengan ekspektasi stabil untuk resolusi nama file async.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.20.0-windows-x64.zip`. Linux: `Talos-v0.20.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.19.0

Update besar yang dipimpin oleh unduhan massal untuk tautan tersimpan, plus perbaikan konkurensi dan keandalan dari audit mendalam baru.

### Fitur baru

- **Unduh semua tautan tersimpan.** Bagian Tautan tersimpan punya aksi "Unduh semua" yang membuka dialog batch Video/Audio yang sama seperti tautan yang ditempel. Setiap tautan tersimpan antre dengan pengaturan saat ini, dan kolom input tidak diubah.

### Perbaikan bug

- **Konkurensi engine Android.** Lock di level modul kini menyerialkan entry point Python, sehingga memulai probe saat unduhan berjalan tidak lagi menukar stdout/stderr global dari tugas aktif dan merusak progres atau hasil probe.
- **Batal di desktop.** Membatalkan unduhan tepat setelah dimulai sekarang menghentikan proses yt-dlp, alih-alih membiarkannya menulis file tanpa baris riwayat.
- **Penulisan JSON bersamaan.** Setiap tulis atomik memakai file tmp unik, sehingga mutasi pengaturan, riwayat, tautan tersimpan, atau preset yang bersamaan tidak saling memotong.
- **Penghapusan template.** Template perintah bawaan kini hanya disisipkan saat instalasi baru; menghapus semua template tetap terhapus.
- **Skala teks.** Batas atas dinaikkan dari 1.3 ke 2.0, sehingga ukuran teks aksesibilitas sistem dihormati.
- **Nama file playlist.** Nama yang diketik kini dimasukkan ke template bernomor playlist, bukan diabaikan.
- **Ekspor cookie.** Cookie diambil dari URL yang benar-benar dimuat di WebView, bukan dari URL lain yang diketik tanpa dinavigasi.
- **Performa Wawasan.** Ringkasan di-cache berdasarkan revisi riwayat, bukan mengurutkan ulang seluruh pustaka pada setiap rebuild progres.
- **Lokalisasi.** Menambahkan metadata placeholder Bahasa Indonesia untuk pesan jumlah playlist dan cookie tersimpan; tes parity kini memeriksa metadata di kedua bahasa.

### Peningkatan

- **78 test lulus**, termasuk tes parity metadata ARB dua bahasa.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.19.0-windows-x64.zip`. Linux: `Talos-v0.19.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.18.0

Rilis keandalan dan performa. Rilis ini menangani kegagalan instalasi Android yang dilaporkan lewat verifikasi artefak di CI, dan membuat aplikasi lebih ringan serta lebih lancar tanpa menambah keluarga fitur baru.

### Perbaikan bug

- **Gabung Android.** Path ffmpeg yang diketik pengguna tidak lagi menonaktifkan penggabungan stream di Android. FFmpegKit selalu dipakai, sehingga unduhan tidak berakhir dengan dua file stream terpisah. Kolom path ffmpeg kini hanya ada di desktop.
- **Layanan latar depan.** Menghapus callback berulang 1 detik yang membangunkan isolate Dart selama setiap unduhan tanpa melakukan kerja.
- **Tombol Back native.** WebView cookie sekarang memakai Back untuk riwayat browser, dan Back perangkat keluar dari mode multi-seleksi Finished sebelum menutup layar.
- **Teks aksesibilitas.** Skala teks sistem dibatasi agar baris padat tidak meluap pada ukuran font sangat besar.

### Peningkatan

- **Keandalan instalasi.** CI sekarang memverifikasi setiap APK rilis dengan `apksigner` (tanda tangan v2 dan sertifikat Talos), memeriksa tidak ada library x86_64 yang masuk ke artefak arm64, memvalidasi alignment 16 KB, dan mencatat checksum SHA-256. README menjelaskan penyebab umum "paket tampaknya tidak valid" dan cara memverifikasi unduhan.
- **APK lebih kecil.** Mengaktifkan R8 dan resource shrinking dengan aturan keep untuk bridge Flutter, Chaquopy, dan FFmpegKit, serta obfuscation Dart dan split debug info. Ukuran rilis turun dari sekitar 66,8 MB menjadi 62,7 MB.
- **Startup lebih cepat.** Pengaturan, riwayat, tautan tersimpan, preset, level SDK Android, dan status SAF sekarang dimuat bersamaan, bukan berurutan.
- **Unduhan lebih lancar.** Daftar Finished menyimpan hasil urut/filter berdasarkan revisi riwayat, sehingga tick progres tidak lagi mengurutkan ulang hingga 300 entri. Shell membangun halaman sekali saja, bukan pada setiap rebuild.
- **Bundle lebih ringan.** Menghapus dependensi `cupertino_icons` yang tidak dipakai dan berhenti mengemas file teks lisensi sebagai aset aplikasi.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.18.0-windows-x64.zip`. Linux: `Talos-v0.18.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.17.0

Update besar yang menambahkan preset unduhan yang bisa dipakai ulang dan memperbaiki temuan kehilangan data, kebenaran, serta performa dari audit mendalam baru.

### Fitur baru

- **Preset unduhan.** Simpan pilihan Configure saat ini (mode video/audio, kualitas, format, bitrate, opsi subtitle dan metadata, selector format) sebagai preset bernama. Preset tersimpan lokal, bisa diterapkan sekali ketuk, diganti nama dengan menyimpan ulang, dan dihapus. Pengaturan global seperti folder, proxy, dan arsip sengaja tidak ditimpa.

### Perbaikan bug

- **Keamanan nama file playlist.** Nama file yang diketik tidak lagi diterapkan ke playlist, yang sebelumnya menulis semua entri ke path yang sama sehingga hanya file terakhir yang tersisa. Playlist dengan nama ketik sekarang memakai template judul bernomor.
- **Kejujuran pengaturan clip.** Kontrol rentang clip disembunyikan di Android dan iOS, tempat tidak ada ffmpeg yang bisa dipakai dan pengaturannya diam-diam diabaikan. Di desktop, dialog rentang sekarang menolak nilai bukan angka, negatif, dan terbalik alih-alih menyimpan nilai invalid.
- **Satuan clip dilokalisasi.** Label detik pada ringkasan clip sekarang memakai kunci terjemahan.
- **Reset lengkap.** "Reset semua data" sekarang juga menghapus tautan tersimpan dan preset, sesuai teks konfirmasinya.
- **Performa progres.** Notifikasi progres unduhan digabungkan maksimal 10 kali per detik, menghindari rebuild seluruh pohon widget pada setiap baris yt-dlp.
- **Tautan dan preset bersama.** Kedua store kini ada di manager aplikasi, sehingga penambahan, penghapusan, atau reset langsung diperbarui di semua layar.
- **Performa daftar besar.** Tautan tersimpan dan entri playlist sekarang memakai lazy list builder, bukan mengalokasikan semua baris pada setiap rebuild.
- **Pembersihan Wawasan.** Referensi messenger yang usang setelah penghapusan file tidak lagi melempar error jika layar ditutup.
- **Kontras oxblood.** Aksen oxblood tema gelap diterangkan agar memenuhi persyaratan kontras teks.
- **Keamanan tautan tersimpan.** Tombol bookmark sekarang mensyaratkan URL yang valid, dan membuka tautan tidak lagi melempar error pada teks invalid.
- **Keandalan tempel.** Kegagalan clipboard tidak lagi menghasilkan error async yang tidak tertangani.
- **Aksesibilitas bar.** Bar aktivitas sekarang mengumumkan tanggal lengkap dan jumlah, bukan huruf tunggal yang ambigu.

### Peningkatan

- **77 test lulus**, termasuk cakupan baru untuk penyimpanan preset dan wiring reset.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.17.0-windows-x64.zip`. Linux: `Talos-v0.17.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.16.0

Update besar yang menambahkan tautan tersimpan dan memperbaiki kebenaran perintah unduhan, target platform, serta akurasi data dari audit mendalam baru.

### Fitur baru

- **Tautan tersimpan.** Tandai URL saat ini dari kolom Home dengan tombol bookmark baru. Tautan tersimpan secara lokal, tampil di bagian "Tautan tersimpan", dan bisa dibuka di browser, diunduh langsung, atau dihapus. Seluruh batch yang ditempel ikut tersimpan, bukan hanya URL pertama, dan duplikat diabaikan.

### Perbaikan bug

- **Bagian unduhan clip.** Clip yang hanya punya awal atau akhir sekarang menghasilkan bagian yt-dlp `*start-awal-akhir` yang valid, bukan selector rusak yang selalu gagal. Flag hanya dikeluarkan saat ffmpeg tersedia, sehingga unduhan mobile tidak gagal karena pasca-pemrosesan yang tidak didukung.
- **Gating ffmpeg.** Konversi subtitle dan penghapusan bab SponsorBlock sekarang mengikuti ketersediaan ffmpeg, selaras dengan perlindungan embed subtitle dan metadata yang sudah ada.
- **Label waktu pemutar.** Durasi lebih dari satu jam tidak lagi menampilkan nilai seperti `1:62:05`.
- **Bar jenis Wawasan.** Proporsi audio sekarang dihitung dari ukuran audio sebenarnya, bukan `1 - proporsi video`, sehingga pustaka tanpa data ukuran tidak menampilkan bar audio penuh.
- **Tanggal aktivitas.** Pengelompokan hari memakai tanggal kalender UTC sehingga perubahan waktu musim panas tidak menggeser unduhan ke bar yang salah.
- **Minimum macOS.** Target deployment dikembalikan ke macOS 10.15 sesuai dokumentasi.
- **Linux ARM.** Unduhan sekarang memakai biner yt-dlp yang benar untuk Linux arm64 dan armv7, bukan yang x86_64.
- **Pemilihan format.** Format muxed tidak lagi ditawarkan sebagai stream video-murni, dan id format awal yang tidak dikenal tidak lagi dipaksa menjadi selector yang invalid.
- **Pembuat cookie.** Menyimpan cookie sekarang memvalidasi URL seperti saat memuat ulang, alih-alih diam-diam memakai situs bawaan.
- **Gabung Android.** Mengenali id format yt-dlp yang mengandung huruf, sehingga stream dari lebih banyak situs berhasil digabung.
- **UI tautan tersimpan.** Menambah atau menghapus tautan sekarang langsung membangun ulang layar Home.

### Peningkatan

- **76 test lulus**, termasuk cakupan baru untuk bagian clip, penyimpanan tautan, dan share Wawasan tanpa ukuran.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.16.0-windows-x64.zip`. Linux: `Talos-v0.16.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.15.0

Update besar yang dipimpin oleh tab Wawasan baru, dibarengi audit platform dan konkurensi terluas sejauh ini. Perbaikan mencakup native macOS, siklus hidup Android, antrean berurutan, dan penanganan file lintas platform.

### Fitur baru

- **Tab Wawasan.** Tab keempat merangkum pustaka selesai: total unduhan, total ukuran, dan jumlah 30 hari terakhir, grafik aktivitas 7 hari, rincian video/audio beserta favorit, lima unduhan terbesar, serta aksi pembersihan yang menghapus unduhan lebih tua dari 30 hari setelah konfirmasi. Semua angka berasal dari helper murni yang diuji.

### Perbaikan bug

- **Jaringan dan penyimpanan macOS.** Sandbox sekarang mendeklarasikan entanglement network-client dan akses baca-tulis Downloads, sehingga setup engine, pengecekan pembaruan, dan unduhan media berjalan di build macOS bertanda tangan.
- **Error setup engine.** Banner engine di Home sekarang menangkap kegagalan dan menampilkan satu pesan ramah, bukan error async yang tidak tertangani. iOS menampilkan pesan "belum tersedia" yang jelas tanpa tombol Pasang yang mustahil.
- **Jendela pembatalan.** Batal sekarang menghentikan unduhan setelah engine selesai tetapi sebelum penyalinan file dan penulisan riwayat. Batal saat pasca-pemrosesan tidak menulis baris riwayat, dan layanan latar depan berhenti saat tugas antre terakhir dibatalkan.
- **Sesi usang.** Run yang telah selesai tidak lagi menghapus referensi sesi unduhan yang lebih baru setelah reset dan antre ulang.
- **Batal perintah kustom.** Membatalkan perintah kustom sekarang menghentikan proses OS dan melaporkan kode keluar bukan nol, alih-alih membiarkan yt-dlp tetap berjalan.
- **Race startup Chaquopy.** Inisialisasi runtime Python kini tersinkronisasi, sehingga handler bersamaan tidak bisa memulainya dua kali.
- **Event engine terminal.** Android menampung event yang muncul di antara langganan Dart dan memutarnya ulang, sehingga unduhan cepat tidak mengunci antrean.
- **Ketahanan pengaturan SAF.** Error native sesaat tidak lagi menghapus folder unduhan yang dipilih pengguna.
- **Tulis atomik Windows.** Penyimpanan pengaturan dan riwayat sekarang mengganti file yang ada secara atomik di Windows, bukan diam-diam jatuh ke tulis biasa.
- **Reset lengkap.** Reset semua data sekarang mengembalikan folder unduhan bawaan.
- **Langganan intent.** Layar Home yang dibuang tidak lagi membocorkan langganan share-intent, dan bagikan saat aplikasi berjalan tetap berfungsi jika pencarian tautan awal gagal.
- **Path Android lama.** API 24-28 sekarang mengembalikan path absolut biasa, sehingga file bisa dibuka, dibagikan, dan dihapus lewat UI.
- **Ekstensi file SAF.** File yang disalin mempertahankan nama lengkapnya sehingga tidak kehilangan ekstensi.
- **Pemilih folder.** Pemilihan kedua tidak lagi membiarkan permintaan pertama menggantung.
- **Prompt izin.** Flag "sudah diminta" kini disimpan hanya setelah permintaan benar-benar dikirim.
- **Timeout pengecekan update.** Body rilis yang mandek tidak lagi menggantung pengecekan update.
- **Lokalisasi.** Menambahkan pesan engine iOS dan memperbarui string Bahasa Indonesia yang tersisa.

### Peningkatan

- **73 test lulus**, termasuk cakupan baru untuk agregasi wawasan.
- **Helper hapus bersama** dipakai oleh hapus banyak di Finished dan pembersihan Wawasan.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.15.0-windows-x64.zip`. Linux: `Talos-v0.15.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.14.0

Update besar yang dipimpin oleh intro beranimasi halus, dibarengi audit mendalam lain yang menutup temuan pada alur unduhan, pengaturan, dan pemutar.

### Fitur baru

- **Intro beranimasi.** Reveal brand singkat saat aplikasi dibuka: helm muncul dengan skala dan fade halus disertai halo lembut, wordmark naik, garis progres perunggu tergambar, lalu seluruh adegan memudar ke aplikasi. Ketuk di mana saja untuk melewati. Pengguna reduced-motion melihat versi statis dan instan. Waktu memakai motion token bersama.
- **Splash native mengikuti tema.** Latar peluncuran Android sekarang mengikuti tema sistem, sehingga pengguna tema terang tidak melihat kilatan gelap sebelum aplikasi terbuka. Mark helm yang sama dipakai di splash native dan intro.

### Perbaikan bug

- **Switch embedding subtitle.** Toggle di Configure sekarang benar-benar mengontrol `--embed-subs`; subtitle tidak lagi selalu disematkan di desktop atau tidak pernah di Android.
- **Batal saat startup.** Mengetuk Batal saat izin atau probing ffmpeg masih berjalan sekarang menghentikan unduhan, alih-alih diabaikan. Reset juga menghentikan tugas yang sedang berjalan sebelum sempat menulis riwayat.
- **Folder perintah kustom.** Folder output yang dikonfigurasi sekarang diteruskan ke perintah kustom sebagai direktori kerja.
- **Fetch satu tautan.**Menempelkan tautan dengan teks di sekitarnya atau tanda baca di akhir sekarang memakai URL yang diekstrak, sama seperti mode batch.
- **Error lebih jelas.** Kegagalan setup engine menampilkan satu pesan ramah, bukan error mentah plus duplikat. Kegagalan penyimpanan kini dilokalisasi, bukan bahasa Inggris yang tertanam.
- **Tampilan rentang clip.** Rentang yang hanya punya waktu akhir tidak lagi menampilkan "null detik".
- **Filter format audio.** Format muxed video+audio tidak lagi tercantum sebagai audio-murni, yang sebelumnya menghasilkan selector unduhan yang tidak valid.
- **Keamanan seleksi.** Mengubah pencarian atau filter sekarang menghapus multi-seleksi, sehingga hapus banyak tidak menyentuh entri yang tidak lagi terlihat.
- **Ketahanan pengaturan.** Nilai dropdown yang usang atau diedit manual dinormalisasi saat dimuat, mencegah crash di layar Pengaturan.
- **Fallback tautan.** Tombol Download pada pembaruan sekarang menyalin URL dan menampilkan pesan jika tidak ada browser.
- **Bersihkan pemutar.** Gagal initialize/play sekarang membuang controller, dan kontrol tidak lagi rebuild dua kali per update posisi.
- **Race share-intent.** Tautan yang dibagikan saat cold start kini ditampung native dan diputar ulang setelah Dart berlangganan, sehingga tidak hilang.

### Peningkatan

- **String belum diterjemahkan.** Frasa bahasa Inggris yang tersisa di Bahasa Indonesia diterjemahkan, dan layar About sekarang menandai aria2 sebagai alat eksternal opsional.
- **Chrome konsisten.** Navigation rail (layout lebar) sekarang memakai warna tema; tanda centang swatch aksen menyesuaikan kecerahan tiap aksen.
- **72 test lulus**, termasuk cakupan baru untuk embedding subtitle dan normalisasi pengaturan.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.14.0-windows-x64.zip`. Linux: `Talos-v0.14.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.13.0

Fokus stabilitas dan desain untuk fitur yang sudah ada di Talos. Tidak ada keluarga fitur baru: rilis ini memperbaiki temuan audit mendalam dan membuat layar yang ada lebih rapi serta lebih mudah dipakai.

### Perbaikan bug

- **Perintah kustom.** Menjalankan template tidak lagi mengulang perintah selamanya saat selesai. Ada aksi Batal saat perintah berjalan, dan text controller dialog dibuang.
- **Urutan antrean.** Unduhan sekarang dimulai sesuai urutan yang terlihat di tab Active, sehingga tarik-urut benar-benar berpengaruh.
- **Mengosongkan pengaturan.** Folder video, folder audio, folder perintah kustom, dan rentang clip sekarang bisa dikosongkan dan tetap kosong.
- **Reset semua data.** Reset sekarang membatalkan unduhan aktif, menghapus tugas yang antre atau gagal, dan mencegah unduhan yang sedang berjalan menulis baris riwayat baru.
- **Unduhan batch.** Pengaturan arsip dan rentang clip sekarang ikut diterapkan di mode batch, sama seperti unduhan tunggal.
- **Umpan balik tautan.** Mengetuk tautan tanpa aplikasi pembuka sekarang menyalin URL dan menampilkan pesan, alih-alih tidak melakukan apa pun.
- **Label tema gelap.** Label segmen format kembali mewarisi tema aplikasi alih-alih tampil hitam.
- **Lokalisasi.** Menghapus string bahasa Inggris yang tertanam di Format selection, Player, About, dan Settings, serta memperbaiki teks error FFmpeg Android.

### Peningkatan

- **Penekanan navigasi.** Tab yang aktif sekarang memakai warna aksen untuk ikon dan label di kedua tema.
- **Tata letak tab Finished.** Pencarian punya baris penuh tersendiri dengan hint yang terlihat lengkap; Favorites, filter jenis, dan urutan berada di baris kedua yang ringkas.
- **Pemilih tema.** Selektor tema sekarang penuh lebar sehingga ketiga opsi muat di layar kecil.
- **Area sentuh.** Swatch aksen dan gagang tarik sekarang punya area sentuh 48dp dengan label aksesibilitas.
- **Kontrol konsisten.** Tombol, dialog, indikator progres, dan switch sekarang memakai satu tema. Crop artwork memakai switch selebar baris.
- **70 test lulus.** Menambah cakupan untuk urutan antrean dan pengosongan pengaturan.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.13.0-windows-x64.zip`. Linux: `Talos-v0.13.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.12.0

Update fokus kontrol untuk pustaka Finished. Urutkan, filter, dan bersihkan unduhan selesai tanpa meninggalkan tab.

### Fitur baru

- **Urutkan unduhan selesai.** Buka menu urutkan di tab Finished untuk mengurutkan entri berdasarkan Terbaru, Terlama, Terbesar, Terkecil, atau Judul A-Z. Pengurutan ukuran menganggap entri tanpa ukuran yang diketahui sebagai nol.
- **Filter menurut jenis.** Menu jenis mengganti daftar Finished antara Semua, Video, dan Audio. Filter ini digabung dengan chip Favorites dan kotak pencarian.
- **Hapus banyak.** Tahan lama entri selesai untuk masuk mode pilih, tekan entri lain untuk menambahnya, lalu gunakan Pilih semua atau Hapus yang dipilih. Penghapusan menghapus file dan baris riwayatnya setelah satu konfirmasi.

### Peningkatan

- **68 test lulus.** Menambah cakupan untuk semua mode urutan, penghapusan riwayat banyak, baris riwayat rusak, dan keluaran progres yang malformed.
- **Audit mendalam.** Memperbaiki anomali yang ditemukan pada setup engine, penanganan antrean, pengaturan, dan daftar Finished.

### Perbaikan bug

- **Setup engine Windows.** Setup FFmpeg sekarang membaca checksum terbaru untuk build rolling latest, bukan hash tetap yang basi setiap rilis, dan Update Engine mengganti binary yang ada alih-alih gagal di Windows.
- **Ketahanan riwayat.** Satu baris tersimpan yang rusak tidak lagi menghilangkan seluruh daftar selesai saat startup.
- **Unduhan batch.** Mode batch sekarang menerapkan proxy, cookies, kualitas, dan pengaturan transfer lain yang dikonfigurasi, alih-alih membuangnya diam-diam.
- **Keamanan antrean.** Kegagalan memulai engine Android tidak lagi mengunci antrean, dan membatalkan tugas yang tidak aktif tidak lagi menghentikan unduhan yang sedang berjalan.
- **Parsing progres.** Angka yang rusak pada keluaran yt-dlp tidak lagi melempar error di listener progres.
- **Bersihkan pengaturan.** Menghapus entri Subtitle language yang dobel dan membuang text controller dialog.

### Download / Instalasi

Download file sesuai platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.12.0-windows-x64.zip`. Linux: `Talos-v0.12.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.11.0

Rilis identitas baru yang dipimpin oleh mark helm Talos, plus upgrade kecil tapi berguna di daftar Finished.

### Fitur baru

- **Identitas baru.** Project sekarang memakai helm perunggu di atas tile gelap, menggantikan simbol mata sebelumnya. Logo, ikon aplikasi, layar pembuka, dan aset README semuanya diperbarui.
- **Unduhan favorit.** Di tab Finished, setiap entri sekarang punya ikon bintang di samping menu. Tekan untuk menandai atau mencabut favorit. Chip "Favorites" memfilter daftar hanya ke entri yang kamu tandai.

### Peningkatan

- **Aset native konsisten.** Ikon Android, iOS, macOS, Windows, dan Linux semuanya merender mark baru dari sumber SVG yang sama.

### Download / Instalasi

Download file untuk platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.11.0-windows-x64.zip`. Linux: `Talos-v0.11.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.10.0

Rilis ini membuat Talos lebih pintar saat bekerja dengan banyak link sekaligus dan membantu pemulihan download yang macet.

### Fitur baru

- **Batch fetch.** Tempel beberapa link di kolom input lalu tap Fetch all; Talos mengekstrak satu per satu dan memasukkan ke antrian dengan pengaturan default kamu. Pilih Video 720p atau Audio MP3 192k di dialog. Label tombol berubah ke "Fetch all" secara otomatis.
- **Retry all untuk task gagal.** Tab Active menampilkan tombol "Retry all" di atas daftar kalau ada task yang gagal atau dibatalkan, sehingga kamu bisa memasukkan ulang semuanya dengan sekali tap.

### Peningkatan

- **Clipboard auto-fill menangani banyak link.** Kalau beberapa URL ada di clipboard, semuanya ditempel ke field siap untuk batch fetch.
- **63 test lulus.**

### Download / Instalasi

Download file untuk platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.10.0-windows-x64.zip`. Linux: `Talos-v0.10.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.9.0

Rilis reliabilitas dan fitur untuk power-user: antrian download sekarang bisa diurutkan, kegagalan merge terbaca sebagai error sungguhan, dan satu tombol menghapus semua data Talos untuk memulai bersih.

### Fitur baru

- **Geser untuk mengurutkan Active queue.** Task yang menunggu bisa dinaikkan atau diturunkan agar download berikutnya mulai lebih cepat.
- **Deteksi link di clipboard.** Saat Talos dibuka dan kolom link kosong, URL yang ditemukan di clipboard langsung ditempel otomatis supaya bisa langsung diambil.
- **Reset di Danger zone.** Pengaturan > Danger zone > Reset all data menghapus pengaturan, riwayat unduhan selesai, template perintah khusus, dan shortcut folder SAF, meninggalkan Talos dalam keadaan bersih.

### Perbaikan bug

- **Kegagalan merge saat Android menampilkan sebagai sukses.** Baris `[Merger] Merge failed` sekarang diparse sebagai error, sehingga penggabungan video+audio yang rusak tampil sebagai task gagal dengan pesan yang jelas alih-alih entri "selesai" dengan file yang tidak bisa diputar.

### Peningkatan

- **Tidak ada API usang.** Active list sekarang memakai callback `onReorderItem` yang baru.
- **63 test lulus.**

### Download / Instalasi

Download file untuk platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.9.0-windows-x64.zip`. Linux: `Talos-v0.9.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.8.0

Rilis fitur terbesar sejauh ini: Talos sekarang bisa memutar unduhan langsung di dalam aplikasi, dan tab Finished bisa dicari plus punya thumbnail.

### Fitur baru

- **Pemutar bawaan.** Unduhan yang sudah selesai terbuka di pemutar dalam aplikasi: play/pause, slider seek, tombol mundur 10 detik, dan tombol maju 30 detik. Berfungsi untuk video maupun audio. Kalau file tidak bisa diputar di dalam aplikasi, kamu masih bisa membukanya dengan pemutar sistem.
- **Cari unduhan selesai.** Tab Finished punya kolom pencarian yang memfilter berdasarkan judul video, nama channel, atau URL.
- **Thumbnail di Finished.** Unduhan yang tercatat mulai sekarang menampilkan thumbnail videonya.

### Perbaikan bug

- **Instalasi baru bisa dianggap "tidak merespons" saat dialog izin muncul selama cold start.** Dialog izin sekarang menunggu sampai frame pertama selesai tampil, jadi aplikasi tidak pernah memblokir input saat dialog menunggu jawabanmu.
- **Entri selesai dengan content URI tidak bisa dibuka.** Handler Android asli dipakai untuk content URI, jadi buka dan bagikan berfungsi untuk file yang tersimpan lewat MediaStore maupun folder SAF.

### Peningkatan

- **Riwayat menyimpan thumbnail** untuk unduhan selesai mulai sekarang. Entri lama tetap memakai ikon generik.

### Download / Instalasi

Download file untuk platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.8.0-windows-x64.zip`. Linux: `Talos-v0.8.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.7.0

Rilis reliabilitas: unduhan sekarang langsung tersimpan di folder publik Downloads/Talos secara default, dan video yang sama bisa diunduh berkali-kali tanpa batas.

### Fitur baru

- **Download publik secara default.** Unduhan baru tersimpan ke Downloads/Talos di ponsel kamu, terlihat oleh file manager dan semua aplikasi media. Di Android 10 ke atas, Talos menulis lewat MediaStore, jadi tidak butuh izin penyimpanan. Di Android lebih lama, Talos meminta sekali izin penyimpanan warisan saat aplikasi pertama dibuka.
- **Download video yang sama selamanya.** Talos tidak lagi melewati unduhan hanya karena file sudah ada. Setiap unduhan ulang berjalan lagi dan disimpan dengan suffix baru tepat setelah judul, misalnya `Big Buck Bunny(1).mkv` dan `Big Buck Bunny(2).mkv`. Penomoran berlaku di mana pun: nama lokal, di dalam folder SAF, dan di folder publik Downloads. Tidak ada yang pernah ditimpa.
- **Permintaan izin penyimpanan dan notifikasi saat instalasi pertama.** Aplikasi yang baru dipasang langsung meminta yang dibutuhkan: akses notifikasi di Android 13 ke atas, dan akses penyimpanan warisan di Android 9 ke bawah.

### Perbaikan bug

- **Unduhan berulang bisa selesai dengan hasil kosong tanpa peringatan.** Jika file tujuan sudah ada, yt-dlp melewati unduhan dan aplikasi tetap melaporkan sukses. Talos sekarang memilih nama unik sebelum setiap unduhan dimulai, jadi unduhan berulang selalu menghasilkan file lengkap.
- **Entri selesai tidak bisa dibuka atau dibagikan.** File dari versi sebelumnya bisa berakhir di path pribadi atau tidak terjangkau. Sekarang file disimpan di folder publik, dan membuka atau membagikan entri selesai memakai handler Android asli untuk content URI alih-alih gagal diam-diam.
- **Folder SAF bisa menimpa file dengan nama yang sama.** Talos sekarang membuat `nama(N).ext` unik alih-alih memakai ulang entri yang ada.
- **Ukuran file di Riwayat tidak tercatat dengan benar.** Ukuran sekarang diukur sebelum file dipindahkan ke folder tujuannya.

### Peningkatan

- **Pengaturan > Downloads lebih eksplisit.** Tile lokasi sekarang bertuliskan "Unduhan (default)" dengan penjelasan lengkap, dan tombol Ubah memilih folder kustom. Kembalikan ke default kapan saja.
- **Terverifikasi end-to-end.** Alur instalasi baru, unduhan ulang tanpa batas, dan penyalinan ke folder publik dicakup test unit dan diverifikasi di emulator, termasuk membuka file selesai di pemutar bawaan.

### Download / Instalasi

Download file untuk platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.7.0-windows-x64.zip`. Linux: `Talos-v0.7.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.6.0

Rilis reliabilitas dan polesan: mengganti nama unduhan tidak lagi berisiko menghasilkan file rusak, dan seluruh UI dirapikan agar konsisten.

### Fitur baru

- **Ganti nama sebelum download.** Layar Configure sekarang punya kolom File name. Ketik nama file output beserta ekstensinya (misalnya `Video Saya.mp4`) untuk mengganti nama unduhan. Kosong berarti nama otomatis berdasarkan judul.
- **Penanganan duplikat otomatis.** Kalau nama file yang kamu ketik sudah ada di folder output, Talos menulis `nama (1).ext` alih-alih menimpa atau gagal. Dedupe yang sama berlaku saat aplikasi menggabungkan stream video dan audio di dalam app, jadi unduhan berulang dengan nama sama tidak akan berakhir sebagai file rusak.

### Peningkatan

- **Audit konsistensi UI.** Semua heading section memakai satu widget bersama, skala spacing dinormalkan, dan empty state disatukan. Layar Downloads menampilkan tombol Go to Home saat kosong, Fetch tetap nonaktif sampai kamu mengisi link, dan titik accent color tampil benar di mode light dan dark.
- **Kerapian changelog.** Menghapus baris ganda di section v0.5.0.

### Download / Instalasi

Download file untuk platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.6.0-windows-x64.zip`. Linux: `Talos-v0.6.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.5.0

Rilis fitur audit plus: sekarang kamu bisa cek apakah ada versi terbaru dari dalam app, plus beberapa perbaikan audit.

### Fitur baru

- **Cek versi terbaru.** Halaman About sekarang punya tombol "Check for updates" yang mengambil data rilis dari GitHub. Kalau ada versi baru, langsung link ke halaman download. Kalau kamu sudah di versi terbaru, akan muncul pesan bahwa kamu sudah up-to-date.

### Perbaikan bug

- **Batalkan picker storage tidak pernah me-release pending result.** Jika system folder picker dibatalkan, app akan menunggu selamanya untuk result yang tidak pernah datang. Sekarang langsung return, dan tombol picker bisa dipakai lagi.
- **Download jatuh ke private storage tanpa peringatan saat SAF gagal.** Task sekarang di-tag Failed dengan pesan yang jelas agar user pilih lokasi ulang atau clear SAF folder.
- **File dan folder open intent silent tidak bekerja di Android 10+.** Aplikasi tidak lagi meng-gate intent dengan `canLaunchUrl` (yang selalu mengembalikan false di Android 10+); sekarang langsung launch dan tampilkan snackbar error kalau gagal.

### Peningkatan

- **Audit translation.** Sekarang ada test yang memastikan app_en.arb dan app_id.arb memiliki set key yang sama.
- **Metadata placeholder.** Metadata placeholder ARB juga divalidasi supaya placeholder masuk dalam ARB terdaftar dengan benar.

### Download / Instalasi

Download file untuk platformmu dari Assets di bawah. Android: `app-release.apk` (universal, untuk perangkat Android 64-bit). Windows: `Talos-v0.5.0-windows-x64.zip`. Linux: `Talos-v0.5.0-linux-x64.tar.gz`. Build macOS belum diterbitkan; build dari source. Membutuhkan Android 7.0 (API 24) ke atas, Windows 10, atau Linux dengan GTK3 terbaru.

## v0.4.0

Rilis quality-of-life: kamu bebas memilih folder penyimpanan, tab Finished menampilkan dan membuka path file sungguhan, dan format diberi indikator rekomendasi dari sumber.

### Fitur baru

- **Picker folder storage di Android (SAF).** Pengaturan > Download > Pick folder membuka picker sistem. Pilih folder mana pun yang bisa di-write (misalnya Download > Talos), dan setiap unduhan barumu akan masuk ke <folder><pemisah>Talos. Clear untuk kembali ke storage internal app.
- **Format rekomendasi.** Di picker format, video rekomendasi platform (resolusi tertinggi, prioritas MP4/H.264) dan audio rekomendasi (bitrate tertinggi, prioritas M4A/AAC) ditandai dengan awalan bintang. Resolusi video tertinggi tampil paling atas.
- **Halaman Sponsor.** Halaman Tentang sekarang mencantumkan author GitHub dan link Sponsor: GitHub Sponsors, Saweria, SociaBuzz dan BagiBagi.
- **Tab Finished menampilkan path file.** Setiap entry menampilkan path, membuka file dengan aplikasi default, menyalin path folder di Android, dan tetap menampilkan aksi open/share/remove/delete.
- **Hapus file langsung.** Menu long-press dapat menghapus history node dan file hasil download dalam satu tap. Sebelumnya "bersihin selesai" hanya membersihkan list; sekarang tersedia tombol "Hapus file" yang langsung terlihat per entry.

### Peningkatan

- **History langsung refresh.** Membersihkan tab selesai, menghapus daftar, dan menghapus file langsung memperbarui tab Finished; sebelumnya bisa tertinggal sampai event lain memicu rebuild.
- **Picker folder via SAF.** Grant SAF divalidasi saat app start; grant basi di-discard daripada menyebabkan unduhan diam-diam gagal ke storage internal.

## v0.3.0

Peningkatan engine: unduhan YouTube di Android kini bisa menghasilkan kualitas jauh lebih tinggi lewat penggabungan di dalam aplikasi, plus perbaikan cold-start, stabilitas, dan lisensi.

### Fitur baru

- **FFmpeg tertanam di Android.** Talos kini menggabungkan stream video dan audio yang yt-dlp unduh terpisah, jadi build embedded tidak lagi terjebak pada format muxed ~360p. Stream hingga 720p60+ tersedia lewat DASH dengan URL langsung dan digabung di dalam app.
- **Auto-pick codec terbaik.** Dengan penggabungan tersedia, Android memilih stream DASH terbaik yang sama seperti desktop, sehingga batas kualitas benar-benar hilang.

### Peningkatan

- **Cold start lebih ringan.** Warm-up Python kini berjalan di background thread saat engine di-attach, bukan dipicu oleh status check paksa. Status tidak lagi langsung men-start Python.
- **Paket debug mendukung dua ABI.** Debug build mencakup arm64-v8a dan x86_64 untuk verifikasi emulator terperinci; release hanya arm64-v8a.

### Lisensi

- **FFmpegKit (LGPL-3.0, dynamic linkage)** diperlukan untuk menggabungkan stream. Talos tidak melakukan static link ke FFmpeg dan tidak menyertakan encoder GPL.

## v0.2.3

Rilis stabilitas dan engine: perbaikan pemilihan format yang membuka jalan unduhan YouTube di Android, plus serangkaian perbaikan ketahanan.

### Perbaikan bug

- **Unduhan video YouTube di Android gagal dengan "Requested format is not available".** YouTube tidak mengembalikan format muxed pada client bawaan, dan Android tidak punya FFmpeg untuk menggabungkan stream, jadi tidak ada yang bisa dipilih. Build embedded kini mematok client yang masih menyediakan MP4 muxed (hingga 360p) untuk mode video; mode audio tidak berubah.
- **Desktop engine bisa kehilangan baris output terakhir.** Stream stdout dan stderr kini di-drain sebelum sesi selesai, sehingga output path dan baris progres tidak lagi hilang saat keluar.
- **Retry mengabaikan folder video atau audio terpisah.** Retry kini menargetkan folder sesuai jenis media yang dikonfigurasi, bukan folder bawaan.
- **Pengaturan, history dan template perintah bisa rusak setengah jalan.** Penulisan kini atomic; crash di tengah menulis tidak lagi merusak file-file ini.
- **File cookie export bisa dibaca siapa pun di POSIX.** File cookies kini owner-only dan ditulis secara atomic.

### Peningkatan

- **Font bundled.** Marcellus dan Inter masuk ke dalam aplikasi, tidak lagi diambil dari jaringan saat peluncuran pertama. Startup lebih cepat dan bisa offline.
- **Memori lebih rendah saat mengunduh engine.** Unduhan yt-dlp dan FFmpeg terkelola mengalir ke disk alih-alih memuat puluhan megabyte di memori.
- **Sapuan i18n.** Semua teks yang tampil kini berasal dari file lokalisasi; tidak ada string yang tertinggal.
- **iOS tidak lagi crash saat start.** Engine melapor belum tersedia sampai backend iOS dibuat.

## v0.2.2

Rilis perbaikan bug. Tidak ada fitur baru.

### Perbaikan bug

- **Pengunduhan Android gagal di setiap percobaan.** Engine tertanam tidak lagi meneruskan objek Java ke Python; baris output di-buffer dan di-polling oleh host, dan error engine kini membawa pesan yt-dlp yang sebenarnya.
- **UI Pengaturan memperbarui dengan delay.** Mengubah pengaturan kini langsung menggambar ulang layar dan UI terkait.
- **Versi yang salah dilaporkan.** Aplikasi melaporkan 0.1.0 di setiap rilis; kini melaporkan versi sebenarnya, dan sebuah test menjaga sinkronisasi pubspec.yaml dan layar Tentang.
- **Crash saat membuka di iOS.** Aplikasi tidak lagi crash saat dijalankan di iOS; engine melapor belum tersedia sampai backend iOS dibuat.

## v0.2.1

Polish lanjutan dari fitur v0.2.0: toggle notifikasi persisten, penanganan subtitle yang lebih lengkap, dan pilihan channel untuk engine terkelola.

### Fitur baru

- **Toggle notifikasi.** Matikan notifikasi foreground selama unduhan tanpa menghentikan unduhan.
- **Kontrol subtitle.** Aktifkan subtitle otomatis, simpan file subtitle terpisah, dan konversi ke format lain.
- **Channel engine.** Pilih rilis stabil atau nightly yt-dlp untuk update terkelola. Tersedia juga untuk auto update.
- **Folder perintah kustom.** Direktori khusus untuk output dari template perintah kustom.

## v0.2.0

Rilis ini menutup gap fitur utama dengan aplikasi serupa: pemilihan format manual, cookie generator di dalam aplikasi, log engine per tugas, dan folder output terpisah.

### Fitur baru

- **Pemilihan format manual.** Pilih format video dan audio per unduhan dengan detail codec, bitrate, resolusi dan ukuran lengkap.
- **Cookie generator di dalam aplikasi.** Masuk ke situs di WebView tertanam lalu simpan cookies sesi untuk yt-dlp. Berjalan di Android dan iOS.
- **Log tugas.** Setiap tugas gagal menyimpan hingga 500 baris output engine mentah, dengan tombol salin sekali ketuk untuk laporan bug.
- **Arsip unduhan.** Lewati item yang sudah pernah diunduh lewat file arsip persisten.
- **Crop sampul album.** Sampul bujur sangkar untuk berkas audio, diminta oleh Android Auto dan pemutar musik.
- **Urutan format.** String `-S` yt-dlp untuk memprioritaskan ekstensi dan resolusi, misal `ext,res`.
- **Remux ke mp4, mkv atau webm.** Pilih wadah output tanpa re-encoding.
- **Klip video.** Unduh hanya sebagian video dengan waktu mulai dan berakhir.
- **Ukuran file maksimal.** Lewati item yang melebihi batas, misal `50M`.
- **Folder video dan audio terpisah.** Direktori unduhan khusus untuk tiap jenis media.
- **Update engine otomatis.** Cek engine mingguan di latar belakang, aktifkan di Pengaturan.
- **User-Agent kustom.** Ganti header User-Agent HTTP untuk situs yang membutuhkannya.

### Peningkatan

- **Penataan ulang SponsorBlock dan cookies.** Opsi tersebut sekarang ditempatkan di bagian yang sesuai, dengan teks penjelas.

### Perbaikan bug

- **Tombol log** pada tugas gagal sekarang membuka output engine, bukan potongan satu baris.

## v0.1.1

Perilaku bawaan yang lebih baik: setup engine otomatis, FFmpeg terkelola di Windows, error yang lebih jelas, dan APK lebih kecil (45 MB, arm64-v8a).

### Fitur baru

- **Setup engine otomatis.** Menekan Ambil saat engine belum terpasang akan mengunduh yt-dlp (dan FFmpeg di Windows) lalu mengambil data.
- **FFmpeg terkelola di Windows.** FFmpeg diunduh otomatis dengan verifikasi SHA-256, sehingga penyematan metadata, thumbnail dan subtitle bekerja tanpa setup manual.
- **Notifikasi persisten.** Notifikasi ditampilkan selama download berlangsung dan hilang saat antrean kosong.

### Peningkatan

- **APK lebih kecil.** Build rilis hanya untuk arm64-v8a, menyusutkan APK dari sekitar 80 MB menjadi 45 MB.

### Perbaikan bug

- **Unduhan tidak lagi gagal tanpa penjelasan.** Error engine yang umum (403, bot check, video privat, siaran langsung, FFmpeg hilang) tampil sebagai pesan yang bisa dibaca, bukan output Python mentah.
- **Aksi file di Android.** Membuka file hasil unduhan lewat share sheet di Android; desktop tetap punya Buka dan Lihat di folder.
- **Teks error lebih panjang** (hingga tiga baris) dan mengetuk error menyalinnya ke papan klip untuk bantuan/dukungan.
- **Prioritas FFmpeg terkelola.** FFmpeg terkelola di Windows dipilih lebih dulu dari PATH sistem.

## v0.1.0

Rilis pertama Talos, pengunduh video dan audio untuk Android, iOS, Windows, macOS dan Linux.

### Fitur baru

- **Unduhan video dan audio.** Unduh dari situs yang didukung yt-dlp, sebagai video sampai 2160p atau audio sebagai MP3, M4A, Opus, FLAC atau format asli.
- **Dukungan playlist.** Pemilihan per entri dengan pilih semua atau tidak sama sekali, dan progres per item selama unduh.
- **Penyematan metadata dan thumbnail.** Sematkan judul, artis, sampul album dan metadata lain ke file yang diunduh di desktop dengan FFmpeg, termasuk sampul di file audio.
- **Penyematan subtitle.** Sematkan subtitle ke video yang diunduh dengan bahasa yang bisa dipilih.
- **SponsorBlock.** Hapus segmen sponsor, self-promo dan lainnya per kategori.
- **File cookies.** Unduh dari situs yang butuh login dengan file cookies.txt.
- **Proxy, batas kecepatan, fragment konkuren dan aria2c.** Opsi untuk unduhan berat dan jaringan yang rapuh.
- **Perintah kustom.** Jalankan yt-dlp dengan template argumen buatanmu sendiri, dikelola di dalam aplikasi.
- **Layar Downloads.** Antrean berurutan dengan batal dan coba lagi, kecepatan dan ETA, serta riwayat unduhan selesai dengan ukuran dan tanggal.
- **Mode privat.** Lewati riwayat sama sekali bila diinginkan.
- **Mesin Android.** yt-dlp berjalan in-process lewat Chaquopy, dengan foreground service yang menjaga unduhan tetap hidup dan share-to-Talos dari aplikasi lain.
- **Mesin desktop.** yt-dlp diunduh sekali dan dikelola oleh aplikasi, atau memakai yt-dlp sistem, dengan deteksi FFmpeg otomatis.
- **Desain gelap hangat.** Tema gelap hangat dengan aksen perunggu, mode terang dan mengikuti sistem, lima warna aksen, antarmuka dwibahasa (English dan Bahasa Indonesia).
- **Merek Talos.** Mark orisinal, app icon untuk Android, iOS, Windows dan macOS, serta splash screen gelap.
- **Continuous integration.** Analyze, test dan build di setiap push dan pull request.
