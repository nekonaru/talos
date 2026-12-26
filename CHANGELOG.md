# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Newest version on top.

## v0.137.0

On Android, the file-sharing provider now exposes only finished downloads instead of your whole private app folder.

### Improvements

- **FileProvider narrowed to download outputs.** Talos exposes files to other apps (open with, share sheet) through an Android FileProvider, and its configuration previously granted both the entire internal files folder and the entire cache folder. That internal root also holds your settings, history, and the copied cookies file, so a bug or a future feature handing an arbitrary path to the provider could have leaked them. The provider now exposes only the Talos downloads subfolder inside internal storage, and keeps the public Download/Talos entry for legacy installs. Cache files (extracted caption sidecars) are consumed inside Talos only and are no longer exposed at all. Open and share of finished downloads work as before; SAF and MediaStore downloads were already content URIs and are untouched. A test guards the XML so a root-wide path cannot creep back.
- **272 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.137.0-windows-x64.zip`. Linux: `Talos-v0.137.0-linux-x64.tar.gz`. macOS: `Talos-v0.137.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.136.0

On desktop, your proxy password and custom header tokens no longer appear in the yt-dlp process command line.

### Improvements

- **Secrets travel by config file on desktop.** The proxy URL (which can contain a password) and custom headers (which can carry tokens) were previously passed as command-line arguments to the yt-dlp process, where any other local process on Windows, macOS, or Linux can read them from the process list. Desktop probe and download runs now write those values to a short-lived file in the app's private folder, pass it with --config-locations, and delete the file when the run ends, so the secrets never enter the command line. This was verified against the pinned yt-dlp binary: a config pointing at a dead proxy produced the matching proxy connection error. Android runs the engine in-process, so its command line never exposed these values and is unchanged. No behavior changes otherwise: the same proxy and headers are used, just through the file.
- **271 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including tests that secrets leave argv entirely when the config path is used, and that the config content is quoted so a crafted value cannot inject extra options.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.136.0-windows-x64.zip`. Linux: `Talos-v0.136.0-linux-x64.tar.gz`. macOS: `Talos-v0.136.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.135.0

The managed Windows FFmpeg download is now pinned to a specific build with its checksum inside the app.

### Improvements

- **FFmpeg download pinned and verified in-app.** Windows users who let Talos fetch a managed FFmpeg copy previously got a rolling "latest" build from gyan.dev, checked against a checksum file served by the same host as the binary. Talos now downloads one named build (ffmpeg 9.0.2 essentials) and verifies it against the SHA-256 compiled into the app, taken from that build's published checksum and confirmed against a full local download, so tampering at download time fails closed. FFmpeg updates arrive with Talos releases from now on, just like the yt-dlp engine pin. An existing working managed copy is untouched, and you can still install your own FFmpeg and point Settings at it.
- **268 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including a test that the FFmpeg URL names the pinned version and stays on gyan.dev over HTTPS.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.135.0-windows-x64.zip`. Linux: `Talos-v0.135.0-linux-x64.tar.gz`. macOS: `Talos-v0.135.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.134.0

Backup exports hide secrets by default now: the proxy password and custom headers are redacted unless you tick a box.

### Improvements

- **Secrets redacted from shared backups.** The Export backup and Export settings dialogs now show the JSON with the proxy password masked and custom headers removed (in the settings and in every queued request), because those payloads are usually pasted or shared. A checkbox, off by default, shows the full payload with secrets when you need a complete copy. The weekly automatic backup on your own device still includes everything, so nothing silently loses data.
- **267 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including a test that redacts settings and queue requests while keeping non-secret fields restorable.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.134.0-windows-x64.zip`. Linux: `Talos-v0.134.0-linux-x64.tar.gz`. macOS: `Talos-v0.134.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.133.0

The cookies row now shows what the saved file holds: domains, cookie count, and when it last changed.

### Improvements

- **Cookie file details.** Under the cookies path, Settings now shows the domains in the file (first three, then a count of the rest), how many cookies it has, and the file's last-modified date. It is read from the Netscape file with a tested parser that skips comments and malformed rows, so you can tell at a glance whether the file is current before a download fails on a login page.
- **266 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including the cookie summary parser.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.133.0-windows-x64.zip`. Linux: `Talos-v0.133.0-linux-x64.tar.gz`. macOS: `Talos-v0.133.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.132.0

Phase 4 of the audit, first slice: logs and copied diagnostics mask credentials, and releases publish asset checksums.

### Improvements

- **Secrets are masked in logs.** Task logs (view and copy), the crash log (both when written and when shown or copied in Diagnostics) pass through one filter that hides Authorization and Cookie header values, user:password in URLs (for example a proxy), and token-style query parameters (token, access_token, auth, key, sig, signature, password). Ordinary text, including the word cookies, is untouched.
- **Release checksums.** The tag release job appends a SHA-256 block for every published asset to the release body, so asset integrity can be checked without trusting the transfer.
- **265 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including tests for the redaction rules.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.132.0-windows-x64.zip`. Linux: `Talos-v0.132.0-linux-x64.tar.gz`. macOS: `Talos-v0.132.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.131.0

Phase 3 of the audit: file naming is byte-safe, sidecar subtitles stop becoming history rows, and renames can no longer move files.

### Bug fixes

- **Long titles are capped by bytes, not characters.** A title cap of 120 characters can still exceed the 255-byte file-name limit with Japanese or Chinese text. The cap now applies both limits and never splits a character.
- **Percent signs in titles are escaped.** A title such as "100% live" was inserted into the yt-dlp output template raw, where `%` starts a field. The auto-generated template escapes it.
- **Parallel downloads with the same title get distinct names.** The uniqueness check only looked at disk, so two tasks enqueued together could both claim "Title". Claimed base names are now reserved in memory as well.
- **Subtitle sidecars are attachments, not history rows.** A `.srt`/`.vtt` written next to a video (not embedded, or with Keep subtitles on) could be saved as its own finished entry. Sidecars that belong to another saved output are now dropped from the rows; the file stays on disk with the video.
- **Sidecar matching is exact.** `Video.mp4` used to list `Video 2.srt` as its subtitle, which made delete dangerous. Only files with the same stem and a dot (optionally a language) match now.
- **Rename stays inside the folder.** A new name containing `/`, `\`, or equal to `..` is refused instead of moving the file elsewhere.
- **UTF-8 output on every platform.** Downloads and probes pass `--encoding utf-8`, and process output is decoded leniently, so a Windows console code page cannot mangle a non-ASCII title.

### Improvements

- **264 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including new tests for the byte cap, template escaping, name reservation, sidecar grouping and matching, and the rename guard.
- **Recorded and skipped after verification.** Item 13 (retry folder) contradicts an intentional existing behavior with its own test, item 10 (`--ignore-config`) would change behavior for users who rely on a global yt-dlp config, and items 4, 11, 12, 14 need a device or cannot be reproduced statically.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.131.0-windows-x64.zip`. Linux: `Talos-v0.131.0-linux-x64.tar.gz`. macOS: `Talos-v0.131.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.130.0

Queue and import fixes from the v0.129.0 audit: parallel slots fill immediately, retries keep their backoff, scheduled tasks no longer hold the queue, and re-downloading an existing file counts as done.

### Bug fixes

- **Parallel slots fill immediately.** With concurrency 2 or 3, a task added (or resumed) while another was running waited for the next completion. The pump now wakes on new work, so a free slot is used right away.
- **Retry backoff is respected.** A retrying task was marked queued before its delay, so another slot could grab it instantly and defeat the backoff. The task now carries a retry-not-before time that the picker skips.
- **A scheduled task no longer holds the queue.** The picker checked only the first queued task, and a task scheduled for later blocked everything behind it. It now skips tasks that are not ready yet and arms a timer for the earliest one.
- **"Already downloaded" counts as done.** When yt-dlp prints that a file already exists and exits 0, the task used to fail with "no output". The line is now parsed as its output path.
- **Desktop playlists keep finished entries.** A playlist that fails one entry exits 1 on desktop too, and the finished entries were lost. For playlists, files that exist are now kept and saved to history; the raw log keeps the failed entry's error.
- **Android shows the real error.** A non-zero exit reported "yt-dlp exited with code 1" and hid the actual ERROR line. The last ERROR message is now preferred, so the friendly explanation and retry classification work.
- **Imported templates are checked further.** Restore also resets a filename template that would escape the output folder (in settings and in queued requests), and the review dialog now shows the proxy (credentials masked) and the queued output folder before you confirm.

### Improvements

- **259 Dart tests and 18 Python tests passing**, analyzer clean and zero em/en dashes, including new tests for slot refill, scheduled-task skipping, the already-downloaded line, original Android errors, masked proxies, and template sanitizing.
- **Known limits.** The restore is still applied section by section (a pre-pass would not make writes across stores atomic, so the per-row resilience stays); a dedicated partial-success status with a retry-failed button is planned as a feature.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.130.0-windows-x64.zip`. Linux: `Talos-v0.130.0-linux-x64.tar.gz`. macOS: `Talos-v0.130.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.129.1

Six core-path fixes from the v0.129.0 audit: cookies now load in yt-dlp, FFmpeg is verified and actually used, cleanup can no longer delete your other files, and imported commands are reviewed before they run.

### Bug fixes

- **Saved cookies were rejected by yt-dlp.** The cookie generator wrote `# Talos cookie export` as the first line, and yt-dlp refuses such a file ("does not look like a Netscape format cookies file"), which broke every probe and download after saving cookies. The export now starts with the Netscape magic header, cookie rows are built by a tested pure function (seven tab-separated fields, subdomain cookies keep their leading dot, domains are normalized to hostnames), and an old `talos_cookies.txt` with the wrong header is repaired at startup.
- **Managed FFmpeg verification used the wrong flag.** FFmpeg rejects `--version` (exit code 8); it needs `-version`. On Windows this made every engine setup re-download FFmpeg and then fail with "Managed FFmpeg failed to start". The version flag is now chosen per binary.
- **The resolved FFmpeg was ignored when downloading.** Availability only checked PATH, so a managed FFmpeg (or one set in Settings) was invisible and audio conversion, metadata, clips, SponsorBlock, and subtitle embedding were silently skipped. The manager now resolves FFmpeg through the engine (configured path, then managed copy, then PATH), passes it as `--ffmpeg-location`, and the embedded-subtitle and Diagnostics paths honor it too.
- **Cleanup could delete files Talos does not own.** The temp cleanup in your download folder removed any old `.part`, `.tmp`, `.ytdl` or `.download` file, including a browser's paused download. Talos now keeps a manifest of the temp files it creates, only deletes those in user folders, cleans freely only inside its own support folder, waits until the queue is completely empty, and shows the file list before deleting.
- **Risky command filter could be bypassed.** Dart tokenized templates for the filter but Python re-split them with `shlex`, so `--ex\ec` looked harmless to Dart and ran as `--exec`. Only Dart tokenizes now; the argv list is sent to Python as-is.
- **The blocked-flag list was incomplete.** It now also covers `--update`/`-U`, `--print-to-file`, `--js-runtimes`, `--cookies-from-browser`, `--postprocessor-args`, `--downloader-args`, `--paths`/`-P`/`-o` with an absolute or parent-relative value, and other code-running forms. Imported templates are additionally marked unreviewed: running one shows its full arguments and asks for trust first.

### Improvements

- **253 Dart tests and 17 Python tests passing**, analyzer clean and zero em/en dashes, including tests for the cookie format and repair, the version flag, the FFmpeg location argument, owned-file cleanup, argv pass-through, expanded risky flags, and the trusted flag after restore.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.129.1-windows-x64.zip`. Linux: `Talos-v0.129.1-linux-x64.tar.gz`. macOS: `Talos-v0.129.1-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.129.0

The player screen file is smaller too: its standalone widgets now live in a part file.

### Improvements

- **Player screen split.** After the Downloads split, `player_screen.dart` (2,087 lines) was the next largest. The four standalone widgets at its end (audio view, artwork, error pane, and the full controls widget with its state, about 735 lines) now live in `part 'player_widgets.dart'`, keeping every member private to the same library. The screen file is down to about 1,350 lines with no behavior change.
- **243 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.129.0-windows-x64.zip`. Linux: `Talos-v0.129.0-linux-x64.tar.gz`. macOS: `Talos-v0.129.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.128.0

The largest screen file is smaller now, and the dense Downloads card is covered by a 2.0 text-scale test.

### Improvements

- **Downloads screen split.** The 2,400-line `downloads_screen.dart` mixed the screen state with five card widgets. The cards (task card, history card, grid card, and their leading builders) now live in a `part` file, which keeps every member private to the same library while making the screen file about 40 percent shorter. No behavior changed; the analyzer and the full suite confirm it.
- **Dense card text-scale test.** A new widget test opens Downloads at 2.0 text scale with a queued task (title, status pill, actions, progress row) and asserts it renders without overflow or exceptions, guarding the densest layout against future regressions.
- **243 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.128.0-windows-x64.zip`. Linux: `Talos-v0.128.0-linux-x64.tar.gz`. macOS: `Talos-v0.128.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.127.0

Probing now uses your cookies and headers, imported queues cannot smuggle an escaping output name, and a scheduled workflow keeps the yt-dlp pin current through reviewed PRs.

### New features

- **Scheduled yt-dlp pin update.** A weekly workflow (also runnable by hand) reads the latest yt-dlp release, rewrites the desktop pin (version plus per-asset SHA-256) and the Chaquopy pin together with `tool/update_ytdlp_pin.py`, and opens a pull request. CI on that PR stays the gate, so the engine stays fresh without giving up the verified pin.

### Improvements

- **Probe uses your transport settings.** Fetching, bulk fetching, probing from the link stack, and Download again now pass cookies, user agent, custom headers, proxy, and the IPv4 preference to the probe, exactly like the download would. Login-gated sites can finally be inspected. On Android the values go through the Kotlin bridge into the yt-dlp Python API (`cookiefile`, `user_agent`, `http_headers`, `source_address`).
- **Imported queue output names are validated.** A backup can no longer plant a queue item whose custom output filename is absolute or contains `..`, which would write outside the chosen folder. The rest of the item still restores; only the unsafe name is dropped.
- **Debug logging for silent failures.** Single-instance setup/forwarding errors and update-check failures print their reason in debug builds instead of vanishing into an empty catch.
- **242 Dart tests and 15 Python tests passing**, analyzer clean and zero em/en dashes, including probe transport args and output-name sanitizing.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.127.0-windows-x64.zip`. Linux: `Talos-v0.127.0-linux-x64.tar.gz`. macOS: `Talos-v0.127.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.126.0

Five verified audit findings are fixed: Android playlist downloads no longer lose finished items, desktop warm start actually works, and the backup command filter can no longer be bypassed.

### Bug fixes

- **Android playlists keep finished items.** One failed entry made yt-dlp exit with code 1, and the engine then deleted every item that had already finished. Finished files are now kept, only incomplete stream pairs are removed, and the task log says some playlist items failed.
- **Command templates with `--flag={url}`.** A token such as `--referer={url}` inserted the end-of-options marker, so every later flag was read as a URL. The marker is now added only when the URL itself starts a token (fixed in both the Dart builder and the Python engine).
- **Desktop launch links and single instance.** The launch link was read from `Platform.executableArguments`, which is empty in a Flutter app, so warm-start forwarding never ran. It now reads `main(args)`, runs before the queue is restored, sends a plain focus request when there is no link, and waits for an acknowledgement, so a stale port can no longer swallow a launch. Message bytes are decoded once, so non-ASCII links survive.
- **Embedded captions on Android.** The engine called a media information method that does not exist on FFmpegKit, so no embedded subtitle track was ever listed. It now uses FFprobeKit and reads language and title from stream tags. Still needs a real-device check with an MKV file.

### Security

- **Risky command detection.** The backup filter matched four flag names as substrings. yt-dlp accepts abbreviated options and has other code-running flags (`--use-postprocessor Exec:`, `--netrc-cmd`, `--downloader`, `--alias`, and more). Arguments are now tokenized and matched by option name as a prefix, and harmless values that merely mention a flag are no longer flagged.

### Improvements

- **239 Dart tests and 10 Python tests passing**, analyzer clean and zero em/en dashes. New regression tests cover the marker guard, risky-flag forms, the stale-endpoint acknowledgement, and playlist file keeping.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.126.0-windows-x64.zip`. Linux: `Talos-v0.126.0-linux-x64.tar.gz`. macOS: `Talos-v0.126.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.125.0

The 7-day activity bars in Insights now grow in with a small stagger the first time you open the tab.

### Improvements

- **Activity bars enter once.** The bars used to appear at full height. They now rise from the baseline with a 40 ms per-bar stagger and the emphasized curve, then stay static. Because the Insights list is lazy and the tab stays mounted, a once-per-screen flag stops the entrance from replaying every time the card is scrolled back into view; later data changes still animate through the existing container.
- **Reduced motion respected.** With animation disabled the bars render at their final height immediately.
- **234 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.125.0-windows-x64.zip`. Linux: `Talos-v0.125.0-linux-x64.tar.gz`. macOS: `Talos-v0.125.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.124.0

Double-tap seeking now shows what it did: a short badge with the skip icon fades in over the video and disappears on its own.

### Improvements

- **Visible seek feedback.** Double-tapping the left or right third of the video skipped 10 seconds with no on-screen confirmation. A circular badge with the replay-10 or forward-10 icon now fades and scales in, stays briefly, and fades out, so the gesture reads even when the position change is subtle. Rapid taps restart the badge instead of cutting it short, and it is keyed by direction, so tapping the other side swaps it cleanly.
- **Reduced motion respected.** The badge transition collapses to an instant show and hide when animation is disabled.
- **234 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.124.0-windows-x64.zip`. Linux: `Talos-v0.124.0-linux-x64.tar.gz`. macOS: `Talos-v0.124.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.123.0

Player overlays move with intent: the controls rise into place and the up-next countdown card slides in instead of popping.

### Improvements

- **Controls rise on show.** The transport controls now slide up a few pixels while fading in, so they feel attached to the bottom edge instead of appearing in place. Hiding reverses it. Fade and slide share the emphasized curve already used by tab transitions, and reduced motion collapses both to an instant change.
- **Up-next card animates.** The countdown card that offers the next queue item used to pop in and out. It now fades and slides up on entry, slides away on dismissal, and is keyed by the entry, so when the queue moves on the old card leaves before the new one arrives.
- **234 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.123.0-windows-x64.zip`. Linux: `Talos-v0.123.0-linux-x64.tar.gz`. macOS: `Talos-v0.123.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.122.0

The download list moves more smoothly: status pills cross-fade their icon and tint, and progress bars glide between ticks.

### Improvements

- **Animated status pill.** When a task changes state (queued to running, running to failed, and so on) the pill's icon cross-fades and scales into place and its tint eases to the new status color, instead of snapping. The final state is always set directly; the animation only softens the change, so a rapid double change never leaves a stale label.
- **Gliding progress bar.** Progress arrives in roughly ten ticks per second, so the bar used to step. It now eases linearly to each new value, which reads as continuous movement. Screen readers still hear the exact target percent, not an in-between value.
- **Reduced motion respected.** Both transitions collapse to an instant swap when the in-app switch or the system setting disables animation.
- **234 tests passing**, analyzer clean and zero em/en dashes, including a widget test that swaps the pill icon and checks the zero-duration path under reduced motion.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.122.0-windows-x64.zip`. Linux: `Talos-v0.122.0-linux-x64.tar.gz`. macOS: `Talos-v0.122.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.121.0

CI actions are pinned to exact commits, and the Android engine's Python helpers now have their own tests.

### Improvements

- **Every CI action pinned to a commit SHA.** checkout v5, upload-artifact v7, download-artifact v7, setup-python v6, and subosito/flutter-action v2 now reference immutable commits (the version stays as a comment), so a moved or compromised tag cannot change what CI runs. The SHAs were resolved from the GitHub API before pinning.
- **Python engine unit tests.** The Android engine is Python, and its pure helpers run on desktop Python too. Six new tests cover non-finite float sanitizing (Dart's JSON parser rejects NaN and infinity), the task event buffer lifecycle (init, drain, cancel before init, cleanup), and merge output de-duplication. They run in CI's verify job with no emulator.
- **233 Dart tests and 6 Python tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.121.0-windows-x64.zip`. Linux: `Talos-v0.121.0-linux-x64.tar.gz`. macOS: `Talos-v0.121.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.120.0

The 4,000-line test file is split by purpose, and CI now measures Dart test coverage.

### Improvements

- **Tests split by purpose.** `test/app_test.dart` had grown to over 4,000 lines mixing widget flows and pure logic. It is now three files: `test/support/talos_test_support.dart` (shared fakes, helper builders, and the per-test setup), `test/app_test.dart` (27 widget flows, 780 lines), and `test/unit_test.dart` (133 pure logic tests). No test was changed, added, or lost: the suite still reports the same 233 passing tests.
- **Coverage measured in CI.** The verify job runs `flutter test --coverage`, prints a line-coverage summary, and uploads `coverage/lcov.info` as the `talos-coverage` artifact, so coverage can be tracked release over release instead of guessed.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.120.0-windows-x64.zip`. Linux: `Talos-v0.120.0-linux-x64.tar.gz`. macOS: `Talos-v0.120.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.119.0

The engine version is now pinned and hash-verified, backups cannot quietly plant code-running commands, and saved cookies can be deleted.

### New features

- **Delete saved cookies.** The cookies row in Settings gains a delete button when a file is set. It asks first and names the exact path, then removes the file and clears the setting.

### Improvements

- **Pinned engine with built-in hashes.** Desktop used to follow the rolling yt-dlp "latest" release and trust a checksum file from the same source. It now installs exactly the version Android already bundles (2026.11.23) and verifies it against SHA-256 hashes compiled into the app. Updates arrive with Talos releases; the Settings action repairs a damaged install. The nightly channel and the weekly auto-update toggle are gone with the rolling policy.
- **Backups cannot plant code-running commands.** The import review now lists every custom command template whose arguments contain `--exec`, `--exec-before-download`, `--config-locations`, or `--plugin-dirs`. Those templates are skipped unless you tick "Restore them anyway", and the confirmation says how many were skipped.
- **Proxy credential warning.** Exporting a backup or settings-only JSON warns, before you copy or share it, when your proxy contains credentials, since they travel in plain text.
- **FFmpeg license documented.** The Windows managed FFmpeg from gyan.dev is the GPLv3 essentials build, run as a separate process and never linked into Talos. The README says so and offers installing your own FFmpeg for another license.
- **233 tests passing**, analyzer clean and zero em/en dashes, including risky-template detection and a restore test proving risky templates are skipped by default and restored when allowed.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.119.0-windows-x64.zip`. Linux: `Talos-v0.119.0-linux-x64.tar.gz`. macOS: `Talos-v0.119.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.118.0

Hardening from the v0.117.0 audit, plus honest iOS documentation.

### Improvements

- **Single-instance endpoint file is atomic and private.** The file that carries the loopback port and secret token is now written through the same atomic, owner-restricted writer used for settings and cookies, and token comparison is constant-time instead of short-circuiting on the first mismatch.
- **Managed binary downloads are size-capped.** yt-dlp and FFmpeg downloads abort at 512 MB, both from an announced content length and mid-stream, so a hostile or broken response cannot fill the disk.
- **Imported files no longer collide.** Copies brought in from the system picker get a unique name per import, and leftovers older than a week are cleaned at startup.
- **CI secrets reach scripts through env.** Keystore values are no longer interpolated into shell text.
- **macOS release entitlement.** The release build now declares network.server like the debug profile, so warm-start forwarding is not silently blocked by the sandbox.
- **iOS is documented honestly.** The platform badge no longer lists iOS, and the About line, README.id.md, and AGENTS.md say that iOS builds but has no download engine yet.
- **232 tests passing**, analyzer clean and zero em/en dashes, including tests for constant-time comparison and the size guard.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.118.0-windows-x64.zip`. Linux: `Talos-v0.118.0-linux-x64.tar.gz`. macOS: `Talos-v0.118.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.117.0

Home search now matches more and tells you when nothing matched.

### Improvements

- **Search matches like the Finished tab.** The unified Home search now checks a history entry's title, URL, and uploader (it only checked the title before), so searching a site name or channel finds the right downloads. Saved links still match by text or tag.
- **No-results state.** A search with no matches used to show a bare "Search results" heading. It now shows a muted no-results row instead, so an empty search reads as empty rather than broken.
- **230 tests passing**, analyzer clean and zero em/en dashes, including a widget test that types a non-matching query and expects the no-results state.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.117.0-windows-x64.zip`. Linux: `Talos-v0.117.0-linux-x64.tar.gz`. macOS: `Talos-v0.117.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.116.0

Insights now tells you whether this week is busier than the last, and the last CI action moves off a deprecated runtime.

### New features

- **Week-over-week activity.** Under the 7-day bars, Insights compares the last seven days with the seven before them: a trending-up line with the difference when you downloaded more, trending-down when fewer, and a flat line when it is the same. It stays hidden while both weeks are empty, and a short history clamps instead of failing.

### Improvements

- **upload-artifact v7.** The last CI step still flagged for a deprecated Node 20 runtime. v6 only moved the runtime to Node 24, and v7 adds an opt-in direct-upload mode (archive: false) that this pipeline does not use, plus an ESM migration the release notes call transparent to callers. download-artifact stays on v7, permissions are unchanged.
- **229 tests passing**, analyzer clean and zero em/en dashes, including unit tests for the week windows (full 30-day series, short series, empty).

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.116.0-windows-x64.zip`. Linux: `Talos-v0.116.0-linux-x64.tar.gz`. macOS: `Talos-v0.116.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.115.0

The player seek bar now shows how much of the file is buffered ahead of the playhead.

### New features

- **Buffered indicator.** The seek bar gains a lighter secondary track showing the buffered portion, computed from the furthest buffered range the player reports. For local finished files this usually covers the whole file, which renders as a full lighter track behind the playhead. Unknown durations and empty buffer reports safely show no buffered portion.

### Improvements

- **228 tests passing**, analyzer clean and zero em/en dashes, including unit tests for the buffered fraction (empty ranges, unknown duration, furthest end, clamping past the end).

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.115.0-windows-x64.zip`. Linux: `Talos-v0.115.0-linux-x64.tar.gz`. macOS: `Talos-v0.115.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.114.0

Bottom sheets join the shared radius scale, a dead design token is removed, and the last CI action moves to a supported runtime.

### Improvements

- **Sheet radius from tokens.** Bottom sheets were the one surface still using the platform default corner radius (28). They now use the shared sheet token (top corners at 20, matching dialogs), so sheets, dialogs, and cards follow one radius scale.
- **Dead elevation token removed.** The hand-rolled shadow scale had no callers: surfaces are flat (outlined cards, tonal containers) and Material elevation handles the little shadow there is. Removing it keeps the token file to values the app actually uses.
- **download-artifact v7.** The release job was the last step still flagged for a deprecated Node 20 runtime. v7 was checked against its release notes first: it only defaults to Node 24 (v6 still defaulted to Node 20, and v8 changes download behavior for direct uploads, which this pipeline does not use). Uploads stay on v5 and permissions are unchanged.
- **225 tests passing**, analyzer clean and zero em/en dashes, including a theme test that pins sheet and dialog radii to the tokens.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.114.0-windows-x64.zip`. Linux: `Talos-v0.114.0-linux-x64.tar.gz`. macOS: `Talos-v0.114.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.113.0

Smoother lists and motion that respects your settings everywhere: entrances play once per item, the player fade honors reduce-motion, and the intro follows the in-app switch.

### Improvements

- **List entrances play once.** Finished downloads (list and grid) reused the entrance animation every time an item scrolled back into view, because lazy lists recycle their children. They now use the same first-appearance guard as the task list: fade and rise on first display only, then render instantly. Home recent cards gain the same entrance, so all three lists settle in consistently.
- **Player controls respect reduce-motion.** The controls fade ignored the setting and always animated over 150 ms. It now drops to zero duration when motion is off and uses the emphasized curve otherwise, matching tab transitions.
- **Intro follows the in-app switch.** The intro read only the system animation flag. It now checks the in-app reduce-motion override first (negated correctly: the override is an enabled flag), so the switch the user set in Settings is honored from the very first frame.
- **Skeleton pulse stops cleanly.** Turning motion off while a skeleton pulses left the ticker running behind a static box. The controller now stops (deferred past the build phase, where mutating it would be unsafe).
- **224 tests passing**, analyzer clean and zero em/en dashes, including widget tests for the stagger instant-render path and the intro override fast path.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.113.0-windows-x64.zip`. Linux: `Talos-v0.113.0-linux-x64.tar.gz`. macOS: `Talos-v0.113.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.112.0

CI actions move off deprecated Node 20 runtimes, and the engine-setup bar announces its percent to screen readers.

### Improvements

- **Actions on Node 24.** checkout v4 to v5, upload-artifact and download-artifact v4 to v5, and setup-python v5 to v6. Each major was checked against its release notes first: all four only move the runtime to Node 24 for our usage, and the one documented download-artifact breaking change affects single-artifact downloads by ID, which the release job does not use (it downloads all artifacts by path). Permissions stay least-privilege: the main workflow remains read-only, and only the tag-gated release job can write.
- **Engine-setup progress semantics.** The Home engine banner progress bar now exposes its percent value while the download phase runs, matching task cards, the storage gauge, and the share bars.
- **221 tests passing**, analyzer clean and zero em/en dashes. An IconButton-wide audit also confirmed every icon button in the screens carries a tooltip.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.112.0-windows-x64.zip`. Linux: `Talos-v0.112.0-linux-x64.tar.gz`. macOS: `Talos-v0.112.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.111.0

Backup import now shows a review step: export date, section counts, and a settings-only warning appear before anything is replaced.

### New features

- **Review before restore.** Pasting a backup used to replace data on the first confirm. Import is now two steps: paste, then a review dialog with the export date and per-section counts (history, saved links, presets, commands, queue), or an explicit settings-only notice when the payload carries no data sections. Cancelling the review leaves everything untouched.

### Improvements

- **Invalid pastes fail early.** The same review step parses the header first, so malformed JSON, a wrong format tag, or a backup from a newer Talos version shows the invalid-backup message before any restore attempt.
- **221 tests passing**, analyzer clean and zero em/en dashes, including unit tests for the payload preview parser and a widget test that walks the full paste, preview, and cancel flow.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.111.0-windows-x64.zip`. Linux: `Talos-v0.111.0-linux-x64.tar.gz`. macOS: `Talos-v0.111.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.110.0

Engine failures now read the same everywhere: task cards explain common errors in your language instead of showing raw engine text.

### Improvements

- **Task cards speak plain language.** Failed tasks previously showed the raw engine message (in English) for most failures; only three stable codes were localized. The shared error patterns now also run for task cards, and the tap-to-copy error text stays the full raw message only when no pattern matches.
- **New explained failures.** HTTP 429 rate limits, unsupported links, missing formats, network and DNS failures, HTTP 410 gone links, removed videos, and watchdog stalls each get a short localized explanation with the next step. Probe and fetch snackbars use the same mapper, so wording is identical in both places.
- **Share bars announce percent.** The Insights video/audio share bars expose their percent as a semantics value, completing progress-bar coverage.
- **219 tests passing**, analyzer clean and zero em/en dashes, including mapping tests for every new pattern and a widget test that a failed card still renders unrecognized errors unchanged. A settings-field audit also confirmed backup JSON covers all 72 settings fields in both directions.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.110.0-windows-x64.zip`. Linux: `Talos-v0.110.0-linux-x64.tar.gz`. macOS: `Talos-v0.110.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.109.0

The activity heatmap speaks in sentences, Diagnostics copies as a support-ready summary, and the storage gauge announces its percent.

### New features

- **Copy diagnostics summary.** Diagnostics gains a Copy summary button that puts app version and build, engine status and version, FFmpeg path, finished count, queue counts, and the pause/Wi-Fi toggles on the clipboard as localized `Label: value` lines, ready to paste into a support report.
- **Heatmap in sentences.** The 30-day activity heatmap now announces a full sentence to screen readers (total downloads, active days, and the busiest day with its date) instead of a bare list of daily numbers. An all-zero month announces that no downloads happened.

### Improvements

- **Storage gauge percent.** The storage gauge bar exposes its used percent as a semantics value, matching the task progress bars.
- **217 tests passing**, analyzer clean and zero em/en dashes, including unit tests for the activity summary and the exact diagnostics summary text.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.109.0-windows-x64.zip`. Linux: `Talos-v0.109.0-linux-x64.tar.gz`. macOS: `Talos-v0.109.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.108.0

Consistent haptic feedback on primary actions, a session summary in Diagnostics, and screen-reader progress values on task cards.

### New features

- **Haptics on primary actions.** Fetch, quick download, batch queue, and Configure enqueue give a light tap; successful queueing confirms with another tap. Task actions (pause, resume, remove, reorder, run next) tap lightly, while cancel and retry keep the stronger impact. Player play/pause, seek, and next/previous tap as well. All of it follows the existing Haptic feedback setting through one context-aware helper, and a missing scope (bare previews and tests) simply stays silent.
- **Session summary in Diagnostics.** The diagnostics screen now opens with the app version, the finished-download count, and running/queued/paused counts, so a support report starts from facts already on screen.

### Improvements

- **Screen-reader progress.** Task progress bars announce their status label and percent value instead of relying on nearby text alone.
- **215 tests passing**, analyzer clean and zero em/en dashes, including a widget test for the Diagnostics session summary.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.108.0-windows-x64.zip`. Linux: `Talos-v0.108.0-linux-x64.tar.gz`. macOS: `Talos-v0.108.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.107.0

Embedded subtitle tracks join sidecars in the caption menu: the player now lists streams inside the media file and extracts the chosen one on demand.

### New features

- **Embedded tracks listed.** When a finished file is opened, the engine probes its subtitle streams (ffprobe on desktop, FFmpegKit MediaInformation on Android) and the CC menu gains an embedded section next to sidecar tracks.
- **Extract on pick.** Choosing an embedded track extracts just that stream to a cache sidecar and reloads playback at the same position, so the existing overlay, language default, and per-file memory all apply unchanged. Local paths only; content URIs skip probing.

### Improvements

- **214 tests passing**, analyzer clean and zero em/en dashes, including pure-parser tests for both ffprobe JSON and the Android track list.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.107.0-windows-x64.zip`. Linux: `Talos-v0.107.0-linux-x64.tar.gz`. macOS: `Talos-v0.107.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.106.0

Release pipeline fix and documentation guard: the automated release job no longer sweeps up stray repo files, and the READMEs are locked in parity by a test.

### Improvements

- **Release job fix.** The first automated run uploaded four correct assets but also swept an extra file (`app-icon.svg`) because its packaging glob matched the repo's own `assets/` folder, then failed on a directory entry. Packaging now uses a dedicated `release-assets/` folder and uploads regular files only. The stray asset was removed from the v0.105.0 release, which now carries exactly the four intended assets.
- **README cleanup.** Eleven literal `\n` artifacts left by earlier table patches are now real table rows in both READMEs.
- **Parity guard test.** A new test fails if the English and Indonesian READMEs drift in heading or feature-row counts, if a literal escape reappears, or if the asset filenames stop matching the current version.
- **212 tests passing**, analyzer clean and zero em/en dashes. No app behavior changes in this wave.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.106.0-windows-x64.zip`. Linux: `Talos-v0.106.0-linux-x64.tar.gz`. macOS: `Talos-v0.106.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.105.0

Release automation: pushing a version tag now assembles and publishes the GitHub Release from CI, including the macOS build for the first time.

### New features

- **Automated releases.** Tagging `vX.Y.Z` runs a dedicated release job that packages the signed APK, the Windows zip, the Linux tar (executable bits preserved on the Ubuntu runner), and the macOS zip, then creates the release and uploads all four assets with retries. The verify/build workflow stays read-only; only this job can write.
- **macOS asset.** `Talos-v0.105.0-macos.zip` is now published. It is unsigned by design: macOS Gatekeeper will ask you to allow it on first launch. No signing or notarization is claimed.

### Improvements

- **211 tests passing**, analyzer clean and zero em/en dashes. No app behavior changes in this wave.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.105.0-windows-x64.zip`. Linux: `Talos-v0.105.0-linux-x64.tar.gz`. macOS: `Talos-v0.105.0-macos.zip` (unsigned; allow it in Gatekeeper on first launch). Requires Android 7.0 (API 24), Windows 10, macOS 10.15, or a recent GTK3 Linux build.

## v0.104.0

Caption track picker: multiple subtitle sidecars per file, remembered per entry, defaulting to your global subtitle language.

### New features

- **Track discovery.** Sidecars next to the media file are now collected (plain stem plus stem.lang variants for .srt and .vtt), sorted with the unlabeled track first.
- **Track menu.** With more than one track, the CC button becomes a menu listing each track by language (or file name), with a check on the active one. One track keeps the simple toggle.
- **Remembered choice.** The track you pick is remembered for that finished file during the session. A new file defaults to your global subtitle language when a matching track exists, otherwise to the plain track.
- **Honest limits.** Local paths only (content URIs have no readable sibling directory), and embedded subtitle streams still cannot be selected because the platform player exposes no track API.

### Improvements

- **210 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.104.0-windows-x64.zip`. Linux: `Talos-v0.104.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.103.0

Warm-start deep links on desktop: launching Talos again with a link forwards it to the running window instead of opening a second one.

### New features

- **Single-instance link forwarding.** The first desktop launch binds a loopback-only server with a random token published to a small endpoint file. A second launch with a link argument forwards the link to the running instance (token-checked, malformed or foreign messages ignored), focuses its window, and exits. Stale endpoint files and dead endpoints degrade safely to a fresh primary instance.
- **Warm links reach Home.** Forwarded links arrive through the same validated path as Android intents and cold-start arguments, filling the Home field for the user to fetch explicitly. Nothing auto-downloads.

### Improvements

- **208 tests passing**, analyzer clean and zero em/en dashes, including a real-socket forwarding test with a forged-token rejection check.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.103.0-windows-x64.zip`. Linux: `Talos-v0.103.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.102.0

File picking, subtitle language choices, and per-type default folders.

### New features

- **Cookies file picker (Android).** The cookies row in Settings gains a folder button: pick your cookies.txt with the system document picker and Talos copies it into app storage (engines cannot read content URIs), then saves the local path.
- **Subtitle language picker.** The probe now carries the subtitle languages the source actually offers. When embedding is on and the list is non-empty, Configure shows a dropdown of those languages (defaulting to your global setting when present) instead of always using the global guess.
- **Per-type folders documented and locked by test.** Separate default folders for video and audio already applied in the request builders; a new test pins their independence and the settings round trip.

### Improvements

- **205 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.102.0-windows-x64.zip`. Linux: `Talos-v0.102.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.101.0

Media session controls on Android: lock-screen and notification transport for the built-in player, driven by a framework MediaSession with no new dependency.

### New features

- **Lock-screen controls.** While the player is open on Android, the system media session publishes title, position, duration, and play state to the lock screen, notification shade, and headset buttons. Play, pause, next, previous, and seek from outside the app all drive the same player, including the queue and A-B repeat rules.
- **Media notification.** A compact media notification with previous, play/pause, and next actions mirrors the session while the player is open and is removed when it closes. Progress pushes are throttled (on transitions and every 5 seconds).

### Improvements

- **203 tests passing**, analyzer clean and zero em/en dashes.
- **Honest status.** The session code compiles in CI (including the Android job), but lock-screen behavior still needs a real-device check before it is called fully verified.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.101.0-windows-x64.zip`. Linux: `Talos-v0.101.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.100.0

Player and Configure polish: closed-caption overlay from subtitle sidecars, horizontal scrub gestures, and per-site preset auto-apply. Plus a timing-hardened quiet-hours test that flaked under full-suite load.

### New features

- **Closed captions.** A same-stem .srt or .vtt sidecar next to the media file now loads as the caption track. The CC button appears only when captions are actually playing, and the current line renders as an overlay. (video_player decodes captions only from an explicit caption file, never from the media stream itself, which is why the sidecar is the source.)
- **Horizontal scrub.** Dragging horizontally on the video scrubs with a live time preview and seeks on release; cancelling the drag leaves the position untouched.
- **Preset auto-apply by site.** Presets can carry an optional site pattern (for example youtube.com, subdomains included). Configuring a link from a matching site applies that preset automatically and selects it in the preset dropdown.

### Improvements

- **202 tests passing**, analyzer clean and zero em/en dashes. The quiet-hours gate test now polls for its stage instead of relying on one fixed delay.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.100.0-windows-x64.zip`. Linux: `Talos-v0.100.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.99.0

Perfection pass for Android and library details: themed launcher icons, a top-sites breakdown, settings-only export, saved-link reordering that survives restarts, and an explicit PiP button.

### New features

- **Themed icons (Android 13+).** The adaptive launcher icon now has a monochrome layer: a white silhouette generated from the Talos mark alpha channel, so the system tints it with your wallpaper palette.
- **Top sites.** Insights lists your most-downloaded sites by total size with counts, next to collections and folders.
- **Settings-only export.** Settings > Backup now offers exporting just your settings as portable JSON (same restore path as a full backup), without history or links.
- **Saved link reorder.** Saved links can be moved up or down from their menu. The move swaps dates along with positions and new links get strictly increasing timestamps, so the order now survives app restarts instead of being re-sorted away.
- **PiP button.** The player gains an explicit picture-in-picture button on Android, in addition to entering PiP when Home is pressed.

### Improvements

- **198 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.99.0-windows-x64.zip`. Linux: `Talos-v0.99.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.98.0

Perfection pass continued: Settings section search, tappable task cards with a detail dialog, desktop launch-argument links, and speed checkmarks.

### New features

- **Settings search.** A search field above the quick-jump chips filters them by section name, and the chip row now includes Downloads, Format, and About alongside Engine, Network, Appearance, and Backup.
- **Task detail dialog.** Tapping a task card opens a summary (status, percent, speed, ETA, output path, error) with the same Log, Pause/Resume, and Retry actions as the card menu.
- **Desktop launch links.** Launching the desktop binary with a link argument (`talos https://...` or a `talos://download?url=...` URL, as the Linux desktop entry hands over) fills the Home field on cold start.
- **Speed checkmarks.** The player speed menu now marks the active speed.

### Improvements

- **195 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.98.0-windows-x64.zip`. Linux: `Talos-v0.98.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.97.0

Parallel downloads (opt-in, desktop), a sticky Configure download bar, and a See all shortcut on Home recent items.

### New features

- **Parallel downloads.** Desktop can now run 2 or 3 downloads at once (Settings > Parallel downloads, default 1). The pump was refactored from a single shared session to per-task sessions, stall watchdogs, and reset signals, so cancel, pause, and retry stay per-task under parallelism. Android intentionally stays sequential because its embedded engine serializes downloads internally.
- **Sticky Configure bar.** The Download button now lives in a bottom bar with a live summary (mode and quality or audio format), always visible while scrolling the options.
- **See all on Home.** The recent downloads header gains a See all button that jumps to the Downloads tab.

### Improvements

- **193 tests passing**, analyzer clean and zero em/en dashes. A concurrency test proves two tasks run at once and cancelling one leaves the other running.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.97.0-windows-x64.zip`. Linux: `Talos-v0.97.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.96.0

Documentation audit: README and README.id.md brought up to date with v0.81 to v0.95, plus SECURITY.md and BRAND.md corrections. No app behavior changes.

### Improvements

- **Stale claims fixed.** Android finished files go to public Downloads/Talos by default (not private storage), Android bundles FFmpegKit for merging (not single-file only), the language can be switched in-app, and the APK size is about 69 MB.
- **Missing features documented.** Built-in player and its queue, gestures, sleep timer, A-B repeat, fullscreen and PiP; per-task pause, queue priorities, and bulk URL import; collections, grid view, period filter, heatmap, streak, storage gauge, missing-files check, and auto-delete; deep links, the home-screen widget, tray with minimize-to-tray, drag-and-drop, the Linux desktop entry; link stack, batch progress sheet, quick download, command palette, crash log viewer, auto-backup, and undo removals.
- **Data sources completed.** Update checks (GitHub Releases API) and managed engine downloads (yt-dlp releases, gyan.dev FFmpeg checksum) are now listed.
- **Project structure refreshed** for the current screens, widgets, and packaging folder.
- **SECURITY.md** now lists the actually supported version line (0.96.x) instead of 0.1.x.
- **BRAND.md** minimum size now agrees internally (24 px in both places).
- **192 tests passing**, analyzer clean and zero em/en dashes. English and Indonesian READMEs verified in parity (same headings and feature rows).

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.96.0-windows-x64.zip`. Linux: `Talos-v0.96.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.95.0

Perfection pass: a Ctrl/Cmd+K command palette, player fullscreen, and swipe-to-remove on Home recent items.

### New features

- **Command palette.** Ctrl+K (or Cmd+K on macOS) opens a searchable action list: jump to any tab, open Diagnostics, pause or resume the queue, or retry every failed and cancelled task. Typing filters the list; Enter runs the highlighted command.
- **Player fullscreen.** A fullscreen button in the player controls locks landscape with immersive bars on mobile and restores everything on exit or dispose.
- **Swipe recent items away.** Home recent downloads can be swiped left to remove their history row, with the usual Undo. The file stays on disk.

### Improvements

- **192 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.95.0-windows-x64.zip`. Linux: `Talos-v0.95.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.94.0

Accessibility follow-up: section headings for screen readers, an accent-tinted focus ring, and 2.0 text-scale tests for Configure and the player.

### Improvements

- **Heading semantics.** Section labels now announce as headings, so screen-reader users can jump between sections instead of reading every row.
- **Focus ring.** Keyboard focus on desktop now uses the accent-tinted focus token instead of the platform default.
- **Audit tests extended.** Configure and the player error screen are pumped at 2.0 text scale with zero exceptions, joining the shell and grid coverage. No overflow was found in either screen.
- **190 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.94.0-windows-x64.zip`. Linux: `Talos-v0.94.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.93.0

Library and insights: a 30-day activity heatmap, a storage gauge, per-collection sizes, and bulk collection assignment.

### New features

- **30-day heatmap.** Insights activity now includes a month grid where each square is a day, shaded by how busy it was, with its date and count on long-press.
- **Storage gauge.** When the platform reports free space (Android), Insights shows how much of the device your library occupies beside the free amount.
- **Collections breakdown.** Insights lists each collection with its item count and total size, largest first.
- **Bulk collection.** Finished selection mode gains an Add to collection action that assigns one collection to every selected item in a single write, reusing the same picker dialog as single edits.

### Improvements

- **187 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.93.0-windows-x64.zip`. Linux: `Talos-v0.93.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.92.0

Motion and player polish: tabular numbers, an up-next countdown card, a play-queue sheet, a badge pop, and remembered playback speed.

### New features

- **Up-next countdown.** When a track finishes and the queue has a next item, a card offers it with a 5-second countdown. Skip now, dismiss to stay, or let it expire into the switch. A-B repeat still wins over completion.
- **Play queue sheet.** The queue-music button in the player opens the full queue with the current item marked; tapping any row jumps there.

### Improvements

- **Tabular numbers.** Small text styles and player time labels now use tabular figures, so percentages, speeds, ETAs, and timestamps stop jittering sideways every tick.
- **Badge pop.** The Downloads badge briefly scales whenever the active count changes (skipped under reduced motion).
- **Speed remembered.** Playback speed is reapplied automatically when the track changes.
- **184 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.92.0-windows-x64.zip`. Linux: `Talos-v0.92.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.91.0

App flow: a live batch progress sheet, quick download by long-press, a queue badge, smart clipboard suggestions, and real thumbnails in recent items.

### New features

- **Batch progress sheet.** Fetch All now shows one row per link with a live status (waiting, probing, queued, failed) instead of a silent spinner and a final count. The sheet cannot be dismissed mid-run and closes when the batch finishes.
- **Quick download.** Long-press the Fetch button to probe and queue instantly with your default video settings, skipping Configure. A hint line under the button advertises it when links are present.
- **View action.** The queued confirmation snackbar (including from Configure) offers View, which jumps straight to the Downloads tab.
- **Queue badge.** The Downloads tab icon carries a live count of active work (running, queued, paused), capped at 99+, on both the navigation bar and the wide-layout rail.
- **Smart clipboard suggestion.** Links found in the clipboard at launch now appear as a dismissible suggestion chip ("N link(s) in your clipboard - tap to use") instead of silently filling the field.
- **Real thumbnails in recent items.** Home recent downloads show their artwork via the shared HistoryThumbnail widget, keeping the hero flight into the player.

### Improvements

- **182 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.91.0-windows-x64.zip`. Linux: `Talos-v0.91.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.90.0

Bugfix wave from a full audit: twelve confirmed defects fixed, each with a regression test.

### Bug fixes

- **Hero tag collision.** Home and Downloads showed the same entry with the same hero tag inside one IndexedStack, which can throw "multiple heroes share the same tag" when opening the player. Tags are now source-aware.
- **Cancel did nothing for paused tasks.** The Cancel button was shown but the manager ignored paused tasks. Cancel now works, and paused tasks no longer offer Retry (which silently restarted them).
- **Broken player item wedged the queue.** A file that fails to open now shows Previous and Next buttons on the error screen instead of stranding the whole queue.
- **Late pause could duplicate a finished file.** Pausing after the engine finished but before saving no longer discards the completed download; resume no longer re-downloads it as Title(1).
- **Stuck volume label.** A cancelled vertical drag now clears the volume overlay.
- **1970 dates.** Undated history rows no longer render as 01.01.1970.
- **Stale ETA estimates.** The remaining-time estimate now counts only the running task, and resume/retry clear stale ETAs.
- **Wrong chip deleted.** Stack chips delete by value instead of captured index, so a changed list cannot remove the wrong link.
- **CSV lost collections.** History CSV export and import now carry the collection column, tolerating old files without it.
- **Timeouts that did not time out.** Desktop probe/version calls escalate from terminate to a hard kill after a grace period.
- **Auto-backup pileup.** Desktop auto-backups keep only the four newest dated files.
- **Replace-import kept paused tasks.** Queue replace now replaces paused tasks along with queued ones.
- **181 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.90.0-windows-x64.zip`. Linux: `Talos-v0.90.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.89.0

Link stack on Home: paste links one by one into a visible stack, then download them all through the queue.

### New features

- **Stack links one by one.** Type or paste a link, tap the add-link button, and it becomes a numbered chip above the field. The field clears for the next link. Pasting several lines stacks every link at once, URLs are extracted from surrounding text, and duplicates are reported instead of stacked twice.
- **Remove or clear.** Delete a single chip, or clear the whole list. The count line always shows how many links are ready.
- **Download all from the stack.** Fetch queues the stacked links (plus anything still in the field) through the normal batch flow: probe each link, then download one by one in queue order. Cancelling the mode dialog keeps the stack intact.
- **Save the stack.** The bookmark button saves every stacked link into Saved links when the stack is not empty.

### Improvements

- **177 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.89.0-windows-x64.zip`. Linux: `Talos-v0.89.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.88.0

Accessibility and UX audit: status colors that pass WCAG AA in dark mode, a 48dp drag target, labeled selection toggles, and regression tests for contrast, 2.0 text scale, and reduce motion.

### Improvements

- **Dark-mode status contrast fixed.** Status colors measured only 3.0 to 4.1 to 1 on dark surfaces. They now have lighter dark-mode variants, and the warning color was darkened slightly for light surfaces. Every palette, accent, and status pairing is recomputed in the test suite so it cannot silently regress.
- **Selection toggles announce their state.** The selection circle is now a labeled toggle button for screen readers, with a full 48dp target.
- **Drag handle grows to 48dp** to match the platform touch-target guidance.
- **Grid favorite stays readable** on any thumbnail thanks to a dark disc behind the icon.
- **Audit tests added.** The shell is pumped through every tab at 2.0 text scale with zero overflow exceptions, and the reduce-motion setting is verified to reach the widget tree.
- **174 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.88.0-windows-x64.zip`. Linux: `Talos-v0.88.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.87.0

Desktop integration: an opt-in tray with minimize-to-tray, drag-and-drop URL import, and a Linux desktop entry.

### New features

- **Minimize to tray (opt-in, off by default).** On desktop, closing the window can hide Talos to a tray icon instead of quitting, so downloads keep running. Click the tray icon to bring the window back. The tray menu opens the app, pauses or resumes the queue, and quits for real.
- **Drag and drop.** Drop a text file with links (or a link) onto the desktop window and Talos queues the discovered URLs with your global settings, like bulk import.
- **Linux desktop entry.** The source tree now ships `packaging/talos.desktop` for manual installs from the tarball.

### Improvements

- **171 tests passing**, analyzer clean and zero em/en dashes.
- **Honest status.** Tray behavior depends on the desktop environment (some Linux setups have no tray at all, in which case Talos simply closes normally). Tray and drag-and-drop are compiled by CI on all desktop platforms but still need a real desktop session check.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.87.0-windows-x64.zip`. Linux: `Talos-v0.87.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.86.0

Advanced Android integration: a home-screen queue widget and picture-in-picture for the player.

### New features

- **Home-screen widget.** Place the Talos widget to see the running download with its progress, the queued count, or a paused state. Tapping it opens the app. Updates are throttled so they never fight the download engine.
- **Picture-in-picture.** While a video is open in the built-in player, pressing Home shrinks it into a floating window that keeps playing. Uses the video aspect ratio, clamped to the system range.

### Improvements

- **171 tests passing**, analyzer clean and zero em/en dashes.
- **Honest status.** The widget and PiP are compiled by CI but still need a real-device check before they are called fully verified. Media-session notification controls and the themed launcher icon are deliberately not in this release: the first needs a media plugin decision, the second needs a monochrome logo asset that does not exist yet.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.86.0-windows-x64.zip`. Linux: `Talos-v0.86.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.85.0

System integration: in-app language, reduce motion, an AMOLED palette, Android deep links and open-with, a crash log viewer, and optional weekly auto-backup.

### New features

- **In-app language.** Pick English or Bahasa Indonesia inside the app, independent of the system language.
- **Reduce motion.** A switch that disables Talos animations even when the system allows them, on top of the existing system setting.
- **AMOLED theme.** Pure black backgrounds in dark mode for OLED screens.
- **Deep links on Android.** Links opened with Talos land in the fetch field, including `talos://download?url=...` links. Talos appears in the system open-with chooser and never replaces your default browser.
- **Crash log viewer.** Diagnostics now shows the recorded crash log with copy and clear actions.
- **Automatic weekly backup.** Optionally save a full backup JSON into your downloads folder once a week.

### Improvements

- **170 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.85.0-windows-x64.zip`. Linux: `Talos-v0.85.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.84.0

Library and insights: collections for finished items, period filters, a grid view, a missing-files integrity check, a download streak, and optional auto-delete of old files.

### New features

- **Collections.** Assign finished items to named collections (for example Music or Workshops) from the item menu, with suggestion chips for existing names. Filter the Finished tab by collection.
- **Period filter.** Show only the last 7 or 30 days on the Finished tab, combined with search, type, and favorites filters.
- **Grid view.** Switch Finished between list and grid. The choice is remembered. Grid cards keep the hero flight into the player.
- **Missing files check.** Insights can scan for finished items whose files are gone from disk and remove just those stale rows.
- **Download streak.** Insights shows how many consecutive days you have downloaded, ending today or yesterday.
- **Auto-delete old files.** Optionally delete files and their rows once they pass 30, 90, or 365 days. Off by default; the setting shows how many files it would delete right now and applies immediately.

### Improvements

- **168 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.84.0-windows-x64.zip`. Linux: `Talos-v0.84.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.83.0

Smart queue: per-task pause and resume, queue priorities, bulk URL import, a remaining-time estimate, and retry budgets by error type.

### New features

- **Pause and resume per task.** Pause a running or queued download without cancelling it. The partial file stays on disk, so resume continues the download instead of starting over. Paused tasks survive an app restart and stay paused until you resume them.
- **Queue priorities.** Move a waiting task up or down, or send it next with **Run next**, from the task menu. The running download is never reshuffled.
- **Import URLs.** Paste a list of links on the Downloads screen (one per line, comments allowed) and Talos probes and queues each one with your global settings. One bad link never blocks the rest.
- **Remaining time.** The active tab shows the engine ETA estimate while a download runs.

### Improvements

- **Retry budgets by error type.** Stable failures (permission denied, disk full, unsupported URLs) no longer burn automatic retries that would fail the same way. Network and timeout failures keep the configured budget.
- **Batch fetch fix.** Batch downloads now carry custom headers too, through the same settings request builder as bulk import.
- **163 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.83.0-windows-x64.zip`. Linux: `Talos-v0.83.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.82.0

Player pro: playback queue with auto-advance, touch gestures, auto-hiding controls, a sleep timer, and A-B repeat.

### New features

- **Playback queue.** Opening a finished item now queues the list you opened it from. Next and previous buttons (and the N and P keys on desktop) move through it, Previous restarts the track when you are more than 3 seconds in, and playback advances on its own when a track ends.
- **Touch gestures.** Double-tap the left or right side of a video to seek 10 seconds, double-tap the center to play or pause, and drag vertically on the right half to change volume, with an on-screen label.
- **Auto-hide controls.** While playing, the controls fade after 3 seconds and the system bars hide (immersive mode). Tap to bring them back. Pausing always shows them again.
- **Sleep timer.** Pause playback after 5 to 60 minutes from the bedtime menu. Switching tracks cancels it.
- **A-B repeat.** Mark a section with the A and B buttons and it loops until you clear it. The loop wins over queue advance, so a repeated section never skips to the next track.

### Improvements

- **Keyboard.** N and P now move through the queue, next to the existing space and arrow keys.
- **Resume kept per track.** Switching tracks saves the outgoing position and restores the incoming one, as before.
- **157 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.82.0-windows-x64.zip`. Linux: `Talos-v0.82.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.81.0

Design foundation and motion: a shared type scale, directional tab transitions, hero flights into the player, skeleton loading, illustrated empty states, and undo for removals.

### New features

- **Undo removals.** Removing a finished entry, a saved link, or a preset now offers Undo for a few seconds. The file itself still stays on disk when only the row is removed.
- **Hero into the player.** Tapping a finished download flies its thumbnail into the player artwork or video area.

### Improvements

- **Design tokens v2.** One type scale (display to label), shared breakpoints, and radius tokens now drive the theme, so screens stop inventing sizes.
- **Tab transitions.** Switching tabs slides a short step in the direction of travel with a fade, and respects reduced motion.
- **Page transitions.** Pushed routes use the Material 3 fade-forwards transition on every platform.
- **Skeleton loading.** While a link is being probed, placeholder cards preview the result shape instead of a bare spinner.
- **Illustrated empty states.** Empty screens now show the icon inside a layered accent badge.
- **List entrances.** Finished entries stagger in softly on first display.
- **152 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.81.0-windows-x64.zip`. Linux: `Talos-v0.81.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.80.0

Project hygiene: fewer Android permissions, a faithful Linux window state, and packaging that keeps executables executable.

### Improvements

- **Fewer permissions.** Talos no longer asks for media read access it does not use; only notifications (Android 13+) and legacy write access (Android 7-9) remain.
- **Linux window state.** Size and maximized state are remembered, and the normal size comes back when unmaximizing.
- **Linux and macOS artifacts.** CI packages the Linux bundle as a tar and the macOS app as a zip, so executable bits and bundle structure survive.
- **Windows CI.** The build step fails on any command, not only the last one.
- **Signing guard.** A missing keystore secret fails early with a clear message.
- **Font licenses.** The SIL OFL texts for Inter and Marcellus now appear on the license page.
- **Resources.** Dead duplicate resources are removed, the round launcher icon is used, and keystores are ignored everywhere.
- **149 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.80.0-windows-x64.zip`. Linux: `Talos-v0.80.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.79.0

Engine and command robustness: cancels are honoured, long commands keep their output, and background state is cleaned up.

### Improvements

- **Cancel waits no longer ignored.** A download cancelled while waiting for the engine lock stops immediately instead of starting.
- **Per-command cancel.** Cancelling a custom command cannot stop a newer one started right after.
- **Long commands.** Custom commands get a 30 minute bound instead of 2, and their output is split into real lines so the log stays bounded and readable.
- **Back gesture.** Leaving the command dialog with back now stops the Android command too.
- **Cleaner shutdown.** A disposed manager no longer starts new downloads, and a cancelled command forgets its process.

### Bug fixes

- **Last log line.** Both output buffers are flushed even when the command ends with SystemExit.
- **Probe encoding.** A value that cannot be encoded now reports a clear error instead of a generic failure.

149 tests passing, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.79.0-windows-x64.zip`. Linux: `Talos-v0.79.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.78.0

Data-safety fixes from a fourth audit: saved files are no longer lost on a partial failure, cancelled downloads clean up, and a resumed download keeps its partial file.

### Improvements

- **Resume actually resumes.** A leftover `.part` file no longer counts as a name collision, so a restored or retried download continues instead of starting over.
- **Safer cleanup.** Local originals are deleted only after every output was saved, so a later failure cannot destroy the only copy.
- **Queue import.** Replacing the queue is persisted even when the imported list is empty.

### Bug fixes

- **Cancelled audio.** A cancelled audio download now deletes its leftover files.
- **Failed merges.** A failed merge removes its partial output and source parts.
- **Merge cancel.** A merge stopped through the notification cancel is treated as a cancel, not an error, and no longer discards earlier successful merges.
- **Merge grouping.** Ordinary file names like `Track.final.mp4` are no longer mistaken for stream parts and deleted.
- **Cancel during post-processing.** No more history rows are written after a cancel.
- **149 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.78.0-windows-x64.zip`. Linux: `Talos-v0.78.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.77.0

Custom commands are now cancellable on Android and honour the configured working folder.

### Improvements

- **Cancel a custom command.** The Cancel button stops the running command on Android instead of only hiding its output, and the engine asks yt-dlp to stop at its next line.
- **Working folder.** The configured folder is used as the working directory on Android too, so relative output paths land where expected.
- **148 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.77.0-windows-x64.zip`. Linux: `Talos-v0.77.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.76.0

A regression hunt over the last six releases, with the found edge cases fixed, plus resume playback.

### Improvements

- **Resume playback.** The player continues where the last session stopped, and forgets the position near the end.
- **Queue import replaces.** Importing or restoring a queue replaces pending items, as the dialog says, and never touches a running download.

### Bug fixes

- **Orphaned copies.** A failed save no longer leaves already-copied files in Downloads or the picked folder.
- **Cancel during a gate check.** A task cancelled while WiFi or battery was being checked no longer starts anyway, and a pause during the check holds it.
- **Stale outputs.** Only paths that no longer exist are dropped, and only when a real output survived.
- **Reset race.** A reset can no longer be repopulated by history rows written between two awaits.
- **Stall watchdog.** Clearing queued items no longer disarms the watchdog of the running download.
- **Stale retry.** Retrying a task that started again is refused, so it cannot download twice.
- **Cancel cleanup.** Audio downloads, merge failures and partial merges now clean their leftovers.
- **Queue versions.** A queue file without a numeric version is read instead of quarantined.
- **Recovery.** Corrupt history and wrong-shape settings files are kept aside instead of overwritten.
- **CSV.** A quote inside an unquoted cell no longer shifts the columns.
- **Duplicates.** The title fallback now respects the media kind like the URL key.
- **Dialog controllers.** Edit and clip dialogs no longer dispose a controller during the exit animation.
- **Command guard.** An existing end-of-options marker is never duplicated.
- **148 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.76.0-windows-x64.zip`. Linux: `Talos-v0.76.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.75.0

Desktop and mobile polish: keyboard control in the player, a remembered Linux window size, safer engine locking, and a stronger format picker.

### Improvements

- **Desktop keyboard.** Space plays or pauses in the player and the arrow keys seek 10 seconds.
- **Linux window memory.** The window reopens at its last size.
- **Bounded engine lock.** A stuck command can no longer block the queue forever: downloads give up with a clear error, and custom commands refuse to wait behind a running download.
- **Stronger format picker.** Sites that only offer combined streams now have selectable rows in manual mode.
- **Saved links.** Home shows a short preview with Show all instead of building every card.
- **Command dialog.** Save is disabled until both fields are filled.
- **Player speed.** A speed menu offers 0.5x to 2x.
- **143 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.75.0-windows-x64.zip`. Linux: `Talos-v0.75.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.74.0

Final native engine polish: merges are tracked per download, probe output is fully isolated, and fragment progress can no longer race.

### Improvements

- **Per-task merge tracking.** Cancelling one download can no longer stop another task's FFmpeg merge, and the cancel targets the right session.
- **Isolated probe output.** A probe no longer writes into a running download's log, even through yt-dlp's internal streams.
- **Thread-safe log lines.** Fragment workers writing progress at the same time cannot lose or interleave lines.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.74.0-windows-x64.zip`. Linux: `Talos-v0.74.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.73.0

A final cleanup pass: quick jump reaches every settings section, window placement survives a minimized close, and a newer queue file is never overwritten.

### Improvements

- **Quick jump.** Every settings section is mounted, so the chips reach Network, Appearance and Backup too.
- **Window placement.** Closing the Windows app while minimized no longer reopens it minimized.

### Bug fixes

- **Newer queue file.** A queue written by a newer Talos is set aside as `queue.json.newer` instead of being overwritten.
- **Folder picker.** A picker that never returns is released after five minutes instead of leaving the UI waiting forever.
- **140 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.73.0-windows-x64.zip`. Linux: `Talos-v0.73.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.72.0

A test-suite hardening pass: the riskiest paths are now covered and several tests that could pass without proving anything were tightened.

### Improvements

- **Queue lifecycle coverage.** New tests import a queue into the running manager, assert duplicate ids are ignored, and check that a restored task actually starts.
- **CSV round trip.** An export is imported back and every field is compared.
- **Backup fields.** The request copy and JSON round trip now check playlist order, proxy, height, SponsorBlock, remux and more.
- **Real assertions.** The private-mode test now proves the task finished, the broken-stream test proves the queue keeps going, and the atomic-write failure test checks temp cleanup.
- **Bilingual parity.** The placeholder metadata test now checks both language files.
- **Deterministic cleanup.** The retry test restores its static override through tearDown.
- **140 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.72.0-windows-x64.zip`. Linux: `Talos-v0.72.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.71.0

Native Android hardening: one activity instance, responsive controls, safer storage and cleaner cancels.

### Improvements

- **Responsive controls.** Status, setup and cancel run on their own small pool, so a long probe cannot block them.
- **Storage.** Re-picking a folder releases the old grant, read-only grants are cleared correctly, and deletes run off the main thread.
- **Open and share.** Plain file paths now go through FileProvider.
- **Free space gate.** The space check measures the folder the file will really land on.
- **Cancel.** A cancelled download removes its leftover files, and on Linux and macOS the ffmpeg child is signalled too.
- **Robust parsing.** Probe JSON never contains NaN or infinity, and a dash-leading URL in a custom command is placed after an end-of-options marker.

### Bug fixes

- **Second engine instance.** Shortcuts, shares and the Quick Settings tile reuse the running activity instead of creating a second engine and isolate.
- **Overlapping folder picks.** A second pick request is refused while one picker is open, so its result cannot be routed to the wrong future.
- **Persisted folder grant.** Choosing a new folder no longer leaks the previous grant until Android refuses new ones.
- **138 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.71.0-windows-x64.zip`. Linux: `Talos-v0.71.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.70.0

A third audit pass with fixes across dialogs, the queue, sharing and startup.

### Improvements

- **Queue import.** Imported and restored queue items now join the running queue and start, instead of only being written to disk.
- **Live queue export.** Export reads the manager's queue, not the last saved file.
- **Cleanup safety.** Temporary cleanup waits for an empty queue, and the startup sweep runs after the queue is restored.
- **Tag filter.** A filter whose tag disappeared no longer hides every saved link.
- **Batch dialog.** Two quick taps can no longer open the batch dialog twice.
- **History retention.** Changing the retention setting prunes immediately instead of at the next launch.

### Bug fixes

- **What's new dialog.** It now shows from below MaterialApp instead of throwing on every launch, and the version is marked seen only after it appears.
- **Merge outputs.** Files outside a merge group (pre-muxed entries, subtitles) are no longer dropped when another group merged.
- **Log tail.** The final partial line and stderr diagnostics are no longer lost.
- **Bulk share.** Selected content URIs are shared through the system sheet instead of being skipped.
- **Format selector.** Switching between Video and Audio clears a selector picked for the other mode.
- **Clip range.** Clearing only one bound now takes effect.
- **Swipe row.** The icon matches what a swipe does: remove from the list, keep the file.
- **Rename.** The extension comes from the file name, not a dotted parent folder.
- **History revision.** Renaming or moving a file refreshes cached views like the folder breakdown.
- **URL detection.** Trailing punctuation is trimmed.
- **Intro layout.** The intro scrolls on short screens and at large text scale.
- **Log dialog.** The newest lines are shown, not the oldest.
- **138 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.70.0-windows-x64.zip`. Linux: `Talos-v0.70.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.69.0

Fetching and bulk queueing now work while a download runs, and skipping in the player no longer restarts the video.

### Improvements

- **Probe while downloading.** On Android, reading a link's details no longer waits behind the running download, so more links can be pasted and queued at any time.
- **Open externally.** The player header always offers opening the file in the system player.
- **Landscape audio.** The audio player scrolls instead of overflowing when the controls leave little height.

### Bug fixes

- **Player restart.** Skipping a file whose duration is late or zero used to seek back to the start; the skip buttons now use the real position.
- **Dead slider.** The seek bar is disabled until a duration is known, so it no longer snaps back as if broken.
- **137 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.69.0-windows-x64.zip`. Linux: `Talos-v0.69.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.68.0

Notification actions that follow the queue state, plus Android system integration for back gestures and per-app language.

### Improvements

- **Dynamic notification action.** The ongoing notification shows Pause, or Resume while the queue is paused.
- **Predictive back.** Android 14+ shows the system back preview instead of a plain pop.
- **Per-app language.** English and Indonesian appear in the Android 13+ app language picker.
- **134 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.68.0-windows-x64.zip`. Linux: `Talos-v0.68.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.67.0

Native Android integration: a Quick Settings tile, cancellable merges, and scanned downloads.

### Improvements

- **Quick Settings tile.** Add the Talos tile to the system panel to pause or resume the queue without opening the app.
- **Cancellable merge.** Cancelling during the FFmpeg merge now actually stops FFmpeg and discards its partial output instead of finishing the merge first.
- **Gallery visibility.** Files saved on Android 7-9 are scanned, so gallery and file apps see them immediately.
- **134 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.67.0-windows-x64.zip`. Linux: `Talos-v0.67.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.66.0

A polish wave for Windows window handling, accessibility and the Android log pipeline.

### Improvements

- **Window memory.** Windows reopens at the last position and size, including maximized, and ignores a position no monitor would show.
- **Minimum size.** The desktop window cannot shrink below a usable layout.
- **Accessible formats.** Video and audio rows announce their selection as a radio group, and an unknown size is localized.
- **Clearer diagnostics.** Settings show On or Off instead of Granted or Denied, and the task count updates live.
- **Engine log.** The Android line buffer splits on carriage returns and is capped, so progress output cannot grow memory without bound.
- **134 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.66.0-windows-x64.zip`. Linux: `Talos-v0.66.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.65.0

A second audit pass across the Android bridges, desktop runners and remaining screens.

### Improvements

- **Background copies.** Saving a finished download into Downloads or a picked folder no longer runs on the Android main thread, so the UI cannot freeze on multi-GB files.
- **File sharing.** Plain file paths are exposed through FileProvider, so open and share work on Android 7-9 and in private mode.
- **Startup.** The persisted folder is validated in the background instead of before the first frame.
- **Window.** The desktop window is titled Talos, and macOS remembers its size and position.
- **Saved links.** Each saved link now has one menu for copy, edit, open and remove.
- **Command log.** The output dialog keeps the last 500 lines, updates at most 10 times per second, and offers Cancel only where it can really stop the command.
- **Crash log.** Uncaught errors are written to a local crash log for diagnosis.

### Bug fixes

- **Format picker.** Dismissing the format sheet no longer resets the chosen format to Auto.
- **Cookie generator.** Opening it in a debug build no longer crashes, and navigation no longer overwrites the URL field while typing.
- **Player.** Play at the end restarts from the beginning, the seek slider announces a time, and opening externally handles errors.
- **Presets.** Restored presets with unknown values fall back to valid choices instead of crashing a dropdown.
- **Diagnostics.** A retry clears stale status and error text.
- **134 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.65.0-windows-x64.zip`. Linux: `Talos-v0.65.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.64.0

A deep audit pass: safer persistence, a queue that recovers from engine faults, and fewer needless rebuilds.

### Improvements

- **Atomic saves.** Store writes are serialized per file and always rename over the target, so a crash cannot truncate settings, history or the queue.
- **Queue recovery.** A broken engine event stream, a reset or a lost outcome can no longer wedge the download queue.
- **Fewer rebuilds.** Progress ticks now rebuild only the Downloads screen, typing in the URL field rebuilds only the field, and task entrances animate once.
- **Process tree.** Cancelling a download on Windows also stops its ffmpeg child.
- **Layout fixes.** Task card actions live in one menu, the playlist toolbar wraps, and status pills ellipsize instead of overflowing.
- **Backup restore.** Folder paths from another device are dropped unless they exist here, and a non-numeric version is rejected.

### Bug fixes

- **CSV import.** Quoted newlines, headerless files, reordered columns and six-column exports import correctly, and each row gets a unique id.
- **Tab controls.** Finished-tab search and filters appear on the first switch, not only after the next progress tick.
- **Settings sections.** Quick jump uses per-screen anchors, so a pushed settings page no longer duplicates global keys.
- **Smaller fixes.** Sparkline repaint, notification throttle, update version comparison, playlist duration parsing, and column mapping in more places.
- **132 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.64.0-windows-x64.zip`. Linux: `Talos-v0.64.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.63.0

Android app shortcuts now work, and the queue rechecks its gates when the app resumes.

### Improvements

- **Working shortcuts.** The launcher shortcuts for search, downloads and pause now do what they say: focus the URL field, open Downloads, or hold the queue.
- **Resume check.** Returning to the app re-evaluates the WiFi, battery, storage and schedule gates so waiting downloads can start promptly.
- **115 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.63.0-windows-x64.zip`. Linux: `Talos-v0.63.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.62.0

Notification actions, keyboard tab shortcuts, and calmer progress updates.

### Improvements

- **Notification button.** The ongoing Android notification gains a Pause action that pauses starting new downloads.
- **Notification tap.** Tapping the notification opens the Downloads tab.
- **Tab shortcuts.** Ctrl or Cmd with 1 to 4 switches tabs on desktop.
- **Throttled updates.** Foreground notification text updates at most once every 500 ms.
- **115 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.62.0-windows-x64.zip`. Linux: `Talos-v0.62.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.61.0

Motion and feedback polish across navigation, settings and insights.

### Improvements

- **Shared haptics.** Navigation, task actions and settings switches now use one setting-aware feedback helper.
- **Haptic preview.** The haptics switch confirms the choice with one tap when enabled.
- **Reduce motion.** Settings quick jump and insights bars now honor the system reduce motion setting.
- **115 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.61.0-windows-x64.zip`. Linux: `Talos-v0.61.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.60.0

An optimization pass for the existing download screens.

### Improvements

- **Repaint isolation.** Task cards and the live speed sparkline are wrapped in RepaintBoundaries.
- **Thumbnail stability.** Network thumbnails use gapless playback while new images load.
- **115 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.60.0-windows-x64.zip`. Linux: `Talos-v0.60.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.59.0

A UI/UX flow update for the existing settings screen.

### New features

- **Quick jump.** Settings now has section shortcuts for engine, network, appearance and backup, opening the same screen scrolled to the chosen section.

### Improvements

- **Scroll controller.** Settings now owns and disposes a controller for deterministic section navigation.
- **115 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.59.0-windows-x64.zip`. Linux: `Talos-v0.59.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.58.0

A design foundation update for existing screens and components.

### Improvements

- **Design tokens.** Added shared elevation, opacity and focus tokens alongside existing spacing, radius and status colors.
- **Accessibility.** Home status chips and saved link tag chips now carry explicit Semantics labels.
- **Repaint isolation.** The live speed sparkline is wrapped in a RepaintBoundary so frequent progress updates do not repaint unrelated widgets.

### Verification

- Analyzer clean, all tests passing and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.58.0-windows-x64.zip`. Linux: `Talos-v0.58.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.57.0

A data consistency pass for existing features.

### Improvements

- **Backup summary.** Before copying a backup, the dialog shows how many history rows, links, presets, commands and queued items are included.
- **Retention preview.** The history retention setting shows how many rows would be removed for the chosen period.
- **115 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.57.0-windows-x64.zip`. Linux: `Talos-v0.57.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.56.0

A performance and data consistency pass for existing features.

### Improvements

- **Search debounce.** Home unified search waits 150 ms before filtering, reducing rebuilds while typing.
- **Log filter.** The task log dialog can filter lines without leaving the dialog.
- **Duplicate choice.** Duplicate cleanup can keep either the newest or the oldest entry in a group.
- **CSV BOM.** History CSV import tolerates a leading byte order mark.
- **115 tests passing**, including duplicate choice and BOM coverage.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.56.0-windows-x64.zip`. Linux: `Talos-v0.56.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.55.0

A native reliability pass for existing features. No new features.

### Improvements

- **Foreground notification.** The download notification now shows title, percentage and speed, throttled with progress updates.
- **Engine recovery.** Android setup retries once when the first Python initialization fails transiently.
- **113 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.55.0-windows-x64.zip`. Linux: `Talos-v0.55.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.54.0

A power-user update adding export formats and batch file operations.

### New features

- **M3U export.** Selected playlist entries can be shared as a simple M3U playlist.
- **HTML history export.** The finished list can be shared as a standalone escaped HTML page.
- **Batch rename.** Selection mode can rename several finished files using an index token.

### Verification

- **113 tests passing**, including M3U and HTML export coverage.

### Deferred

- Parallel lanes, per-site settings, skip-existing policy, command palette and keyboard shortcuts need deeper engine or desktop integration.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.54.0-windows-x64.zip`. Linux: `Talos-v0.54.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.53.0

A reliability pass over existing features. No new features.

### Improvements

- **Combined wait reasons.** The Active tab shows every active gate reason at once instead of only the first.
- **Retry jitter.** Automatic retries add a small random delay so tasks do not retry in lockstep.
- **Queue schema.** Saved queues now carry a version tag while old plain-list files remain readable.
- **Folder rule preview.** Configure shows which folder rule matches the current URL before downloading.
- **Safe post-download actions.** A failing open or share action no longer fails an already completed download.

### Verification

- **111 tests passing**, including legacy queue migration.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.53.0-windows-x64.zip`. Linux: `Talos-v0.53.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.52.0

A large polish update adding search, diagnostics, CSV import and a live speed graph.

### New features

- **Unified search.** Home can search saved links by text or tag and recent history by title.
- **Speed graph.** Running task cards show a tiny live sparkline of recent download speeds.
- **Diagnostics.** A read-only screen shows engine status, version, FFmpeg path and queue gate state.
- **History CSV import.** Paste a previously exported CSV to add rows back to history.
- **Text size.** Choose a minimum text scale of 100, 110, 125 or 150 percent.

### Improvements

- **110 tests passing**, including CSV import parsing.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.52.0-windows-x64.zip`. Linux: `Talos-v0.52.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.51.0

A small native integration update adding Android app shortcuts.

### New features

- **App shortcuts.** Long pressing the app icon offers Find a link, Downloads and Pause queue. Labels are localized in English and Indonesian.

### Notes

- Notification-center controls, desktop tray, drag and drop, home widget and biometric lock remain deferred because they need deeper service or engine isolation.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.51.0-windows-x64.zip`. Linux: `Talos-v0.51.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.50.0

A large update giving the finished library direct control over files and entries.

### New features

- **File actions.** Rename or move a finished file from its menu. The history row follows the new path.
- **Subtitle browser.** List and delete subtitle sidecar files next to a finished download.
- **Swipe to remove.** Swipe a finished entry left to remove its history row.
- **Playlist details.** Inspect all playlist entries in a bottom sheet with index, title and duration.
- **Format sheet.** The format picker now opens as a bottom sheet on all platforms.

### Improvements

- **109 tests passing**, including file rename, move and subtitle discovery.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.50.0-windows-x64.zip`. Linux: `Talos-v0.50.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.49.0

A focused optimization release. No new features, only native smoothness and cleanup.

### Improvements

- **Insights rebuild.** Folder breakdown is cached by history revision, so progress ticks no longer regroup the library.
- **Home input.** URL detection runs once per build instead of several times in the same input card.
- **Thumbnails.** Network thumbnails decode at 2x the displayed size with low filter quality, reducing memory.
- **Queue persistence.** Rapid status changes are coalesced into one atomic write instead of many filesystem writes.

### Verification

- **108 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.49.0-windows-x64.zip`. Linux: `Talos-v0.49.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.48.0

A large update finishing the roadmap with per-task scheduling and standalone queue transfer.

### New features

- **Scheduled start.** Advanced options accept a date and time. The queue holds the task until that moment, then starts it automatically.
- **Queue import/export.** The pending queue can be copied or restored as standalone JSON from Settings, separate from the full backup.

### Improvements

- **108 tests passing**, including scheduled start persistence and gating.
- **Clear wait reason.** Scheduled tasks show a dedicated explanation in the Active tab.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.48.0-windows-x64.zip`. Linux: `Talos-v0.48.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.47.0

A large update adding tags to saved links and tag-based filtering.

### New features

- **Saved link tags.** The edit dialog now accepts a tag. Tags appear in the saved row and filter chips let the user show one group at a time.

### Improvements

- **107 tests passing**, including tag persistence coverage.
- **Backward compatible.** Old saved rows without a tag keep working and are shown without a tag label.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.47.0-windows-x64.zip`. Linux: `Talos-v0.47.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.46.0

A large update adding storage protection and adaptive interface density.

### New features

- **Storage guard.** On Android, new downloads wait when free space is below 500 MB, 1 GB or 5 GB, then resume automatically.
- **Status chips.** Home shows WiFi or cellular, charging, and low battery state on Android.
- **Compact cards.** Choose compact or comfortable task and history cards.
- **Haptic feedback.** Optional light vibration on cancel and retry, enabled by default.

### Improvements

- **106 tests passing**, including the free-space gate regression.

### Deferred

- Parallel lanes, notification-center controls and app shortcuts still need deeper engine and service work.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.46.0-windows-x64.zip`. Linux: `Talos-v0.46.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.45.0

A large update completing the design roadmap with onboarding and storage insight.

### New features

- **Quick setup.** Home shows a dismissible checklist for permissions, engine readiness and the first download.
- **Storage folders.** Insights groups finished downloads by parent folder with a count and total size.

### Improvements

- **105 tests passing**, including folder breakdown coverage.
- **Cross-platform paths.** Folder grouping handles both forward and backslash separators.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.45.0-windows-x64.zip`. Linux: `Talos-v0.45.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.44.0

A large update redesigning the Downloads experience with shared components and motion.

### New features

- **Status pills.** Task cards now show a clear status label with icon and color for queued, running, completed, failed and cancelled.
- **Shared empty states.** Active and Finished tabs use the same accessible empty state component with a single next action.
- **Staggered task entry.** Task cards fade and rise into place with a short stagger, disabled automatically under reduced motion.

### Improvements

- **104 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.44.0-windows-x64.zip`. Linux: `Talos-v0.44.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.43.0

A large update laying the design foundation for the next interface wave.

### New features

- **Design tokens.** Shared spacing, radius and semantic status colors replace ad hoc values.
- **Motion constants.** One easing family, three durations and a reduced-motion helper keep movement consistent.
- **Reusable components.** Status pill, wait reason banner, progress ring and empty state are now shared widgets.
- **Clearer wait states.** The Active tab now explains charging-only waits too, using the same banner component as other gates.

### Improvements

- **104 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.43.0-windows-x64.zip`. Linux: `Talos-v0.43.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.42.0

A large update finishing the automation roadmap with charging control, multi-link sharing and offline help.

### New features

- **Charging-only gate.** On Android, queued downloads can wait until the device is plugged in. Unknown bridge results allow the queue instead of blocking it.
- **Multi-link share.** Sharing several URLs from another app now forwards all of them to Home, where the existing batch flow can handle them.
- **Offline help.** About now links to a built-in FAQ covering storage, wait reasons, cookies, opening files, backups and engine problems.

### Improvements

- **104 tests passing**, including the charging gate regression.

### Notes

- Parallel download lanes and notification-center controls remain deferred because they need deeper engine isolation. Biometric lock is also deferred because it would add a new dependency and permission.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.42.0-windows-x64.zip`. Linux: `Talos-v0.42.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.41.0

A large update adding batch sharing and duplicate cleanup to the finished library.

### New features

- **Batch share.** Selection mode in Finished can now share several existing files at once through the system share sheet.
- **Duplicate finder.** Insights can remove older rows that share a URL or title, keeping the newest row and all files on disk.

### Improvements

- **103 tests passing**, including duplicate detection coverage.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.41.0-windows-x64.zip`. Linux: `Talos-v0.41.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.40.0

A large update adding advanced per-download controls, reliability automation and file workflow rules.

### New features

- **Advanced options.** Rate limit, proxy and HTTP headers can be overridden for a single download without changing global settings.
- **Playlist order.** Playlists can run in original, reverse or shuffled order.
- **Folder rules.** Domain to folder rules route downloads automatically, with subdomain matching.
- **Retry backoff.** Choose linear or capped exponential backoff for automatic retries.
- **Stall watchdog.** Optionally retry a download that stops reporting progress for a chosen number of minutes.
- **Post-download actions.** Optionally open, share or favorite a file after a successful single-file download.
- **Startup cleanup.** Optionally remove stale temporary files when the app starts.
- **What's new.** After an update, a dialog links to the release notes.

### Improvements

- **102 tests passing**, including folder rule matching.
- **Gate timers** are canceled when the pending queue is emptied or a backup is restored.

### Deferred to later waves

- Parallel download lanes and notification-center controls need deeper engine isolation and will ship after this release.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.40.0-windows-x64.zip`. Linux: `Talos-v0.40.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.39.0

A large update making the permission reminder accurate and completing a focused audit pass.

### New features

- **Live permission status.** The Home reminder now disappears as soon as all required permissions are granted, including when the user returns from system settings.

### Bug fixes

- **Image permission.** Denying only media image access no longer keeps the storage reminder visible, because downloads need video or audio access, not cover art images.
- **Queue timers.** Emptying the pending queue now cancels leftover WiFi, battery and download-window timers.
- **Backup restore.** Restoring settings now rechecks the queue immediately, so a removed gate does not keep downloads waiting.

### Improvements

- **101 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.39.0-windows-x64.zip`. Linux: `Talos-v0.39.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.38.0

A large update adding a home-screen reminder for denied permissions.

### New features

- **Permission reminder.** If notification or storage access is denied, Home shows a reminder card with a direct shortcut to system app settings instead of failing silently later.

### Improvements

- **101 tests passing**, including inert permission bridge behavior off Android.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.38.0-windows-x64.zip`. Linux: `Talos-v0.38.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.37.0

A large update improving first-launch permissions and adding an in-app permission review.

### New features

- **First-launch storage access.** Storage and media permissions are now requested in the same startup dialog as notifications, using the correct permissions for each Android level: granular media access on API 33+, read access on API 29 to 32, and read plus write on API 24 to 28.
- **Permission review.** Settings now shows whether notification and storage access are granted, with a shortcut to system app settings.

### Improvements

- **100 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.37.0-windows-x64.zip`. Linux: `Talos-v0.37.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.36.0

A large update adding bulk saved links and a safer retry implementation.

### New features

- **Save all links.** When pasted text contains multiple URLs, a Save all action stores every detected link at once, skipping duplicates and empty rows.

### Improvements

- **Safer retry.** Retry now copies the stored request instead of rebuilding it field by field, so future options are never dropped.
- **100 tests passing**, including bulk saved links and retry field preservation.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.36.0-windows-x64.zip`. Linux: `Talos-v0.36.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.35.0

A large update improving access to active download details.

### New features

- **Task URL copy.** Every active or failed task now has a Copy URL action, so a link can be reused without opening the history entry.
- **Live task log.** The log viewer is available at every stage, including while a download is running, instead of only after failure.

### Improvements

- **98 tests passing**, analyzer clean and zero em/en dashes.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.35.0-windows-x64.zip`. Linux: `Talos-v0.35.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.34.0

A large update fixing queue gate anomalies found in a focused audit, plus visible wait reasons in the Active tab.

### New features

- **Wait reasons.** The Active tab now shows why queued downloads are waiting, with a localized message for paused queue, WiFi, low battery and download window.

### Bug fixes

- **Equal quiet hours.** Setting the same start and end hour now means no time restriction instead of blocking the queue forever.
- **Unavailable gate probes.** When the WiFi or battery bridge returns no result, the queue proceeds instead of waiting forever for an unknown state.

### Improvements

- **98 tests passing**, including gate fallback and equal-hour coverage.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.34.0-windows-x64.zip`. Linux: `Talos-v0.34.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.33.0

A large update adding a native low-battery gate for the download queue.

### New features

- **Battery saver.** On Android, new downloads wait while the battery is below a chosen threshold (5, 10, 20 or 30 percent) and the device is not charging. Tasks resume automatically once the condition clears.

### Improvements

- **97 tests passing**, including a low-battery gating regression with an injectable probe.
- **No extra permission.** Battery state is read from the sticky system broadcast, so no runtime prompt is added.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.33.0-windows-x64.zip`. Linux: `Talos-v0.33.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.32.0

A large update adding temporary file cleanup to keep local storage lean.

### New features

- **Temporary file cleanup.** A Settings action removes stale `.tmp`, `.part`, `.ytdl` and `.download` files from app data and the output folder. Files newer than one hour and completed downloads are kept.

### Improvements

- **96 tests passing**, including cleanup behavior for stale, recent and unrelated files.
- **Explicit confirmation.** The cleanup action explains exactly which file types are removed before it runs.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.32.0-windows-x64.zip`. Linux: `Talos-v0.32.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.31.0

A large update adding a configurable download window for the queue.

### New features

- **Download window.** Queued downloads can be restricted to an hourly start and end time. Overnight ranges such as 22 to 6 are supported. Tasks wait inside the queue and resume automatically when the window opens.

### Improvements

- **95 tests passing**, including normal, overnight and equal-hour window cases.
- **Immediate resume.** Turning the window off or changing its bounds restarts the queue check right away.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.31.0-windows-x64.zip`. Linux: `Talos-v0.31.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.30.0

A large update adding playlist filtering by duration and title.

### New features

- **Playlist filter.** Configure now offers a filter dialog that selects matching playlist entries automatically by minimum and maximum duration and by title text. A filter with no matches leaves the current selection unchanged and shows a message.

### Improvements

- **93 tests passing**, including duration and title filter coverage.
- **Unknown durations.** Entries without a known duration are excluded when a duration bound is set, so the filter never silently accepts an unverified length.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.30.0-windows-x64.zip`. Linux: `Talos-v0.30.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.29.0

A large update adding saved link management, plus the finishing touches on data export.

### New features

- **Saved link editing.** Each saved link now has Copy and Edit actions. Editing keeps the original id and date, so list order and history references stay intact.

### Improvements

- **92 tests passing**, including saved link edit persistence.
- **Feedback.** Copying or editing a saved link shows a localized snackbar confirmation.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.29.0-windows-x64.zip`. Linux: `Talos-v0.29.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.28.0

A large update adding CSV history export and a native cancellation fix for FFmpeg merges.

### New features

- **CSV export.** Finished history can be copied or shared as CSV with title, URL, kind, path, size, date and favorite flag. Fields containing commas, quotes or newlines are escaped correctly.

### Bug fixes

- **Cancel during merge.** The Android bridge now cancels the active FFmpegKit session, so tapping Cancel during a stream merge stops the process instead of only setting a flag that a blocking call cannot observe.

### Improvements

- **91 tests passing**, including CSV escaping coverage.
- **Export notice.** History CSV text can be shared through the system share sheet, the same way backups are shared.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.28.0-windows-x64.zip`. Linux: `Talos-v0.28.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.27.0

A large update adding explicit queue controls and coverage for desktop engine asset selection.

### New features

- **Pause and resume queue.** New downloads can be held without stopping the task already running. The paused state persists across restarts, and resuming starts the queue immediately.
- **Clear pending downloads.** A confirmation action cancels every task that has not started, leaving the active download untouched.

### Improvements

- **90 tests passing**, including pause/resume and desktop asset selection coverage.
- **Distinct icons.** Clear finished and clear pending now use different icons to avoid ambiguity.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.27.0-windows-x64.zip`. Linux: `Talos-v0.27.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.26.0

A large update adding custom HTTP headers, plus a native merge ordering fix.

### New features

- **Custom headers.** Settings accepts newline-separated `Name: value` headers. Each line is passed to yt-dlp with `--add-headers`, so sites requiring a specific Referer work without a cookies file.

### Bug fixes

- **Merge stream order.** The Android merger now puts the larger part first, so FFmpeg picks the video stream when yt-dlp lists the audio part first.

### Improvements

- **88 tests passing**, including a custom header argument test.
- **Header persistence.** Custom headers are saved with settings and carried through queued and restored downloads.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.26.0-windows-x64.zip`. Linux: `Talos-v0.26.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.25.0

A large update adding a WiFi-only download gate on Android, backed by a native connectivity check.

### New features

- **WiFi only.** When enabled on Android, queued downloads pause and resume automatically when an active WiFi connection is detected. Tasks keep their position and settings while waiting. Turning the setting off restarts the queue immediately.

### Bug fixes

- **Network permission.** ACCESS_NETWORK_STATE is now declared explicitly as a normal permission for the connectivity check. No runtime prompt is added.

### Improvements

- **87 tests passing**, including a WiFi gating regression with an injectable probe.
- **Queue feedback.** Waiting tasks show a distinct stage instead of looking stalled.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.25.0-windows-x64.zip`. Linux: `Talos-v0.25.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.24.0

A large update adding a runtime license inventory and automatic history retention, plus engine memory and version alignment fixes.

### New features

- **Runtime licenses.** About now links to an explicit inventory of the licenses of yt-dlp, Chaquopy, FFmpegKit, the desktop engine binaries, managed FFmpeg and the Dart packages.
- **History retention.** Old history rows can be dropped automatically on startup after 7, 30 or 90 days. Files on disk are never deleted by this setting.

### Bug fixes

- **FFmpeg extraction memory.** The managed Windows FFmpeg binaries are streamed to disk instead of decompressed fully in memory.
- **Engine version drift.** The Android yt-dlp pin now matches the desktop managed version.
- **Author label.** The About screen uses the localized GitHub label instead of hardcoded English.

### Improvements

- **86 tests passing**, including history retention coverage.
- **License transparency.** The open GPL and LGPL component question is now documented in the app itself.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.24.0-windows-x64.zip`. Linux: `Talos-v0.24.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.23.0

A large update adding queue persistence, plus smaller polish fixes from the ongoing deep audit.

### New features

- **Queue persistence.** Pending downloads are saved atomically and resumed after an app restart with their full request and retry count. A task killed mid-run returns to the queue instead of being lost.
- **Queue in backup.** Portable backups now include the pending queue alongside settings, history, saved links, presets and commands.

### Bug fixes

- **Localized weekdays.** Insight activity labels follow the active locale instead of hardcoded English initials.
- **Favorite tooltips.** The star button now says Add to favorites or Remove from favorites instead of a generic label.

### Improvements

- **85 tests passing**, including full request serialization and queue restore coverage.
- **Explicit intl dependency.** The date formatter now declares the package it imports.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.23.0-windows-x64.zip`. Linux: `Talos-v0.23.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.22.0

A large update adding automatic retries, plus a second deep audit pass on navigation, error messages, native startup and UI performance.

### New features

- **Auto retry.** Failed downloads can be retried automatically up to three times with a short linear backoff. Storage permission and cancellation errors are never retried.

### Bug fixes

- **Format selector.** Reopening the format picker no longer clears a stored custom selector such as `bv*[height<=720]+ba`.
- **Localized errors.** Settings, Downloads and Home now share one resolver, so engine errors are translated instead of leaking English text in the Indonesian UI.
- **Command templates.** A failed load shows a retry button instead of an endless spinner.
- **Clear finished.** The confirmation now explains that only the list is cleared and files on disk remain.
- **Insights cleanup.** A partial cleanup reports how many files could not be deleted instead of claiming full success.
- **Cookie generator.** An explicit Close button leaves the screen without walking the whole WebView history.
- **Tab rebuilds.** Switching tabs no longer rebuilds the list on duplicate TabController notifications.
- **Hardcoded strings.** Engine channel names and the GitHub author label are now localized.
- **aria2c.** Enabling aria2 without the binary installed fails with a clear message instead of failing every download cryptically.
- **Python startup.** A process-wide lock prevents two Flutter engines from starting Chaquopy's Python runtime at the same time.
- **FileProvider.** External storage sharing is limited to the app's Download/Talos directory.
- **Gradle memory.** The daemon heap was lowered to reduce native out-of-memory failures on Chaquopy builds.
- **Symbols.** Obfuscated release builds now upload their symbol files with the APK artifact.

### Improvements

- **Async filename resolution.** Directory scans no longer block the UI isolate when a download is enqueued.
- **83 tests passing**, including a transient-failure retry test.
- **Dead code removed.** An unused Activity field no longer retains an Activity reference.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.22.0-windows-x64.zip`. Linux: `Talos-v0.22.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.21.0

A large update adding portable backup and restore, plus deep audit fixes for cancellation, Android storage, playlist merges and engine bootstrap.

### New features

- **Backup and restore.** Settings, history, saved links, presets and command templates can be exported as portable JSON and restored on the same device or a new one. Downloaded files are left untouched.

### Bug fixes

- **Cancel during post-processing.** A cancel arriving after the engine finished no longer writes a history row or leaves a copied file behind.
- **Playlist outputs.** Android playlist merges now report every output, so all items are saved and added to history instead of only the last one.
- **Failed merges.** A failed FFmpeg merge is reported as an error instead of saving a raw partial stream as the finished file.
- **Probe JSON.** yt-dlp diagnostics on stderr no longer corrupt the JSON payload returned by the Android probe.
- **MediaStore delete.** Files saved through MediaStore are deleted with ContentResolver, so the delete action works on API 29 and later.
- **Delete failure.** A failed file delete keeps its history row and shows a message instead of silently orphaning the file.
- **Engine status failure.** Configure shows a retry action instead of leaving Download disabled forever with no explanation.
- **Windows paths.** Custom commands keep backslashes in paths such as `C:\Users\me\cookies.txt`.
- **URL option injection.** An end-of-options marker now precedes URLs so a saved link starting with a dash cannot inject yt-dlp flags.
- **Desktop engine bootstrap.** Linux selects standalone glibc or musl builds, and armv7 extracts the binary from its zip asset. FFmpeg setup requires both ffmpeg.exe and ffprobe.exe.
- **Engine deadlocks.** Process startup and stream decode failures always complete the session outcome, so the sequential queue cannot hang.
- **Unique filenames.** After many collisions Talos uses a time-based suffix instead of falling back to an occupied name.
- **MIME types.** `.3gp`, `.3g2` and `.mov` are indexed with the correct MediaStore MIME type.
- **Folder unlink.** Clearing a SAF folder now releases the persisted URI permission.
- **Release signing.** A release build fails clearly when the signing key is missing instead of silently using the debug key.
- **Localization.** The Indonesian UI now uses the translated tagline on Home, Intro and About.
- **Fetch feedback.** Text without a valid URL now shows a localized hint instead of doing nothing.

### Improvements

- **82 tests passing**, including backup round trip and command builder regressions.
- **CI gating.** Build jobs now wait for the verify job so artifacts are not produced from failing code.
- **Engine detection.** The managed engine is identified by its real path instead of a path substring, so system installs are reported correctly.
- **Process timeouts.** Version and probe processes are killed on timeout instead of being left running.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk`. Windows: `Talos-v0.21.0-windows-x64.zip`. Linux: `Talos-v0.21.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24), Windows 10, or a recent GTK3 Linux build.

## v0.20.0

A large update adding a redownload action for finished entries, plus correctness fixes for Android folders, playlist merging and bulk saved links found in a fresh deep audit.

### New features

- **Download again.** Every finished entry now has a "Download again" action in its menu. It probes the stored URL and opens Configure with fresh media info so settings can be changed before downloading again.

### Bug fixes

- **Android per-type folders.** A user-chosen video or audio folder is now authoritative on API 29+; files are no longer silently relocated into Downloads/Talos and the chosen folder emptied.
- **Android playlists.** Video/audio parts are now grouped by base name and merged per item, so a playlist no longer finishes with one broken fragment and orphaned streams.
- **Download all saved links.** All URLs are now flattened through the same detector used by the input field, so multi-link saves keep every URL and a single saved link downloads correctly instead of doing nothing.
- **Android success detection.** A transient `ERROR:` line no longer marks a successful download as failed; the native status is authoritative.
- **Error-line parsing.** yt-dlp errors with a `[site] ERROR:` prefix are now detected, while unrelated words are not.
- **FFmpeg setup memory.** The essentials archive is decoded as a stream instead of fully buffered in memory.
- **Filename helpers.** Uniqueness loops are bounded and directory scans are less likely to stall the UI.
- **MediaStore MIME.** `.m4a` files are indexed as `audio/mp4` instead of video.
- **SAF copies.** Empty documents are no longer left behind when a copy fails.
- **Localization.** Added the missing `@appTitle` metadata to the Indonesian ARB.

### Improvements

- **78 tests passing**, with stable expectations for the new async filename resolution.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.20.0-windows-x64.zip`. Linux: `Talos-v0.20.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.19.0

A large update led by bulk download for saved links, plus concurrency and reliability fixes found in a fresh deep audit.

### New features

- **Download all saved links.** The Saved links section has a "Download all" action that opens the same video/audio batch dialog as pasted links. Every saved link is queued with the current settings, and the input field is left untouched.

### Bug fixes

- **Android engine concurrency.** A module-level lock now serializes Python entry points, so starting a probe while a download runs can no longer swap the process-wide stdout/stderr out from under the active task and corrupt progress or probe results.
- **Desktop cancel.** Cancelling just after a download starts now kills the spawned yt-dlp process instead of letting it write a file with no history row.
- **Concurrent JSON saves.** Each atomic write now uses a unique temp file, so overlapping settings, history, saved-link or preset mutations cannot truncate each other.
- **Template deletion.** Seed command templates are now inserted only on a fresh install; deleting all templates stays deleted.
- **Text scaling.** The upper scale clamp was raised from 1.3 to 2.0, so OS accessibility text sizes are respected.
- **Playlist filenames.** A typed name is now folded into the indexed playlist template instead of being ignored.
- **Cookie export.** Cookies are read from the URL actually loaded in the WebView, not from a different URL the user typed without navigating.
- **Insights performance.** The summary is cached by history revision instead of re-sorting the whole library on every progress rebuild.
- **Localization.** Added Indonesian placeholder metadata for the playlist-count and cookies-saved messages; the parity test now checks metadata in both languages.

### Improvements

- **78 tests passing**, including a two-language ARB metadata parity check.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.19.0-windows-x64.zip`. Linux: `Talos-v0.19.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.18.0

A reliability and performance release. It addresses the reported Android install failure with CI-level artifact verification, and makes the app lighter and smoother without adding new feature families.

### Bug fixes

- **Android merge.** A user-entered ffmpeg path no longer disables stream merging on Android. FFmpegKit is always used, so downloads cannot end with two orphan stream files. The ffmpeg path field is now desktop-only.
- **Foreground service.** Removed a 1-second repeating callback that woke the Dart isolate throughout every download without doing any work.
- **Native Back handling.** The cookie WebView now uses Back for browser history, and device Back exits Finished multi-selection mode before popping the screen.
- **Accessibility text.** System text scaling is clamped so dense rows do not overflow at very large font sizes.

### Improvements

- **Install reliability.** CI now verifies every release APK with `apksigner` (v2 signature and Talos certificate), checks that no x86_64 libraries leaked into the arm64 artifact, validates 16 KB alignment, and records a SHA-256 checksum. The README explains the common causes of "the package appears to be invalid" and how to verify a download.
- **Smaller APK.** Enabled R8 minification and resource shrinking with keep rules for the Flutter, Chaquopy and FFmpegKit bridges, plus Dart obfuscation and split debug info. Release size dropped from about 66.8 MB to 62.7 MB.
- **Faster startup.** Settings, history, saved links, presets, Android SDK level and SAF state now load concurrently instead of one after another.
- **Smoother downloads.** The Finished list caches its sorted/filtered result by history revision, so progress ticks no longer re-sort up to 300 entries. The shell builds its pages once instead of on every rebuild.
- **Leaner bundle.** Removed the unused `cupertino_icons` dependency and stopped packaging license text files as app assets.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.18.0-windows-x64.zip`. Linux: `Talos-v0.18.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.17.0

A large update adding reusable download presets and fixing data-loss, correctness and performance issues found in a fresh deep audit.

### New features

- **Download presets.** Save the current Configure choices (video/audio mode, quality, format, bitrate, subtitle and metadata options, format selector) as a named preset. Presets persist locally, can be applied with one tap, renamed by saving again, and deleted. Global settings such as folder, proxy and archive are intentionally not overridden.

### Bug fixes

- **Playlist filename safety.** A typed output filename is no longer applied to playlists, which previously wrote every entry to the same path and left only the last file. Playlists with a typed name now use an indexed title template.
- **Clip setting honesty.** The clip-range control is hidden on Android and iOS, where no ffmpeg executable is available and the setting was silently ignored. On desktop, the range dialog now rejects non-numeric, negative and reversed ranges instead of saving invalid values.
- **Clip units localized.** The seconds label in the clip summary is now a translation key.
- **Reset completeness.** "Reset all data" now also clears saved links and presets, matching its confirmation text.
- **Progress performance.** Download progress notifications are coalesced to at most 10 per second, avoiding full-tree rebuilds of all tabs on every yt-dlp line.
- **Saved links and presets are shared.** Both stores live on the app manager, so adding, removing or resetting them updates every screen immediately.
- **Large-list performance.** Saved links and playlist entries now use lazy list builders instead of allocating every row on each rebuild.
- **Insights cleanup.** A stale messenger reference after file deletion no longer throws if the screen is closed.
- **Oxblood contrast.** The dark-theme oxblood accent was lightened to meet text contrast requirements.
- **Saved-link safety.** The bookmark button now requires an actual URL, and opening a saved link no longer throws on invalid text.
- **Paste reliability.** Clipboard failures no longer produce an unhandled async error.
- **Bar accessibility.** Activity bars now announce a full date and count instead of ambiguous single letters.

### Improvements

- **77 tests passing**, including new coverage for preset persistence and reset wiring.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.17.0-windows-x64.zip`. Linux: `Talos-v0.17.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.16.0

A large update adding saved links and fixing download-command correctness, platform targets and data-accuracy issues found in a fresh deep audit.

### New features

- **Saved links.** Bookmark the current URL from the Home field with the new bookmark button. Saved links persist locally, show in a "Saved links" section, and can be opened in a browser, fetched directly, or removed. Whole pasted batches are saved, not just the first URL, and duplicates are ignored.

### Bug fixes

- **Clip download sections.** A start-only or end-only clip now produces a valid yt-dlp `*start-end` section instead of a malformed selector that always failed. The flag is only emitted when ffmpeg is available, so mobile downloads are not failed by unsupported post-processing.
- **ffmpeg gating.** Subtitle conversion and SponsorBlock chapter removal are now gated by ffmpeg availability, matching the existing embed-subtitle and metadata guards.
- **Player time labels.** Durations over one hour no longer show values such as `1:62:05`.
- **Insights type bar.** The audio proportion is now computed from actual audio bytes instead of `1 - video share`, so libraries with no size data no longer show a full audio bar.
- **Activity dates.** Day bucketing uses UTC-normalized calendar days, so daylight-saving transitions cannot shift a download into the wrong bar.
- **macOS minimum.** Deployment target restored to the documented macOS 10.15.
- **ARM Linux.** Downloads now use the correct yt-dlp binary for arm64 and armv7 Linux instead of the x86_64 one.
- **Format selection.** Muxed formats are no longer offered as video-only streams, and an unknown initial format id is no longer forced into an invalid selector.
- **Cookie generator.** Saving cookies now validates the URL the same way as reloading, instead of silently falling back to a default site.
- **Android merge.** Recognizes yt-dlp format ids containing letters, so streams from more sites merge correctly.
- **Saved-links UI.** Adding or removing a link now rebuilds the Home screen immediately.

### Improvements

- **76 tests passing**, including new coverage for clip sections, saved-link persistence and zero-size Insights shares.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.16.0-windows-x64.zip`. Linux: `Talos-v0.16.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.15.0

A large update led by a new Insights tab, backed by the widest platform and concurrency audit yet. Fixes span native macOS, Android lifecycle, the sequential queue and cross-platform file handling.

### New features

- **Insights tab.** A fourth tab summarizes the finished library: total downloads, total size and last-30-days count, a seven-day activity chart, a video/audio breakdown with favorites, the five largest downloads, and a guarded cleanup action that deletes downloads older than 30 days after confirmation. All metrics come from a pure, tested helper.

### Bug fixes

- **macOS networking and storage.** The sandbox now declares network-client and Downloads read-write entitlements, so engine setup, update checks and media downloads work in signed macOS builds.
- **Engine install errors.** The Home engine banner now catches setup failures and shows one friendly message instead of an unhandled async error. iOS shows a clear "not available yet" message with no impossible Install button.
- **Cancellation windows.** Cancel now stops a download after the engine finishes but before file copying and history writing. A cancel during post-processing writes no history row, and the foreground service stops when the last queued task is cancelled.
- **Stale session clobber.** A finished run can no longer clear the session reference of a newer download after a reset and re-enqueue.
- **Custom command cancel.** Cancelling a custom command now kills the underlying OS process and reports non-zero exit codes, instead of leaving yt-dlp running.
- **Chaquopy startup race.** Python runtime initialization is synchronized, so concurrent method handlers cannot both start it.
- **Terminal engine events.** Android buffers events emitted between Dart subscriptions and replays them, so a fast download cannot hang the queue.
- **SAF setting resilience.** A transient native error no longer wipes the user's chosen download folder.
- **Windows atomic writes.** Settings and history saves now replace existing files atomically on Windows instead of silently falling back to a plain write.
- **Reset completeness.** Reset all data now restores the default download directory.
- **Intent subscription.** A disposed Home screen no longer leaks a share-intent subscription, and live shares keep working if the initial-link lookup fails.
- **Legacy Android paths.** API 24-28 downloads now return a plain absolute path, so files can be opened, shared and deleted through the UI.
- **SAF file extension.** Copied files keep their full name instead of risking a missing extension.
- **Folder picker.** A repeated pick no longer leaves the first request unresolved.
- **Permission prompt.** The "already prompted" flag is now persisted only after the request is posted.
- **Update check timeout.** A stalled release-body read can no longer hang the update check.
- **Localization.** Added the iOS engine message and updated remaining Indonesian strings.

### Improvements

- **73 tests passing**, including new coverage for insights aggregation.
- **Reusable deletion helper** shared between Finished batch delete and Insights cleanup.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.15.0-windows-x64.zip`. Linux: `Talos-v0.15.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.14.0

A large update led by a smooth animated intro, backed by another deep audit that closed defects across the download flow, settings and player.

### New features

- **Animated intro.** A short brand reveal plays on launch: the helmet scales and fades in with a soft halo, the wordmark rises, a bronze progress line draws, then the whole scene fades into the app. Tap anywhere to skip. Reduced-motion users see a static, instant version. Timing uses shared motion tokens.
- **Theme-aware native splash.** The Android launch background now matches the active system theme, so light-theme users no longer see a dark flash before the app opens. The same shield mark is used across the native splash and the intro.

### Bug fixes

- **Embed subtitles switch.** The Configure toggle now actually controls `--embed-subs`; subtitles are no longer always embedded on desktop or never embedded on Android.
- **Cancel during startup.** Tapping Cancel while permissions or ffmpeg probing are still running now stops the download instead of being ignored. Reset also stops an in-flight task before it can write history.
- **Custom command folder.** The configured output folder is now passed to custom commands as their working directory.
- **Single-link fetch.** Pasting a link with surrounding text or trailing punctuation now uses the extracted URL, matching batch mode.
- **Clearer errors.** Engine setup failures show one friendly message instead of a raw error plus a duplicate. Storage-save failures are now localized instead of hardcoded English.
- **Clip range display.** A clip range with only an end time no longer shows "null sec".
- **Audio format filter.** Muxed video+audio formats are no longer listed as audio-only, which previously produced invalid download selectors.
- **Selection safety.** Changing search or filters now clears multi-selection, so batch delete cannot touch entries that are no longer visible.
- **Settings resilience.** Stale or hand-edited dropdown values are normalized on load, preventing a crash on the Settings screen.
- **Link fallbacks.** The update Download button now copies the URL and shows a message when no browser is available.
- **Player cleanup.** Failed initialize/play now disposes the controller, and the controls no longer rebuild twice per position update.
- **Share-intent race.** A link shared during cold start is buffered natively and replayed once Dart subscribes, so it is never dropped.

### Improvements

- **Untranslated strings.** Remaining English phrases in Bahasa Indonesia were translated, and the About screen now marks aria2 as an optional external tool.
- **Consistent chrome.** Navigation rail (wide layout) now uses theme colors; accent swatch check marks adapt to each accent's brightness.
- **72 tests passing**, including new coverage for subtitle embedding and settings normalization.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.14.0-windows-x64.zip`. Linux: `Talos-v0.14.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.13.0

A stability and design pass over the features already in Talos. No new feature families: this release fixes defects found in a deep audit and makes the existing screens calmer and easier to use.

### Bug fixes

- **Custom commands.** Running a template no longer restarts the command forever when it finishes. A Cancel action is available while it runs, and dialog text controllers are disposed.
- **Queue order.** Downloads now start in the order shown in the Active tab, so drag-to-reorder has a real effect.
- **Clearing settings.** Video folder, audio folder, custom command folder and clip ranges can now be cleared and stay cleared.
- **Reset all data.** Reset now cancels active downloads, removes queued and failed tasks, and stops an in-flight download from writing a new history row.
- **Batch downloads.** Archive and clip-range settings now apply in batch mode, matching a single download.
- **Link feedback.** Tapping a link with no external handler now copies the URL and shows a message instead of doing nothing.
- **Dark theme labels.** Format-segment labels inherit the app theme again instead of rendering black.
- **Localization.** Removed hardcoded English strings from Format selection, Player, About and Settings, and corrected the Android FFmpeg error text.

### Improvements

- **Navigation emphasis.** The active tab now uses the accent color for its icon and label in both themes.
- **Finished tab layout.** Search has its own full-width row with the complete hint visible; Favorites, type filter and sort sit on a compact second row.
- **Theme picker.** The theme selector is full width so all three options fit on small screens.
- **Touch targets.** Accent swatches and the drag handle now have 48dp hit areas with accessible labels.
- **Consistent controls.** Buttons, dialogs, progress indicators and switches now share one theme. Crop artwork uses a full-row switch.
- **70 tests passing.** Added coverage for queue order and clearing settings.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.13.0-windows-x64.zip`. Linux: `Talos-v0.13.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.12.0

A control-focused update for the Finished library. Sort, filter and clean up finished downloads without leaving the tab.

### New features

- **Sort finished downloads.** Open the sort menu in the Finished tab to order entries by Newest, Oldest, Largest, Smallest or Title A-Z. Size sorting treats entries without a known size as zero.
- **Filter by media type.** The type menu switches the Finished list between All, Video and Audio. It combines with the Favorites chip and the search box.
- **Batch delete.** Long-press a finished entry to enter selection mode, tap more entries to add them, then use Select all or Delete selected. Deleting removes the files and their history rows after one confirmation.

### Improvements

- **68 tests passing.** Added coverage for every sort mode, batch history removal, corrupt history rows and malformed progress output.
- **Deep audit pass.** Fixed the anomalies found in engine setup, queue handling, settings and the Finished list.

### Bug fixes

- **Windows engine setup.** FFmpeg setup now reads the current checksum for the rolling latest build instead of a pinned hash that goes stale on each release, and Update Engine replaces the existing binary instead of failing on Windows.
- **History resilience.** One malformed saved row no longer discards the entire finished list on startup.
- **Batch downloads.** Batch mode now applies the configured proxy, cookies, quality and other transfer settings instead of silently dropping them.
- **Queue safety.** A failure to start the Android engine no longer deadlocks the queue, and cancelling an inactive task no longer kills the active download.
- **Progress parsing.** Malformed numbers in yt-dlp output no longer throw inside the progress listener.
- **Settings cleanup.** Removed a duplicated Subtitle language entry and disposed dialog text controllers.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.12.0-windows-x64.zip`. Linux: `Talos-v0.12.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.11.0

A fresh identity release led by the new Talos helmet mark, plus a small but useful upgrade to the Finished list.

### New features

- **New brand identity.** The project now uses a bronze helmet on a dark tile, replacing the previous eye-sigil. Logo, app icons, launch screens and README assets are all updated.
- **Favorite downloads.** In the Finished tab, every entry now has a star icon next to the menu. Tap it to mark or unmark favorites. A "Favorites" chip filters the list to only your starred entries.

### Improvements

- **Native file associations.** Android, iOS, macOS, Windows and Linux icons all render the new mark from the same source SVG data.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.11.0-windows-x64.zip`. Linux: `Talos-v0.11.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.10.0

This release makes Talos smarter about working with multiple links at once and recovering from stuck downloads.

### New features

- **Batch fetch.** Paste multiple links in the input field and tap Fetch all; Talos probes them one by one and enqueues them with your defaults. Choose Video 720p or Audio MP3 192k in the dialog. The input field label switches to "Fetch all" automatically.
- **Retry all failed tasks.** The Active tab now shows a "Retry all" button above the list when any task failed or was cancelled, so you can re-enqueue them in one tap.

### Improvements

- **Clipboard auto-fill handles multiple links.** When multiple URLs are in your clipboard, they are all pasted into the field, ready for batch fetch.
- **63 tests passing.**

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.10.0-windows-x64.zip`. Linux: `Talos-v0.10.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.9.0

Reliability and power-user release: the download queue is now reorderable, merge failures surface as real errors, and a single tap wipes Talos data for a clean start.

### New features

- **Drag to reorder the Active queue.** Queued tasks can be moved up or down so the next download starts sooner.
- **Clipboard link detection.** When Talos opens and the link field is empty, a URL found in the clipboard is pasted automatically so you can fetch immediately.
- **Danger zone reset.** Settings > Danger zone > Reset all data wipes settings, finished downloads history, custom command templates and SAF folder shortcuts, leaving Talos in a clean state.

### Bug fixes

- **Android inline merge failures were reported as success.** The `[Merger] Merge failed` line is now parsed as an error, so a broken video+audio merge surfaces as a failed task with a readable message instead of a "completed" entry with an unusable file.

### Improvements

- **No deprecated APIs.** The Active list now uses the new `onReorderItem` callback.
- **63 tests passing.**

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.9.0-windows-x64.zip`. Linux: `Talos-v0.9.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.8.0

Biggest feature release so far: Talos now plays your downloads inside the app, and the Finished tab is searchable with thumbnails.

### New features

- **Built-in player.** Finished downloads open in an in-app player: play/pause, a seek slider, a 10-second rewind button and a 30-second forward button. Works for both video and audio files. If a file cannot be played in-app, you can open it with the system player instead.
- **Search finished downloads.** The Finished tab has a search field that filters by video title, channel name or URL.
- **Thumbnails in Finished.** Entries recorded from now on show the video thumbnail.

### Bug fixes

- **Fresh installs could be flagged as "not responding" when the permission prompt appeared during cold start.** The prompt now waits until after the first frame renders, so the app never blocks input while the system dialog waits for your answer.
- **Finished entries with content URIs could not be opened.** Native Android handlers are used for content URIs, so opening and sharing works for files saved through MediaStore or a SAF folder.

### Improvements

- **History keeps the thumbnail** for new finished entries. Older entries keep the generic icon.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.8.0-windows-x64.zip`. Linux: `Talos-v0.8.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.7.0

Reliability release: downloads now land in your public Downloads/Talos folder by default, and the same video can be downloaded as many times as you like.

### New features

- **Public Downloads by default.** New downloads save to Downloads/Talos on your phone, visible to your file manager and to every media app. On Android 10 and newer, Talos writes there through MediaStore, so no storage permission is needed. On older Android, Talos asks once for legacy storage access on first launch.
- **Download the same video forever.** Talos no longer skips a download because the file already exists. Every repeat runs again and saves with a fresh suffix right after the title, for example `Big Buck Bunny(1).mkv` and `Big Buck Bunny(2).mkv`. The numbering is applied everywhere: the local name, inside a SAF folder, and inside the public Downloads folder. Nothing is ever overwritten.
- **Storage and notification prompt on first launch.** A fresh install asks right away for what it needs: notification access on Android 13 and newer, and legacy storage access on Android 9 and older.

### Bug fixes

- **Repeat downloads could silently finish with nothing new.** If the destination file already existed, yt-dlp skipped the download and the app still reported success. Talos now resolves a unique name before every download, so repeat downloads always produce a complete file.
- **Finished entries could not be opened or shared.** Files saved by earlier versions could end up with a private or unreachable path. Files now live in the public folder, and opening and sharing a finished entry uses the native Android handlers for content URIs instead of failing silently.
- **A SAF folder pick could overwrite a same-named file.** Talos now creates a unique `name(N).ext` instead of reusing the existing entry.
- **History entries recorded an unusable size.** Sizes are now measured before the file moves to its final folder.

### Improvements

- **Settings > Downloads is explicit.** The location tile now reads "Downloads (default)" with a full description, and a Change button picks a custom folder. Reset returns to the default at any time.
- **Verified end to end.** The fresh-install flow, unlimited repeat downloads and public-folder copies are covered by unit tests and verified on an emulator, including opening the finished file in the system player.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.7.0-windows-x64.zip`. Linux: `Talos-v0.7.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.6.0

Reliability and polish release: renaming a download no longer risks an unusable file, and the whole UI got a consistency pass.

### New features

- **Rename before download.** The Configure screen now has a File name field. Type the output file name with its extension (for example `My Video.mp4`) to rename a download. Empty keeps the automatic title-based name.
- **Automatic duplicate handling.** If the file name you typed already exists in the output folder, Talos writes `name (1).ext` instead of overwriting or failing. The same deduplication is applied when the app merges video and audio streams in-process, so repeated downloads with the same name never end up as broken files.

### Improvements

- **UI consistency audit.** All section headings use one shared widget, the spacing scale was normalized, and empty states were unified. The Downloads screen shows a Go to Home button when it is empty, Fetch stays disabled until a link is entered, and the accent color dots render correctly in light and dark mode.
- **Changelog housekeeping.** Removed a duplicated line in the v0.5.0 section.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.6.0-windows-x64.zip`. Linux: `Talos-v0.6.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.5.0

Feature plus audit release: you can now check for the latest version right inside the app, and several audit findings were fixed.

### New features

- **Check for updates.** About page now includes a "Check for updates" entry that queries GitHub Releases. If a newer version is available, it links straight to the download. If you are up to date, it tells you so.

### Bug fixes

- **Picker cancels never resolved the pending outcome.** If the system folder picker was cancelled, the app would wait forever for a result that never arrived, blocking the Settings UI. Now it returns immediately and the picker button can be used again.
- **Downloads silently fell back to private storage when the SAF folder was set but the grant was gone.** The task is now marked Failed with a clear message asking the user to re-pick or clear the storage folder in Settings instead.
- **File and folder open intents silently failed on Android 10+.** App no longer gates intents with `canLaunchUrl` (which almost always returns false on Android 10+); it tries to launch and shows a snackbar with an error message if it fails.

### Improvements

- **Translation audit.** A test now guarantees app_en.arb and app_id.arb have matching user-facing keys.
- **Look back.** ARB translation metadata is also validated to ensure placeholders are correctly registered.

### Download / Install

Download the file for your platform from Assets below. Android: `app-release.apk` (universal, for 64-bit Android devices). Windows: `Talos-v0.5.0-windows-x64.zip`. Linux: `Talos-v0.5.0-linux-x64.tar.gz`. A macOS build is not published yet; build from source instead. Requires Android 7.0 (API 24) or newer, Windows 10, or a recent GTK3 Linux build.

## v0.4.0

Quality-of-life release: you control where files land, the Finished tab shows the actual path and opens downloads in the default app, and formats are recommended based on the source.

### New features

- **Storage folder picker on Android (SAF).** Settings > Downloads > Pick folder opens the system folder picker. Pick any writable folder (for example Download > Talos) and every future download lands in <picked folder><path separator>Talos. Clear to fall back to app private storage.
- **Recommended format badge.** In the format picker, the platform's recommended video (highest-resolution, MP4/H.264 preferred) and recommended audio (highest bitrate, M4A/AAC preferred) are marked with a star prefix. Highest-res video formats are listed first.
- **Sponsor page.** The About page lists author GitHub and the Sponsor links: GitHub Sponsors, Saweria, SociaBuzz and BagiBagi.
- **Finished tab surfaces the file path.** Each entry shows the path, opens the file with the default app on tap, lets you copy the folder path on Android, and keeps the open/share/remove/delete actions.
- **Delete file directly.** A long-press menu deletes both the history entry and the downloaded file in one tap. Previously "clear finished" only cleared the list; now there is a visible "Delete file" button per entry.

### Improvements

- **History rebuilds immediately.** Clearing finished, removing entries and deleting files now refresh the Finished tab instantly; previously a delay was possible until another event triggered a rebuild.
- **Pick folders use SAF.** SAF persisted grant is validated at app start; stale grants are discarded instead of failing downloads silently into private storage.

## v0.3.0

Engine upgrade: YouTube downloads on Android now reach much higher quality tiers via in-app merging, plus cold-start, stability and licensing improvements.

### New features

- **Bundled FFmpeg on Android.** Talos now merges the separate video-only and audio-only streams yt-dlp puts out, instead of being stuck with muxed formats under ~360p. Streams up to 720p60+ are served over DASH with direct URLs and muxed in-app.
- **Best codec auto-pick.** With the merge path in place, Android picks the same best direct DASH streams desktop does, so the cap is gone for good.

### Improvements

- **Cold start is less bursty.** Python warm-up now happens on a background thread at engine attach, not inside a forced status check. Status polling no longer triggers Python startup on the calling isolate.
- **android runtime package flows.** The debug build supports arm64-v8a and x86_64 for emulator verification; release builds cover arm64-v8a only.

### Licensing

- **FFmpegKit (LGPL-3.0, dynamic)** is needed to merge streams; Talos does not statically link FFmpeg or ship GPL encoders.

## v0.2.3

Stability and engine release: a format client fix that unblocks YouTube downloads on Android, plus a batch of robustness improvements.

### Bug fixes

- **YouTube video downloads on Android failed with "Requested format is not available".** YouTube returns no muxed formats on the default clients, and Android has no FFmpeg to merge streams, so nothing could be selected. Embedded builds now pin a client that still serves a muxed MP4 (up to 360p) for video mode; audio mode is unchanged.
- **Desktop engine could miss the last output lines.** stdout and stderr streams are drained before the session resolves, so output paths and progress lines are no longer dropped at exit.
- **Retry ignored separate video or audio folders.** A retry now targets the configured folder for the media type instead of the default directory.
- **Settings, history and command templates could be left half-written.** Writes are now atomic; a crash mid-write can no longer corrupt these files.
- **Cookie export file was world-readable on POSIX systems.** The cookies file is now owner-only, written atomically.

### Improvements

- **Bundled fonts.** Marcellus and Inter ship inside the app instead of being fetched over the network on first launch. Faster, offline-friendly start.
- **Lower memory on engine downloads.** The managed yt-dlp and FFmpeg downloads stream to disk instead of buffering tens of megabytes in memory.
- **i18n sweep.** All user-facing text now comes from the localization files; no hardcoded strings left.
- **iOS no longer crashes at startup.** The engine reports itself as not yet available until an iOS backend exists.

## v0.2.2

Bug fixes release. No new features.

### Bug fixes

- **Android downloads failed on every attempt.** The embedded engine no longer passes a Java object into Python; output lines are buffered and polled by the host, and engine errors carry the real yt-dlp message.
- **Settings UI updated with a delay.** Toggling or editing a setting now rebuilds the screen and the dependent UI instantly.
- **Wrong version reported.** The app reported 0.1.0 on every release; it now reports the actual version, and a test keeps pubspec.yaml and the About screen in sync.
- **iOS startup crash.** The app no longer crashes at launch on iOS; the engine reports itself as not yet available until an iOS backend exists.

## v0.2.1

Follow-up polish to the v0.2.0 feature set: a persistent notification toggle, richer subtitle handling, and channel choice for the managed engine.

### New features

- **Notification toggle.** Turn off the foreground notification during downloads without losing the download.
- **Subtitle controls.** Enable automatic subtitles, keep subtitle sidecar files, and convert them to another format.
- **Engine channel.** Choose stable or nightly yt-dlp releases for managed updates. Also available for auto update.
- **Custom command folder.** Dedicated directory for output produced by custom command templates.

## v0.2.0

This release closes the main feature gap with comparable apps: manual format selection, an in-app cookie generator, per-task engine logs, and shared-output folders.

### New features

- **Manual format selection.** Pick specific video and audio formats per download with full codec, bitrate, resolution and size details.
- **In-app cookie generator.** Sign in to a site in an embedded WebView and save the session cookies for yt-dlp. Works on Android and iOS.
- **Task log.** Every failed task keeps the last 500 lines of raw engine output, with a one-tap copy button for bug reports.
- **Download archive.** Skip already-downloaded items using a persistent archive file.
- **Crop square artwork.** Square cover art for audio files, a common request from Android Auto and music players.
- **Format sorting.** yt-dlp `-S` string to prefer extensions and resolutions, for example `ext,res`.
- **Remux to mp4, mkv or webm.** Choose the output container without re-encoding.
- **Clip video.** Download only a section with start and end times.
- **Max filesize.** Skip items larger than a configurable cap, for example `50M`.
- **Separate video and audio folders.** Dedicated download directories for each media type.
- **Auto engine update.** Weekly background check for a newer managed engine, opt-in in Settings.
- **Custom User-Agent.** Override the HTTP User-Agent header for sites that need it.

### Improvements

- **SponsorBlock and cookies tone refit.** Existing options now live in the right sections, with helper text.

### Bug fixes

- **Log button** on failed tasks now reveals engine output instead of a truncated one-liner.

## v0.1.1

Better out-of-the-box behavior: auto engine setup, managed FFmpeg on Windows, clearer errors, and a smaller APK (45 MB, arm64-v8a).

### New features

- **Automatic engine setup.** Pressing Fetch with no engine installs yt-dlp (and FFmpeg on Windows), then fetches.
- **Managed FFmpeg on Windows.** FFmpeg is downloaded automatically with SHA-256 verification, so embedding metadata, thumbnails and subtitles works without manual setup.
- **Open from notification.** A persistent notification is shown while a download is running; it disappears when the queue is empty.

### Improvements

- **Smaller APK.** The release build ships arm64-v8a only, shrinking the APK from roughly 80 MB to 45 MB.

### Bug fixes

- **Downloads no longer fail silently.** Common engine errors (403, bot check, private video, live streams, missing FFmpeg) surface as readable messages instead of raw Python output.
- **Android file actions.** Opening a finished file uses the share sheet on Android; desktop keeps Open and Show in folder.
- **Failed tasks show more error text** (up to three lines) and tapping the error copies it to the clipboard for support.
- **Managed runner path.** Embedded FFmpeg on Windows is preferred over system PATH, so the app uses the verified managed binary.

## v0.1.0

The first release of Talos, a video and audio downloader for Android, iOS, Windows, macOS and Linux.

### New features

- **Video and audio downloads.** Download from yt-dlp supported sites, as video up to 2160p or audio as MP3, M4A, Opus, FLAC or the source format.
- **Playlist support.** Per-entry selection with select all or none, and per-item progress during download.
- **Embedded metadata and thumbnails.** Embed title, artist, album art and other metadata into downloaded files on desktop with FFmpeg, including cover art in audio files.
- **Embedded subtitles.** Embed subtitles into downloaded videos with a selectable language.
- **SponsorBlock.** Remove sponsor, self-promo and other segments by category.
- **Cookies file.** Download from sites that require a login with a cookies.txt file.
- **Proxy, rate limit, concurrent fragments and aria2c.** Options for heavy downloads and fragile networks.
- **Custom commands.** Run yt-dlp with your own argument templates, managed inside the app.
- **Downloads screen.** Sequential queue with cancel and retry, speed and ETA, and a finished-downloads history with size and date.
- **Private mode.** Optionally skip history entirely.
- **Android engine.** yt-dlp runs in-process through Chaquopy, with a foreground service that keeps downloads alive and share-to-Talos from other apps.
- **Desktop engine.** yt-dlp is downloaded once and managed by the app, or uses the system yt-dlp, with automatic FFmpeg detection.
- **Warm dark design.** A warm dark theme with a bronze accent, light and system modes, five accent hues, bilingual UI (English and Bahasa Indonesia).
- **Talos brand.** Original mark, app icons for Android, iOS, Windows and macOS, and a dark splash screen.
- **Continuous integration.** Analyze, test and build on every push and pull request.
