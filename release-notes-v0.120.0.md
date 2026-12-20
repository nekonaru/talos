# English

The 4,000-line test file is split by purpose, and CI now measures Dart test coverage.

## Improvements

- **Tests split by purpose.** `test/app_test.dart` had grown to over 4,000 lines mixing widget flows and pure logic. It is now three files: `test/support/talos_test_support.dart` (shared fakes, helper builders, and the per-test setup), `test/app_test.dart` (27 widget flows, 780 lines), and `test/unit_test.dart` (133 pure logic tests). No test was changed, added, or lost: the suite still reports the same 233 passing tests.
- **Coverage measured in CI.** The verify job runs `flutter test --coverage`, prints a line-coverage summary, and uploads `coverage/lcov.info` as the `talos-coverage` artifact, so coverage can be tracked release over release instead of guessed.

## Install / Update

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.120.0-windows-x64.zip`. Linux: `Talos-v0.120.0-linux-x64.tar.gz`. macOS: `Talos-v0.120.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

<br>

---

<br>

# Bahasa Indonesia

File test 4.000 baris dipecah menurut tujuan, dan CI kini mengukur coverage test Dart.

## Peningkatan

- **Test dipecah menurut tujuan.** `test/app_test.dart` sudah tumbuh melewati 4.000 baris dan mencampur alur widget dengan logika murni. Kini ada tiga file: `test/support/talos_test_support.dart` (fake bersama, helper pembangun, dan setup per test), `test/app_test.dart` (27 alur widget, 780 baris), dan `test/unit_test.dart` (133 test logika murni). Tidak ada test yang diubah, ditambah, atau hilang: suite tetap melaporkan 233 test lulus yang sama.
- **Coverage diukur di CI.** Job verify menjalankan `flutter test --coverage`, mencetak ringkasan coverage baris, dan mengunggah `coverage/lcov.info` sebagai artifact `talos-coverage`, sehingga coverage bisa dilacak antar rilis alih-alih ditebak.

## Instalasi / Update

Download file sesuai platformmu dari Assets di bawah ini. Android: `app-release.apk`. Windows: `Talos-v0.120.0-windows-x64.zip`. Linux: `Talos-v0.120.0-linux-x64.tar.gz`. macOS: `Talos-v0.120.0-macos.zip` (tidak ditandatangani; izinkan di Gatekeeper saat pertama kali dibuka). Membutuhkan Android 7.0 (API 24), Windows 10, macOS 10.15, atau Linux dengan GTK3 terbaru.
