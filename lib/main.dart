import 'dart:async';
import 'dart:io';
import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/app_events.dart';
import 'core/backup.dart';
import 'core/background_service.dart';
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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  await CrashLog.install();
  initForegroundTask();
  final manager = await DownloadManager.create(restoreQueue: true);
  registerTalosNotificationActions((action) async {
    if (action == 'open_downloads') talosTabRequest.value = 1;
    if (action == 'pause_queue') await manager.setQueuePaused(true);
    if (action == 'resume_queue') await manager.setQueuePaused(false);
  });
  // Desktop launch arguments: `talos https://...` or a talos:// deep link
  // handed over by the Linux desktop entry. Android uses intents instead.
  String? launchLink;
  if (!Platform.isAndroid && !Platform.isIOS) {
    for (final arg in io.Platform.executableArguments) {
      final resolved = deepLinkTargetUrl(arg);
      if (resolved != null && resolved.startsWith('http')) {
        launchLink = resolved;
        break;
      }
    }
    // Warm start: if a primary instance is already running, forward the
    // link to it and exit this process instead of opening a second
    // window. A stale endpoint file (or a dead endpoint) falls through
    // to becoming the primary instance below.
    final endpoint = await TalosSingleInstance.readEndpoint();
    if (endpoint != null && launchLink != null) {
      if (await TalosSingleInstance.forwardLink(endpoint, launchLink)) {
        exit(0);
      }
    }
    talosSingleInstance = await TalosSingleInstance.tryBecomePrimary();
    talosSingleInstance?.onLink = (link) {
      talosInitialLink.value = link;
      unawaited(talosDesktopTray.showWindow());
    };
    if (launchLink != null) talosInitialLink.value = launchLink;
  }
  unawaited(_maybeAutoUpdateEngine(manager));
  unawaited(_maybeAutoBackup(manager));
  // Tray only when the user opted in; the service itself is desktop-only.
  unawaited(talosDesktopTray.init(manager));
  // Permissions are requested by the app after the first frame settles.
  runApp(TalosApp(manager: manager));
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

/// Quietly checks for a managed engine update when the user opted in.
/// Never blocks startup, never shows anything on failure.
Future<void> _maybeAutoUpdateEngine(DownloadManager manager) async {
  if (!manager.settings.value.autoUpdateEngine) return;
  try {
    final support = await getApplicationSupportDirectory();
    final marker = File(
      '${support.path}${Platform.pathSeparator}engine_update_check',
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    if (await marker.exists()) {
      final last = int.tryParse((await marker.readAsString()).trim()) ?? 0;
      const week = Duration(days: 7);
      if (week.inMilliseconds > now - last) return;
    }
    await manager.engine.ensureReady(
      force: true,
      channel: manager.settings.value.engineChannel,
    );
    await marker.writeAsString(now.toString());
  } catch (_) {
    // Auto update is best effort.
  }
}
