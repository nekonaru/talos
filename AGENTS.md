# Talos

Open-source video and audio downloader for Android, Windows, macOS and Linux.
iOS builds but the download engine is not available there yet, so it is not a supported platform.
The download engine is yt-dlp, running in-process on Android through Chaquopy and as
a managed or system binary on desktop.

# Project

- PROJECT_NAME: Talos
- REPO: nekonaru/talos
- AUTHOR_NAME: Nicolas Dwi Dharma
- AUTHOR_GITHUB: nekonaru
- PROJECT_KIND: app
- STACK: Flutter (Dart)
- PLATFORMS: Android, Windows, macOS, Linux (iOS: app builds, engine unavailable, unsupported)
- MIN_OS: Android 7.0 (API 24), Windows 10, macOS 10.15, Linux (Debian-like)
- DEFAULT_BRANCH: main
- LICENSE: MIT
- UI_LANGUAGES: English, Bahasa Indonesia
- VERIFICATION: local-and-ci
- PIPELINE: pr

# Working on this repository

- English is the source language. Bahasa Indonesia is a translation, kept in sync.
- No em dash, no en dash, no emoji in docs, README, changelog, release notes or UI strings.
- UI strings live in `lib/l10n/app_en.arb` (English) and `lib/l10n/app_id.arb` (Indonesian).
  Run `flutter gen-l10n` after editing them. Files in `lib/gen/` are generated and are not committed.
- Verify before every push: `flutter gen-l10n`, `flutter analyze`, `flutter test`.
- The app icon and logo are generated from `assets/` only. The working files used while
  designing the logo are local-only and are never committed.
- The Android APK bundles a Python runtime and yt-dlp. Components linked into the app
  must stay permissive (MIT, BSD, Apache-2.0 and the like). yt-dlp is Unlicense, Chaquopy
  is MIT, and the FFmpegKit fork is LGPL-3.0. The desktop FFmpeg downloaded from gyan.dev
  is GPLv3, but it runs as a separate process (never linked) and is documented in the
  README and the in-app runtime licenses; do not link GPL code into the app itself.
