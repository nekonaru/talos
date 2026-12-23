import 'dart:convert';
import 'dart:io';

import 'command_template_store.dart';
import 'download_manager.dart';
import 'history_store.dart';
import 'preset_store.dart';
import 'queue_store.dart';
import 'risky_args.dart';
import 'saved_link_store.dart';
import 'settings_store.dart';

// The risky-command filter lives in risky_args.dart and is re-exported so
// existing importers of backup.dart keep working.
export 'risky_args.dart';

/// What a backup payload contains, as shown before a restore replaces
/// local data. See [TalosBackup.previewJson].
/// Hides credentials in a proxy URL (`scheme://user:pass@host` becomes
/// `scheme://***@host`) for anything displayed or copied as a summary.
String maskProxyCredentials(String proxy) {
  final text = proxy.trim();
  final at = text.lastIndexOf('@');
  if (at < 0) return text;
  final scheme = text.indexOf('://');
  final start = scheme < 0 ? 0 : scheme + 3;
  if (at <= start) return text;
  return '${text.substring(0, start)}***${text.substring(at)}';
}

/// Settings map with credentials removed, for a backup that may be shared:
/// the proxy password is masked and custom headers are dropped (they can
/// carry tokens). Everything else is preserved so the backup still restores.
Map<String, dynamic> _redactSettingsJson(Map<String, dynamic> json) {
  final out = Map<String, dynamic>.of(json);
  final proxy = out['proxy'];
  if (proxy is String && proxy.isNotEmpty) {
    out['proxy'] = maskProxyCredentials(proxy);
  }
  if ((out['customHeaders'] as String?)?.isNotEmpty == true) {
    out['customHeaders'] = '';
  }
  return out;
}

/// One queued request with credentials removed; other fields untouched.
Map<String, dynamic> _redactRequestJson(Map<String, dynamic> json) {
  final out = Map<String, dynamic>.of(json);
  final proxy = out['proxy'];
  if (proxy is String && proxy.isNotEmpty) {
    out['proxy'] = maskProxyCredentials(proxy);
  }
  if ((out['customHeaders'] as String?)?.isNotEmpty == true) {
    out['customHeaders'] = '';
  }
  return out;
}

/// Removes proxy passwords and custom headers from an already exported
/// backup JSON string, for sharing. Everything else, including the structure,
/// is preserved. Returns the input unchanged when it cannot be parsed.
String withoutSecrets(String backupJson) {
  try {
    final decoded = jsonDecode(backupJson);
    if (decoded is! Map<String, dynamic>) return backupJson;
    final settings = decoded['settings'];
    if (settings is Map<String, dynamic>) {
      decoded['settings'] = _redactSettingsJson(settings);
    }
    final queue = decoded['queue'];
    if (queue is List) {
      for (final item in queue) {
        if (item is! Map<String, dynamic>) continue;
        final request = item['request'];
        if (request is Map<String, dynamic>) {
          item['request'] = _redactRequestJson(request);
        }
      }
    }
    return const JsonEncoder.withIndent('  ').convert(decoded);
  } catch (_) {
    return backupJson;
  }
}

class BackupPreview {
  const BackupPreview({
    required this.version,
    required this.exportedAt,
    required this.hasSettings,
    required this.history,
    required this.links,
    required this.presets,
    required this.commands,
    required this.queue,
    required this.settingsOnly,
    this.commandNames = const [],
    this.riskyCommandNames = const [],
    this.proxy = '',
    this.outputFolder = '',
  });

  final int version;
  final DateTime? exportedAt;
  final bool hasSettings;
  final int history;
  final int links;
  final int presets;
  final int commands;
  final int queue;

  /// True when the payload carries no data sections (a settings-only
  /// export): restoring it leaves history and links untouched.
  final bool settingsOnly;

  /// Names of the custom command templates in the payload, and the subset
  /// whose arguments contain a flag from [riskyCommandArgs]. The import
  /// dialog lists the risky ones before anything is restored.
  final List<String> commandNames;
  final List<String> riskyCommandNames;

  /// Proxy from the payload (masked only when displayed) and the output
  /// folder of the first queued item, so the review shows where downloads
  /// would go before anything is replaced.
  final String proxy;
  final String outputFolder;
}

/// Portable backup of everything Talos stores locally except the downloaded
/// files themselves. The payload is plain JSON so it can be shared, copied or
/// kept by any file manager without a proprietary format.
class TalosBackup {
  static const String format = 'talos-backup';
  static const int version = 1;

  /// Settings-only payload in the same envelope shape as a full backup,
  /// for moving preferences between devices without history or links.
  /// Restoring it is just a full restore with the other sections absent.
  static String exportSettingsOnlyJson(DownloadManager manager) {
    final data = <String, dynamic>{
      'format': format,
      'version': version,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': manager.settings.value.toJson(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  static Future<String> exportJson(DownloadManager manager) async {
    final commands = await CommandTemplateStore.load();
    // Live queue, matching the queue export button.
    final queue = manager.exportQueue();
    final data = <String, dynamic>{
      'format': format,
      'version': version,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': manager.settings.value.toJson(),
      'history': [for (final entry in manager.history.entries) entry.toJson()],
      'savedLinks': [
        for (final link in manager.savedLinks.entries) link.toJson(),
      ],
      'presets': [
        for (final preset in manager.presets.entries) preset.toJson(),
      ],
      'commands': [for (final command in commands.templates) command.toJson()],
      'queue': [for (final item in queue) item.toJson()],
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Restores settings from another device safely: a folder or file path is
  /// kept only when it exists here, and a SAF tree grant never survives a
  /// reinstall, so it is dropped and can be re-picked in Settings.
  static TalosSettings _portableSettings(Map<String, dynamic> json) {
    final settings = TalosSettings.fromJson(json);
    bool exists(String? path) {
      if (path == null || path.isEmpty) return false;
      try {
        return File(path).existsSync() || Directory(path).existsSync();
      } catch (_) {
        return false;
      }
    }

    final downloadFolder = exists(settings.downloadFolder)
        ? settings.downloadFolder
        : null;
    final videoFolder = exists(settings.videoFolder)
        ? settings.videoFolder
        : null;
    final audioFolder = exists(settings.audioFolder)
        ? settings.audioFolder
        : null;
    final commandDir = exists(settings.customCommandDirectory)
        ? settings.customCommandDirectory
        : null;
    return settings.copyWith(
      // A template that escapes the output folder would write outside it on
      // every later download, so it falls back to the default.
      filenameTemplate: pathEscapesOutputFolder(settings.filenameTemplate)
          ? '%(title)s.%(ext)s'
          : settings.filenameTemplate,
      downloadFolder: downloadFolder,
      clearDownloadFolder: downloadFolder == null,
      downloadFolderSAF: '',
      videoFolder: videoFolder,
      clearVideoFolder: videoFolder == null,
      audioFolder: audioFolder,
      clearAudioFolder: audioFolder == null,
      ffmpegPath: exists(settings.ffmpegPath) ? settings.ffmpegPath : '',
      cookiesPath: exists(settings.cookiesPath) ? settings.cookiesPath : '',
      customCommandDirectory: commandDir,
      clearCustomCommandDirectory: commandDir == null,
    );
  }

  /// Header facts about a backup payload, for the import review dialog.
  /// Counts are top-level list lengths; restore still skips malformed
  /// rows inside a section, so a count can overstate by a row or two.
  static BackupPreview? previewJson(String raw) {
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;
    final map = decoded;
    if (map['format'] != format) return null;
    final incomingVersion = map['version'];
    if (incomingVersion is! int || incomingVersion > version) return null;

    int sectionCount(String key) {
      final section = map[key];
      return section is List ? section.length : 0;
    }

    final exportedRaw = map['exportedAt'];
    final exportedAt = exportedRaw is String
        ? DateTime.tryParse(exportedRaw)
        : null;
    const dataKeys = ['history', 'savedLinks', 'presets', 'commands', 'queue'];
    final commandNames = <String>[];
    final riskyCommandNames = <String>[];
    final commands = map['commands'];
    if (commands is List) {
      for (final item in commands) {
        if (item is! Map<String, dynamic>) continue;
        final name = item['name']?.toString() ?? 'Command';
        commandNames.add(name);
        if (commandArgsAreRisky(item['args']?.toString() ?? '')) {
          riskyCommandNames.add(name);
        }
      }
    }
    String proxy = '';
    final settings = map['settings'];
    if (settings is Map<String, dynamic>) {
      proxy = settings['proxy']?.toString() ?? '';
    }
    var outputFolder = '';
    final queue = map['queue'];
    if (queue is List) {
      for (final item in queue) {
        if (item is! Map<String, dynamic>) continue;
        final request = item['request'];
        if (request is Map<String, dynamic>) {
          outputFolder = request['outputDir']?.toString() ?? '';
          if (proxy.isEmpty) proxy = request['proxy']?.toString() ?? '';
          break;
        }
      }
    }
    return BackupPreview(
      version: incomingVersion,
      exportedAt: exportedAt,
      hasSettings: map['settings'] is Map,
      history: sectionCount('history'),
      links: sectionCount('savedLinks'),
      presets: sectionCount('presets'),
      commands: sectionCount('commands'),
      queue: sectionCount('queue'),
      settingsOnly: !dataKeys.any(map.containsKey),
      commandNames: commandNames,
      riskyCommandNames: riskyCommandNames,
      proxy: proxy,
      outputFolder: outputFolder,
    );
  }

  /// Restores every section that is present. Unknown or malformed rows are
  /// skipped instead of discarding the whole backup.
  ///
  /// Custom command templates whose arguments contain a flag from
  /// [riskyCommandArgs] are skipped unless [allowRiskyCommands] is set,
  /// because a backup from elsewhere can otherwise plant a template that
  /// executes code. Returns how many templates were skipped.
  static Future<int> restoreJson(
    DownloadManager manager,
    String raw, {
    bool allowRiskyCommands = false,
  }) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Not a Talos backup');
    }
    if (decoded['format'] != format) {
      throw const FormatException('Not a Talos backup');
    }
    final incomingVersion = decoded['version'];
    if (incomingVersion is! int) {
      throw const FormatException('Invalid backup version');
    }
    if (incomingVersion > version) {
      throw const FormatException(
        'Backup was made by a newer version of Talos',
      );
    }

    final settings = decoded['settings'];
    if (settings is Map<String, dynamic>) {
      await manager.settings.update(_portableSettings(settings));
    }

    final history = decoded['history'];
    if (history is List) {
      final entries = <HistoryEntry>[];
      for (final item in history) {
        if (item is! Map<String, dynamic>) continue;
        final entry = HistoryEntry.tryFromJson(item);
        if (entry != null) entries.add(entry);
      }
      await manager.history.replaceAll(entries);
    }

    final links = decoded['savedLinks'];
    if (links is List) {
      final entries = <SavedLink>[];
      for (final item in links) {
        if (item is! Map<String, dynamic>) continue;
        try {
          entries.add(SavedLink.fromJson(item));
        } catch (_) {
          // Skip one bad row, keep the rest of the backup.
        }
      }
      await manager.savedLinks.replaceAll(entries);
    }

    final presets = decoded['presets'];
    if (presets is List) {
      final entries = <DownloadPreset>[];
      for (final item in presets) {
        if (item is! Map<String, dynamic>) continue;
        try {
          entries.add(DownloadPreset.fromJson(item));
        } catch (_) {
          // Skip one bad row, keep the rest of the backup.
        }
      }
      await manager.presets.replaceAll(entries);
    }

    var skippedRiskyCommands = 0;
    final commands = decoded['commands'];
    if (commands is List) {
      final entries = <CommandTemplate>[];
      for (final item in commands) {
        if (item is! Map<String, dynamic>) continue;
        try {
          final template = CommandTemplate.fromJson(item);
          if (!allowRiskyCommands && commandArgsAreRisky(template.args)) {
            skippedRiskyCommands++;
            continue;
          }
          // Comes from another device or person: review before running.
          entries.add(template.copyWith(trusted: false));
        } catch (_) {
          // Skip one bad row, keep the rest of the backup.
        }
      }
      await CommandTemplateStore.replaceAll(entries);
    }

    final queue = decoded['queue'];
    if (queue is List) {
      final entries = <QueuedDownload>[];
      for (final item in queue) {
        if (item is! Map<String, dynamic>) continue;
        try {
          final parsed = QueuedDownload.fromJson(item);
          // A foreign backup must not smuggle an output name or template
          // that escapes the output folder; the rest of the request still
          // restores.
          final safeName = isSafeOutputFilename(
            parsed.request.outputFilename ?? '',
          );
          final safeTemplate = !pathEscapesOutputFolder(
            parsed.request.filenameTemplate,
          );
          entries.add(
            safeName && safeTemplate
                ? parsed
                : QueuedDownload(
                    id: parsed.id,
                    title: parsed.title,
                    url: parsed.url,
                    kind: parsed.kind,
                    request: parsed.request.copyWith(
                      clearOutputFilename: !safeName,
                      filenameTemplate: safeTemplate
                          ? null
                          : '%(title)s.%(ext)s',
                    ),
                    thumbnailUrl: parsed.thumbnailUrl,
                    attempts: parsed.attempts,
                    paused: parsed.paused,
                  ),
          );
        } catch (_) {
          // Skip one bad row, keep the rest of the queue.
        }
      }
      // Import into the live manager: writing only the file would be
      // overwritten by the next persist and never run. Restore replaces the
      // pending queue like the other sections.
      await manager.importQueue(entries, replace: true);
    }
    return skippedRiskyCommands;
  }
}
