# English

Insights now tells you whether this week is busier than the last, and the last CI action moves off a deprecated runtime.

## New features

- **Week-over-week activity.** Under the 7-day bars, Insights compares the last seven days with the seven before them: a trending-up line with the difference when you downloaded more, trending-down when fewer, and a flat line when it is the same. It stays hidden while both weeks are empty, and a short history clamps instead of failing.

## Improvements

- **upload-artifact v7.** The last CI step still flagged for a deprecated Node 20 runtime. v6 only moved the runtime to Node 24, and v7 adds an opt-in direct-upload mode (archive: false) that this pipeline does not use, plus an ESM migration the release notes call transparent to callers. download-artifact stays on v7, permissions are unchanged.
- **229 tests passing**, analyzer clean and zero em/en dashes, including unit tests for the week windows (full 30-day series, short series, empty).

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.116.0-windows-x64.zip`. Linux: `Talos-v0.116.0-linux-x64.tar.gz`. macOS: `Talos-v0.116.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

Wawasan kini memberi tahu apakah minggu ini lebih ramai dari minggu lalu, dan action CI terakhir berpindah dari runtime yang deprecated.

## Fitur baru

- **Aktivitas minggu ke minggu.** Di bawah bar 7 hari, Wawasan membandingkan tujuh hari terakhir dengan tujuh hari sebelumnya: baris tren naik dengan selisihnya bila unduhanmu lebih banyak, tren turun bila lebih sedikit, dan garis datar bila sama. Baris ini tersembunyi selama kedua minggu kosong, dan riwayat pendek di-clamp alih-alih gagal.

## Peningkatan

- **upload-artifact v7.** Langkah CI terakhir yang masih ditandai runtime Node 20 deprecated. v6 hanya memindahkan runtime ke Node 24, dan v7 menambah mode direct-upload opt-in (archive: false) yang tidak dipakai pipeline ini, plus migrasi ESM yang menurut release notes transparan bagi pemanggil. download-artifact tetap v7, izin tidak berubah.
- **229 test lulus**, analyzer bersih, dan nol em/en dash, termasuk test unit untuk jendela mingguan (seri 30 hari penuh, seri pendek, kosong).

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.116.0-windows-x64.zip`. Linux: `Talos-v0.116.0-linux-x64.tar.gz`. macOS: `Talos-v0.116.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
