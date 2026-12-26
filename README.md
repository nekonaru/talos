<div align="center">
  <img src="assets/talos-mark.svg" alt="Talos logo" width="120" />
  <h1>Talos: Video and Audio Downloader</h1>
  <p><b>Download videos and audio from the web, with playlists, subtitles,<br/>
  embedded metadata and a name worth guarding.</b></p>

  <a href="https://github.com/nekonaru/talos/releases"><img src="https://img.shields.io/github/v/release/nekonaru/talos?style=flat-square&color=blue" alt="Release" /></a>
  <a href="https://github.com/nekonaru/talos/actions/workflows/ci.yml"><img src="https://github.com/nekonaru/talos/actions/workflows/ci.yml/badge.svg" alt="CI" /></a>
  <img src="https://img.shields.io/badge/Flutter-3.47-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20Desktop-3DDC84?style=flat-square&logo=android&logoColor=white" alt="Platform" />
  <img src="https://img.shields.io/badge/License-MIT-green?style=flat-square" alt="License" />
  <img src="https://img.shields.io/badge/Status-Active-brightgreen?style=flat-square" alt="Status" />
</div>

<br />

**English** | [Bahasa Indonesia](README.id.md)

> [!NOTE]
> On Android, finished files are copied to your public Downloads/Talos folder by default, or into a folder you pick in Settings. On desktop, files go to your downloads folder by default.

---

## Table of Contents

- [About](#about)
- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [Display Language](#display-language)
- [Data Sources](#data-sources)
- [Project Structure](#project-structure)
- [Development](#development)
- [Testing](#testing)
- [Continuous Integration](#continuous-integration)
- [FAQ](#faq)
- [Author](#author)
- [Disclaimer](#disclaimer)
- [License](#license)

---

## About

**Talos** is a free, open-source video and audio downloader for Android, Windows, macOS and Linux. (iOS is not supported yet: the app builds but the download engine is not available there.) Point it at a link from a supported site, pick a format, and Talos fetches and saves the file locally. The download engine is yt-dlp, running in-process on Android through Chaquopy and as a managed or system binary on desktop.

> _"A bronze sentinel for the videos and songs you want to keep."_

---

## Features

### Downloads

| Feature | Description |
|---------|-------------|
| **Video and audio** | Download from thousands of sites supported by yt-dlp, as video or audio |
| **Format selection** | Video up to 2160p, or audio as MP3, M4A, Opus, FLAC, or the source format |
| **Advanced per-download controls** | Override rate limit, proxy and HTTP headers for one download |
| **Progress view** | Percent, speed, ETA, and playlist position, with cancel and retry; the bar glides between progress ticks and the status pill cross-fades when a task changes state |
| **Task details** | Copy a task URL and inspect its log at any stage, including while it is running |
| **Sequential queue** | One download at a time by default, so sites are not hammered with parallel requests |
| **Parallel downloads (desktop, opt-in)** | Run 2 or 3 downloads at once from Settings; each task keeps its own session, stall watchdog, and cancel/pause path. Android always runs one at a time because its embedded engine serializes downloads |
| **Retry and stall handling** | Linear or exponential retry backoff, plus a watchdog for downloads that stop progressing |
| **Folder rules** | Route downloads to a folder automatically based on the site domain |
| **Download window** | Restrict new downloads to an hourly window, including overnight ranges |
| **Queue persistence** | Pending downloads survive an app restart and resume with their original settings |
| **Cancel and retry** | Cancel any task, retry failed or cancelled ones with the same options |
| **Pause and clear queue** | Pause new downloads without stopping the active one, or cancel everything still pending |
| **Per-task pause** | Pause or resume any single task; its partial file stays on disk so resume continues, and paused tasks survive app restarts |
| **Queue priorities** | Move waiting tasks up or down, or send one next with Run next, without reshuffling the running download |
| **Bulk URL import** | Paste a list of links on Downloads and queue them all; one bad link never blocks the rest |
| **Remaining time** | The Active tab shows the running engine ETA estimate, and the Downloads icon carries a live active-work badge |
| **Wait reasons** | The Active tab explains why a queued download is waiting, for example WiFi, battery or the download window |
| **Auto retry budgets** | Transient failures retry with the configured backoff; stable failures (permission denied, disk full, unsupported URLs) get no automatic retries because they would fail the same way |

### Playlists

| Feature | Description |
|---------|-------------|
| **Full playlist support** | Fetch a playlist URL, see every entry with durations, pick all or a subset |
| **Per-item progress** | See which playlist item is downloading and how many remain |
| **Playlist filter** | Select entries automatically by duration range and title text |

### Player

| Feature | Description |
| ------------------- | ------------------- |
| **Built-in player** | Plays finished video and audio in-app, resumes where you stopped, and shows the buffered portion on the seek bar |
| **Playback queue** | Next and previous transport (plus N and P keys on desktop), auto-advance with an up-next countdown card, and a play-queue sheet to jump to any item |
| **Gestures** | Double-tap the sides to seek 10 seconds with a short on-screen badge, the center to play or pause; vertical drag on the right half changes volume with an on-screen label; horizontal drag scrubs with a time preview |
| **Closed captions** | Sidecar .srt/.vtt files (including stem.lang variants) and subtitle streams embedded in the media file are both offered in the CC menu; embedded tracks are extracted on demand. Choice is remembered per file. Local paths only |
| **Auto-hide controls** | Controls fade and settle after 3 seconds while playing and the system bars hide (immersive); tap to bring them back with a short rise |
| **Sleep timer and A-B repeat** | Pause after 5 to 60 minutes, or loop a marked section until you clear it |
| **Fullscreen** | Fullscreen button locks landscape with immersive bars on mobile and restores everything on exit |
| **Speed remembered** | Playback speed carries across tracks in the queue |  

### File Output

| Feature | Description |
|---------|-------------|
| **Metadata embedding** | Embed title, artist, album art and other metadata into audio and video files |
| **Audio thumbnails** | Embed the cover art into audio files (desktop with FFmpeg) |
| **Subtitle embedding** | Embed subtitles into video files, with a selectable language |
| **Filename template** | Control output names with yt-dlp output templates |

### Network and Filters

| Feature | Description |
|---------|-------------|
| **Proxy support** | Route downloads through an HTTP or SOCKS proxy |
| **WiFi only** | On Android, pause queued downloads until an active WiFi connection is available |
| **Battery saver** | On Android, hold new downloads while the battery is low and the device is not charging |
| **Charging only** | On Android, wait until the device is plugged in before starting queued downloads |
| **Multi-link share** | Share several URLs from another app and handle them as a batch |
| **Offline help** | Built-in FAQ answering common questions about storage, waiting, cookies and backups |
| **Rate limiting** | Cap download speed, for example 5M or 512K |
| **Concurrent fragments** | Speed up fragmented downloads with parallel fragments |
| **aria2c** | Use aria2c as the external downloader on desktop when it is installed |
| **SponsorBlock** | Remove sponsor, self-promo and other segments from videos by category |
| **Cookies file** | Download from sites that require a login with a cookies.txt file, used for probing too so login-gated links can be inspected; on Android, pick it with the system file picker and Talos copies it into app storage |
| **Subtitle language picker** | When the source offers subtitles, Configure lists the actual languages from the probe instead of guessing from your global setting |
| **Per-type folders** | Video and audio downloads can each have their own default folder in Settings, independent of the main downloads folder |
| **Custom headers** | Send extra HTTP headers, one per line, for sites that require a specific Referer |

### Android

| Feature | Description |
|---------|-------------|
| **Embedded engine** | yt-dlp runs in-process through Chaquopy, no external tools required |
| **Foreground service** | Downloads continue while the app is in the background |
| **Share to Talos** | Share a link from any app straight into Talos |
| **Downloads folder** | Finished files are copied to public Downloads/Talos by default, or into a folder you pick in Settings (SAF); app-private storage is only a fallback |
| **Permission review** | See notification and storage grant status and open system settings from the app |
| **Deep links and open-with** | Links opened with Talos land in the fetch field, including `talos://download?url=...` links; Talos appears in the open-with chooser without replacing your default browser |
| **Home-screen widget** | A queue widget shows the running download, its progress, and the queued count; tap it to open the app |
| **Picture-in-picture** | Pressing Home while a video plays in the built-in player shrinks it into a floating PiP window, and the player has an explicit PiP button on Android |
| **Themed icon** | Android 13+ themed icons use a monochrome silhouette derived from the Talos mark (alpha mask), tinted by your wallpaper palette |
| **Media session controls** | While the built-in player is open, lock-screen and notification transport controls (play, pause, next, previous, seek) drive playback |

### Desktop

| Feature | Description |
|---------|-------------|
| **Managed engine** | yt-dlp is downloaded once into the app at a version pinned by the app, verified against a built-in SHA-256 |
| **System engine** | Or use yt-dlp from your PATH if one is installed |
| **FFmpeg detection** | Automatically finds FFmpeg on your PATH, or set a custom path |
| **Engine updates with the app** | The engine version ships with each Talos release; the Settings action only repairs a damaged install |
| **Minimize to tray (opt-in)** | Close the window into a tray icon instead of quitting; the tray menu opens the app, pauses or resumes the queue, and quits for real. Off by default |
| **Drag and drop** | Drop a text file of links (or a link) onto the window to queue its URLs |
| **Warm-start links** | Launching Talos again with a link while it is already running forwards the link to the running window and focuses it, instead of opening a second window |
| **Linux desktop entry** | `packaging/talos.desktop` ships in the repo for manual installs from the tarball |

### Appearance and Language

| Feature | Description |
|---------|-------------|
| **Warm dark design** | A warm dark theme with a bronze accent, plus light and system modes |
| **Shared design tokens** | Consistent spacing, radius, semantic status colors and reduced-motion aware animation |
| **Quick setup** | A dismissible checklist for permissions, engine readiness and the first download |
| **Storage folders** | Insights groups finished downloads by folder with count and size |
| **Storage guard** | Hold new downloads when free space falls below a chosen threshold |
| **Status chips** | Home shows WiFi, charging and low battery state on Android |
| **Adaptive density** | Choose compact or comfortable cards, with optional haptic feedback on primary actions |
| **Accent colors** | Five accent hues: bronze, laurel, aegean, oxblood, marble |
| **Bilingual UI** | English (default) and Bahasa Indonesia, switchable in-app in Settings or from the system language |
| **Reduce motion** | In-app switch that disables animations even when the system allows them, honored by lists, the player, skeletons, and the intro alike; list entrances also play only once per item |
| **AMOLED theme** | Pure black backgrounds in dark mode for OLED screens |

### Other

| Feature | Description |
|---------|-------------|
| **Custom commands** | Run yt-dlp with your own argument templates, manage them in the app |
| **History** | Finished downloads with search, sort, type and period filters, favorites, collections, and batch delete, with file path, size and date |
| **History retention** | Optionally drop old history rows on startup while keeping files on disk |
| **Temporary file cleanup** | Remove stale partial downloads and atomic-write temp files to keep storage lean |
| **Runtime licenses** | An explicit inventory of the licenses of the engine and native components Talos uses |
| **Backup and restore** | Export settings, history, saved links, presets, commands and the pending queue as portable JSON, then restore them on the same device or a new one, after a review dialog shows export date and section counts |
| **CSV export** | Export the finished download history as a spreadsheet-friendly CSV file |
| **File actions** | Rename or move a finished file and manage subtitle sidecars from history |
| **Swipe to remove** | Swipe a finished entry (or a Home recent item) to remove its history row, with Undo |
| **Playlist details** | Inspect playlist entries in a bottom sheet with index, title and duration |
| **App shortcuts** | Long press the Android icon for Find a link, Downloads and Pause queue |
| **Unified search** | Search saved links and recent downloads from Home (history matches title, URL, and uploader), with a no-results state |
| **Speed graph** | Tiny live speed sparkline on running task cards |
| **Diagnostics** | Read-only engine and queue state, a session summary with app version and queue counts that copies as plain text for support reports, plus a crash log viewer with copy and clear |
| **Plain-language errors** | Common engine failures (HTTP 403/404/410/429, unsupported links, missing formats, network problems, stalls) are explained in-app in your language, on probe errors and task cards alike |
| **History CSV import** | Restore history rows from a previously exported CSV |
| **Text size** | Choose a minimum text scale independently of the system setting |
| **M3U export** | Export selected playlist entries as an M3U file |
| **HTML export** | Share the finished list as a standalone HTML page |
| **Batch rename** | Rename several finished files with an index pattern |
| **Batch share** | Share several finished files at once from selection mode |
| **Duplicate finder** | Remove older duplicate history rows while keeping the files |
| **Saved link editing** | Copy, edit or open saved links directly from the saved list |
| **Saved link tags** | Add a tag to a saved link and filter the list by tag |
| **Scheduled start** | Set a date and time for one download to begin |
| **Queue import/export** | Copy or restore the pending queue as standalone JSON |
| **Save all links** | Add every URL detected in pasted text to the saved list in one action |
| **Preset auto-apply** | A preset saved with a site pattern (for example youtube.com) applies itself when you configure a link from that site, subdomains included |
| **Private mode** | Optionally skip history entirely |
| **Link stack** | Stack links one by one as numbered chips on Home, then download them all through the queue |
| **Batch progress sheet** | Fetch All shows a live per-link status sheet (waiting, probing, queued, failed) |
| **Quick download** | Long-press Fetch to probe and queue instantly with default settings, skipping Configure |
| **Command palette** | Ctrl/Cmd+K searches global actions: tab jumps, queue pause, retry all, diagnostics |
| **Collections** | Group finished items into named collections, filter by collection, and assign in bulk from selection mode |
| **Grid view** | Finished tab list/grid toggle, remembered across launches |
| **Insights extras** | 30-day activity heatmap, week-over-week activity comparison, download streak, storage gauge, and a missing-files check |
| **Auto-delete old files** | Optionally delete files and rows past 30, 90, or 365 days (off by default) |
| **Auto backup** | Optionally save a full JSON backup into your downloads folder once a week |
| **Top sites** | Insights lists your most downloaded sites with counts and sizes |
| **Settings-only export** | Copy or share just your settings as portable JSON, without history or links |
| **Saved link reorder** | Move saved links up or down; the order survives restarts |
| **Undo removals** | Removing a history row, a saved link, or a preset offers Undo for a few seconds |

---

## Requirements

| Dependency | Minimum Version | Notes |
|------------|-----------------|-------|
| **Flutter** | 3.47 (Dart 3.13) | Required only to build from source |
| **JDK** | 17 | Required only to build from source |
| **Android SDK** | API 24 | Required only to build from source |
| **Android device or emulator** | Android 7.0 (API 24) | Required to run on Android |
| **FFmpeg** | Any recent build | Desktop only, required for metadata, thumbnail and subtitle embedding |
| **aria2c** | Any recent build | Desktop only, optional external downloader |

> [!TIP]
> If you only want to use the app, you do not need Flutter, the JDK or the Android SDK. Download the APK from the [Releases](https://github.com/nekonaru/talos/releases) page instead.

### Never used a terminal? Start here

<details>
<summary><b>How to open a terminal on Windows</b></summary>

1. Press the **Windows** key, type `PowerShell`, then press **Enter**
2. A blue window opens. That is where you type commands
3. Every `flutter ...` or `git ...` command in this guide is typed in that window, followed by **Enter**

</details>

---

## Installation

### Option A: Download a prebuilt release (easiest)

1. Open the [Releases](https://github.com/nekonaru/talos/releases) page
2. Download the file for your platform:
   - Android: `app-release.apk` (universal, for 64-bit Android devices)
   - Windows: `Talos-v0.137.0-windows-x64.zip`
   - Linux: `Talos-v0.137.0-linux-x64.tar.gz`
   - macOS: `Talos-v0.137.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch)
3. Android only: open the APK, allow installs from unknown sources if asked, grant notification permission

> [!NOTE]
> The Android engine bundles a Python 3.14 runtime, which requires a 64-bit ARM64 Android device and Android 7.0 or newer. macOS builds are unsigned: right-click the app and choose Open the first time, or allow it in System Settings > Privacy & Security.

> [!IMPORTANT]
> Notification permission is required for the foreground download service on Android 13 and newer. Without it, downloads still run but the system hides the download notification.

#### If Android says "the package appears to be invalid"

Every release APK is built by CI, signed with the Talos key, verified with `apksigner`, and published with a SHA-256 checksum. When an install fails on a phone, one of these is almost always the cause:

1. **Wrong file.** The only Android asset on a Talos release is `app-release.apk` (about 69 MB). Older or differently named APKs in the Downloads folder are not from this project.
2. **Incomplete download.** Redownload over a stable connection. Compare the SHA-256 of the file on the phone with the checksum in the release notes if the installer keeps rejecting it.
3. **32-bit device.** Talos requires a 64-bit ARM64 device. Check Settings > About phone; if the processor is 32-bit, the APK cannot install.
4. **Conflicting existing app.** If a Talos build from another source is already installed, uninstall it first, then install the official APK. Builds signed with a different key cannot be installed as updates.

Talos is not on the Play Store, so Play Protect may warn about an unknown source. This is expected for a direct APK install.

### Option B: Build from source (for development / to read or change the code)

#### 1. Get the project code

<details>
<summary><b>I have Git installed</b></summary>

```bash
git clone https://github.com/nekonaru/talos.git
cd talos
```

</details>

<details>
<summary><b>I don't have Git</b></summary>

1. Open the repository page on GitHub
2. Click the green **`Code`** button, choose **`Download ZIP`**
3. Extract the ZIP to a folder of your choice
4. In the terminal, go into the extracted folder, for example:

```bash
cd Downloads/talos-main
```

</details>

#### 2. Install dependencies and verify

```bash
flutter pub get
flutter gen-l10n
flutter analyze
```

> [!IMPORTANT]
> `flutter analyze` must report **No issues found**.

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

## Usage

### First launch

1. Open the app. The Home tab asks for a link
2. Paste a video or playlist URL and press **Fetch**
3. On the configure screen, pick video or audio, a quality, and press **Download**
4. Watch progress on the **Downloads** tab

> [!NOTE]
> Talos downloads files. It does not stream them. Legal use is your responsibility.

### Everyday use

- Watch progress on the **Downloads** tab, cancel or retry tasks there
- Stack links one by one on Home (or long-press **Fetch** for an instant queue), then press **Fetch all**
- Press **Ctrl+K** on desktop to jump between tabs and queue actions without the mouse
- Browse finished downloads on the **Downloads** tab, Finished section
- Open a file with its context menu: **Open**, **Show in folder**, **Share**, **Remove**, or **Delete file**
- Manage downloads and options in **Settings**
- Run your own yt-dlp commands from **Settings > Custom commands**

---

## Display Language

The app UI is available in **English** (default) and **Bahasa Indonesia**.

1. Open **Settings**
2. Scroll to the appearance section
3. Pick **System**, **English**, or **Bahasa Indonesia**; the choice applies immediately, independent of the system language

---

## Data Sources

Talos only goes online to fetch the media you ask for and to send anonymous requests when you set them up. The sources it uses are:

| Purpose | Source |
|---------|--------|
| Site and format support | yt-dlp supported sites |
| SponsorBlock segments | SponsorBlock API, when you enable it in Settings |
| Metadata and thumbnails | The site you are downloading from |
| Cookies | Your own cookies.txt file, if configured |
| App update checks | GitHub Releases API for this project, only when you tap Check for updates in Settings |
| Managed engine updates | yt-dlp GitHub releases, and a pinned versioned gyan.dev FFmpeg build on Windows (its SHA-256 is compiled into Talos), only when you repair or update the engine in Settings. The managed FFmpeg is the GPLv3 essentials build, run as a separate process (never linked into Talos); install your own FFmpeg if you prefer another license |

> [!NOTE]
> Talos does not upload your downloads or data anywhere. Downloads go directly from the source site to your device.

---

## Project Structure

```
talos/
├── lib/
│   ├── main.dart                 # entry point, creates the download manager
│   ├── app.dart                  # MaterialApp, themes, locales
│   ├── app_scope.dart            # InheritedNotifier for shared state
│   ├── core/                     # engine, stores, queue, services
│   │   ├── engine/               # engine interface, desktop and Android (Chaquopy)
│   │   ├── download_manager.dart # sequential queue with cancel/retry
│   │   ├── settings_store.dart   # settings persisted as JSON
│   │   ├── history_store.dart    # finished downloads log
│   │   ├── command_template_store.dart
│   │   └── theme.dart            # palette, accent hues, typography
│   ├── screens/                  # home, configure, downloads, player, insights, settings, commands, diagnostics, about, intro
│   ├── widgets/                  # shared cards, pills, thumbnails, empty states
├── l10n/                     # app_en.arb (English), app_id.arb (Indonesian)
│   └── gen/                      # generated localizations (do not edit by hand)
├── android/                      # Android build (Chaquopy, foreground service)
├── ios/, windows/, macos/, linux/# other platforms (Windows needs Visual Studio)
├── assets/                       # logo masters and fonts
├── packaging/                    # Linux desktop entry
├── test/                         # unit and widget tests
├── l10n.yaml                     # localization config
├── BRAND.md                      # brand guidelines
├── LICENSE                       # MIT License
├── README.md                     # documentation (English)
└── README.id.md                  # documentation (Bahasa Indonesia)
```

---

## Development

### Adding a new user-facing string

1. Add the key to `lib/l10n/app_en.arb` (English) and `lib/l10n/app_id.arb` (Bahasa Indonesia)
2. Run `flutter gen-l10n`
3. Use it via `AppLocalizations.of(context)!.yourKey`

> [!WARNING]
> Files inside `lib/gen/` are generated. Do not edit them by hand. Change the `.arb` files and run `flutter gen-l10n` instead.

### Adding a new screen

1. Create the screen in `lib/screens/`
2. Add it to `lib/screens/shell.dart` if it belongs in the navigation
3. Add the needed strings to both `.arb` files and run `flutter gen-l10n`

---

## Testing

Verification before every push, all must be clean:

```bash
flutter gen-l10n
flutter analyze
flutter test
```

| Check | Requirement |
|-------|-------------|
| `flutter gen-l10n` | Must run without errors |
| `flutter analyze` | Must report **No issues found** (zero errors, zero warnings) |
| `flutter test` | Must pass the full suite (unit and widget tests) |
| `python -m unittest discover -s python_tests` | Must pass; covers the pure helpers of the Android Python engine on desktop Python |

Lints are enforced through `analysis_options.yaml` (flutter_lints). CI
actions are pinned to commit SHAs (the tag is kept as a comment), not
floating version tags.

---

## Continuous Integration

| Workflow | Purpose |
|----------|---------|
| `ci.yml` | Analyze, test with coverage (uploaded as an artifact) and build on every push and pull request; on version tags, also package and publish the GitHub Release (APK, Windows, Linux, macOS) from `release-notes-vX.Y.Z.md` in the repo root |

---

## FAQ

<details>
<summary><b>Downloads are stuck at 0%?</b></summary>

Pick a smaller or more common quality first. Some sites throttle or block requests without cookies. Enable a cookies.txt file in Settings if the site requires a login.

</details>

<details>
<summary><b>Open does nothing with the file?</b></summary>

Finished files are copied to your public Downloads/Talos folder by default on Android (or the folder you picked in Settings), so any file manager can open them directly. Use **Share** to hand a file to another app.

</details>

<details>
<summary><b>Video and audio merger or subtitles do not work?</b></summary>

Android bundles FFmpegKit, so separate streams merge without any setup. On desktop, install FFmpeg or set its path in Settings (Windows can also download a managed copy).

</details>

<details>
<summary><b>How do I change the language?</b></summary>

Open Settings > Appearance and pick System, English, or Bahasa Indonesia. The in-app choice applies immediately and wins over the system language.

</details>

<details>
<summary><b>Why is the APK big?</b></summary>

The Android APK embeds a Python runtime and yt-dlp, which is the honest cost of an engine that works without external tools.

</details>

---

## Author

<div align="center">

| [![Nicolas Dwi Dharma](https://github.com/nekonaru.png?size=100)](https://github.com/nekonaru) |
|:---:|
| **Nicolas Dwi Dharma** |
| [github.com/nekonaru](https://github.com/nekonaru) |

</div>

---

## Disclaimer

Talos is an independent open-source project and is not affiliated with yt-dlp, FFmpeg, Chaquopy, SponsorBlock, or any website you download from. You are responsible for complying with the terms of the sites you use and with the laws that apply to you. Talos does not host, index or distribute any content.

---

## License

Distributed under the **MIT License**. See [`LICENSE`](LICENSE) for more information.
