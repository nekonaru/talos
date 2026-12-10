import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'secure_file.dart';

/// Remembers where playback stopped for each finished download, so the
/// built-in player can continue instead of restarting.
///
/// The file is separate from history and settings: a lost position is
/// harmless, and history rows stay untouched.
abstract final class ResumeStore {
  static const _maxEntries = 200;
  static Map<String, int>? _cache;

  @visibleForTesting
  static void resetCache() {
    _cache = null;
  }

  static Future<File> _file() async {
    final support = await getApplicationSupportDirectory();
    return File('${support.path}${Platform.pathSeparator}resume_positions.json');
  }

  static Future<Map<String, int>> _entries() async {
    final cached = _cache;
    if (cached != null) return cached;
    final result = <String, int>{};
    try {
      final file = await _file();
      if (await file.exists()) {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic>) {
          for (final entry in decoded.entries) {
            final value = entry.value;
            if (value is int && value > 0) result[entry.key] = value;
          }
        }
      }
    } catch (_) {
      // A corrupt file starts fresh.
    }
    _cache = result;
    return result;
  }

  static Future<Duration> positionFor(String id) async {
    final entries = await _entries();
    return Duration(milliseconds: entries[id] ?? 0);
  }

  static Future<void> save(String id, Duration position) async {
    if (position <= Duration.zero) {
      await clear(id);
      return;
    }
    final entries = await _entries();
    // Re-insert at the end so the oldest entry is the first key.
    entries.remove(id);
    entries[id] = position.inMilliseconds;
    while (entries.length > _maxEntries) {
      entries.remove(entries.keys.first);
    }
    await _persist(entries);
  }

  static Future<void> clear(String id) async {
    final entries = await _entries();
    if (entries.remove(id) == null) return;
    await _persist(entries);
  }

  static Future<void> _persist(Map<String, int> entries) async {
    try {
      final file = await _file();
      await file.parent.create(recursive: true);
      await writeFileAtomic(file, jsonEncode(entries));
    } catch (_) {
      // Resume is best effort.
    }
  }
}
