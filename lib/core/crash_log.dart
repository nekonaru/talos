import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'redact.dart';

/// Keeps uncaught errors on disk so a crash can be diagnosed later, from the
/// diagnostics screen instead of a console that vanishes with the process.
abstract final class CrashLog {
  static const _maxBytes = 64 * 1024;
  static File? _file;

  /// Installs the global handlers. Call once, after the binding is ready.
  static Future<void> install() async {
    try {
      final support = await getApplicationSupportDirectory();
      _file = File('${support.path}${Platform.pathSeparator}crash.log');
    } catch (_) {
      // Without a writable directory there is nowhere to log.
      return;
    }
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      previous?.call(details);
      unawaited(record(details.exception, details.stack));
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(record(error, stack));
      // The error is reported, so the default handler can stay quiet.
      return true;
    };
  }

  static Future<void> record(Object error, StackTrace? stack) async {
    final file = _file;
    if (file == null) return;
    try {
      // Redact before writing: a crash message can quote a URL with a token
      // or a proxy password, and the log is meant to be shareable.
      final entry = '[${DateTime.now().toIso8601String()}] '
          '${redactSecrets('$error')}\n'
          '${redactSecrets('${stack ?? StackTrace.empty}')}\n\n';
      final existing = await file.exists() ? await file.length() : 0;
      if (existing + entry.length > _maxBytes) {
        // Start over instead of growing without bound.
        await file.writeAsString(entry, flush: true);
      } else {
        await file.writeAsString(entry, mode: FileMode.append, flush: true);
      }
    } catch (_) {
      // Logging must never throw.
    }
  }

  static Future<String> read() async {
    final file = _file;
    if (file == null) return '';
    try {
      if (!await file.exists()) return '';
      return await file.readAsString();
    } catch (_) {
      return '';
    }
  }

  static Future<void> clear() async {
    final file = _file;
    if (file == null) return;
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Best effort.
    }
  }
}
