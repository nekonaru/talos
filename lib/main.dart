import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/app_events.dart';
import 'core/backup.dart';
import 'core/background_service.dart';
import 'core/cookie_export.dart';
import 'core/crash_log.dart';
import 'core/desktop_tray.dart';
import 'core/download_manager.dart';
import 'core/secure_file.dart';
import 'core/single_instance.dart';
import 'core/storage_bridge.dart';
import 'screens/home_screen.dart' show deepLinkTargetUrl;

/// The embedded fonts ship under the SIL Open Font License; expose their
/// texts on the in-app license page.
void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final entry in const {
      'Inter': 'assets/fonts/OFL-Inter.txt',
      'Marcellus': 'assets/fonts/OFL-Marcellus.txt',
    }.entries) {
      yield LicenseEntryWithLineBreaks([
        entry.key,
      ], await rootBundle.loadString(entry.value));
    }
  });
}

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  await CrashLog.install();
  initForegroundTask();
  // This block runs before the queue is restored: a second launch must exit
  // without ever touching queue.json or starting a download.
  // Desktop launch arguments: `talos https://...` or a talos:// deep link
  // handed over by the Linux desktop entry. Android uses intents instead.
  String? launchLink;
  if (!Platform.isAndroid && !Platform.isIOS) {
    // The runners hand the command line to main() as entrypoint arguments.
    // Platform.executableArguments only holds Dart VM flags and is empty in
    // a Flutter desktop app, so it can never carry the link.
    for (final arg in args) {
      final resolved = deepLinkTargetUrl(arg);
      if (resolved != null && resolved.startsWith('http')) {
        launchLink = resolved;
        break;
      }
    }
    // Warm start: if a primary instance is already running, hand it the link
    // (or a plain focus request) and exit instead of opening a second window
    // that would write the same queue and history files. A stale endpoint
    // file or a dead endpoint falls through to becoming the primary below.
    final endpoint = await TalosSingleInstance.readEndpoint();
    if (endpoint != null) {
      if (await TalosSingleInstance.forwardLink(
        endpoint,
        launchLink ?? focusRequestLink,
      )) {
        exit(0);
      }
    }
    talosSingleInstance = await TalosSingleInstance.tryBecomePrimary();
    talosSingleInstance?.onLink = (link) {
      if (link != focusRequestLink) talosInitialLink.value = link;
      unawaited(talosDesktopTray.showWindow());
    };
    if (launchLink != null) talosInitialLink.value = launchLink;
  }
  final manager = await DownloadManager.create(restoreQueue: true);
  registerTalosNotificationActions((action) async {
    if (action == 'open_downloads') talosTabRequest.value = 1;
    if (action == 'pause_queue') await manager.setQueuePaused(true);
    if (action == 'resume_queue') await manager.setQueuePaused(false);
  });
  unawaited(_repairLegacyCookieFile());
  unawaited(_maybeAutoBackup(manager));
  // Tray only when the user opted in; the service itself is desktop-only.
  unawaited(talosDesktopTray.init(manager));
  // Permissions are requested by the app after the first frame settles.
  runApp(TalosApp(manager: manager));
}

/// Older builds wrote a non-Netscape header into the saved cookies file,
/// which yt-dlp then refused. Fix it in place at startup, best effort.
Future<void> _repairLegacyCookieFile() async {
  try {
    final support = await getApplicationSupportDirectory();
    await repairLegacyCookieFile(
      File('${support.path}${Platform.pathSeparator}talos_cookies.txt'),
    );
  } catch (_) {
    // Repair is best effort.
  }
}

/// Weekly automatic backup when the user opted in. Writes the normal JSON
/// backup into the downloads folder (MediaStore, SAF tree, or a plain file
/// copy on desktop) and remembers the attempt in a marker file so a failed
/// week simply retries on the next launch. Never blocks startup and never
/// surfaces an error: a backup is background hygiene, not a user task.
Future<void> _maybeAutoBackup(DownloadManager manager) async {
  if (!manager.settings.value.autoBackup) return;
  try {
    final support = await getApplicationSupportDirectory();
    final marker = File(
      '${support.path}${Platform.pathSeparator}auto_backup_check',
    );
    final now = DateTime.now();
    if (await marker.exists()) {
      final last = int.tryParse((await marker.readAsString()).trim()) ?? 0;
      const week = Duration(days: 7);
      if (week.inMilliseconds > now.millisecondsSinceEpoch - last) return;
    }
    final json = await TalosBackup.exportJson(manager);
    final stamp =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final name = 'talos-backup-$stamp.json';
    final temp = File('${support.path}${Platform.pathSeparator}$name');
    await writeFileAtomic(temp, json);

    bool saved;
    if (Platform.isAndroid) {
      final settings = manager.settings.value;
      final uri = settings.downloadFolderSAF.trim().isNotEmpty
          ? await TalosStorageBridge.copyToTree(temp.path, name)
          : await TalosStorageBridge.saveToDownloads(temp.path, name);
      saved = uri != null && uri.isNotEmpty;
    } else {
      final dir = Directory(manager.outputDirectory);
      if (manager.outputDirectory.startsWith('content://')) {
        saved = false;
      } else {
        await dir.create(recursive: true);
        await temp.copy('${dir.path}${Platform.pathSeparator}$name');
        saved = true;
        // Keep only the four newest dated backups so the weekly file
        // cannot grow without bound in the downloads folder.
        try {
          final backups = <File>[];
          await for (final entity in dir.list(followLinks: false)) {
            if (entity is File &&
                entity.path.endsWith('.json') &&
                entity.path.contains('talos-backup-')) {
              backups.add(entity);
            }
          }
          if (backups.length > 4) {
            final stats = <File, int>{};
            for (final file in backups) {
              stats[file] = (await file.stat()).modified.millisecondsSinceEpoch;
            }
            final sorted = stats.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));
            for (final entry in sorted.skip(4)) {
              try {
                await entry.key.delete();
              } catch (_) {}
            }
          }
        } catch (_) {
          // Pruning is housekeeping; the backup itself already succeeded.
        }
      }
    }
    if (saved) {
      await marker.writeAsString(now.millisecondsSinceEpoch.toString());
      try {
        await temp.delete();
      } catch (_) {
        // The stale temp copy is harmless and cleaned with the temp files.
      }
    }
  } catch (_) {
    // Auto backup is best effort.
  }
}


