import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'engine/models.dart';
import 'history_store.dart';
import 'secure_file.dart';

/// Whether a custom output filename stays inside the chosen output folder:
/// no absolute path, no drive letter, no parent segment. Relative
/// subfolders are allowed.
bool isSafeOutputFilename(String name) {
  if (name.isEmpty) return true;
  final normalized = name.replaceAll('\\', '/');
  if (normalized.startsWith('/')) return false;
  if (RegExp(r'^[A-Za-z]:').hasMatch(name)) return false;
  return !normalized.split('/').contains('..');
}

/// Persisted snapshot of the active queue. Only pending work is stored: a
/// running task was killed with the process and is resumed as queued, with its
/// original request and retry count intact.
class QueuedDownload {
  const QueuedDownload({
    required this.id,
    required this.title,
    required this.url,
    required this.kind,
    required this.request,
    this.thumbnailUrl,
    this.attempts = 0,
    this.paused = false,
  });

  final String id;
  final String title;
  final String url;
  final HistoryKind kind;
  final DownloadRequest request;
  final String? thumbnailUrl;
  final int attempts;

  /// True when the user paused this task. Restored tasks stay paused after
  /// a restart instead of silently resuming.
  final bool paused;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'url': url,
    'kind': kind.name,
    'request': request.toJson(),
    'thumbnailUrl': thumbnailUrl,
    'attempts': attempts,
    'paused': paused,
  };

  factory QueuedDownload.fromJson(Map<String, dynamic> json) {
    final request = json['request'];
    final title = json['title'] as String?;
    final id = json['id'] as String?;
    if (request is! Map<String, dynamic> ||
        title == null ||
        title.isEmpty ||
        id == null ||
        id.isEmpty) {
      throw const FormatException('Malformed queued download');
    }
    final parsedRequest = DownloadRequest.fromJson(request);
    final kindName = json['kind'] as String?;
    final kind = HistoryKind.values.firstWhere(
      (value) => value.name == kindName,
      orElse: () => HistoryKind.video,
    );
    return QueuedDownload(
      id: id,
      title: title,
      url: parsedRequest.url,
      kind: kind,
      request: parsedRequest,
      thumbnailUrl: json['thumbnailUrl'] as String?,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      paused: (json['paused'] as bool?) ?? false,
    );
  }
}

class QueueStore {
  static Future<List<QueuedDownload>> load() async {
    final support = await getApplicationSupportDirectory();
    final file = File('${support.path}${Platform.pathSeparator}queue.json');
    try {
      if (!await file.exists()) return const [];
      final decoded = jsonDecode(await file.readAsString());
      // Version 1 is a plain list, version 2 wraps items with a schema tag.
      if (decoded is! List && decoded is! Map<String, dynamic>) {
        throw const FormatException('Unexpected queue payload');
      }
      if (decoded is Map<String, dynamic>) {
        final version = decoded['version'];
        if (version is int && version > 2) {
          // A newer build wrote this file: keep it aside so the next save of
          // this (older) build cannot overwrite it.
          try {
            final newer = File('${file.path}.newer');
            if (await newer.exists()) await newer.delete();
            await file.rename(newer.path);
          } catch (_) {
            // Quarantine is best effort.
          }
          return const [];
        }
      }
      final rawItems = decoded is List
          ? decoded
          : (decoded as Map<String, dynamic>)['items'];
      if (rawItems is! List) {
        throw const FormatException('Unexpected queue payload');
      }
      final result = <QueuedDownload>[];
      for (final item in rawItems) {
        if (item is! Map<String, dynamic>) continue;
        try {
          result.add(QueuedDownload.fromJson(item));
        } catch (_) {
          // One corrupt row must not discard the rest of the queue.
        }
      }
      return result;
    } catch (_) {
      // Keep the unreadable file for recovery instead of letting the next
      // save replace it with an empty queue.
      try {
        final bad = File('${file.path}.bad');
        if (await bad.exists()) await bad.delete();
        await file.rename(bad.path);
      } catch (_) {
        // Quarantine is best effort.
      }
      return const [];
    }
  }

  static Future<void> save(Iterable<QueuedDownload> downloads) async {
    final support = await getApplicationSupportDirectory();
    final file = File('${support.path}${Platform.pathSeparator}queue.json');
    try {
      await file.parent.create(recursive: true);
      await writeFileAtomic(
        file,
        const JsonEncoder.withIndent('  ').convert({
          'version': 2,
          'items': [for (final item in downloads) item.toJson()],
        }),
      );
    } catch (_) {
      // Persistence is best effort; the in-memory queue still works.
    }
  }
}
