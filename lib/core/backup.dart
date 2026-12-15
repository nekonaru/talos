import 'dart:convert';
import 'dart:io';

import 'command_template_store.dart';
import 'download_manager.dart';
import 'history_store.dart';
import 'preset_store.dart';
import 'queue_store.dart';
import 'saved_link_store.dart';
import 'settings_store.dart';

/// What a backup payload contains, as shown before a restore replaces
/// local data. See [TalosBackup.previewJson].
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
    );
  }

  /// Restores every section that is present. Unknown or malformed rows are
  /// skipped instead of discarding the whole backup.
  static Future<void> restoreJson(DownloadManager manager, String raw) async {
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

    final commands = decoded['commands'];
    if (commands is List) {
      final entries = <CommandTemplate>[];
      for (final item in commands) {
        if (item is! Map<String, dynamic>) continue;
        try {
          entries.add(CommandTemplate.fromJson(item));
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
          entries.add(QueuedDownload.fromJson(item));
        } catch (_) {
          // Skip one bad row, keep the rest of the queue.
        }
      }
      // Import into the live manager: writing only the file would be
      // overwritten by the next persist and never run. Restore replaces the
      // pending queue like the other sections.
      await manager.importQueue(entries, replace: true);
    }
  }
}
