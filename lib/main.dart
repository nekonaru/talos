import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/app_events.dart';
import 'core/background_service.dart';
import 'core/crash_log.dart';
import 'core/download_manager.dart';

/// The embedded fonts ship under the SIL Open Font License; expose their
/// texts on the in-app license page.
void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final entry in const {
      'Inter': 'assets/fonts/OFL-Inter.txt',
      'Marcellus': 'assets/fonts/OFL-Marcellus.txt',
    }.entries) {
      yield LicenseEntryWithLineBreaks(
        [entry.key],
        await rootBundle.loadString(entry.value),
      );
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
  unawaited(_maybeAutoUpdateEngine(manager));
  // Permissions are requested by the app after the first frame settles.
  runApp(TalosApp(manager: manager));
}

/// Quietly checks for a managed engine update when the user opted in.
/// Never blocks startup, never shows anything on failure.
Future<void> _maybeAutoUpdateEngine(DownloadManager manager) async {
  if (!manager.settings.value.autoUpdateEngine) return;
  try {
    final support = await getApplicationSupportDirectory();
    final marker = File('${support.path}${Platform.pathSeparator}engine_update_check');
    final now = DateTime.now().millisecondsSinceEpoch;
    if (await marker.exists()) {
      final last = int.tryParse((await marker.readAsString()).trim()) ?? 0;
      const week = Duration(days: 7);
      if (week.inMilliseconds > now - last) return;
    }
    await manager.engine.ensureReady(force: true, channel: manager.settings.value.engineChannel);
    await marker.writeAsString(now.toString());
  } catch (_) {
    // Auto update is best effort.
  }
}
